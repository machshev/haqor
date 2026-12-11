//! What the rays are traced against: the scene's triangles less what is
//! hidden and the flames, in two acceleration structures, the still and the
//! moving. Each ray takes its first hit on opaque triangles, which is what
//! makes tracing quick; the price is building the still structure again when
//! what is hidden changes, as from station to station.

use std::hash::{DefaultHasher, Hash, Hasher};

use wgpu::util::DeviceExt;

use crate::{FrameParams, Run, Vertex};

// Triangle flags, as `TriFlag` in scene.dart.
const INDOOR: u32 = 2;
const EMISSIVE: u32 = 8;

const IDENTITY: [f32; 12] = [1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0];

struct Part {
    runs: Vec<Run>,
    sizes: Vec<wgpu::BlasTriangleGeometrySizeDescriptor>,
    blas: wgpu::Blas,
}

pub(crate) struct Trace {
    /// A corner per vertex of the vertex buffer, in its order; a hidden
    /// triangle's corners all at one point.
    positions: Vec<[f32; 3]>,
    buffer: wgpu::Buffer,
    still: Option<Part>,
    moving: Option<Part>,
    pub tlas: wgpu::Tlas,
    /// What was hidden when the structures were last built.
    hidden: Option<u64>,
    moved: bool,
}

fn part(device: &wgpu::Device, runs: Vec<Run>, label: &str, still: bool) -> Option<Part> {
    if runs.is_empty() {
        return None;
    }
    let sizes: Vec<_> = runs
        .iter()
        .map(|r| wgpu::BlasTriangleGeometrySizeDescriptor {
            vertex_format: wgpu::VertexFormat::Float32x3,
            vertex_count: r.count * 3,
            index_format: None,
            index_count: None,
            flags: wgpu::AccelerationStructureGeometryFlags::OPAQUE,
        })
        .collect();
    let blas = device.create_blas(
        &wgpu::CreateBlasDescriptor {
            label: Some(label),
            flags: if still {
                wgpu::AccelerationStructureFlags::PREFER_FAST_TRACE
            } else {
                wgpu::AccelerationStructureFlags::PREFER_FAST_BUILD
            },
            update_mode: wgpu::AccelerationStructureUpdateMode::Build,
        },
        wgpu::BlasGeometrySizeDescriptors::Triangles {
            descriptors: sizes.clone(),
        },
    );
    Some(Part { runs, sizes, blas })
}

/// [p]'s runs of corners in [buffer], for building its BLAS.
fn geometries<'a>(buffer: &'a wgpu::Buffer, p: &'a Part) -> Vec<wgpu::BlasTriangleGeometry<'a>> {
    p.runs
        .iter()
        .zip(p.sizes.iter())
        .map(|(r, size)| wgpu::BlasTriangleGeometry {
            size,
            vertex_buffer: buffer,
            first_vertex: r.first * 3,
            vertex_stride: 12,
            index_buffer: None,
            first_index: None,
            transform_buffer: None,
            transform_buffer_offset: None,
        })
        .collect()
}

impl Trace {
    pub fn new(
        device: &wgpu::Device,
        vertices: &[Vertex],
        still: Vec<Run>,
        moving: Vec<Run>,
    ) -> Self {
        let positions: Vec<[f32; 3]> = vertices.iter().map(|v| v.pos).collect();
        let buffer = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some("traced corners"),
            contents: bytemuck::cast_slice(if positions.is_empty() {
                &[[0f32; 3]][..]
            } else {
                &positions[..]
            }),
            usage: wgpu::BufferUsages::BLAS_INPUT | wgpu::BufferUsages::COPY_DST,
        });
        let still = part(device, still, "still", true);
        let moving = part(device, moving, "moving", false);
        let mut tlas = device.create_tlas(&wgpu::CreateTlasDescriptor {
            label: Some("scene"),
            max_instances: 2,
            flags: wgpu::AccelerationStructureFlags::PREFER_FAST_TRACE,
            update_mode: wgpu::AccelerationStructureUpdateMode::Build,
        });
        for (i, p) in [&still, &moving].into_iter().enumerate() {
            if let Some(p) = p {
                tlas[i] = Some(wgpu::TlasInstance::new(
                    &p.blas,
                    IDENTITY,
                    i as u32,
                    0xFF,
                    0,
                    wgpu::AccelerationStructureInstanceFlags::empty(),
                ));
            }
        }
        Self {
            positions,
            buffer,
            still,
            moving,
            tlas,
            hidden: None,
            moved: false,
        }
    }

    /// The moving triangles have been laid somewhere new.
    pub fn moved(&mut self) {
        self.moved = true;
    }

    /// Builds what needs building before a frame with [p]'s hidden things.
    pub fn prepare(
        &mut self,
        queue: &wgpu::Queue,
        encoder: &mut wgpu::CommandEncoder,
        vertices: &[Vertex],
        p: &FrameParams,
    ) {
        let mut h = DefaultHasher::new();
        (p.hidden_layers, &p.hidden_parts, p.hide_indoor).hash(&mut h);
        let key = h.finish();
        let all = self.hidden != Some(key);
        if !all && !self.moved {
            return;
        }
        let hidden = |info: u32| {
            let part = info & 0xFFFF;
            let layer = (info >> 16) & 0xFF;
            let flags = info >> 24;
            flags & EMISSIVE != 0
                || (layer < 64 && p.hidden_layers >> layer & 1 != 0)
                || (part != 0xFFFF && p.hidden_parts.get(part as usize).is_some_and(|&b| b != 0))
                || (p.hide_indoor && flags & INDOOR != 0)
        };
        let mut lay = |runs: &[Run]| {
            for r in runs {
                let from = r.first as usize * 3;
                let to = from + r.count as usize * 3;
                for t in (from..to).step_by(3) {
                    let gone = hidden(vertices[t].info);
                    for k in 0..3 {
                        self.positions[t + k] = if gone {
                            vertices[t].pos
                        } else {
                            vertices[t + k].pos
                        };
                    }
                }
                queue.write_buffer(
                    &self.buffer,
                    (from * 12) as u64,
                    bytemuck::cast_slice(&self.positions[from..to]),
                );
            }
        };
        if all && let Some(s) = &self.still {
            lay(&s.runs);
        }
        if let Some(m) = &self.moving {
            lay(&m.runs);
        }
        let geometries = |p| geometries(&self.buffer, p);
        let mut builds = Vec::new();
        if all && let Some(s) = &self.still {
            builds.push(wgpu::BlasBuildEntry {
                blas: &s.blas,
                geometry: wgpu::BlasGeometries::TriangleGeometries(geometries(s)),
            });
        }
        if let Some(m) = &self.moving {
            builds.push(wgpu::BlasBuildEntry {
                blas: &m.blas,
                geometry: wgpu::BlasGeometries::TriangleGeometries(geometries(m)),
            });
        }
        encoder.build_acceleration_structures(builds.iter(), std::iter::once(&self.tlas));
        self.hidden = Some(key);
        self.moved = false;
    }
}
