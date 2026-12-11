//! Draws scenes exported by test/bench/walk_gpu_export.dart on the GPU, for
//! comparison with the Dart renderer's images and timings:
//!
//!   cargo run --release --example compare -- DIR ID...
//!
//! Writes DIR/ID-N-raster.png (no rays), DIR/ID-N-shadows.png (as the view
//! is drawn moving, ray traced where the GPU can) and DIR/ID-N-gpu.png (as
//! it comes to be at rest), and prints the timings.

use std::path::Path;
use std::time::Instant;

use serde_json::Value;
use walk_gpu::{Atlas, FrameParams, MeshData, Renderer};

/// How many samples a view at rest is drawn with.
const REST: u32 = 32;

fn f32s(b: &[u8]) -> Vec<f32> {
    b.as_chunks::<4>()
        .0
        .iter()
        .map(|c| f32::from_le_bytes(*c))
        .collect()
}

fn main() -> Result<(), String> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let dir = Path::new(args.first().ok_or("DIR ID...")?);
    let mut r = Renderer::new()?;
    println!("{} — ray tracing: {}", r.adapter_name(), r.ray_tracing());
    for id in &args[1..] {
        let meta: Value = serde_json::from_slice(
            &std::fs::read(dir.join(format!("{id}.json"))).map_err(|e| e.to_string())?,
        )
        .map_err(|e| e.to_string())?;
        let b = std::fs::read(dir.join(format!("{id}.mesh"))).map_err(|e| e.to_string())?;
        let n = meta["triangles"].as_u64().unwrap_or(0) as usize;
        let mut at = 0;
        let mut take = |len: usize| {
            let s = &b[at..at + len];
            at += len;
            s
        };
        let cell = |name: &str| {
            meta[name].as_array().map(|c| {
                [
                    c[0].as_f64().unwrap_or(0.0) as f32,
                    c[1].as_f64().unwrap_or(0.0) as f32,
                ]
            })
        };
        let mesh = MeshData {
            positions: f32s(take(n * 36)),
            uvs: f32s(take(n * 24)),
            normals: f32s(take(n * 12)),
            colors: take(n * 4)
                .as_chunks::<4>()
                .0
                .iter()
                .map(|c| u32::from_le_bytes(*c))
                .collect(),
            parts: take(n * 2)
                .as_chunks::<2>()
                .0
                .iter()
                .map(|c| i16::from_le_bytes(*c))
                .collect(),
            layers: take(n).to_vec(),
            flags: take(n).to_vec(),
            motions: take(n).to_vec(),
            flame_cell: cell("flameCell"),
            glow_cell: cell("glowCell"),
            cloud_cell: cell("cloudCell"),
            water_cell: cell("waterCell"),
        };
        let aw = meta["atlas"][0].as_u64().unwrap_or(0) as u32;
        let ah = meta["atlas"][1].as_u64().unwrap_or(0) as u32;
        let atlas = Atlas {
            width: aw,
            height: ah,
            rgba: take((aw * ah * 4) as usize).to_vec(),
        };
        let started = Instant::now();
        r.load(&mesh, Some(&atlas))?;
        println!(
            "\n{id}: {n} triangles, loaded in {:.0} ms",
            started.elapsed().as_secs_f64() * 1000.0
        );
        println!(
            "{:>3} {:>9} {:>9} {:>9} {:>9}  station",
            "#", "dart", "raster", "rays", "at rest"
        );
        let f = |v: &Value| v.as_f64().unwrap_or(0.0) as f32;
        for (i, v) in meta["views"].as_array().into_iter().flatten().enumerate() {
            let point = |v: &Value| v.as_array().map(|a| [f(&a[0]), f(&a[1]), f(&a[2])]);
            let mut p = FrameParams {
                width: meta["width"].as_u64().unwrap_or(1280) as u32,
                height: meta["height"].as_u64().unwrap_or(720) as u32,
                eye: point(&v["eye"]).unwrap_or_default(),
                yaw: f(&v["yaw"]),
                pitch: f(&v["pitch"]),
                fov_y: f(&v["fovY"]),
                hidden_layers: v["hiddenLayers"].as_u64().unwrap_or(0),
                hidden_parts: v["hiddenParts"]
                    .as_array()
                    .into_iter()
                    .flatten()
                    .map(|x| x.as_u64().unwrap_or(0) as u8)
                    .collect(),
                highlight_part: None,
                lamp: point(&v["lamp"]),
                glow: point(&v["glow"]),
                glow_across: f(&v["glowAcross"]),
                dark: v["dark"].as_bool().unwrap_or(false),
                hide_indoor: v["hideIndoor"].as_bool().unwrap_or(false),
                fog_start: f(&v["fog"][0]),
                fog_range: f(&v["fog"][1]),
                fog_most: f(&v["fog"][2]),
                ground_hides: v["groundHides"].as_bool().unwrap_or(false),
                shadows: false,
                ao_rays: 0,
                sample: 0,
                samples: 1,
                time: 1.3,
            };
            // Best of a few, once warm.
            let mut time = |p: &FrameParams, name: &str| -> Result<f32, String> {
                let mut best = f32::MAX;
                let mut last = None;
                for _ in 0..4 {
                    let fr = r.render(p)?;
                    best = best.min(fr.millis);
                    last = Some(fr);
                }
                if let Some(fr) = last {
                    write_png(&dir.join(format!("{id}-{i}-{name}.png")), &fr)?;
                }
                Ok(best)
            };
            let raster = time(&p, "raster")?;
            p.shadows = true;
            let rays = time(&p, "shadows")?;
            // At rest: the samples gathered, a few at a time as the app does.
            p.ao_rays = 1;
            let started = Instant::now();
            let mut rested = None;
            for from in (1..=REST).step_by(8) {
                p.sample = from;
                p.samples = 8;
                rested = Some(r.render(&p)?);
            }
            if let Some(fr) = rested {
                write_png(&dir.join(format!("{id}-{i}-gpu.png")), &fr)?;
            }
            let ao = started.elapsed().as_secs_f32() * 1000.0;
            println!(
                "{i:>3} {:>7.1}ms {raster:>7.1}ms {rays:>7.1}ms {ao:>7.1}ms  {}",
                f(&v["dartPaintMs"]),
                v["title"].as_str().unwrap_or("")
            );
        }
    }
    Ok(())
}

/// Writes [f] as a PNG, its pixels stored uncompressed: no crate needed
/// for what is only looked at.
fn write_png(path: &Path, f: &walk_gpu::Frame) -> Result<(), String> {
    fn crc(bytes: &[u8]) -> u32 {
        let mut c = !0u32;
        for &b in bytes {
            c ^= b as u32;
            for _ in 0..8 {
                c = (c >> 1) ^ (0xEDB8_8320 & (c & 1).wrapping_neg());
            }
        }
        !c
    }
    fn chunk(out: &mut Vec<u8>, kind: &[u8; 4], data: &[u8]) {
        out.extend_from_slice(&(data.len() as u32).to_be_bytes());
        let from = out.len();
        out.extend_from_slice(kind);
        out.extend_from_slice(data);
        let sum = crc(&out[from..]);
        out.extend_from_slice(&sum.to_be_bytes());
    }
    // Each row behind a filter byte of 0.
    let row = f.width as usize * 4;
    let mut raw = Vec::with_capacity((row + 1) * f.height as usize);
    for r in f.rgba.chunks(row) {
        raw.push(0);
        raw.extend_from_slice(r);
    }
    // A zlib stream of stored blocks, closed by the Adler-32 of the rows.
    let mut z = vec![0x78, 0x01];
    let mut blocks = raw.chunks(0xFFFF).peekable();
    while let Some(b) = blocks.next() {
        z.push(blocks.peek().is_none() as u8);
        z.extend_from_slice(&(b.len() as u16).to_le_bytes());
        z.extend_from_slice(&(!(b.len() as u16)).to_le_bytes());
        z.extend_from_slice(b);
    }
    let (mut a, mut b) = (1u32, 0u32);
    for &v in &raw {
        a = (a + v as u32) % 65521;
        b = (b + a) % 65521;
    }
    z.extend_from_slice(&(b << 16 | a).to_be_bytes());
    let mut out = b"\x89PNG\r\n\x1a\n".to_vec();
    let mut head = Vec::new();
    head.extend_from_slice(&f.width.to_be_bytes());
    head.extend_from_slice(&f.height.to_be_bytes());
    // Eight bits a channel, RGBA.
    head.extend_from_slice(&[8, 6, 0, 0, 0]);
    chunk(&mut out, b"IHDR", &head);
    chunk(&mut out, b"IDAT", &z);
    chunk(&mut out, b"IEND", &[]);
    std::fs::write(path, out).map_err(|e| e.to_string())
}
