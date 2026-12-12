//! Portable shadow queries for adapters without wgpu ray queries. Two
//! consecutive, stackless trees share one binding. Motion only replaces the
//! second tree. Visibility is tested in WGSL against the rasterizer's mask.
use super::{EMISSIVE, Pass, Run, Vertex, sub};
use bytemuck::{Pod, Zeroable};
use wgpu::util::DeviceExt;

#[derive(Clone, Copy, Pod, Zeroable)]
#[repr(C)]
struct Word {
    xyz: [f32; 3],
    tag: u32,
}

pub struct Bvh {
    pub buffer: wgpu::Buffer,
    moving: Vec<usize>,
    offset: usize,
}

impl Bvh {
    pub fn new(
        device: &wgpu::Device,
        vertices: &[Vertex],
        passes: &[Run],
        moving: &[Run],
    ) -> Option<Self> {
        let mut fixed = Vec::new();
        let mut mobile = Vec::new();
        for pass in [Pass::Ground, Pass::Terrain, Pass::Sunk, Pass::Rest] {
            let run = passes[pass as usize];
            let end = run.first + run.count;
            let split = end - moving[pass as usize].count;
            for t in run.first..end {
                let i = t as usize * 3;
                if (vertices[i].info >> 24) as u8 & EMISSIVE == 0 {
                    if t < split {
                        fixed.push(i)
                    } else {
                        mobile.push(i)
                    }
                }
            }
        }
        let words = size(fixed.len()) + size(mobile.len());
        if words * size_of::<Word>() > device.limits().max_storage_buffer_binding_size as usize {
            return None;
        }
        let mut data = Vec::with_capacity(words);
        build(vertices, &mut fixed, 0, &mut data);
        let offset = data.len();
        build(vertices, &mut mobile, 0, &mut data);
        debug_assert_eq!(data.len(), words);
        // A single word is the empty tree, never a complete node.
        if data.is_empty() {
            data.push(Word::zeroed());
        }
        let buffer = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some("shadow BVH"),
            contents: bytemuck::cast_slice(&data),
            usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_DST,
        });
        Some(Self {
            buffer,
            moving: mobile,
            offset,
        })
    }

    pub fn moved(&mut self, queue: &wgpu::Queue, vertices: &[Vertex]) {
        if self.moving.is_empty() {
            return;
        }
        let mut data = Vec::with_capacity(size(self.moving.len()));
        build(vertices, &mut self.moving, self.offset, &mut data);
        queue.write_buffer(
            &self.buffer,
            (self.offset * size_of::<Word>()) as u64,
            bytemuck::cast_slice(&data),
        );
    }
}

// Median splits give a fixed size even when triangles change position.
fn size(n: usize) -> usize {
    match n {
        0 => 0,
        1..=4 => 2 + n * 3,
        _ => 2 + size(n / 2) + size(n - n / 2),
    }
}

fn build(vertices: &[Vertex], ids: &mut [usize], base: usize, data: &mut Vec<Word>) {
    if ids.is_empty() {
        return;
    }
    let mut lo = [f32::INFINITY; 3];
    let mut hi = [f32::NEG_INFINITY; 3];
    for &i in ids.iter() {
        for vertex in &vertices[i..i + 3] {
            for k in 0..3 {
                lo[k] = lo[k].min(vertex.pos[k]);
                hi[k] = hi[k].max(vertex.pos[k]);
            }
        }
    }
    let start = data.len();
    data.push(Word { xyz: lo, tag: 0 });
    data.push(Word { xyz: hi, tag: 0 });
    if ids.len() <= 4 {
        data[start + 1].tag = ids.len() as u32;
        for &i in ids.iter() {
            let a = vertices[i];
            data.push(Word {
                xyz: a.pos,
                tag: a.info,
            });
            for b in &vertices[i + 1..i + 3] {
                data.push(Word {
                    xyz: sub(b.pos, a.pos),
                    tag: 0,
                });
            }
        }
    } else {
        let extent = sub(hi, lo);
        let mut axis = 0;
        for k in 1..3 {
            if extent[k] > extent[axis] {
                axis = k;
            }
        }
        let center = |i: usize| {
            vertices[i].pos[axis] + vertices[i + 1].pos[axis] + vertices[i + 2].pos[axis]
        };
        let mid = ids.len() / 2;
        ids.select_nth_unstable_by(mid, |&a, &b| center(a).total_cmp(&center(b)));
        let (left, right) = ids.split_at_mut(mid);
        build(vertices, left, base, data);
        build(vertices, right, base, data);
    }
    data[start].tag = (base + data.len()) as u32;
}
