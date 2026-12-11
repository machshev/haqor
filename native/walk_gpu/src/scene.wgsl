// The walkthrough's scene, drawn with a depth buffer: each pixel lit by the
// sun (or the lampstand indoors), hazed with distance, and, where the GPU
// traces rays, shadowed and darkened in its corners. Colours are worked in
// the same (sRGB) space as the Dart renderer's, so the two look alike.
//
// RT_BEGIN … RT_END marks what is kept only when the device traces rays; the
// host strips it otherwise, and swaps `RT_ON` for true or false.

struct Frame {
    // Camera basis: right, up, forward, and the eye.
    right: vec4f,
    up: vec4f,
    forward: vec4f,
    eye: vec4f,
    // x: focal x, y: focal y (both over the half-frame), z: near, w: frame height px.
    lens: vec4f,
    sun: vec4f,
    // xyz: the lamp; w: 1 if there is one.
    lamp: vec4f,
    // xyz: the glow; w: 1 if there is one.
    glow: vec4f,
    sky_top: vec4f,
    haze: vec4f,
    // x: fog start, y: fog range, z: fog most, w: dark (0/1).
    fog: vec4f,
    // x, y: hidden layers lo/hi; z: highlight part + 1 (0 none); w: hide indoor.
    hide: vec4u,
    // x: shadows on; y: AO rays; z: atlas width; w: atlas height.
    look: vec4u,
}

@group(0) @binding(0) var<uniform> frame: Frame;
@group(0) @binding(1) var<storage, read> hidden_parts: array<u32>;
@group(0) @binding(2) var atlas: texture_2d<f32>;
@group(0) @binding(3) var atlas_sampler: sampler;
// RT_BEGIN
@group(0) @binding(4) var scene_as: acceleration_structure;
// RT_END

const DOUBLE_SIDED: u32 = 1u;
const INDOOR: u32 = 2u;
const GROUND: u32 = 4u;
const EMISSIVE: u32 = 8u;
const TERRAIN: u32 = 16u;
const OVERLAY: u32 = 32u;

struct VertexIn {
    @location(0) pos: vec3f,
    @location(1) uv: vec2f,
    @location(2) normal: vec3f,
    @location(3) color: u32,
    @location(4) info: u32,
}

struct VertexOut {
    @builtin(position) @invariant clip: vec4f,
    @location(0) world: vec3f,
    @location(1) uv: vec2f,
    @location(2) @interpolate(flat) normal: vec3f,
    @location(3) @interpolate(flat) color: vec4f,
    @location(4) @interpolate(flat) info: u32,
}

fn part_of(info: u32) -> i32 {
    let p = info & 0xFFFFu;
    return select(i32(p), -1, p == 0xFFFFu);
}

fn layer_of(info: u32) -> u32 { return (info >> 16u) & 0xFFu; }
fn flags_of(info: u32) -> u32 { return info >> 24u; }

fn is_hidden(info: u32) -> bool {
    let layer = layer_of(info);
    let mask = select(frame.hide.x, frame.hide.y, layer >= 32u);
    if ((mask >> (layer & 31u)) & 1u) != 0u { return true; }
    let part = part_of(info);
    if part >= 0 && u32(part) < arrayLength(&hidden_parts) && hidden_parts[part] != 0u {
        return true;
    }
    return frame.hide.w != 0u && (flags_of(info) & INDOOR) != 0u;
}

fn unpack_argb(c: u32) -> vec4f {
    return vec4f(
        f32((c >> 16u) & 0xFFu),
        f32((c >> 8u) & 0xFFu),
        f32(c & 0xFFu),
        f32(c >> 24u),
    ) / 255.0;
}

@vertex
fn vs_scene(v: VertexIn) -> VertexOut {
    var out: VertexOut;
    out.world = v.pos;
    out.uv = v.uv;
    out.normal = v.normal;
    out.color = unpack_argb(v.color);
    out.info = v.info;
    if is_hidden(v.info) {
        // Every corner at one point: nothing drawn.
        out.clip = vec4f(0.0, 0.0, -1.0, 1.0);
        return out;
    }
    let d = v.pos - frame.eye.xyz;
    let x = dot(d, frame.right.xyz);
    let y = dot(d, frame.up.xyz);
    let z = dot(d, frame.forward.xyz);
    // Reversed, infinite depth: near / z, 1 at the near plane, 0 far off.
    var near = frame.lens.z;
    let flags = flags_of(v.info);
    // What lies on the land a hair nearer than it is, so it shows on it.
    if (flags & OVERLAY) != 0u {
        near *= 1.004;
    } else if (flags & GROUND) != 0u {
        near *= 1.0006;
    }
    out.clip = vec4f(x * frame.lens.x, y * frame.lens.y, near, z);
    return out;
}

// RT_BEGIN
// Whether anything shown lies between [start] and [dir] * [reach] beyond it.
// What is hidden, and the flames, are left out of what is traced.
fn blocked(start: vec3f, dir: vec3f, reach: f32) -> bool {
    var q: ray_query;
    rayQueryInitialize(
        &q,
        scene_as,
        RayDesc(RAY_FLAG_TERMINATE_ON_FIRST_HIT | RAY_FLAG_FORCE_OPAQUE, 0xFFu, 0.0, reach, start, dir),
    );
    rayQueryProceed(&q);
    return rayQueryGetCommittedIntersection(&q).kind != RAY_QUERY_INTERSECTION_NONE;
}

fn hash2(p: vec2f) -> f32 {
    // Interleaved gradient noise.
    return fract(52.9829189 * fract(dot(p, vec2f(0.06711056, 0.00583715))));
}

// How open to the sky the point is, 0…1, from a few short rays.
fn openness(p: vec3f, n: vec3f, pixel: vec2f, rays: u32) -> f32 {
    let t = normalize(select(cross(n, vec3f(0.0, 1.0, 0.0)), cross(n, vec3f(1.0, 0.0, 0.0)), abs(n.y) > 0.9));
    let b = cross(n, t);
    let r0 = hash2(pixel);
    let r1 = hash2(pixel.yx + vec2f(17.0, 43.0));
    var open = 0.0;
    for (var i = 0u; i < rays; i++) {
        // Cosine-weighted, the samples spread round evenly.
        let u = fract(r0 + (f32(i) + 0.5) / f32(rays));
        let a = 6.2831853 * fract(r1 + f32(i) * 0.618034);
        let s = sqrt(u);
        let dir = normalize(t * (s * cos(a)) + b * (s * sin(a)) + n * sqrt(1.0 - u));
        if !blocked(p, dir, 3.0) { open += 1.0; }
    }
    return open / f32(rays);
}
// RT_END

// Lays down depth alone, leaving out the backs of one-sided triangles as
// [fs_scene] does.
@fragment
fn fs_depth(in: VertexOut) {
    if dot(in.normal, frame.eye.xyz - in.world) < 0.0 && (flags_of(in.info) & DOUBLE_SIDED) == 0u {
        discard;
    }
}

@fragment
fn fs_scene(in: VertexOut) -> @location(0) vec4f {
    let flags = flags_of(in.info);
    let to_eye = frame.eye.xyz - in.world;
    let dist = length(to_eye);
    var n = in.normal;
    if dot(n, to_eye) < 0.0 {
        if (flags & DOUBLE_SIDED) == 0u { discard; }
        n = -n;
    }
    let dark = frame.fog.w != 0.0;
    let offset = n * (0.01 + dist * 0.0004);
    let at = in.world + offset;
    let rt = RT_ON && frame.look.x != 0u;

    var ambient_open = 1.0;
    // RT_BEGIN
    if RT_ON && frame.look.y != 0u && (flags & EMISSIVE) == 0u {
        ambient_open = openness(at, n, in.clip.xy, frame.look.y);
    }
    // RT_END

    var light: f32;
    if (flags & EMISSIVE) != 0u {
        light = 1.15;
    } else if frame.lamp.w != 0.0 && (flags & INDOOR) != 0u {
        let l = frame.lamp.xyz - in.world;
        let d2 = dot(l, l);
        let d = sqrt(d2);
        var lambert = max(0.0, dot(n, l) / d);
        // RT_BEGIN
        if rt && lambert > 0.0 && blocked(at, l / d, d - 0.3) { lambert = 0.0; }
        // RT_END
        light = 0.32 * ambient_open + 1.05 * (0.35 * ambient_open + 0.65 * lambert) / (1.0 + d2 * 0.006);
    } else {
        var lambert = max(0.0, dot(n, frame.sun.xyz));
        // RT_BEGIN
        if rt && lambert > 0.0 && blocked(at, frame.sun.xyz, 1e5) { lambert = 0.0; }
        // RT_END
        light = select(0.52 * ambient_open + 0.58 * lambert, 0.2 * ambient_open + 0.22 * lambert, dark);
        if frame.glow.w != 0.0 {
            let g = frame.glow.xyz - in.world;
            let d2 = dot(g, g);
            let towards = max(0.0, dot(n, g) / sqrt(d2));
            light += (0.25 + 0.9 * towards) / (1.0 + d2 * 0.00012);
        }
    }

    // In the Dart renderer's order: lit, highlighted and hazed, then laid
    // over the texture, which so keeps its colour in the haze.
    var c = min(in.color.rgb * light, vec3f(1.0));
    if frame.hide.z != 0u && part_of(in.info) == i32(frame.hide.z) - 1 {
        c = mix(c, vec3f(1.0, 0.788, 0.251), 0.38);
    }
    let fog = clamp((dist - frame.fog.x) / frame.fog.y, 0.0, frame.fog.z);
    c = mix(c, frame.haze.rgb, fog);
    if frame.look.z > 0u {
        let size = vec2f(f32(frame.look.z), f32(frame.look.w));
        c *= textureSample(atlas, atlas_sampler, in.uv / size).rgb;
    }
    return vec4f(c, 1.0);
}

struct SkyOut {
    @builtin(position) clip: vec4f,
    @location(0) t: f32,
}

@vertex
fn vs_sky(@builtin(vertex_index) i: u32) -> SkyOut {
    let p = vec2f(f32((i << 1u) & 2u), f32(i & 2u)) * 2.0 - 1.0;
    var out: SkyOut;
    out.clip = vec4f(p, 0.0, 1.0);
    out.t = (1.0 - p.y) * 0.5;
    return out;
}

@fragment
fn fs_sky(in: SkyOut) -> @location(0) vec4f {
    return vec4f(mix(frame.sky_top.rgb, frame.haze.rgb, clamp(in.t, 0.0, 1.0)), 1.0);
}
