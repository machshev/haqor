//! What the rays are traced against: the scene's triangles less what is
//! hidden and the flames, in three acceleration structures, the land, the
//! rest of what is still, and the
//! moving. Each ray takes its first hit on opaque triangles, which is what
//! makes tracing quick; the price is building the still structure again when
//! what is hidden changes, as from station to station.

use std::hash::{DefaultHasher, Hash, Hasher};

use wgpu::util::DeviceExt;

use crate::{FrameParams, Run, Vertex};

// Triangle flag, as `TriFlag` in scene.dart.
const EMISSIVE: u32 = 8;

// What a ray may hit, by its mask: the land, and everything else.
const LAND: u8 = 2;
const BUILT: u8 = 1;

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
    /// The land and the ground, which rays from what is sunk pass through.
    land: Option<Part>,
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
        land: Vec<Run>,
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
        let land = part(device, land, "land", true);
        let still = part(device, still, "still", true);
        let moving = part(device, moving, "moving", false);
        let mut tlas = device.create_tlas(&wgpu::CreateTlasDescriptor {
            label: Some("scene"),
            max_instances: 3,
            flags: wgpu::AccelerationStructureFlags::PREFER_FAST_TRACE,
            update_mode: wgpu::AccelerationStructureUpdateMode::Build,
        });
        for (i, p) in [&land, &still, &moving].into_iter().enumerate() {
            if let Some(p) = p {
                tlas[i] = Some(wgpu::TlasInstance::new(
                    &p.blas,
                    IDENTITY,
                    i as u32,
                    if i == 0 { LAND } else { BUILT },
                    0,
                    wgpu::AccelerationStructureInstanceFlags::empty(),
                ));
            }
        }
        Self {
            positions,
            buffer,
            land,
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
        let hidden = |info: u32| (info >> 24) & EMISSIVE != 0 || crate::hidden(info, p);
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
        for s in [&self.land, &self.still].into_iter().flatten() {
            if all {
                lay(&s.runs);
            }
        }
        if let Some(m) = &self.moving {
            lay(&m.runs);
        }
        let geometries = |p| geometries(&self.buffer, p);
        let mut builds = Vec::new();
        for s in [&self.land, &self.still]
            .into_iter()
            .flatten()
            .filter(|_| all)
        {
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
