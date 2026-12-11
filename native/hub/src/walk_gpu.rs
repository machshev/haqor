//! The walkthroughs' GPU renderer, on a thread of its own: Dart sends the
//! scene, then asks for frames one at a time, each answered with its pixels.

use std::sync::mpsc;

use rinf::{DartSignal, DartSignalBinary, RustSignalBinary};
use walk_gpu::{Atlas, FrameParams, MeshData, Renderer};

use crate::signals::{GpuWalkFrame, GpuWalkFrameDone, GpuWalkLoad, GpuWalkMoved};

enum Job {
    Load(GpuWalkLoad, Vec<u8>),
    Moved(Vec<u8>),
    Frame(GpuWalkFrame),
}

pub async fn serve() {
    let (jobs, inbox) = mpsc::channel::<Job>();
    std::thread::spawn(move || render_loop(inbox));
    let load = GpuWalkLoad::get_dart_signal_receiver();
    let moved = GpuWalkMoved::get_dart_signal_receiver();
    let frame = GpuWalkFrame::get_dart_signal_receiver();
    let (j1, j2, j3) = (jobs.clone(), jobs.clone(), jobs);
    tokio_with_wasm::alias::spawn(async move {
        while let Some(p) = load.recv().await {
            let _ = j1.send(Job::Load(p.message, p.binary));
        }
    });
    tokio_with_wasm::alias::spawn(async move {
        while let Some(p) = moved.recv().await {
            let _ = j2.send(Job::Moved(p.binary));
        }
    });
    while let Some(p) = frame.recv().await {
        let _ = j3.send(Job::Frame(p.message));
    }
}

fn fail(error: String) {
    GpuWalkFrameDone {
        width: 0,
        height: 0,
        millis: 0.0,
        burning: false,
        ray_tracing: false,
        adapter: String::new(),
        error,
    }
    .send_signal_to_dart(Vec::new());
}

fn render_loop(inbox: mpsc::Receiver<Job>) {
    let mut renderer: Option<Renderer> = None;
    let mut open_error = None;
    while let Ok(job) = inbox.recv() {
        if renderer.is_none() && open_error.is_none() {
            match Renderer::new() {
                Ok(r) => renderer = Some(r),
                Err(e) => open_error = Some(e),
            }
        }
        let Some(r) = renderer.as_mut() else {
            if let Job::Frame(_) = job {
                fail(open_error.clone().unwrap_or_default());
            }
            continue;
        };
        let Job::Frame(mut f) = job else {
            apply(r, job);
            continue;
        };
        // Only the latest frame asked for matters; what came with it is
        // applied first.
        while let Ok(next) = inbox.try_recv() {
            match next {
                Job::Frame(n) => f = n,
                other => apply(r, other),
            }
        }
        match r.render(&params(&f)) {
            Ok(frame) => GpuWalkFrameDone {
                width: frame.width,
                height: frame.height,
                millis: frame.millis as f64,
                burning: frame.burning,
                ray_tracing: r.ray_tracing(),
                adapter: r.adapter_name().to_string(),
                error: String::new(),
            }
            .send_signal_to_dart(frame.rgba),
            Err(e) => fail(e),
        }
    }
}

/// Takes a scene or moves its pieces.
fn apply(r: &mut Renderer, job: Job) {
    let result = match job {
        Job::Load(head, binary) => load(r, &head, &binary),
        Job::Moved(binary) => {
            let floats = f32s(&binary);
            let n = floats.len() / 12;
            r.update_moving(&floats[..n * 9], &floats[n * 9..n * 12])
        }
        Job::Frame(_) => Ok(()),
    };
    if let Err(e) = result {
        fail(e);
    }
}

fn params(f: &GpuWalkFrame) -> FrameParams {
    FrameParams {
        width: f.width,
        height: f.height,
        eye: [f.eye_x as f32, f.eye_y as f32, f.eye_z as f32],
        yaw: f.yaw as f32,
        pitch: f.pitch as f32,
        fov_y: f.fov_y as f32,
        hidden_layers: f.hidden_layers_lo as u64 | (f.hidden_layers_hi as u64) << 32,
        hidden_parts: f.hidden_parts.clone(),
        highlight_part: u16::try_from(f.highlight_part).ok(),
        lamp: f
            .has_lamp
            .then_some([f.lamp_x as f32, f.lamp_y as f32, f.lamp_z as f32]),
        glow: f
            .has_glow
            .then_some([f.glow_x as f32, f.glow_y as f32, f.glow_z as f32]),
        glow_across: f.glow_across as f32,
        dark: f.dark,
        hide_indoor: f.hide_indoor,
        ground_hides: f.ground_hides,
        fog_start: f.fog_start as f32,
        fog_range: f.fog_range as f32,
        fog_most: f.fog_most as f32,
        shadows: f.shadows,
        ao_rays: f.ao_rays,
        sample: f.sample,
        samples: f.samples,
        time: f.time as f32,
    }
}

fn f32s(b: &[u8]) -> Vec<f32> {
    b.as_chunks::<4>()
        .0
        .iter()
        .map(|c| f32::from_le_bytes(*c))
        .collect()
}

/// Reads the mesh and atlas laid out as [`GpuWalkLoad`] describes.
fn load(r: &mut Renderer, head: &GpuWalkLoad, b: &[u8]) -> Result<(), String> {
    let n = head.triangles as usize;
    let mut at = 0usize;
    let mut take = |len: usize| -> Result<&[u8], String> {
        let s = b.get(at..at + len).ok_or("scene data cut short")?;
        at += len;
        Ok(s)
    };
    let positions = f32s(take(n * 36)?);
    let uvs = f32s(take(n * 24)?);
    let normals = f32s(take(n * 12)?);
    let colors = take(n * 4)?
        .as_chunks::<4>()
        .0
        .iter()
        .map(|c| u32::from_le_bytes(*c))
        .collect();
    let parts = take(n * 2)?
        .as_chunks::<2>()
        .0
        .iter()
        .map(|c| i16::from_le_bytes(*c))
        .collect();
    let layers = take(n)?.to_vec();
    let flags = take(n)?.to_vec();
    let motions = take(n)?.to_vec();
    let atlas_len = (head.atlas_width * head.atlas_height * 4) as usize;
    let atlas = if atlas_len > 0 {
        Some(Atlas {
            width: head.atlas_width,
            height: head.atlas_height,
            rgba: take(atlas_len)?.to_vec(),
        })
    } else {
        None
    };
    let mesh = MeshData {
        positions,
        uvs,
        normals,
        colors,
        parts,
        layers,
        flags,
        motions,
        flame_cell: (head.flame_cell_x >= 0)
            .then_some([head.flame_cell_x as f32, head.flame_cell_y as f32]),
        glow_cell: (head.glow_cell_x >= 0)
            .then_some([head.glow_cell_x as f32, head.glow_cell_y as f32]),
        cloud_cell: (head.cloud_cell_x >= 0)
            .then_some([head.cloud_cell_x as f32, head.cloud_cell_y as f32]),
        water_cell: (head.water_cell_x >= 0)
            .then_some([head.water_cell_x as f32, head.water_cell_y as f32]),
    };
    r.load(&mesh, atlas.as_ref())
}
