//! Draws scenes exported by test/bench/walk_gpu_export.dart on the GPU, for
//! comparison with the Dart renderer's images and timings:
//!
//!   cargo run --release --example compare -- DIR ID...
//!
//! Writes DIR/ID-N-gpu.ppm (ray traced, where the GPU can) and
//! DIR/ID-N-raster.ppm (without), and prints the timings.

use std::path::Path;
use std::time::Instant;

use serde_json::Value;
use walk_gpu::{Atlas, FrameParams, MeshData, Renderer};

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
            "#", "dart", "raster", "rays", "rays+ao"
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
                dark: v["dark"].as_bool().unwrap_or(false),
                hide_indoor: v["hideIndoor"].as_bool().unwrap_or(false),
                fog_start: f(&v["fog"][0]),
                fog_range: f(&v["fog"][1]),
                fog_most: f(&v["fog"][2]),
                shadows: false,
                ao_rays: 0,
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
                    let mut out = format!("P6 {} {} 255\n", fr.width, fr.height).into_bytes();
                    for px in fr.rgba.chunks(4) {
                        out.extend_from_slice(&px[..3]);
                    }
                    std::fs::write(dir.join(format!("{id}-{i}-{name}.ppm")), out)
                        .map_err(|e| e.to_string())?;
                }
                Ok(best)
            };
            let raster = time(&p, "raster")?;
            p.shadows = true;
            let rays = time(&p, "shadows")?;
            p.ao_rays = 4;
            let ao = time(&p, "gpu")?;
            println!(
                "{i:>3} {:>7.1}ms {raster:>7.1}ms {rays:>7.1}ms {ao:>7.1}ms  {}",
                f(&v["dartPaintMs"]),
                v["title"].as_str().unwrap_or("")
            );
        }
    }
    Ok(())
}
