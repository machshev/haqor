//! A GPU renderer for the walkthroughs, on wgpu: the same meshes the Dart
//! renderer draws, but with a depth buffer instead of the painter's
//! algorithm, and lit per pixel in linear light: the sun or the moon, the
//! sky, and each flame of the scene a light of its own, with gold and
//! bronze gleaming in them. Where the device traces rays the lights cast
//! shadows; and a view at rest is drawn again and again, each sample
//! shifted within the pixel and across the lights, and the samples gathered
//! into their mean, which smooths the edges, softens the shadows and
//! darkens the corners. Frames are drawn off screen, toned for the screen
//! and read back as RGBA for Flutter to show.
//!
//! Native and browser targets share the render pipeline and shader sources.

#[cfg(not(target_arch = "wasm32"))]
use std::time::Instant;

mod bvh;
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
    /// Where in the atlas, in pixels, the cell begins that marks tongues
    /// of flame (`Tex.flame` in scene.dart), if the scene's have one.
    pub flame_cell: Option<[f32; 2]>,
    /// Where the cell begins that marks a lamp's light in a window: it
    /// glows, but is no light to what is about it.
    pub glow_cell: Option<[f32; 2]>,
    /// Where the cell begins that marks a puff of cloud (`Tex.cloud`): no
    /// surface but a thickness of cloud, seen through, thinning to nothing
    /// at its edge.
    pub cloud_cell: Option<[f32; 2]>,
    /// And the cell that marks water (`Tex.water`): seen through to its
    /// bed where it is shallow, and mirroring the sky.
    pub water_cell: Option<[f32; 2]>,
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
    /// Set when the eye is within the house: what is indoors is then lit by
    /// its lamps alone. A lamp is put here if the scene has no flame near.
    pub lamp: Option<[f32; 3]>,
    /// A great fire outdoors, as the pillar over the tent by night.
    pub glow: Option<[f32; 3]>,
    /// How far across that fire is; 0 as 2.5. What stands within it is
    /// lit by it from every side.
    pub glow_across: f32,
    pub dark: bool,
    pub hide_indoor: bool,
    /// Whether the built ground hides what is sunk into the land beneath
    /// it, as from on a temple mount's paving.
    pub ground_hides: bool,
    pub fog_start: f32,
    pub fog_range: f32,
    pub fog_most: f32,
    pub shadows: bool,
    /// Rays each sample sends out for ambient occlusion, past the first.
    pub ao_rays: u32,
    /// The first sample of the view to draw: 0 for a new view, drawn plain;
    /// from 1 on, the samples gathered while the view rests, which must
    /// follow on from those drawn before.
    pub sample: u32,
    /// How many samples to draw; 0 as 1.
    pub samples: u32,
    /// Seconds, by which the flames move and their light wavers.
    pub time: f32,
}

pub struct Frame {
    pub width: u32,
    pub height: u32,
    pub rgba: Vec<u8>,
    /// Drawing and reading back, in milliseconds.
    pub millis: f32,
    /// Whether a fire burns in the frame, which a later time would show
    /// moved.
    pub burning: bool,
}

// Triangle flags, as `TriFlag` in scene.dart.
const INDOOR: u8 = 2;
const GROUND: u8 = 4;
const EMISSIVE: u8 = 8;
const TERRAIN: u8 = 16;
const SUNK: u8 = 64;

const NEAR: f32 = 0.04;
const SAMPLES: u32 = 4;
/// Light, before it is toned for the screen.
const LIGHT_FORMAT: wgpu::TextureFormat = wgpu::TextureFormat::Rgba16Float;
const SCREEN_FORMAT: wgpu::TextureFormat = wgpu::TextureFormat::Rgba8Unorm;
/// As `MAX_LIGHTS` in scene.wgsl.
const MAX_LIGHTS: usize = 16;
/// The atlas's mipmaps: down to cells of eight pixels.
const ATLAS_LEVELS: u32 = 6;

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
struct Light {
    at: [f32; 4],
    power: [f32; 4],
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct FrameUniform {
    right: [f32; 4],
    up: [f32; 4],
    forward: [f32; 4],
    eye: [f32; 4],
    lens: [f32; 4],
    jitter: [f32; 4],
    flame: [f32; 4],
    glow: [f32; 4],
    sheer: [f32; 4],
    sun: [f32; 4],
    sun_light: [f32; 4],
    sky_light: [f32; 4],
    earth_light: [f32; 4],
    indoor_light: [f32; 4],
    sky_top: [f32; 4],
    haze: [f32; 4],
    fog: [f32; 4],
    highlight: [f32; 4],
    hide: [u32; 4],
    look: [u32; 4],
    count: [u32; 4],
    lights: [Light; MAX_LIGHTS],
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct PostUniform {
    tone: [f32; 4],
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Stage {
    Depth,
    Shade,
    Direct,
}

/// Which pass a triangle is drawn in.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
enum Pass {
    /// Pools and tunnels: marking the stencil so the land does not cover
    /// them.
    Sunk,
    Terrain,
    Ground,
    Rest,
    /// Cloud and water: laid over the rest and seen through, hiding
    /// nothing from what is drawn after.
    Sheer,
    /// Tongues of flame: laid over all the rest as light.
    Flame,
}

/// A cell of the atlas, in pixels: as `atlasCell` in scene.dart.
const CELL: f32 = 256.0;

/// How many [Pass]es there are.
const PASSES: usize = 6;

/// Whether [uv] lies in the atlas cell beginning at [cell].
fn in_cell(uv: [f32; 2], cell: Option<[f32; 2]>) -> bool {
    cell.is_some_and(|c| (0..2).all(|k| (uv[k] / CELL).floor() * CELL == c[k]))
}

/// The cells of the atlas that mark what is drawn in a way of its own.
#[derive(Clone, Copy, Default)]
struct Cells {
    flame: Option<[f32; 2]>,
    glow: Option<[f32; 2]>,
    cloud: Option<[f32; 2]>,
    water: Option<[f32; 2]>,
}

impl Cells {
    fn sheer(&self, uv: [f32; 2]) -> bool {
        in_cell(uv, self.cloud) || in_cell(uv, self.water)
    }
}

/// What a pass does with the stencil.
#[derive(Clone, Copy)]
enum Stencil {
    Mark,
    Avoid,
    Plain,
}

fn pass_of(flags: u8, uv: [f32; 2], cells: &Cells) -> Pass {
    if cells.sheer(uv) {
        Pass::Sheer
    // A lamp's glow in a window is laid over the rest as a flame is.
    } else if flags & EMISSIVE != 0 && (in_cell(uv, cells.flame) || in_cell(uv, cells.glow)) {
        Pass::Flame
    } else if flags & TERRAIN != 0 {
        Pass::Terrain
    } else if flags & GROUND != 0 {
        Pass::Ground
    } else if flags & SUNK != 0 {
        Pass::Sunk
    } else {
        Pass::Rest
    }
}

/// Whether [p] leaves out a triangle of [info].
fn hidden(info: u32, p: &FrameParams) -> bool {
    let part = info & 0xFFFF;
    let layer = (info >> 16) & 0xFF;
    let flags = (info >> 24) as u8;
    (layer < 64 && p.hidden_layers >> layer & 1 != 0)
        || (part != 0xFFFF && p.hidden_parts.get(part as usize).is_some_and(|&b| b != 0))
        || (p.hide_indoor && flags & INDOOR != 0)
}

/// A run of triangles in the vertex buffer.
#[derive(Clone, Copy)]
struct Run {
    first: u32,
    count: u32,
}

/// The flames of one fire, as a light.
struct Flame {
    at: [f32; 3],
    /// How far across.
    size: f32,
    strength: f32,
    indoor: bool,
    /// Of one of its triangles: the light goes out when that is hidden.
    info: u32,
}

/// The scene's fires, from its flames: those within a few cubits of one
/// another burn as one.
fn flames(vertices: &[Vertex], cells: &Cells) -> Vec<Flame> {
    struct Fire {
        sum: [f32; 3],
        area: f32,
        lo: [f32; 3],
        hi: [f32; 3],
        info: u32,
    }
    const REACH: f32 = 5.0;
    let mut fires: Vec<Fire> = Vec::new();
    for t in vertices.as_chunks::<3>().0 {
        if (t[0].info >> 24) as u8 & EMISSIVE == 0 {
            continue;
        }
        // A lamp seen in a window lights nothing without; nor does the
        // fire in a cloud, of itself: the scene's glow stands for it.
        if in_cell(t[0].uv, cells.glow) || cells.sheer(t[0].uv) {
            continue;
        }
        let [a, b, c] = [t[0].pos, t[1].pos, t[2].pos];
        let n = cross(sub(b, a), sub(c, a));
        let area = 0.5 * (n[0] * n[0] + n[1] * n[1] + n[2] * n[2]).sqrt();
        if area <= 0.0 {
            continue;
        }
        let mid = [0, 1, 2].map(|k| (a[k] + b[k] + c[k]) / 3.0);
        let found = fires.iter_mut().find(|f| {
            (0..3).all(|k| mid[k] > f.lo[k] - REACH && mid[k] < f.hi[k] + REACH)
                && (f.info >> 24) as u8 & INDOOR == (t[0].info >> 24) as u8 & INDOOR
        });
        match found {
            Some(f) => {
                for k in 0..3 {
                    f.sum[k] += mid[k] * area;
                    f.lo[k] = f.lo[k].min(mid[k]);
                    f.hi[k] = f.hi[k].max(mid[k]);
                }
                f.area += area;
            }
            None => fires.push(Fire {
                sum: mid.map(|m| m * area),
                area,
                lo: mid,
                hi: mid,
                info: t[0].info,
            }),
        }
    }
    fires
        .into_iter()
        .map(|f| Flame {
            at: f.sum.map(|s| s / f.area),
            size: (0..3)
                .map(|k| f.hi[k] - f.lo[k])
                .fold(0.0, f32::max)
                .clamp(0.3, 2.5),
            // A flame is drawn as three shells, one within another; a
            // greater fire is brighter, though not by all its area.
            strength: (FLAME_STRENGTH * (f.area / 3.0).powf(0.6)).clamp(20.0, 700.0),
            indoor: (f.info >> 24) as u8 & INDOOR != 0,
            info: f.info,
        })
        .collect()
}

/// A flame's light at a cubit, for each square cubit of it (to the power
/// above), and its colour.
const FLAME_STRENGTH: f32 = 20.0;
const FLAME_COLOR: [f32; 3] = [1.0, 0.56, 0.24];

struct Scene {
    vertices: Vec<Vertex>,
    vertex_buffer: wgpu::Buffer,
    /// Per [Pass], its triangles.
    passes: [Run; PASSES],
    /// Per [Pass], the moving triangles at its end.
    moving: [Run; PASSES],
    /// For the k-th moving triangle in mesh order, its slot.
    moving_slots: Vec<u32>,
    flames: Vec<Flame>,
    cells: Cells,
    atlas_size: (u32, u32),
    bind_group: wgpu::BindGroup,
    hidden_parts: wgpu::Buffer,
    hidden_parts_len: usize,
    trace: Option<Trace>,
    bvh: Option<bvh::Bvh>,
}

struct Targets {
    size: (u32, u32),
    msaa: wgpu::TextureView,
    depth: wgpu::TextureView,
    /// One sample of the view, resolved.
    resolve: wgpu::TextureView,
    /// The mean of the samples so far.
    mean: wgpu::TextureView,
    screen: wgpu::Texture,
    screen_view: wgpu::TextureView,
    gather: wgpu::BindGroup,
    tone: wgpu::BindGroup,
    readback: wgpu::Buffer,
    padded_row: u32,
}

pub struct Renderer {
    device: wgpu::Device,
    queue: wgpu::Queue,
    hardware: bool,
    allow_rays: bool,
    depth_format: wgpu::TextureFormat,
    adapter_name: String,
    layout: wgpu::BindGroupLayout,
    post_layout: wgpu::BindGroupLayout,
    sky: wgpu::RenderPipeline,
    /// Per [Stencil], laying down depth, then shading what came out in
    /// front.
    depth: [wgpu::RenderPipeline; 3],
    shade: [wgpu::RenderPipeline; 3],
    /// Per [Stencil], depth and shading at once: when no rays are traced,
    /// for which shading what is then covered costs little.
    direct: [wgpu::RenderPipeline; 3],
    /// Cloud and water, laid over what is drawn behind them.
    sheer: wgpu::RenderPipeline,
    /// The flames, added to what is drawn behind them.
    flame: wgpu::RenderPipeline,
    gather: wgpu::RenderPipeline,
    tone: wgpu::RenderPipeline,
    uniform: wgpu::Buffer,
    post_uniform: wgpu::Buffer,
    sampler: wgpu::Sampler,
    scene: Option<Scene>,
    targets: Option<Targets>,
    /// The samples gathered into the mean so far.
    gathered: u32,
}

fn shader_source(hardware: bool) -> String {
    let query = if hardware {
        include_str!("hardware.wgsl")
    } else {
        include_str!("bvh.wgsl")
    };
    format!("{query}\n{}", include_str!("scene.wgsl"))
}

/// The atlas and its mipmaps, each cell shrunk within itself: a cell is a
/// power of two across, so no pixel of a mipmap mixes two cells.
fn atlas_levels(a: &Atlas) -> Vec<(u32, u32, Vec<u8>)> {
    let lin: Vec<f32> = (0..256)
        .map(|i| {
            let c = i as f32 / 255.0;
            if c <= 0.04045 {
                c / 12.92
            } else {
                ((c + 0.055) / 1.055).powf(2.4)
            }
        })
        .collect();
    let screen = |l: f32| {
        let c = if l <= 0.0031308 {
            l * 12.92
        } else {
            1.055 * l.powf(1.0 / 2.4) - 0.055
        };
        (c * 255.0 + 0.5) as u8
    };
    let mut levels = vec![(a.width, a.height, a.rgba.clone())];
    while (levels.len() as u32) < ATLAS_LEVELS {
        let (w, h, from) = levels.last().expect("has the first");
        if w % 2 != 0 || h % 2 != 0 {
            break;
        }
        let (w, h) = (*w as usize, *h as usize);
        let mut to = Vec::with_capacity(w * h);
        for y in 0..h / 2 {
            for x in 0..w / 2 {
                for ch in 0..4 {
                    let at = |dx: usize, dy: usize| from[((y * 2 + dy) * w + x * 2 + dx) * 4 + ch];
                    let four = [at(0, 0), at(1, 0), at(0, 1), at(1, 1)];
                    to.push(if ch == 3 {
                        (four.iter().map(|&v| v as u32).sum::<u32>() / 4) as u8
                    } else {
                        screen(four.iter().map(|&v| lin[v as usize]).sum::<f32>() / 4.0)
                    });
                }
            }
        }
        levels.push((w as u32 / 2, h as u32 / 2, to));
    }
    levels
}

impl Renderer {
    /// Opens the GPU; [`Renderer::ray_tracing`] says whether it traces rays.
    #[cfg(not(target_arch = "wasm32"))]
    pub fn new() -> Result<Self, String> {
        pollster::block_on(Self::open())
    }

    pub async fn open() -> Result<Self, String> {
        let instance = wgpu::Instance::new(wgpu::InstanceDescriptor {
            backends: wgpu::Backends::PRIMARY | wgpu::Backends::GL,
            ..wgpu::InstanceDescriptor::new_without_display_handle_from_env()
        });
        let adapter = instance
            .request_adapter(&wgpu::RequestAdapterOptions {
                power_preference: wgpu::PowerPreference::HighPerformance,
                force_fallback_adapter: false,
                compatible_surface: None,
                apply_limit_buckets: false,
            })
            .await
            .map_err(|e| format!("no GPU adapter: {e}"))?;
        let allow_rays = cfg!(target_arch = "wasm32") || std::env::var_os("HAQOR_NO_RT").is_none();
        let hardware = !cfg!(target_arch = "wasm32")
            && allow_rays
            && std::env::var_os("HAQOR_PORTABLE_RT").is_none()
            && adapter
                .features()
                .contains(wgpu::Features::EXPERIMENTAL_RAY_QUERY);
        let features = if hardware {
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
        if hardware {
            limits = limits.using_minimum_supported_acceleration_structure_values();
            let a = adapter.limits();
            limits.max_blas_primitive_count = a.max_blas_primitive_count;
            limits.max_blas_geometry_count = a.max_blas_geometry_count;
            limits.max_tlas_instance_count = a.max_tlas_instance_count;
        }
        let (device, queue) = adapter
            .request_device(&wgpu::DeviceDescriptor {
                label: Some("walk"),
                required_features: features,
                required_limits: limits,
                experimental_features: if hardware {
                    // SAFETY: ray queries are wgpu's experimental feature; the
                    // spike accepts that they may misbehave.
                    unsafe { wgpu::ExperimentalFeatures::enabled() }
                } else {
                    wgpu::ExperimentalFeatures::disabled()
                },
                ..Default::default()
            })
            .await
            .map_err(|e| format!("no GPU device: {e}"))?;

        let validation = device.push_error_scope(wgpu::ErrorFilter::Validation);
        let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("scene"),
            source: wgpu::ShaderSource::Wgsl(shader_source(hardware).into()),
        });
        let post = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("post"),
            source: wgpu::ShaderSource::Wgsl(include_str!("post.wgsl").into()),
        });

        let fragment_visible = wgpu::ShaderStages::VERTEX | wgpu::ShaderStages::FRAGMENT;
        let uniform_entry = |binding, visibility| wgpu::BindGroupLayoutEntry {
            binding,
            visibility,
            ty: wgpu::BindingType::Buffer {
                ty: wgpu::BufferBindingType::Uniform,
                has_dynamic_offset: false,
                min_binding_size: None,
            },
            count: None,
        };
        let mut entries = vec![
            uniform_entry(0, fragment_visible),
            wgpu::BindGroupLayoutEntry {
                binding: 1,
                visibility: fragment_visible,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: true },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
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
        if hardware {
            entries.push(wgpu::BindGroupLayoutEntry {
                binding: 4,
                visibility: wgpu::ShaderStages::FRAGMENT,
                ty: wgpu::BindingType::AccelerationStructure {
                    vertex_return: false,
                },
                count: None,
            });
        } else {
            entries.push(wgpu::BindGroupLayoutEntry {
                binding: 4,
                visibility: wgpu::ShaderStages::FRAGMENT,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: true },
                    has_dynamic_offset: false,
                    min_binding_size: None,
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
        let post_layout = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("post"),
            entries: &[
                wgpu::BindGroupLayoutEntry {
                    binding: 0,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Texture {
                        sample_type: wgpu::TextureSampleType::Float { filterable: false },
                        view_dimension: wgpu::TextureViewDimension::D2,
                        multisampled: false,
                    },
                    count: None,
                },
                uniform_entry(1, wgpu::ShaderStages::FRAGMENT),
            ],
        });
        let post_pipeline_layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("post"),
            bind_group_layouts: &[Some(&post_layout)],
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
            format: LIGHT_FORMAT,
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
            format: LIGHT_FORMAT,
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
        // In [Stencil] order: what is sunk marks the stencil where it is
        // seen, which keeps the land off it.
        let stencils = [
            (
                "mark",
                wgpu::CompareFunction::Always,
                wgpu::StencilOperation::Replace,
            ),
            (
                "avoid",
                wgpu::CompareFunction::NotEqual,
                wgpu::StencilOperation::Keep,
            ),
            (
                "plain",
                wgpu::CompareFunction::Always,
                wgpu::StencilOperation::Keep,
            ),
        ];
        let [depth, shade, direct] = [Stage::Depth, Stage::Shade, Stage::Direct].map(|stage| {
            stencils.map(|(label, compare, op)| scene_pipeline(label, compare, op, stage))
        });
        // What is laid over the rest: behind what stands before it, but
        // hiding nothing.
        let laid_over = |label, entry, color: wgpu::BlendComponent| {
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
                    depth_write_enabled: Some(false),
                    depth_compare: Some(wgpu::CompareFunction::Greater),
                    stencil: Default::default(),
                    bias: Default::default(),
                }),
                multisample,
                fragment: Some(wgpu::FragmentState {
                    module: &module,
                    entry_point: Some(entry),
                    compilation_options: Default::default(),
                    targets: &[Some(wgpu::ColorTargetState {
                        format: LIGHT_FORMAT,
                        blend: Some(wgpu::BlendState {
                            color,
                            alpha: wgpu::BlendComponent::REPLACE,
                        }),
                        write_mask: wgpu::ColorWrites::ALL,
                    })],
                }),
                multiview_mask: None,
                cache: None,
            })
        };
        // Cloud and water cover what is behind them by as much as they
        // are thick; the flames are added to it.
        let sheer = laid_over(
            "sheer",
            "fs_sheer",
            wgpu::BlendComponent {
                src_factor: wgpu::BlendFactor::One,
                dst_factor: wgpu::BlendFactor::OneMinusSrcAlpha,
                operation: wgpu::BlendOperation::Add,
            },
        );
        let flame = laid_over(
            "flame",
            "fs_flame",
            wgpu::BlendComponent {
                src_factor: wgpu::BlendFactor::One,
                dst_factor: wgpu::BlendFactor::One,
                operation: wgpu::BlendOperation::Add,
            },
        );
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
        let post_pipeline = |label, entry, format, blend| {
            device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
                label: Some(label),
                layout: Some(&post_pipeline_layout),
                vertex: wgpu::VertexState {
                    module: &post,
                    entry_point: Some("vs_full"),
                    compilation_options: Default::default(),
                    buffers: &[],
                },
                primitive: wgpu::PrimitiveState::default(),
                depth_stencil: None,
                multisample: Default::default(),
                fragment: Some(wgpu::FragmentState {
                    module: &post,
                    entry_point: Some(entry),
                    compilation_options: Default::default(),
                    targets: &[Some(wgpu::ColorTargetState {
                        format,
                        blend,
                        write_mask: wgpu::ColorWrites::ALL,
                    })],
                }),
                multiview_mask: None,
                cache: None,
            })
        };
        // Each sample into the mean by the blend constant: one over how
        // many there then are.
        let into_mean = wgpu::BlendComponent {
            src_factor: wgpu::BlendFactor::Constant,
            dst_factor: wgpu::BlendFactor::OneMinusConstant,
            operation: wgpu::BlendOperation::Add,
        };
        let gather = post_pipeline(
            "gather",
            "fs_gather",
            LIGHT_FORMAT,
            Some(wgpu::BlendState {
                color: into_mean,
                alpha: into_mean,
            }),
        );
        let tone = post_pipeline("tone", "fs_tone", SCREEN_FORMAT, None);

        let uniform = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("frame"),
            size: std::mem::size_of::<FrameUniform>() as u64,
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let post_uniform = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("post"),
            size: std::mem::size_of::<PostUniform>() as u64,
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        // Through the mipmaps, and finer along a slant: paving running
        // away from the eye neither shimmers nor blurs.
        let sampler = device.create_sampler(&wgpu::SamplerDescriptor {
            label: Some("atlas"),
            address_mode_u: wgpu::AddressMode::ClampToEdge,
            address_mode_v: wgpu::AddressMode::ClampToEdge,
            mag_filter: wgpu::FilterMode::Linear,
            min_filter: wgpu::FilterMode::Linear,
            mipmap_filter: wgpu::MipmapFilterMode::Linear,
            anisotropy_clamp: 8,
            ..Default::default()
        });
        if let Some(error) = validation.pop().await {
            return Err(format!("GPU pipeline validation failed: {error}"));
        }
        #[cfg(target_arch = "wasm32")]
        let adapter_name = "WebGPU".to_string();
        #[cfg(not(target_arch = "wasm32"))]
        let adapter_name = adapter.get_info().name;
        Ok(Self {
            device,
            queue,
            hardware,
            allow_rays,
            depth_format,
            adapter_name,
            layout,
            post_layout,
            sky,
            depth,
            shade,
            direct,
            sheer,
            flame,
            gather,
            tone,
            uniform,
            post_uniform,
            sampler,
            scene: None,
            targets: None,
            gathered: 0,
        })
    }

    pub fn ray_tracing(&self) -> bool {
        self.hardware || self.scene.as_ref().is_some_and(|s| s.bvh.is_some())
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
        // Grouped by pass, the moving triangles last in each; within that,
        // in the mesh's order.
        let cells = Cells {
            flame: mesh.flame_cell,
            glow: mesh.glow_cell,
            cloud: mesh.cloud_cell,
            water: mesh.water_cell,
        };
        let pass = |t: usize| {
            pass_of(
                mesh.flags[t],
                [mesh.uvs[t * 6], mesh.uvs[t * 6 + 1]],
                &cells,
            )
        };
        let mut order: Vec<u32> = (0..n as u32).collect();
        order.sort_by_key(|&t| (pass(t as usize), mesh.motions[t as usize] != 0));
        let mut slot_of = vec![0u32; n];
        let mut vertices = Vec::with_capacity(n * 3);
        let mut passes = [Run { first: 0, count: 0 }; PASSES];
        let mut moving = [Run { first: 0, count: 0 }; PASSES];
        for (slot, &t) in order.iter().enumerate() {
            let t = t as usize;
            slot_of[t] = slot as u32;
            let p = pass(t) as usize;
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

        let white = Atlas {
            width: 1,
            height: 1,
            rgba: vec![255; 4],
        };
        let levels = atlas_levels(atlas.unwrap_or(&white));
        let atlas_size = atlas.map_or((0, 0), |a| (a.width, a.height));
        let atlas_texture = self.device.create_texture(&wgpu::TextureDescriptor {
            label: Some("atlas"),
            size: wgpu::Extent3d {
                width: levels[0].0,
                height: levels[0].1,
                depth_or_array_layers: 1,
            },
            mip_level_count: levels.len() as u32,
            sample_count: 1,
            dimension: wgpu::TextureDimension::D2,
            format: wgpu::TextureFormat::Rgba8UnormSrgb,
            usage: wgpu::TextureUsages::TEXTURE_BINDING | wgpu::TextureUsages::COPY_DST,
            view_formats: &[],
            texture_binding_view_dimension: None,
        });
        for (level, (width, height, rgba)) in levels.iter().enumerate() {
            self.queue.write_texture(
                wgpu::TexelCopyTextureInfo {
                    texture: &atlas_texture,
                    mip_level: level as u32,
                    origin: wgpu::Origin3d::ZERO,
                    aspect: wgpu::TextureAspect::All,
                },
                rgba,
                wgpu::TexelCopyBufferLayout {
                    offset: 0,
                    bytes_per_row: Some(width * 4),
                    rows_per_image: Some(*height),
                },
                wgpu::Extent3d {
                    width: *width,
                    height: *height,
                    depth_or_array_layers: 1,
                },
            );
        }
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

        let trace = self.hardware.then(|| {
            let still = |of: &[Pass]| -> Vec<Run> {
                of.iter()
                    .map(|&p| Run {
                        first: passes[p as usize].first,
                        count: passes[p as usize].count - moving[p as usize].count,
                    })
                    .filter(|r| r.count > 0)
                    .collect()
            };
            Trace::new(
                &self.device,
                &vertices,
                still(&[Pass::Terrain, Pass::Ground]),
                still(&[Pass::Sunk, Pass::Rest]),
                // Cloud and water stop no light.
                [Pass::Sunk, Pass::Terrain, Pass::Ground, Pass::Rest]
                    .iter()
                    .map(|&p| moving[p as usize])
                    .filter(|r| r.count > 0)
                    .collect(),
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
        let bvh = if self.allow_rays && !self.hardware {
            bvh::Bvh::new(&self.device, &vertices, &passes, &moving)
        } else {
            None
        };
        // A too-large scene can still be drawn with shadows disabled.
        let empty;
        let resource = if let Some(trace) = &trace {
            trace.tlas.as_binding()
        } else if let Some(tree) = &bvh {
            tree.buffer.as_entire_binding()
        } else {
            empty = self.device.create_buffer(&wgpu::BufferDescriptor {
                label: Some("empty shadow tree"),
                size: 16,
                usage: wgpu::BufferUsages::STORAGE,
                mapped_at_creation: false,
            });
            empty.as_entire_binding()
        };
        entries.push(wgpu::BindGroupEntry {
            binding: 4,
            resource,
        });
        let bind_group = self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("scene"),
            layout: &self.layout,
            entries: &entries,
        });

        self.scene = Some(Scene {
            flames: flames(&vertices, &cells),
            cells,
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
            bvh,
        });
        self.gathered = 0;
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
        if let Some(tree) = &mut scene.bvh {
            tree.moved(&self.queue, &scene.vertices);
        }
        if scene
            .moving_slots
            .iter()
            .any(|&slot| (scene.vertices[slot as usize * 3].info >> 24) as u8 & EMISSIVE != 0)
        {
            scene.flames = flames(&scene.vertices, &scene.cells);
        }
        if let Some(t) = &mut scene.trace {
            t.moved();
        }
        Ok(())
    }

    fn targets(&mut self, width: u32, height: u32) {
        if self.targets.as_ref().map(|t| t.size) == Some((width, height)) {
            return;
        }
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
        let drawn_and_read =
            wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::TEXTURE_BINDING;
        let msaa = texture(
            "msaa",
            SAMPLES,
            LIGHT_FORMAT,
            wgpu::TextureUsages::RENDER_ATTACHMENT,
        );
        let depth = texture(
            "depth",
            SAMPLES,
            self.depth_format,
            wgpu::TextureUsages::RENDER_ATTACHMENT,
        );
        let resolve =
            texture("resolve", 1, LIGHT_FORMAT, drawn_and_read).create_view(&Default::default());
        let mean =
            texture("mean", 1, LIGHT_FORMAT, drawn_and_read).create_view(&Default::default());
        let screen = texture(
            "screen",
            1,
            SCREEN_FORMAT,
            wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::COPY_SRC,
        );
        let post_group = |label, source: &wgpu::TextureView| {
            self.device.create_bind_group(&wgpu::BindGroupDescriptor {
                label: Some(label),
                layout: &self.post_layout,
                entries: &[
                    wgpu::BindGroupEntry {
                        binding: 0,
                        resource: wgpu::BindingResource::TextureView(source),
                    },
                    wgpu::BindGroupEntry {
                        binding: 1,
                        resource: self.post_uniform.as_entire_binding(),
                    },
                ],
            })
        };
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
            gather: post_group("gather", &resolve),
            tone: post_group("tone", &mean),
            resolve,
            mean,
            screen_view: screen.create_view(&Default::default()),
            screen,
            readback,
            padded_row,
        });
        self.gathered = 0;
    }

    /// The lights of a frame: the scene's fires that are shown, the
    /// nearest and greatest first, and the lamp and the glow of [p].
    fn lights(&self, p: &FrameParams) -> ([Light; MAX_LIGHTS], u32) {
        let warm = |strength: f32| FLAME_COLOR.map(|c| c * strength);
        let light = |at: [f32; 3], size: f32, strength: f32, kind: f32| {
            let c = warm(strength);
            Light {
                at: [at[0], at[1], at[2], size],
                power: [c[0], c[1], c[2], kind],
            }
        };
        let far = |a: [f32; 3], b: [f32; 3]| {
            let d = sub(a, b);
            d[0] * d[0] + d[1] * d[1] + d[2] * d[2]
        };
        let mut found: Vec<(f32, Light)> = self
            .scene
            .iter()
            .flat_map(|s| s.flames.iter())
            .filter(|f| !hidden(f.info, p))
            .map(|f| {
                (
                    f.strength / (far(f.at, p.eye) + 400.0),
                    light(
                        f.at,
                        f.size,
                        f.strength * waver(p.time, f.at),
                        if f.indoor { 1.0 } else { 0.0 },
                    ),
                )
            })
            .collect();
        if let Some(lamp) = p.lamp
            && !found
                .iter()
                .any(|(_, l)| l.power[3] == 1.0 && far([l.at[0], l.at[1], l.at[2]], lamp) < 64.0)
        {
            found.push((f32::MAX, light(lamp, 0.6, 160.0, 1.0)));
        }
        if let Some(glow) = p.glow {
            let across = if p.glow_across > 0.0 {
                p.glow_across
            } else {
                2.5
            };
            found.push((f32::MAX, light(glow, across, 2500.0, 2.0)));
        }
        found.sort_by(|a, b| b.0.total_cmp(&a.0));
        let mut lights = [Light::zeroed(); MAX_LIGHTS];
        let count = found.len().min(MAX_LIGHTS);
        for (to, (_, from)) in lights.iter_mut().zip(found) {
            *to = from;
        }
        (lights, count as u32)
    }

    /// Draws a frame and reads it back: [FrameParams::samples] samples of
    /// the view from [FrameParams::sample], gathered into the mean with
    /// those before.
    #[cfg(not(target_arch = "wasm32"))]
    pub fn render(&mut self, p: &FrameParams) -> Result<Frame, String> {
        pollster::block_on(self.render_async(p))
    }

    pub async fn render_async(&mut self, p: &FrameParams) -> Result<Frame, String> {
        #[cfg(not(target_arch = "wasm32"))]
        let started = Instant::now();
        #[cfg(target_arch = "wasm32")]
        let started = js_sys::Date::now();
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
        let inside = p.lamp.is_some();
        let (lights, light_count) = self.lights(p);
        // How bright the scene is taken to be: the eye opens in the dark,
        // and narrows again among many lamps.
        let exposure = if p.dark || inside {
            let about: f32 = lights[..light_count as usize]
                .iter()
                .filter(|l| l.power[3] == 2.0 || (l.power[3] == 1.0) == inside)
                .map(|l| {
                    let d = sub([l.at[0], l.at[1], l.at[2]], p.eye);
                    let mut d2 = d[0] * d[0] + d[1] * d[1] + d[2] * d[2];
                    // Within a great fire its light is as at its edge;
                    // and the eye is as narrow before it as within it,
                    // while it fills the view.
                    if l.power[3] == 2.0 {
                        d2 = (d2 / 6.25).max(0.25 * l.at[3] * l.at[3]);
                    }
                    l.power[0] / (d2 + 25.0)
                })
                .sum();
            (if inside { 1.15 } else { 1.5 }) / (1.0 + 1.6 * about)
        } else {
            0.33
        };
        // A colour as it should come out on the screen, in the scene's
        // light.
        let shown = |c: u32, by: f32| {
            let c = argb(c);
            let l = |v: f32| v.powf(2.2) * by / exposure;
            [l(c[0]), l(c[1]), l(c[2]), 1.0]
        };
        let rgb = |c: [f32; 3]| [c[0], c[1], c[2], 0.0];
        let (sun, sun_light, sky_light, earth_light, sky_top, haze) = if p.dark {
            (
                // The moon, across the sky from where the sun stands.
                normalize([-0.5, 0.62, -0.3]),
                [0.050, 0.064, 0.100],
                [0.012, 0.017, 0.030],
                [0.005, 0.006, 0.009],
                shown(0xFF070D1C, 0.55),
                shown(0xFF1E2233, 0.55),
            )
        } else {
            (
                normalize([0.35, 0.85, 0.45]),
                [3.2, 2.85, 2.3],
                [0.42, 0.55, 0.82],
                [0.30, 0.26, 0.20],
                shown(0xFF4F8ACB, 0.8),
                shown(0xFFE9DFCB, 0.75),
            )
        };
        let indoor_light = if p.dark {
            [0.030, 0.026, 0.022]
        } else {
            [0.115, 0.100, 0.078]
        };
        let scene = self.scene.as_ref();
        let atlas_size = scene.map(|s| s.atlas_size).unwrap_or((0, 0));
        let triangles = scene.map_or(1, |s| (s.vertices.len() / 3).max(1));
        let mut uniform = FrameUniform {
            right: [right[0], right[1], right[2], 0.0],
            up: [up[0], up[1], up[2], 0.0],
            forward: [forward[0], forward[1], forward[2], 0.0],
            eye: [p.eye[0], p.eye[1], p.eye[2], 1.0],
            lens: [focal_x, focal_y, NEAR, height as f32],
            jitter: [0.0, 0.0, 0.0, triangles as f32],
            flame: {
                let cell = scene.and_then(|s| s.cells.flame);
                let at = cell.unwrap_or_default();
                [at[0], at[1], cell.is_some() as u32 as f32, p.time]
            },
            glow: {
                let cell = scene.and_then(|s| s.cells.glow);
                let at = cell.unwrap_or_default();
                [at[0], at[1], cell.is_some() as u32 as f32, 0.0]
            },
            sheer: {
                // No cell begins at less than nothing.
                let cloud = scene.and_then(|s| s.cells.cloud).unwrap_or([-1.0; 2]);
                let water = scene.and_then(|s| s.cells.water).unwrap_or([-1.0; 2]);
                [cloud[0], cloud[1], water[0], water[1]]
            },
            // The sun's disc drawn a little broad, for a softer shadow's edge.
            sun: [sun[0], sun[1], sun[2], 0.012],
            sun_light: rgb(sun_light),
            sky_light: rgb(sky_light),
            earth_light: rgb(earth_light),
            indoor_light: rgb(indoor_light),
            sky_top,
            haze,
            fog: [
                p.fog_start,
                p.fog_range.max(1e-3),
                p.fog_most,
                if p.dark { 1.0 } else { 0.0 },
            ],
            highlight: {
                let h = shown(0xFFFFC940, 0.6);
                // The flames' glow hangs in the night air, and a little in
                // the house's.
                let air = if p.dark {
                    0.00012
                } else if inside {
                    0.00025
                } else {
                    0.0
                };
                [h[0], h[1], h[2], air]
            },
            hide: [
                p.hidden_layers as u32,
                (p.hidden_layers >> 32) as u32,
                p.highlight_part.map_or(0, |h| h as u32 + 1),
                p.hide_indoor as u32,
            ],
            look: [
                (p.shadows && self.ray_tracing()) as u32,
                0,
                atlas_size.0,
                atlas_size.1,
            ],
            count: [light_count, inside as u32, 0, 0],
            lights,
        };
        if let Some(scene) = scene {
            let mut hidden = vec![0u32; scene.hidden_parts_len];
            for (h, &b) in hidden.iter_mut().zip(p.hidden_parts.iter()) {
                *h = b as u32;
            }
            self.queue
                .write_buffer(&scene.hidden_parts, 0, bytemuck::cast_slice(&hidden));
        }

        self.targets(width, height);
        let tracing = self.ray_tracing() && (p.shadows || p.ao_rays > 0);
        // In what order the passes are drawn, and what each does with the
        // stencil: the land keeps off what is sunk into it, where that is
        // seen; the built ground too, unless it hides what is under it,
        // when it is laid down first.
        let order: &[(Pass, Stencil)] = if p.ground_hides {
            &[
                (Pass::Ground, Stencil::Plain),
                (Pass::Sunk, Stencil::Mark),
                (Pass::Terrain, Stencil::Avoid),
                (Pass::Rest, Stencil::Plain),
            ]
        } else {
            &[
                (Pass::Sunk, Stencil::Mark),
                (Pass::Terrain, Stencil::Avoid),
                (Pass::Ground, Stencil::Avoid),
                (Pass::Rest, Stencil::Plain),
            ]
        };

        for sample in p.sample..p.sample + p.samples.max(1) {
            // The first sample plain, through the pixel's middle; the rest
            // each shifted within the pixel, and sending out its rays for
            // the corners.
            if sample > 0 {
                let (jx, jy) = (halton(sample, 2) - 0.5, halton(sample, 3) - 0.5);
                uniform.jitter[0] = 2.0 * jx / width as f32;
                uniform.jitter[1] = 2.0 * jy / height as f32;
                uniform.look[1] = if self.ray_tracing() {
                    p.ao_rays.min(16)
                } else {
                    0
                };
            }
            uniform.jitter[2] = sample as f32;
            self.queue
                .write_buffer(&self.uniform, 0, bytemuck::bytes_of(&uniform));
            // The mean begins again with a new view, and again with the
            // first of the samples at rest.
            if sample <= 1 {
                self.gathered = 0;
            }
            self.gathered += 1;

            let mut encoder = self.device.create_command_encoder(&Default::default());
            if let Some(Scene {
                trace: Some(trace),
                vertices,
                ..
            }) = &mut self.scene
            {
                trace.prepare(&self.queue, &mut encoder, vertices, p);
            }
            let targets = self.targets.as_ref().expect("made above");
            let scene = self.scene.as_ref();
            {
                let mut pass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                    label: Some("scene"),
                    color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                        view: &targets.msaa,
                        depth_slice: None,
                        resolve_target: Some(&targets.resolve),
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
                    // Depth first, so each pixel is shaded, and its rays
                    // traced, once.
                    let stages: &[&[wgpu::RenderPipeline; 3]] = if tracing {
                        &[&self.depth, &self.shade]
                    } else {
                        &[&self.direct]
                    };
                    for pipelines in stages {
                        for &(of, stencil) in order {
                            let run = scene.passes[of as usize];
                            if run.count == 0 {
                                continue;
                            }
                            pass.set_pipeline(&pipelines[stencil as usize]);
                            pass.draw(run.first * 3..(run.first + run.count) * 3, 0..1);
                        }
                    }
                    for (of, pipeline) in [(Pass::Sheer, &self.sheer), (Pass::Flame, &self.flame)] {
                        let run = scene.passes[of as usize];
                        if run.count > 0 {
                            pass.set_pipeline(pipeline);
                            pass.draw(run.first * 3..(run.first + run.count) * 3, 0..1);
                        }
                    }
                }
            }
            {
                let mut pass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                    label: Some("gather"),
                    color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                        view: &targets.mean,
                        depth_slice: None,
                        resolve_target: None,
                        ops: wgpu::Operations {
                            load: wgpu::LoadOp::Load,
                            store: wgpu::StoreOp::Store,
                        },
                    })],
                    depth_stencil_attachment: None,
                    timestamp_writes: None,
                    occlusion_query_set: None,
                    multiview_mask: None,
                });
                let share = 1.0 / self.gathered as f64;
                pass.set_blend_constant(wgpu::Color {
                    r: share,
                    g: share,
                    b: share,
                    a: share,
                });
                pass.set_pipeline(&self.gather);
                pass.set_bind_group(0, &targets.gather, &[]);
                pass.draw(0..3, 0..1);
            }
            self.queue.submit([encoder.finish()]);
        }
        // Cloud drifts and water runs as a fire burns.
        let burning = light_count > 0
            || self
                .scene
                .as_ref()
                .is_some_and(|s| s.passes[Pass::Sheer as usize].count > 0);

        let targets = self.targets.as_ref().expect("made above");
        self.queue.write_buffer(
            &self.post_uniform,
            0,
            bytemuck::bytes_of(&PostUniform {
                tone: [exposure, 0.0, 0.0, 0.0],
            }),
        );
        let mut encoder = self.device.create_command_encoder(&Default::default());
        {
            let mut pass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("tone"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: &targets.screen_view,
                    depth_slice: None,
                    resolve_target: None,
                    ops: wgpu::Operations {
                        load: wgpu::LoadOp::Clear(wgpu::Color::BLACK),
                        store: wgpu::StoreOp::Store,
                    },
                })],
                depth_stencil_attachment: None,
                timestamp_writes: None,
                occlusion_query_set: None,
                multiview_mask: None,
            });
            pass.set_pipeline(&self.tone);
            pass.set_bind_group(0, &targets.tone, &[]);
            pass.draw(0..3, 0..1);
        }
        encoder.copy_texture_to_buffer(
            wgpu::TexelCopyTextureInfo {
                texture: &targets.screen,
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
        let _submission = self.queue.submit([encoder.finish()]);
        let slice = targets.readback.slice(..);
        #[cfg(target_arch = "wasm32")]
        {
            let (tx, rx) = futures_channel::oneshot::channel();
            slice.map_async(wgpu::MapMode::Read, move |result| {
                let _ = tx.send(result);
            });
            rx.await
                .map_err(|_| "GPU readback cancelled")?
                .map_err(|e| format!("GPU readback failed: {e}"))?;
        }
        #[cfg(not(target_arch = "wasm32"))]
        {
            slice.map_async(wgpu::MapMode::Read, |_| {});
            self.device
                .poll(wgpu::PollType::Wait {
                    submission_index: _submission,
                    timeout: None,
                })
                .map_err(|e| format!("GPU wait failed: {e}"))?;
        }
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
            #[cfg(target_arch = "wasm32")]
            millis: (js_sys::Date::now() - started) as f32,
            #[cfg(not(target_arch = "wasm32"))]
            millis: started.elapsed().as_secs_f32() * 1000.0,
            burning,
        })
    }
}

/// How a fire at [at] burns at [time], about 1: now up, now down, each fire
/// in its own time.
fn waver(time: f32, at: [f32; 3]) -> f32 {
    let own = at[0] * 1.7 + at[1] * 2.9 + at[2] * 4.3;
    1.0 + 0.09 * (time * 9.7 + own).sin()
        + 0.06 * (time * 23.1 + own * 1.9).sin()
        + 0.05 * (time * 4.1 + own * 0.7).sin()
}

/// The [i]-th of the Halton numbers to [base]: spread evenly through 0…1
/// however many are taken.
fn halton(mut i: u32, base: u32) -> f32 {
    let (mut f, mut r) = (1.0, 0.0);
    while i > 0 {
        f /= base as f32;
        r += f * (i % base) as f32;
        i /= base;
    }
    r
}

fn argb(c: u32) -> [f32; 4] {
    [
        ((c >> 16) & 0xFF) as f32 / 255.0,
        ((c >> 8) & 0xFF) as f32 / 255.0,
        (c & 0xFF) as f32 / 255.0,
        1.0,
    ]
}

fn sub(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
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
            flame_cell: None,
            glow_cell: None,
            cloud_cell: None,
            water_cell: None,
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
        r.load(&post_scene(), None).expect("loads");
        if !r.ray_tracing() {
            eprintln!("{} traces no rays; skipped", r.adapter_name());
            return;
        }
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
    fn portable_shader_is_valid() {
        validate(false);
    }

    #[test]
    fn hardware_shader_is_valid() {
        validate(true);
    }
}
