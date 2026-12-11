//! A GPU renderer for the walkthroughs, on wgpu: the same meshes the Dart
//! renderer draws, but with a depth buffer instead of the painter's
//! algorithm, light worked out per pixel, and, where the device traces rays,
//! shadows and ambient occlusion. Frames are drawn off screen and read back
//! as RGBA for Flutter to show.
//!
//! A spike: Linux first, measured against the Dart renderer.

use std::time::Instant;

mod trace;
use trace::Trace;

use bytemuck::{Pod, Zeroable};
use wgpu::util::DeviceExt;

/// The triangles of a scene as the Dart `Mesh` holds them.
pub struct MeshData {
    /// Nine per triangle.
    pub positions: Vec<f32>,
    /// Six per triangle, in atlas pixels.
    pub uvs: Vec<f32>,
    /// Three per triangle.
    pub normals: Vec<f32>,
    /// ARGB, one per triangle.
    pub colors: Vec<u32>,
    /// -1 for none.
    pub parts: Vec<i16>,
    pub layers: Vec<u8>,
    pub flags: Vec<u8>,
    /// 0 for still.
    pub motions: Vec<u8>,
}

impl MeshData {
    pub fn len(&self) -> usize {
        self.colors.len()
    }

    pub fn is_empty(&self) -> bool {
        self.colors.is_empty()
    }
}

pub struct Atlas {
    pub width: u32,
    pub height: u32,
    pub rgba: Vec<u8>,
}

/// One frame's view and light; mirrors the Dart `Camera` and
/// `RenderOptions`.
#[derive(Clone, Debug, Default)]
pub struct FrameParams {
    pub width: u32,
    pub height: u32,
    pub eye: [f32; 3],
    pub yaw: f32,
    pub pitch: f32,
    pub fov_y: f32,
    pub hidden_layers: u64,
    pub hidden_parts: Vec<u8>,
    pub highlight_part: Option<u16>,
    pub lamp: Option<[f32; 3]>,
    pub glow: Option<[f32; 3]>,
    pub dark: bool,
    pub hide_indoor: bool,
    pub fog_start: f32,
    pub fog_range: f32,
    pub fog_most: f32,
    pub shadows: bool,
    pub ao_rays: u32,
}

pub struct Frame {
    pub width: u32,
    pub height: u32,
    pub rgba: Vec<u8>,
    /// Drawing and reading back, in milliseconds.
    pub millis: f32,
}

// Triangle flags, as `TriFlag` in scene.dart.
const GROUND: u8 = 4;
const TERRAIN: u8 = 16;
const SUNK: u8 = 64;

const NEAR: f32 = 0.04;
const SAMPLES: u32 = 4;
const COLOR_FORMAT: wgpu::TextureFormat = wgpu::TextureFormat::Rgba8Unorm;

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct Vertex {
    pos: [f32; 3],
    uv: [f32; 2],
    normal: [f32; 3],
    color: u32,
    /// part (0xFFFF none) | layer << 16 | flags << 24.
    info: u32,
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct FrameUniform {
    right: [f32; 4],
    up: [f32; 4],
    forward: [f32; 4],
    eye: [f32; 4],
    lens: [f32; 4],
    sun: [f32; 4],
    lamp: [f32; 4],
    glow: [f32; 4],
    sky_top: [f32; 4],
    haze: [f32; 4],
    fog: [f32; 4],
    hide: [u32; 4],
    look: [u32; 4],
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Stage {
    Depth,
    Shade,
    Direct,
}

/// Which pass a triangle is drawn in, in this order.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
enum Pass {
    /// Pools and tunnels: drawn first, marking the stencil so the land and
    /// the ground do not cover them.
    Sunk,
    Land,
    Rest,
}

fn pass_of(flags: u8) -> Pass {
    if flags & (TERRAIN | GROUND) != 0 {
        Pass::Land
    } else if flags & SUNK != 0 {
        Pass::Sunk
    } else {
        Pass::Rest
    }
}

/// A run of triangles in the vertex buffer.
#[derive(Clone, Copy)]
struct Run {
    first: u32,
    count: u32,
}

struct Scene {
    vertices: Vec<Vertex>,
    vertex_buffer: wgpu::Buffer,
    /// Per pass, its triangles.
    passes: [Run; 3],
    /// Per pass, the moving triangles at its end.
    moving: [Run; 3],
    /// For the k-th moving triangle in mesh order, its slot.
    moving_slots: Vec<u32>,
    atlas_size: (u32, u32),
    bind_group: wgpu::BindGroup,
    hidden_parts: wgpu::Buffer,
    hidden_parts_len: usize,
    trace: Option<Trace>,
}

struct Targets {
    size: (u32, u32),
    msaa: wgpu::TextureView,
    depth: wgpu::TextureView,
    resolve: wgpu::Texture,
    resolve_view: wgpu::TextureView,
    readback: wgpu::Buffer,
    padded_row: u32,
}

pub struct Renderer {
    device: wgpu::Device,
    queue: wgpu::Queue,
    ray_tracing: bool,
    depth_format: wgpu::TextureFormat,
    adapter_name: String,
    layout: wgpu::BindGroupLayout,
    sky: wgpu::RenderPipeline,
    /// Per [Pass], laying down depth, then shading what came out in front.
    depth: [wgpu::RenderPipeline; 3],
    shade: [wgpu::RenderPipeline; 3],
    /// Per [Pass], depth and shading at once: when no rays are traced,
    /// for which shading what is then covered costs little.
    direct: [wgpu::RenderPipeline; 3],
    uniform: wgpu::Buffer,
    sampler: wgpu::Sampler,
    scene: Option<Scene>,
    targets: Option<Targets>,
}

fn shader_source(ray_tracing: bool) -> String {
    let src = include_str!("scene.wgsl");
    let mut out = String::new();
    if ray_tracing {
        out.push_str("enable wgpu_ray_query;\n");
    }
    let mut keep = true;
    for line in src.lines() {
        let t = line.trim();
        if t == "// RT_BEGIN" {
            keep = ray_tracing;
            continue;
        }
        if t == "// RT_END" {
            keep = true;
            continue;
        }
        if keep {
            out.push_str(&line.replace("RT_ON", if ray_tracing { "true" } else { "false" }));
            out.push('\n');
        }
    }
    out
}

impl Renderer {
    /// Opens the GPU; [`Renderer::ray_tracing`] says whether it traces rays.
    pub fn new() -> Result<Self, String> {
        let instance = wgpu::Instance::new(wgpu::InstanceDescriptor {
            backends: wgpu::Backends::VULKAN | wgpu::Backends::GL,
            ..wgpu::InstanceDescriptor::new_without_display_handle_from_env()
        });
        let adapter = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
            power_preference: wgpu::PowerPreference::HighPerformance,
            force_fallback_adapter: false,
            compatible_surface: None,
            apply_limit_buckets: false,
        }))
        .map_err(|e| format!("no GPU adapter: {e}"))?;
        let ray_tracing = std::env::var_os("HAQOR_NO_RT").is_none()
            && adapter
                .features()
                .contains(wgpu::Features::EXPERIMENTAL_RAY_QUERY);
        let features = if ray_tracing {
            wgpu::Features::EXPERIMENTAL_RAY_QUERY
        } else {
            wgpu::Features::empty()
        };
        // A float depth buffer, for reversed depth to keep its precision out
        // to the mountains; else whatever the device has.
        let depth32 = adapter
            .features()
            .contains(wgpu::Features::DEPTH32FLOAT_STENCIL8);
        let features = if depth32 {
            features | wgpu::Features::DEPTH32FLOAT_STENCIL8
        } else {
            features
        };
        let depth_format = if depth32 {
            wgpu::TextureFormat::Depth32FloatStencil8
        } else {
            wgpu::TextureFormat::Depth24PlusStencil8
        };
        let mut limits = wgpu::Limits::default().using_resolution(adapter.limits());
        limits.max_buffer_size = adapter.limits().max_buffer_size;
        limits.max_storage_buffer_binding_size = adapter.limits().max_storage_buffer_binding_size;
        if ray_tracing {
            limits = limits.using_minimum_supported_acceleration_structure_values();
            let a = adapter.limits();
            limits.max_blas_primitive_count = a.max_blas_primitive_count;
            limits.max_blas_geometry_count = a.max_blas_geometry_count;
            limits.max_tlas_instance_count = a.max_tlas_instance_count;
        }
        let (device, queue) = pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor {
            label: Some("walk"),
            required_features: features,
            required_limits: limits,
            experimental_features: if ray_tracing {
                // SAFETY: ray queries are wgpu's experimental feature; the
                // spike accepts that they may misbehave.
                unsafe { wgpu::ExperimentalFeatures::enabled() }
            } else {
                wgpu::ExperimentalFeatures::disabled()
            },
            ..Default::default()
        }))
        .map_err(|e| format!("no GPU device: {e}"))?;

        let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("scene"),
            source: wgpu::ShaderSource::Wgsl(shader_source(ray_tracing).into()),
        });

        let fragment_visible = wgpu::ShaderStages::VERTEX | wgpu::ShaderStages::FRAGMENT;
        let storage = |binding| wgpu::BindGroupLayoutEntry {
            binding,
            visibility: fragment_visible,
            ty: wgpu::BindingType::Buffer {
                ty: wgpu::BufferBindingType::Storage { read_only: true },
                has_dynamic_offset: false,
                min_binding_size: None,
            },
            count: None,
        };
        let mut entries = vec![
            wgpu::BindGroupLayoutEntry {
                binding: 0,
                visibility: fragment_visible,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Uniform,
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
            storage(1),
            wgpu::BindGroupLayoutEntry {
                binding: 2,
                visibility: wgpu::ShaderStages::FRAGMENT,
                ty: wgpu::BindingType::Texture {
                    sample_type: wgpu::TextureSampleType::Float { filterable: true },
                    view_dimension: wgpu::TextureViewDimension::D2,
                    multisampled: false,
                },
                count: None,
            },
            wgpu::BindGroupLayoutEntry {
                binding: 3,
                visibility: wgpu::ShaderStages::FRAGMENT,
                ty: wgpu::BindingType::Sampler(wgpu::SamplerBindingType::Filtering),
                count: None,
            },
        ];
        if ray_tracing {
            entries.push(wgpu::BindGroupLayoutEntry {
                binding: 4,
                visibility: wgpu::ShaderStages::FRAGMENT,
                ty: wgpu::BindingType::AccelerationStructure {
                    vertex_return: false,
                },
                count: None,
            });
        }
        let layout = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("scene"),
            entries: &entries,
        });
        let pipeline_layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("scene"),
            bind_group_layouts: &[Some(&layout)],
            immediate_size: 0,
        });

        let vertex_attributes = wgpu::vertex_attr_array![
            0 => Float32x3, 1 => Float32x2, 2 => Float32x3, 3 => Uint32, 4 => Uint32
        ];
        let vertex_layout = wgpu::VertexBufferLayout {
            array_stride: std::mem::size_of::<Vertex>() as u64,
            step_mode: wgpu::VertexStepMode::Vertex,
            attributes: &vertex_attributes,
        };
        let vertex_buffers = [Some(vertex_layout)];
        let multisample = wgpu::MultisampleState {
            count: SAMPLES,
            mask: !0,
            alpha_to_coverage_enabled: false,
        };
        let color_targets = [Some(wgpu::ColorTargetState {
            format: COLOR_FORMAT,
            blend: None,
            write_mask: wgpu::ColorWrites::ALL,
        })];
        let stencil_face = |compare, pass_op| wgpu::StencilFaceState {
            compare,
            fail_op: wgpu::StencilOperation::Keep,
            depth_fail_op: wgpu::StencilOperation::Keep,
            pass_op,
        };
        let depth_only = [Some(wgpu::ColorTargetState {
            format: COLOR_FORMAT,
            blend: None,
            write_mask: wgpu::ColorWrites::empty(),
        })];
        // Laying down depth (no colour), shading what came out in front of
        // it, or both at once.
        let scene_pipeline = |label, compare, pass_op, stage: Stage| {
            let shading = stage != Stage::Depth;
            let face = stencil_face(
                compare,
                if stage == Stage::Shade {
                    wgpu::StencilOperation::Keep
                } else {
                    pass_op
                },
            );
            device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
                label: Some(label),
                layout: Some(&pipeline_layout),
                vertex: wgpu::VertexState {
                    module: &module,
                    entry_point: Some("vs_scene"),
                    compilation_options: Default::default(),
                    buffers: &vertex_buffers,
                },
                primitive: wgpu::PrimitiveState::default(),
                depth_stencil: Some(wgpu::DepthStencilState {
                    format: depth_format,
                    depth_write_enabled: Some(stage != Stage::Shade),
                    depth_compare: Some(if stage == Stage::Shade {
                        wgpu::CompareFunction::Equal
                    } else {
                        wgpu::CompareFunction::Greater
                    }),
                    stencil: wgpu::StencilState {
                        front: face,
                        back: face,
                        read_mask: 0xFF,
                        write_mask: 0xFF,
                    },
                    bias: Default::default(),
                }),
                multisample,
                fragment: Some(wgpu::FragmentState {
                    module: &module,
                    entry_point: Some(if shading { "fs_scene" } else { "fs_depth" }),
                    compilation_options: Default::default(),
                    targets: if shading { &color_targets } else { &depth_only },
                }),
                multiview_mask: None,
                cache: None,
            })
        };
        // In [Pass] order: what is sunk marks the stencil, which keeps the
        // land off it.
        let passes = [
            (
                "sunk",
                wgpu::CompareFunction::Always,
                wgpu::StencilOperation::Replace,
            ),
            (
                "land",
                wgpu::CompareFunction::NotEqual,
                wgpu::StencilOperation::Keep,
            ),
            (
                "rest",
                wgpu::CompareFunction::Always,
                wgpu::StencilOperation::Keep,
            ),
        ];
        let [depth, shade, direct] = [Stage::Depth, Stage::Shade, Stage::Direct].map(|stage| {
            passes.map(|(label, compare, op)| scene_pipeline(label, compare, op, stage))
        });
        let sky = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some("sky"),
            layout: Some(&pipeline_layout),
            vertex: wgpu::VertexState {
                module: &module,
                entry_point: Some("vs_sky"),
                compilation_options: Default::default(),
                buffers: &[],
            },
            primitive: wgpu::PrimitiveState::default(),
            depth_stencil: Some(wgpu::DepthStencilState {
                format: depth_format,
                depth_write_enabled: Some(false),
                depth_compare: Some(wgpu::CompareFunction::Always),
                stencil: Default::default(),
                bias: Default::default(),
            }),
            multisample,
            fragment: Some(wgpu::FragmentState {
                module: &module,
                entry_point: Some("fs_sky"),
                compilation_options: Default::default(),
                targets: &color_targets,
            }),
            multiview_mask: None,
            cache: None,
        });

        let uniform = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("frame"),
            size: std::mem::size_of::<FrameUniform>() as u64,
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let sampler = device.create_sampler(&wgpu::SamplerDescriptor {
            label: Some("atlas"),
            address_mode_u: wgpu::AddressMode::ClampToEdge,
            address_mode_v: wgpu::AddressMode::ClampToEdge,
            mag_filter: wgpu::FilterMode::Linear,
            min_filter: wgpu::FilterMode::Linear,
            mipmap_filter: wgpu::MipmapFilterMode::Nearest,
            ..Default::default()
        });
        let adapter_name = adapter.get_info().name;
        Ok(Self {
            device,
            queue,
            ray_tracing,
            depth_format,
            adapter_name,
            layout,
            sky,
            depth,
            shade,
            direct,
            uniform,
            sampler,
            scene: None,
            targets: None,
        })
    }

    pub fn ray_tracing(&self) -> bool {
        self.ray_tracing
    }

    pub fn adapter_name(&self) -> &str {
        &self.adapter_name
    }

    /// Takes the scene's triangles and texture atlas, replacing any before.
    pub fn load(&mut self, mesh: &MeshData, atlas: Option<&Atlas>) -> Result<(), String> {
        let n = mesh.len();
        if mesh.positions.len() != n * 9
            || mesh.uvs.len() != n * 6
            || mesh.normals.len() != n * 3
            || mesh.parts.len() != n
            || mesh.layers.len() != n
            || mesh.flags.len() != n
            || mesh.motions.len() != n
        {
            return Err("mesh arrays disagree in length".into());
        }
        // Grouped by pass, the moving triangles last in each.
        let mut order: Vec<u32> = (0..n as u32).collect();
        order.sort_by_key(|&t| {
            let t = t as usize;
            (pass_of(mesh.flags[t]), mesh.motions[t] != 0)
        });
        let mut slot_of = vec![0u32; n];
        let mut vertices = Vec::with_capacity(n * 3);
        let mut passes = [Run { first: 0, count: 0 }; 3];
        let mut moving = [Run { first: 0, count: 0 }; 3];
        for (slot, &t) in order.iter().enumerate() {
            let t = t as usize;
            slot_of[t] = slot as u32;
            let p = pass_of(mesh.flags[t]) as usize;
            if passes[p].count == 0 {
                passes[p].first = slot as u32;
            }
            passes[p].count += 1;
            if mesh.motions[t] != 0 {
                if moving[p].count == 0 {
                    moving[p].first = slot as u32;
                }
                moving[p].count += 1;
            }
            let part = if mesh.parts[t] < 0 {
                0xFFFF
            } else {
                mesh.parts[t] as u32
            };
            let info = part | (mesh.layers[t] as u32) << 16 | (mesh.flags[t] as u32) << 24;
            let normal = [
                mesh.normals[t * 3],
                mesh.normals[t * 3 + 1],
                mesh.normals[t * 3 + 2],
            ];
            for k in 0..3 {
                let o = t * 9 + k * 3;
                vertices.push(Vertex {
                    pos: [
                        mesh.positions[o],
                        mesh.positions[o + 1],
                        mesh.positions[o + 2],
                    ],
                    uv: [mesh.uvs[t * 6 + k * 2], mesh.uvs[t * 6 + k * 2 + 1]],
                    normal,
                    color: mesh.colors[t],
                    info,
                });
            }
        }
        let moving_slots = (0..n)
            .filter(|&t| mesh.motions[t] != 0)
            .map(|t| slot_of[t])
            .collect();

        let usage = wgpu::BufferUsages::VERTEX | wgpu::BufferUsages::COPY_DST;
        let empty = [Vertex::zeroed()];
        let vertex_buffer = self
            .device
            .create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: Some("vertices"),
                contents: bytemuck::cast_slice(if vertices.is_empty() {
                    &empty[..]
                } else {
                    &vertices[..]
                }),
                usage,
            });

        let (atlas_size, atlas_texture) = match atlas {
            Some(a) => (
                (a.width, a.height),
                self.device.create_texture_with_data(
                    &self.queue,
                    &wgpu::TextureDescriptor {
                        label: Some("atlas"),
                        size: wgpu::Extent3d {
                            width: a.width,
                            height: a.height,
                            depth_or_array_layers: 1,
                        },
                        mip_level_count: 1,
                        sample_count: 1,
                        dimension: wgpu::TextureDimension::D2,
                        format: wgpu::TextureFormat::Rgba8Unorm,
                        usage: wgpu::TextureUsages::TEXTURE_BINDING,
                        view_formats: &[],
                        texture_binding_view_dimension: None,
                    },
                    wgpu::util::TextureDataOrder::LayerMajor,
                    &a.rgba,
                ),
            ),
            None => (
                (0, 0),
                self.device.create_texture_with_data(
                    &self.queue,
                    &wgpu::TextureDescriptor {
                        label: Some("no atlas"),
                        size: wgpu::Extent3d {
                            width: 1,
                            height: 1,
                            depth_or_array_layers: 1,
                        },
                        mip_level_count: 1,
                        sample_count: 1,
                        dimension: wgpu::TextureDimension::D2,
                        format: wgpu::TextureFormat::Rgba8Unorm,
                        usage: wgpu::TextureUsages::TEXTURE_BINDING,
                        view_formats: &[],
                        texture_binding_view_dimension: None,
                    },
                    wgpu::util::TextureDataOrder::LayerMajor,
                    &[255; 4],
                ),
            ),
        };
        let atlas_view = atlas_texture.create_view(&Default::default());
        let hidden_parts_len = mesh
            .parts
            .iter()
            .map(|&p| p as i64 + 1)
            .max()
            .unwrap_or(0)
            .max(1) as usize;
        let hidden_parts = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("hidden parts"),
            size: (hidden_parts_len * 4) as u64,
            usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });

        let trace = self.ray_tracing.then(|| {
            Trace::new(
                &self.device,
                &vertices,
                still_runs(&passes, &moving),
                moving_runs(&moving),
            )
        });

        let mut entries = vec![
            wgpu::BindGroupEntry {
                binding: 0,
                resource: self.uniform.as_entire_binding(),
            },
            wgpu::BindGroupEntry {
                binding: 1,
                resource: hidden_parts.as_entire_binding(),
            },
            wgpu::BindGroupEntry {
                binding: 2,
                resource: wgpu::BindingResource::TextureView(&atlas_view),
            },
            wgpu::BindGroupEntry {
                binding: 3,
                resource: wgpu::BindingResource::Sampler(&self.sampler),
            },
        ];
        if let Some(trace) = &trace {
            entries.push(wgpu::BindGroupEntry {
                binding: 4,
                resource: trace.tlas.as_binding(),
            });
        }
        let bind_group = self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("scene"),
            layout: &self.layout,
            entries: &entries,
        });

        self.scene = Some(Scene {
            vertices,
            vertex_buffer,
            passes,
            moving,
            moving_slots,
            atlas_size,
            bind_group,
            hidden_parts,
            hidden_parts_len,
            trace,
        });
        Ok(())
    }

    /// Lays the moving triangles where they are now: their corners (nine
    /// each) and normals (three each), in mesh order.
    pub fn update_moving(&mut self, positions: &[f32], normals: &[f32]) -> Result<(), String> {
        let Some(scene) = &mut self.scene else {
            return Err("no scene".into());
        };
        let m = scene.moving_slots.len();
        if positions.len() != m * 9 || normals.len() != m * 3 {
            return Err(format!("expected {m} moving triangles"));
        }
        for (k, &slot) in scene.moving_slots.iter().enumerate() {
            let normal = [normals[k * 3], normals[k * 3 + 1], normals[k * 3 + 2]];
            for c in 0..3 {
                let v = &mut scene.vertices[slot as usize * 3 + c];
                let o = k * 9 + c * 3;
                v.pos = [positions[o], positions[o + 1], positions[o + 2]];
                v.normal = normal;
            }
        }
        for r in scene.moving.iter().filter(|r| r.count > 0) {
            let from = r.first as usize * 3;
            let to = from + r.count as usize * 3;
            self.queue.write_buffer(
                &scene.vertex_buffer,
                (from * std::mem::size_of::<Vertex>()) as u64,
                bytemuck::cast_slice(&scene.vertices[from..to]),
            );
        }
        if let Some(t) = &mut scene.trace {
            t.moved();
        }
        Ok(())
    }

    fn targets(&mut self, width: u32, height: u32) -> &Targets {
        if self.targets.as_ref().map(|t| t.size) != Some((width, height)) {
            let extent = wgpu::Extent3d {
                width,
                height,
                depth_or_array_layers: 1,
            };
            let texture = |label, samples, format, usage| {
                self.device.create_texture(&wgpu::TextureDescriptor {
                    label: Some(label),
                    size: extent,
                    mip_level_count: 1,
                    sample_count: samples,
                    dimension: wgpu::TextureDimension::D2,
                    format,
                    usage,
                    view_formats: &[],
                    texture_binding_view_dimension: None,
                })
            };
            let msaa = texture(
                "msaa",
                SAMPLES,
                COLOR_FORMAT,
                wgpu::TextureUsages::RENDER_ATTACHMENT,
            );
            let depth = texture(
                "depth",
                SAMPLES,
                self.depth_format,
                wgpu::TextureUsages::RENDER_ATTACHMENT,
            );
            let resolve = texture(
                "resolve",
                1,
                COLOR_FORMAT,
                wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::COPY_SRC,
            );
            let padded_row = (width * 4).div_ceil(wgpu::COPY_BYTES_PER_ROW_ALIGNMENT)
                * wgpu::COPY_BYTES_PER_ROW_ALIGNMENT;
            let readback = self.device.create_buffer(&wgpu::BufferDescriptor {
                label: Some("readback"),
                size: (padded_row * height) as u64,
                usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
                mapped_at_creation: false,
            });
            self.targets = Some(Targets {
                size: (width, height),
                msaa: msaa.create_view(&Default::default()),
                depth: depth.create_view(&Default::default()),
                resolve_view: resolve.create_view(&Default::default()),
                resolve,
                readback,
                padded_row,
            });
        }
        self.targets.as_ref().expect("just made")
    }

    /// Draws a frame and reads it back.
    pub fn render(&mut self, p: &FrameParams) -> Result<Frame, String> {
        let started = Instant::now();
        let width = p.width.clamp(1, 8192);
        let height = p.height.clamp(1, 8192);
        let (cy, sy) = (p.yaw.cos(), p.yaw.sin());
        let (cp, sp) = (p.pitch.cos(), p.pitch.sin());
        let forward = [cp * cy, sp, cp * sy];
        // right = forward × up, up' = right × forward, as the Dart camera.
        let right = normalize([-forward[2], 0.0, forward[0]]);
        let up = cross(right, forward);
        let focal_y = 1.0 / (p.fov_y / 2.0).tan();
        let focal_x = focal_y * height as f32 / width as f32;
        let sun = normalize([0.35, 0.85, 0.45]);
        let (sky_top, haze) = if p.dark {
            (argb(0xFF0B1426), argb(0xFF2A2C3A))
        } else {
            (argb(0xFF6E9FD0), argb(0xFFE9DFCB))
        };
        let scene = self.scene.as_ref();
        let atlas_size = scene.map(|s| s.atlas_size).unwrap_or((0, 0));
        let uniform = FrameUniform {
            right: [right[0], right[1], right[2], 0.0],
            up: [up[0], up[1], up[2], 0.0],
            forward: [forward[0], forward[1], forward[2], 0.0],
            eye: [p.eye[0], p.eye[1], p.eye[2], 1.0],
            lens: [focal_x, focal_y, NEAR, height as f32],
            sun: [sun[0], sun[1], sun[2], 0.0],
            lamp: p.lamp.map_or([0.0; 4], |l| [l[0], l[1], l[2], 1.0]),
            glow: p.glow.map_or([0.0; 4], |g| [g[0], g[1], g[2], 1.0]),
            sky_top,
            haze,
            fog: [
                p.fog_start,
                p.fog_range.max(1e-3),
                p.fog_most,
                if p.dark { 1.0 } else { 0.0 },
            ],
            hide: [
                p.hidden_layers as u32,
                (p.hidden_layers >> 32) as u32,
                p.highlight_part.map_or(0, |h| h as u32 + 1),
                p.hide_indoor as u32,
            ],
            look: [
                (p.shadows && self.ray_tracing) as u32,
                if self.ray_tracing {
                    p.ao_rays.min(16)
                } else {
                    0
                },
                atlas_size.0,
                atlas_size.1,
            ],
        };
        self.queue
            .write_buffer(&self.uniform, 0, bytemuck::bytes_of(&uniform));
        if let Some(scene) = scene {
            let mut hidden = vec![0u32; scene.hidden_parts_len];
            for (h, &b) in hidden.iter_mut().zip(p.hidden_parts.iter()) {
                *h = b as u32;
            }
            self.queue
                .write_buffer(&scene.hidden_parts, 0, bytemuck::cast_slice(&hidden));
        }

        let tracing = self.ray_tracing && (p.shadows || p.ao_rays > 0);
        let mut encoder = self.device.create_command_encoder(&Default::default());
        if let Some(Scene {
            trace: Some(trace),
            vertices,
            ..
        }) = &mut self.scene
            && self.ray_tracing
        {
            trace.prepare(&self.queue, &mut encoder, vertices, p);
        }

        self.targets(width, height);
        let targets = self.targets.as_ref().expect("made above");
        let scene = self.scene.as_ref();
        {
            let mut pass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("scene"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: &targets.msaa,
                    depth_slice: None,
                    resolve_target: Some(&targets.resolve_view),
                    ops: wgpu::Operations {
                        load: wgpu::LoadOp::Clear(wgpu::Color::BLACK),
                        store: wgpu::StoreOp::Discard,
                    },
                })],
                depth_stencil_attachment: Some(wgpu::RenderPassDepthStencilAttachment {
                    view: &targets.depth,
                    depth_ops: Some(wgpu::Operations {
                        load: wgpu::LoadOp::Clear(0.0),
                        store: wgpu::StoreOp::Discard,
                    }),
                    stencil_ops: Some(wgpu::Operations {
                        load: wgpu::LoadOp::Clear(0),
                        store: wgpu::StoreOp::Discard,
                    }),
                }),
                timestamp_writes: None,
                occlusion_query_set: None,
                multiview_mask: None,
            });
            if let Some(scene) = scene {
                pass.set_bind_group(0, &scene.bind_group, &[]);
                pass.set_pipeline(&self.sky);
                pass.draw(0..3, 0..1);
                pass.set_vertex_buffer(0, scene.vertex_buffer.slice(..));
                pass.set_stencil_reference(1);
                // Depth first, so each pixel is shaded, and its rays traced, once.
                let stages: &[&[wgpu::RenderPipeline; 3]] = if tracing {
                    &[&self.depth, &self.shade]
                } else {
                    &[&self.direct]
                };
                for pipelines in stages {
                    for (pipeline, run) in pipelines.iter().zip(scene.passes) {
                        if run.count == 0 {
                            continue;
                        }
                        pass.set_pipeline(pipeline);
                        pass.draw(run.first * 3..(run.first + run.count) * 3, 0..1);
                    }
                }
            }
        }
        encoder.copy_texture_to_buffer(
            wgpu::TexelCopyTextureInfo {
                texture: &targets.resolve,
                mip_level: 0,
                origin: wgpu::Origin3d::ZERO,
                aspect: wgpu::TextureAspect::All,
            },
            wgpu::TexelCopyBufferInfo {
                buffer: &targets.readback,
                layout: wgpu::TexelCopyBufferLayout {
                    offset: 0,
                    bytes_per_row: Some(targets.padded_row),
                    rows_per_image: Some(height),
                },
            },
            wgpu::Extent3d {
                width,
                height,
                depth_or_array_layers: 1,
            },
        );
        let submission = self.queue.submit([encoder.finish()]);
        let slice = targets.readback.slice(..);
        slice.map_async(wgpu::MapMode::Read, |_| {});
        self.device
            .poll(wgpu::PollType::Wait {
                submission_index: submission,
                timeout: None,
            })
            .map_err(|e| format!("GPU wait failed: {e}"))?;
        let mut rgba = Vec::with_capacity((width * height * 4) as usize);
        {
            let data = slice
                .get_mapped_range()
                .map_err(|e| format!("readback failed: {e:?}"))?;
            for row in 0..height as usize {
                let o = row * targets.padded_row as usize;
                rgba.extend_from_slice(&data[o..o + width as usize * 4]);
            }
        }
        targets.readback.unmap();
        Ok(Frame {
            width,
            height,
            rgba,
            millis: started.elapsed().as_secs_f32() * 1000.0,
        })
    }
}

/// The runs of still triangles in each pass, non-empty.
fn still_runs(passes: &[Run; 3], moving: &[Run; 3]) -> Vec<Run> {
    passes
        .iter()
        .zip(moving.iter())
        .map(|(p, m)| Run {
            first: p.first,
            count: p.count - m.count,
        })
        .filter(|r| r.count > 0)
        .collect()
}

fn moving_runs(moving: &[Run; 3]) -> Vec<Run> {
    moving.iter().copied().filter(|r| r.count > 0).collect()
}

fn argb(c: u32) -> [f32; 4] {
    [
        ((c >> 16) & 0xFF) as f32 / 255.0,
        ((c >> 8) & 0xFF) as f32 / 255.0,
        (c & 0xFF) as f32 / 255.0,
        1.0,
    ]
}

fn cross(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

fn normalize(v: [f32; 3]) -> [f32; 3] {
    let l = (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]).sqrt();
    if l == 0.0 {
        v
    } else {
        [v[0] / l, v[1] / l, v[2] / l]
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A floor, a post standing on it, and the sun casting its shadow.
    fn post_scene() -> MeshData {
        let mut m = MeshData {
            positions: vec![],
            uvs: vec![],
            normals: vec![],
            colors: vec![],
            parts: vec![],
            layers: vec![],
            flags: vec![],
            motions: vec![],
        };
        let mut quad = |a: [f32; 3],
                        b: [f32; 3],
                        c: [f32; 3],
                        d: [f32; 3],
                        color: u32,
                        part: i16,
                        flags: u8| {
            let n = normalize(cross(
                [b[0] - a[0], b[1] - a[1], b[2] - a[2]],
                [c[0] - a[0], c[1] - a[1], c[2] - a[2]],
            ));
            for tri in [[a, b, c], [a, c, d]] {
                for v in tri {
                    m.positions.extend_from_slice(&v);
                }
                m.uvs.extend_from_slice(&[0.0; 6]);
                m.normals.extend_from_slice(&n);
                m.colors.push(color);
                m.parts.push(part);
                m.layers.push(0);
                m.flags.push(flags);
                m.motions.push(0);
            }
        };
        quad(
            [-20.0, 0.0, -20.0],
            [-20.0, 0.0, 20.0],
            [20.0, 0.0, 20.0],
            [20.0, 0.0, -20.0],
            0xFFC8B080,
            -1,
            GROUND,
        );
        // A wall facing +x (toward the eye), standing at x = 0.
        quad(
            [0.0, 0.0, -2.0],
            [0.0, 6.0, -2.0],
            [0.0, 6.0, 2.0],
            [0.0, 0.0, 2.0],
            0xFF8040A0,
            0,
            1,
        );
        m
    }

    fn params() -> FrameParams {
        FrameParams {
            width: 160,
            height: 120,
            eye: [15.0, 4.0, 0.0],
            yaw: std::f32::consts::PI,
            pitch: -0.2,
            fov_y: 68f32.to_radians(),
            fog_start: 150.0,
            fog_range: 1100.0,
            fog_most: 0.65,
            shadows: true,
            ..Default::default()
        }
    }

    #[test]
    fn draws_the_wall_over_the_floor() {
        let Ok(mut r) = Renderer::new() else {
            eprintln!("no GPU here; skipped");
            return;
        };
        r.load(&post_scene(), None).expect("loads");
        let f = r.render(&params()).expect("renders");
        assert_eq!(f.rgba.len(), 160 * 120 * 4);
        // The middle of the frame is the wall: purple, not sand.
        let o = (60 * 160 + 80) * 4;
        let (red, green, blue) = (f.rgba[o], f.rgba[o + 1], f.rgba[o + 2]);
        assert!(
            blue > green && red > green,
            "wall colour, got {red} {green} {blue}"
        );
        // Hiding its part shows the floor behind.
        let mut p = params();
        p.hidden_parts = vec![1];
        let f = r.render(&p).expect("renders");
        let (red, blue) = (f.rgba[o], f.rgba[o + 2]);
        assert!(red > blue, "floor colour once the wall is hidden");
        eprintln!("{} ray tracing: {}", r.adapter_name(), r.ray_tracing());
    }

    /// Writes [f] as a PPM under `WALK_GPU_DUMP`, to look at.
    fn dump(f: &Frame, name: &str) {
        if let Some(dir) = std::env::var_os("WALK_GPU_DUMP") {
            let mut out = format!("P6 {} {} 255\n", f.width, f.height).into_bytes();
            for p in f.rgba.chunks(4) {
                out.extend_from_slice(&p[..3]);
            }
            let _ = std::fs::write(std::path::Path::new(&dir).join(name), out);
        }
    }

    fn brightness(f: &Frame) -> u64 {
        f.rgba
            .chunks(4)
            .map(|p| p[0] as u64 + p[1] as u64 + p[2] as u64)
            .sum()
    }

    #[test]
    fn the_wall_casts_a_shadow() {
        let Ok(mut r) = Renderer::new() else {
            eprintln!("no GPU here; skipped");
            return;
        };
        if !r.ray_tracing() {
            eprintln!("{} traces no rays; skipped", r.adapter_name());
            return;
        }
        r.load(&post_scene(), None).expect("loads");
        // From behind the wall, where the sun throws its shadow.
        let mut p = FrameParams {
            eye: [-15.0, 6.0, -8.0],
            yaw: 0.3,
            pitch: -0.3,
            shadows: false,
            ..params()
        };
        let lit = brightness(&r.render(&p).expect("renders"));
        p.shadows = true;
        let f = r.render(&p).expect("renders");
        dump(&f, "shadow.ppm");
        let shaded = brightness(&f);
        assert!(shaded < lit, "a shadow: {shaded} against {lit}");
        // And the hidden wall casts none.
        p.hidden_parts = vec![1];
        let gone = brightness(&r.render(&p).expect("renders"));
        p.shadows = false;
        assert_eq!(gone, brightness(&r.render(&p).expect("renders")));
    }
}

#[cfg(test)]
mod shader_tests {
    use super::shader_source;

    fn validate(ray_tracing: bool) {
        let src = shader_source(ray_tracing);
        let module = match naga::front::wgsl::parse_str(&src) {
            Ok(m) => m,
            Err(e) => panic!("{}", e.emit_to_string(&src)),
        };
        let mut v = naga::valid::Validator::new(
            naga::valid::ValidationFlags::all(),
            naga::valid::Capabilities::all(),
        );
        if let Err(e) = v.validate(&module) {
            panic!("{}", e.emit_to_string(&src));
        }
    }

    #[test]
    fn shader_is_valid() {
        validate(false);
    }

    #[test]
    fn ray_traced_shader_is_valid() {
        validate(true);
    }
}
