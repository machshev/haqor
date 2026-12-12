// The walkthrough's scene, drawn with a depth buffer and lit per pixel in
// linear light, to be toned for the screen afterwards (post.wgsl): the sun
// or the moon, the sky, and every flame of the scene as a light of its own;
// gold and bronze gleaming with them; haze, and by night the glow of the
// fires in it. Where the GPU traces rays the lights are shadowed, and, as
// the view is drawn again and again at rest, their shadows soften and the
// corners darken. Cloud and water are laid over the rest and seen through.
//
// The host supplies blocked() from either hardware ray queries or the BVH.

const HIGHLIGHT_STRENGTH: f32 = 0.10;
const MAX_LIGHTS: u32 = 16u;

struct Light {
    // xyz: where; w: how far across the flame is.
    at: vec4f,
    // rgb: its strength; w: 1 if it burns indoors, 2 if it lights all alike:
    // a great fire, which lights what stands within it from every side.
    power: vec4f,
}

struct Frame {
    // Camera basis: right, up, forward, and the eye.
    right: vec4f,
    up: vec4f,
    forward: vec4f,
    eye: vec4f,
    // x: focal x, y: focal y (both over the half-frame), z: near, w: frame height px.
    lens: vec4f,
    // xy: this sample's shift within the pixel, in clip space; z: which
    // sample of the view this is, 0 the first; w: the triangles in all.
    jitter: vec4f,
    // xy: where the flames' cell of the atlas begins, in pixels; z: 1 if
    // there is one; w: the time, in seconds, for the flames to move by.
    flame: vec4f,
    // xy: where the cell begins that marks a lamp's glow in a window; z: 1
    // if there is one.
    glow: vec4f,
    // xy: where the cell begins that marks a puff of cloud; zw: the cell
    // that marks water. Less than nothing where there is none.
    sheer: vec4f,
    // xyz: toward the sun, or by night the moon; w: its breadth, radians.
    sun: vec4f,
    sun_light: vec4f,
    // The sky's light on what faces up, and the earth's on what faces down.
    sky_light: vec4f,
    earth_light: vec4f,
    // What lights the house within, besides its lamps.
    indoor_light: vec4f,
    sky_top: vec4f,
    haze: vec4f,
    // x: fog start, y: fog range, z: fog most, w: dark (0/1).
    fog: vec4f,
    // rgb: the highlight; w: how much the flames' glow hangs in the air.
    highlight: vec4f,
    // x, y: hidden layers lo/hi; z: highlight part + 1 (0 none); w: hide indoor.
    hide: vec4u,
    // x: shadows on; y: AO rays; z: atlas width; w: atlas height.
    look: vec4u,
    // x: lights; y: 1 if the eye is within the house.
    count: vec4u,
    lights: array<Light, MAX_LIGHTS>,
}

@group(0) @binding(0) var<uniform> frame: Frame;
@group(0) @binding(1) var<storage, read> hidden_parts: array<u32>;
@group(0) @binding(2) var atlas: texture_2d<f32>;
@group(0) @binding(3) var atlas_sampler: sampler;

const DOUBLE_SIDED: u32 = 1u;
const INDOOR: u32 = 2u;
const GROUND: u32 = 4u;
const EMISSIVE: u32 = 8u;
const TERRAIN: u32 = 16u;
const OVERLAY: u32 = 32u;
const SUNK: u32 = 64u;
const METAL: u32 = 128u;

// A cell of the atlas, in pixels: as `atlasCell` in scene.dart.
const CELL: f32 = 256.0;
const PI: f32 = 3.14159265;
// The least light worth reckoning: past where a flame gives this, it is left out.
const FAINT: f32 = 0.02;
// The least light whose shadow is traced while the view moves.
const GLIMMER: f32 = 0.04;

struct VertexIn {
    @builtin(vertex_index) index: u32,
    @location(0) pos: vec3f,
    @location(1) uv: vec2f,
    @location(2) normal: vec3f,
    @location(3) color: u32,
    @location(4) info: u32,
}

struct VertexOut {
    @builtin(position) @invariant clip: vec4f,
    // Within the triangle even at its edge, where the pixel's middle is not:
    // rays set out from here.
    @location(0) @interpolate(perspective, centroid) world: vec3f,
    @location(1) uv: vec2f,
    @location(2) @interpolate(flat) normal: vec3f,
    @location(3) @interpolate(flat) color: vec3f,
    @location(4) @interpolate(flat) info: u32,
    // How thick a puff of cloud is, or how deep in colour the water.
    @location(5) @interpolate(flat) alpha: f32,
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

// A colour as the screen has it, to linear light.
fn to_linear(c: vec3f) -> vec3f { return pow(c, vec3f(2.2)); }

fn unpack_rgb(c: u32) -> vec3f {
    return vec3f(
        f32((c >> 16u) & 0xFFu),
        f32((c >> 8u) & 0xFFu),
        f32(c & 0xFFu),
    ) / 255.0;
}

// Whether a triangle with this corner is a tongue of flame: emissive, and
// textured from the flames' cell, where its corners carry, in place of a
// texture's, how tall the tongue is (x, as a part of FLAME_MOST cubits) and
// how far up it the corner is (y, 0 at the root to 1 at the tip).
fn is_flame(info: u32, uv: vec2f) -> bool {
    return (flags_of(info) & EMISSIVE) != 0u && frame.flame.z != 0.0
        && all(floor(uv / CELL) * CELL == frame.flame.xy);
}

const FLAME_MOST: f32 = 8.0;

// x: the tongue's height in cubits; y: how far up it, 0…1.
fn flame_at(uv: vec2f) -> vec2f {
    let local = clamp((uv - frame.flame.xy - 3.0) / (CELL - 6.0), vec2f(0.0), vec2f(1.0));
    return vec2f(max(local.x * FLAME_MOST, 0.05), local.y);
}

@vertex
fn vs_scene(v: VertexIn) -> VertexOut {
    var out: VertexOut;
    var pos = v.pos;
    if is_flame(v.info, v.uv) {
        // The tongue sways and licks upward, the more the nearer its tip;
        // its root stays on the hearth.
        let f = flame_at(v.uv);
        let t = frame.flame.w;
        let sway = drift(vec3f(pos.x * 0.6, pos.y * 0.9 - t * 2.2, pos.z * 0.6) / sqrt(f.x) + t * 0.7);
        let reach = f.x * f.y * f.y;
        pos += vec3f(sway.x * 0.2, sway.y * 0.12, sway.z * 0.2) * reach;
    }
    out.world = pos;
    out.uv = v.uv;
    out.normal = v.normal;
    out.color = to_linear(unpack_rgb(v.color));
    out.alpha = f32(v.color >> 24u) / 255.0;
    out.info = v.info;
    if is_hidden(v.info) {
        // Every corner at one point: nothing drawn.
        out.clip = vec4f(0.0, 0.0, -1.0, 1.0);
        return out;
    }
    let d = pos - frame.eye.xyz;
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
    } else if (flags & TERRAIN) == 0u {
        // And what is laid flat against something built before it, as a
        // door on its wall, a hair nearer too: the later the nearer, as
        // the painter had it.
        near *= 1.0 + 1.5e-4 * f32(v.index / 3u) / frame.jitter.w;
    }
    out.clip = vec4f(
        x * frame.lens.x + frame.jitter.x * z,
        y * frame.lens.y + frame.jitter.y * z,
        near,
        z,
    );
    return out;
}

// A number in 0…1 for this pixel, sample and [salt].
fn rand(pixel: vec2f, salt: u32) -> f32 {
    var h = u32(pixel.x) * 1973u + u32(pixel.y) * 9277u + u32(frame.jitter.z) * 26699u + salt * 4513u;
    h = (h ^ 61u) ^ (h >> 16u);
    h *= 9u;
    h ^= h >> 4u;
    h *= 0x27d4eb2du;
    h ^= h >> 15u;
    return f32(h & 0xFFFFFFu) / 16777216.0;
}

// How open to the sky the point is, 0…1, from a few short rays.
fn openness(p: vec3f, n: vec3f, pixel: vec2f, rays: u32, mask: u32) -> f32 {
    let t = normalize(select(cross(n, vec3f(0.0, 1.0, 0.0)), cross(n, vec3f(1.0, 0.0, 0.0)), abs(n.y) > 0.9));
    let b = cross(n, t);
    var open = 0.0;
    for (var i = 0u; i < rays; i++) {
        // Cosine-weighted.
        let u = rand(pixel, 11u + i * 2u);
        let a = 2.0 * PI * rand(pixel, 12u + i * 2u);
        let s = sqrt(u);
        let dir = normalize(t * (s * cos(a)) + b * (s * sin(a)) + n * sqrt(1.0 - u));
        if !blocked(p, dir, 4.0, mask) { open += 1.0; }
    }
    return open / f32(rays);
}

// The sky toward [dir]: haze at the horizon deepening upward; by day the
// sun's glare, by night the moon and the stars.
fn sky(dir: vec3f) -> vec3f {
    let dark = frame.fog.w != 0.0;
    let up = max(dir.y, 0.0);
    var c = mix(frame.haze.rgb, frame.sky_top.rgb, 1.0 - pow(1.0 - up, 5.0));
    let toward = dot(dir, frame.sun.xyz);
    if dark {
        // The moon: a disc, and its light about it.
        c += vec3f(0.75, 0.8, 0.9) * smoothstep(0.99975, 0.99985, toward);
        c += vec3f(0.05, 0.06, 0.09) * pow(max(toward, 0.0), 180.0);
        // Stars: one, perhaps, in each cell of a fine grid on the sphere.
        let p = dir * 140.0;
        let cell = floor(p);
        let h = fract(sin(dot(cell, vec3f(127.1, 311.7, 74.7))) * 43758.5453);
        if h > 0.9 {
            let at = cell + 0.3 + 0.4 * fract(vec3f(h * 17.3, h * 71.9, h * 139.7));
            let near = 1.0 - smoothstep(0.0, 0.35, length(p - at));
            let bright = pow(fract(h * 913.7), 6.0) * 3.0 + 0.15;
            c += vec3f(0.85, 0.9, 1.0) * near * near * bright * smoothstep(0.02, 0.2, dir.y);
        }
    } else {
        c += vec3f(1.0, 0.9, 0.7) * (40.0 * smoothstep(0.99985, 0.9999, toward)
            + 0.35 * pow(max(toward, 0.0), 300.0)
            + 0.12 * pow(max(toward, 0.0), 12.0));
    }
    return c;
}

// The light of the flames hanging in the air between the eye and what is
// seen [reach] off along [dir].
fn glow(dir: vec3f, reach: f32) -> vec3f {
    var c = vec3f(0.0);
    if frame.highlight.w == 0.0 { return c; }
    let inside = frame.count.y != 0u;
    for (var i = 0u; i < frame.count.x; i++) {
        let l = frame.lights[i];
        if (l.power.w == 1.0) != inside && l.power.w != 2.0 { continue; }
        let to = l.at.xyz - frame.eye.xyz;
        let along = dot(to, dir);
        let h = sqrt(max(dot(to, to) - along * along, 0.0) + l.at.w * l.at.w + 0.25);
        // 1 / distance² from the light, summed along the ray.
        c += l.power.rgb * (atan((reach - along) / h) + atan(along / h)) / h;
    }
    return c * frame.highlight.w;
}

// A tongue of flame: no surface but a glow, laid over what is behind it
// and over the tongue's other shells, brightest and palest at its root and
// its heart, breaking into licks toward the tip as the heat rises through
// it, and fading out at its edge.
@fragment
fn fs_flame(in: VertexOut) -> @location(0) vec4f {
    let to_eye = frame.eye.xyz - in.world;
    let dist = length(to_eye);
    let v = to_eye / dist;
    if frame.glow.z != 0.0 && all(floor(in.uv / CELL) * CELL == frame.glow.xy) {
        // A lamp's glow: brightest at the middle of what it is laid on,
        // dying away to nothing at its edge.
        let d = length((in.uv - frame.glow.xy) / CELL - 0.5) * 2.0;
        var g = in.color * (exp(-d * d * 5.0) * 0.4 + exp(-d * d * 60.0) * 1.3);
        g *= 1.0 - smoothstep(0.75, 1.0, d);
        g *= 1.0 - clamp((dist - frame.fog.x) / frame.fog.y, 0.0, frame.fog.z);
        return vec4f(g, 1.0);
    }
    let f = flame_at(in.uv);
    let t = frame.flame.w;
    // The heat rising: two grains of it, the finer the faster.
    let rise = vec3f(0.0, t * (0.9 + 1.4 * sqrt(f.x)), 0.0);
    let p = (in.world - rise) * (2.4 / f.x);
    let churn = 0.6 * drift(p).x + 0.4 * drift(p * 2.7 + 9.0 - rise * 0.8).y;
    // Full toward the eye, thin where the tongue turns away at its edge.
    let face = smoothstep(0.0, 0.75, abs(dot(normalize(in.normal), v)));
    // The inner shells are drawn paler: the hotter.
    let shell = dot(in.color, vec3f(0.3, 0.6, 0.1));
    var heat = (1.0 - f.y) * 0.9 + shell * 0.5 + churn * (0.35 + 0.9 * f.y);
    heat *= face * (1.0 - smoothstep(0.8, 1.0, f.y));
    let bright = smoothstep(0.08, 0.7, heat);
    // Its own colour, paling toward white where it is hottest.
    var c = mix(in.color, vec3f(1.0, 0.9, 0.62), smoothstep(0.8, 1.5, heat)) * bright * 2.6;
    c *= 1.0 - clamp((dist - frame.fog.x) / frame.fog.y, 0.0, frame.fog.z);
    return vec4f(clamp(c, vec3f(0.0), vec3f(64.0)), 1.0);
}

// Lays down depth alone, leaving out the backs of one-sided triangles as
// [fs_scene] does.
@fragment
fn fs_depth(in: VertexOut) {
    if dot(in.normal, frame.eye.xyz - in.world) < 0.0 && (flags_of(in.info) & DOUBLE_SIDED) == 0u {
        discard;
    }
}

// Three numbers in -1…1 that change smoothly from place to place.
fn drift(p: vec3f) -> vec3f {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    var sum = vec3f(0.0);
    for (var k = 0u; k < 8u; k++) {
        let o = vec3f(f32(k & 1u), f32((k >> 1u) & 1u), f32(k >> 2u));
        let c = i + o;
        let h = fract(sin(vec3f(
            dot(c, vec3f(127.1, 311.7, 74.7)),
            dot(c, vec3f(269.5, 183.3, 246.1)),
            dot(c, vec3f(113.5, 271.9, 124.6)),
        )) * 43758.5453);
        let w = mix(1.0 - u, u, o);
        sum += (h * 2.0 - 1.0) * w.x * w.y * w.z;
    }
    return sum;
}

// How far within a great fire something [d] from its middle stands: 1 at
// its heart, 0 outside it and for every lesser flame.
fn within_fire(light: Light, d: f32) -> f32 {
    if light.power.w != 2.0 { return 0.0; }
    let r = light.at.w * 0.5;
    return 1.0 - smoothstep(0.7 * r, 1.3 * r, d);
}

// What part of [light]'s strength reaches [d2], the square of how far off:
// fading to nothing where it would hardly show, and within a great fire
// no more than at its edge.
fn reach_of(light: Light, d2: f32) -> f32 {
    var off = d2;
    if light.power.w == 2.0 { off = max(d2, 0.25 * light.at.w * light.at.w); }
    return max(1.0 / (off + 1.0) - FAINT / light.power.r, 0.0);
}

// The bright part of what light from [l] (unit) of [radiance] a metal of
// [f0] facing [n] throws to the eye along [v].
fn gleam(n: vec3f, v: vec3f, l: vec3f, f0: vec3f, rough: f32, radiance: vec3f) -> vec3f {
    let nl = dot(n, l);
    if nl <= 0.0 { return vec3f(0.0); }
    let nv = max(dot(n, v), 1e-3);
    let h = normalize(l + v);
    let nh = max(dot(n, h), 0.0);
    let a = rough * rough;
    let a2 = a * a;
    let d = nh * nh * (a2 - 1.0) + 1.0;
    let ggx = a2 / (PI * d * d);
    let vis = 0.5 / (nl * (nv * (1.0 - a) + a) + nv * (nl * (1.0 - a) + a));
    let f = f0 + (1.0 - f0) * pow(clamp(1.0 - dot(v, h), 0.0, 1.0), 5.0);
    return radiance * f * (ggx * vis * nl);
}

@fragment
fn fs_scene(in: VertexOut) -> @location(0) vec4f {
    let dx = dpdx(in.uv);
    let dy = dpdy(in.uv);
    // Fixed ground scale on broad terrain faces. Take gradients before
    // mirroring the tile so the mip level stays continuous across folds.
    let ground_uv = in.world.xz / 24.0;
    let gx = dpdx(ground_uv) * (CELL * 0.84);
    let gy = dpdy(ground_uv) * (CELL * 0.84);
    let flags = flags_of(in.info);
    let to_eye = frame.eye.xyz - in.world;
    let dist = length(to_eye);
    let v = to_eye / dist;
    var n = in.normal;
    if dot(n, to_eye) < 0.0 {
        if (flags & DOUBLE_SIDED) == 0u { discard; }
        n = -n;
    }
    let dark = frame.fog.w != 0.0;
    let inside = frame.count.y != 0u;
    // Within the house, with the eye there too, the sun and sky do not reach.
    let indoor = inside && (flags & INDOOR) != 0u;
    let metal = (flags & METAL) != 0u;
    let at = in.world + n * (0.01 + dist * 0.0004);
    let rt = frame.look.x != 0u;
    // What is sunk into the land is not shadowed by the land over it.
    let mask = select(0xFFu, 1u, (flags & SUNK) != 0u);
    let soft = frame.jitter.z > 0.0;

    // The triangle's own colour is lit and hazed; its texture is laid over
    // that, and so keeps its colour in the haze, as the Dart renderer has it.
    let albedo = in.color;
    var texel = vec3f(1.0);
    if frame.look.z > 0u {
        // Kept within the triangle's cell of the atlas, however small the
        // mipmap it is read from.
        let lod = clamp(0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-8)), 0.0, 5.0);
        let cell = floor(in.uv / CELL) * CELL;
        let margin = 0.5 * exp2(ceil(lod));
        let uv = clamp(in.uv, cell + margin, cell + CELL - margin);
        let size = vec2f(f32(frame.look.z), f32(frame.look.w));
        texel = textureSampleGrad(atlas, atlas_sampler, uv / size, dx / size, dy / size).rgb;
        if (flags & TERRAIN) != 0u {
            let footprint = max(dot(gx, gx), dot(gy, gy));
            let stretch = footprint / max(1e-6, max(dot(dx, dx), dot(dy, dy)));
            let amount = smoothstep(4.0, 64.0, stretch) * (1.0 - smoothstep(16.0, 256.0, footprint));
            if amount > 0.0 {
                let tile = abs(fract(ground_uv * 0.5) * 2.0 - 1.0);
                let detail_uv = cell + CELL * (0.08 + 0.84 * tile);
                let detail = textureSampleGrad(atlas, atlas_sampler, detail_uv / size, gx / size, gy / size).rgb;
                texel = mix(texel, detail, amount * 0.72);
            }
        }
    }

    var c: vec3f;
    if (flags & EMISSIVE) != 0u {
        c = albedo * 3.5;
    } else {
        var open = 1.0;
        if frame.look.y != 0u {
            open = openness(at, n, in.clip.xy, frame.look.y, mask);
        }
        let rough = 0.3;
        // Beaten metal is nowhere quite flat: its face leans a little this
        // way and that, plate by plate and dint by dint, and so glints.
        if metal {
            n = normalize(n + 0.022 * drift(in.world * 2.3) + 0.03 * drift(in.world * 9.0));
        }
        var diffuse: vec3f;
        var shine = vec3f(0.0);
        let mirrored = reflect(-v, n);
        if indoor {
            diffuse = frame.indoor_light.rgb * open;
            if metal { shine = frame.indoor_light.rgb * albedo * open * 1.5; }
        } else {
            diffuse = mix(frame.earth_light.rgb, frame.sky_light.rgb, n.y * 0.5 + 0.5) * open;
            var sun = frame.sun.xyz;
            if soft {
                // Somewhere on the sun's disc.
                let a = 2.0 * PI * rand(in.clip.xy, 1u);
                let r = frame.sun.w * sqrt(rand(in.clip.xy, 2u));
                let t = normalize(cross(sun, vec3f(0.0, 0.0, 1.0)));
                sun = normalize(sun + (t * cos(a) + cross(sun, t) * sin(a)) * r);
            }
            var lit = max(0.0, dot(n, sun));
            if rt && lit > 0.0 && blocked(at, sun, 1e5, mask) { lit = 0.0; }
            if lit > 0.0 {
                diffuse += frame.sun_light.rgb * lit;
                if metal { shine += gleam(n, v, sun, albedo, rough, frame.sun_light.rgb * PI); }
            }
            if metal {
                // And what it mirrors, blurred as beaten metal mirrors: the
                // horizon's haze, the deep of the sky above it, the earth
                // beneath; or whatever stands in the way, taken to be as
                // bright as the earth is.
                let fresnel = albedo + (1.0 - albedo) * pow(clamp(1.0 - dot(n, v), 0.0, 1.0), 5.0);
                let above = mix(frame.haze.rgb, frame.sky_top.rgb, smoothstep(0.0, 1.0, mirrored.y));
                let earth = frame.haze.rgb * 0.6;
                var mirror = mix(earth, above, smoothstep(-0.3, 0.15, mirrored.y));
                if rt && soft && blocked(at, mirrored, 200.0, mask) { mirror = earth; }
                shine += mirror * fresnel * open * 0.55;
            }
        }
        for (var i = 0u; i < frame.count.x; i++) {
            let light = frame.lights[i];
            // Where no rays are traced, the lamps within light what is
            // within, and the fires without what is without.
            if !rt && light.power.w != 2.0 && (light.power.w == 1.0) != ((flags & INDOOR) != 0u) {
                continue;
            }
            var flame = light.at.xyz;
            if soft {
                // Somewhere in the flame; or about the heart of a great fire.
                flame += min(light.at.w, 2.5) * (vec3f(
                    rand(in.clip.xy, 3u + i * 3u),
                    rand(in.clip.xy, 4u + i * 3u),
                    rand(in.clip.xy, 5u + i * 3u),
                ) - 0.5);
            }
            let l = flame - in.world;
            let d2 = dot(l, l);
            let d = sqrt(d2);
            let within = within_fire(light, d);
            // Fading to nothing where it would hardly show.
            var power = light.power.rgb * reach_of(light, d2);
            // Within a great fire its light comes from every side, though
            // most from its heart.
            let toward = dot(n, l) / d;
            let facing = mix(toward, 0.775 + 0.225 * toward, within);
            if facing <= 0.0 || power.r <= 0.0 { continue; }
            // Where they are, each light casts its shadow; but while the
            // view moves, only where its light is more than a glimmer, the
            // shadow fading out toward where it is no more than that.
            let shadowed = select(smoothstep(GLIMMER, 3.0 * GLIMMER, power.r * facing), 1.0, soft);
            if rt && shadowed > 0.0 && blocked(at, l / d, max(d - 0.2 - light.at.w, 0.0), mask) {
                power *= 1.0 - shadowed;
            }
            diffuse += power * facing;
            if metal {
                // Within a great fire the metal mirrors it wherever it looks.
                let whence = normalize(mix(l / d, mirrored, within));
                shine += gleam(n, v, whence, albedo, mix(rough, 0.7, within), power * PI);
            }
        }
        // Metal keeps little of the light for its own colour, and throws
        // the rest back.
        c = albedo * diffuse * select(1.0, 0.35, metal) + shine;
    }

    if frame.hide.z != 0u && part_of(in.info) == i32(frame.hide.z) - 1 {
        c = mix(c, frame.highlight.rgb, HIGHLIGHT_STRENGTH);
    }
    let fog = clamp((dist - frame.fog.x) / frame.fog.y, 0.0, frame.fog.z);
    // Hazed as the eye sees it, not as the light adds: a far hill pales
    // evenly, and is not lost in the haze at once.
    let as_seen = vec3f(1.0 / 2.2);
    c = pow(mix(pow(c, as_seen), pow(frame.haze.rgb, as_seen), fog), vec3f(2.2));
    c *= texel;
    c += glow(-v, dist);
    // Never less than nothing nor past all measure: one such sample would
    // blot its pixel in the mean of a view at rest.
    return vec4f(clamp(c, vec3f(0.0), vec3f(64.0)), 1.0);
}

fn in_cell(uv: vec2f, cell: vec2f) -> bool {
    return all(floor(uv / CELL) * CELL == cell);
}

// What a corner carries in place of a texture's place, 0…1 each way.
fn carried(uv: vec2f, cell: vec2f) -> vec2f {
    return clamp((uv - cell - 3.0) / (CELL - 6.0), vec2f(0.0), vec2f(1.0));
}

// A number in 0…1 that billows from place to place, as cloud does.
fn billow(p: vec3f) -> f32 {
    return clamp(0.5 + 0.8 * (0.65 * drift(p).x + 0.35 * drift(p * 2.6 + 17.0).y), 0.0, 1.0);
}

// As `cloudSpread` in scene.dart.
const CLOUD_SPREAD: f32 = 2.0;
// As `waterMost` in scene.dart: the deepest water a corner can tell of.
const WATER_MOST: f32 = 4.0;

// The light on cloud or water facing [n] at [world], from the sky, the sun
// or moon, and the fires: cloud passes light on through itself, so it is
// lit a little even where it faces away, by as much as [through].
fn sheer_light(world: vec3f, n: vec3f, through: f32) -> vec3f {
    var light = mix(frame.earth_light.rgb, frame.sky_light.rgb, n.y * 0.5 + 0.5);
    let toward = dot(n, frame.sun.xyz);
    light += frame.sun_light.rgb * mix(max(toward, 0.0), 0.5 + 0.5 * toward, through);
    for (var i = 0u; i < frame.count.x; i++) {
        let l = frame.lights[i];
        if l.power.w == 1.0 { continue; }
        let to = l.at.xyz - world;
        let d2 = dot(to, to);
        let d = sqrt(d2);
        let facing = dot(n, to) / d;
        let lit = mix(mix(max(facing, 0.0), 0.5 + 0.5 * facing, through), 1.0, within_fire(l, d));
        light += l.power.rgb * reach_of(l, d2) * lit;
    }
    return light;
}

// A puff of cloud: no surface but a thickness, greatest through its middle
// and nothing at its edge, torn there into wisps that drift. A triangle of
// it carries at each corner, in place of a texture's place, how the puff's
// round face leans there from the triangle's flat one. Drawn glowing, it is
// fire in the cloud, infolding itself.
fn cloud(in: VertexOut, v: vec3f, dist: f32) -> vec4f {
    let flat_n = normalize(in.normal);
    if dot(flat_n, v) < 0.0 { discard; }
    let upright = abs(flat_n.y) > 0.9999;
    let t = normalize(cross(flat_n, select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), upright)));
    let lean = (carried(in.uv, frame.sheer.xy) - 0.5) * CLOUD_SPREAD;
    let n = normalize(flat_n + t * lean.x + cross(flat_n, t) * lean.y);
    // The way through a ball is as long as its face is square to the eye.
    let mu = dot(n, v);
    if mu <= 0.0 { discard; }
    let time = frame.flame.w;
    let glowing = (flags_of(in.info) & EMISSIVE) != 0u;
    let p = in.world * 0.3 - vec3f(0.0, time * 0.1, 0.0);
    let wisp = billow(p);
    let full = smoothstep(0.0, 0.45, mu - (1.0 - wisp) * 0.6);
    let most = -log(1.0 - min(in.alpha, 0.97));
    var cover = 1.0 - exp(-most * 2.4 * full * mu);
    var c: vec3f;
    var covers = cover;
    if glowing {
        // Fire: torn into tongues that are drawn out upward and rise,
        // brightest and palest where the heat churns up through them,
        // red where it is spent; it hides little of what is behind.
        let q = vec3f(in.world.x, in.world.y * 0.5, in.world.z) * 0.42 - vec3f(0.0, time * 0.55, 0.0);
        let tongue = billow(q);
        let lick = billow(q * 2.3 + vec3f(31.0, -time * 0.4, 7.0));
        // No puff of it shows as one: it thins away long before its edge,
        // and burns as the fire about it does, whichever puff that is of.
        cover = (1.0 - exp(-most * 1.8 * mu * mu * mu)) * smoothstep(0.22, 0.7, tongue);
        let heat = 0.12 + 1.35 * tongue * (0.4 + 0.6 * lick);
        c = mix(vec3f(0.9, 0.12, 0.01), in.color, smoothstep(0.2, 0.62, heat));
        c = mix(c, vec3f(1.0, 0.86, 0.55), smoothstep(0.8, 1.3, heat)) * (0.3 + 3.4 * heat * heat);
        covers = cover * 0.4;
    } else {
        // Lit as cloud is, the light going on through it, and brighter
        // in its billows than in the hollows between.
        c = in.color * sheer_light(in.world, n, 0.75) * (0.62 + 0.5 * wisp);
    }
    if frame.hide.z != 0u && part_of(in.info) == i32(frame.hide.z) - 1 {
        c = mix(c, frame.highlight.rgb, HIGHLIGHT_STRENGTH);
    }
    let fog = clamp((dist - frame.fog.x) / frame.fog.y, 0.0, frame.fog.z);
    c = mix(c, frame.haze.rgb, fog);
    return vec4f(clamp(c, vec3f(0.0), vec3f(64.0)) * cover, covers);
}

// Water: its own colour deepening as it deepens, clear at its edge where
// the bed shows through; its face rippling, and mirroring the sky and the
// fires the more the flatter it is looked along. A triangle of it carries
// at each corner, in place of a texture's place, how deep the water is
// there (x, as a part of WATER_MOST cubits).
fn water(in: VertexOut, v: vec3f, dist: f32) -> vec4f {
    let depth = carried(in.uv, frame.sheer.zw).x * WATER_MOST;
    let time = frame.flame.w;
    // Ripples, running with the stream; stilled far off, where they would
    // only glitter.
    let q = vec3f(in.world.x * 0.8 - time * 0.3, time * 0.45, in.world.z * 0.8);
    let calm = 1.0 / (1.0 + dist * 0.02);
    let ripple = (drift(q) * 0.11 + drift(q * 3.3 + 5.0) * 0.05) * calm;
    let n = normalize(vec3f(ripple.x, 1.0, ripple.z));
    let nv = clamp(abs(dot(n, v)), 0.0, 1.0);
    let mirrors = 0.02 + 0.98 * pow(1.0 - nv, 5.0);
    var back = reflect(-v, n);
    back.y = abs(back.y);
    back = normalize(back);
    var mirror = sky(back);
    for (var i = 0u; i < frame.count.x; i++) {
        let l = frame.lights[i];
        if l.power.w == 1.0 { continue; }
        let to = l.at.xyz - in.world;
        let warm = l.power.rgb / max(l.power.r, 1e-3);
        if l.power.w == 2.0 {
            // A great fire stands as a pillar: mirrored where the ray
            // passes it, however high.
            let flat_len = max(length(back.xz), 1e-3);
            let along = dot(to.xz, back.xz) / flat_len;
            let miss = abs(to.x * back.z - to.z * back.x) / flat_len;
            let r = l.at.w * 0.3;
            let high = along * back.y / flat_len + in.world.y;
            mirror += warm * 5.0 * step(0.0, along) * exp(-miss * miss / (r * r))
                * (1.0 - smoothstep(l.at.y + l.at.w, l.at.y + 2.5 * l.at.w, high));
        } else {
            let d2 = dot(to, to);
            let near = max(dot(back, to / sqrt(d2)), 0.0);
            mirror += l.power.rgb * pow(near, 400.0) * 30.0 / (d2 + 1.0);
        }
    }
    let body = in.color * sheer_light(in.world, n, 0.0);
    // Clear where it is shallow; and never quite hiding its bed.
    let thick = (1.0 - exp(-depth * 1.3)) * in.alpha;
    var c = body * thick * (1.0 - mirrors) + mirror * mirrors;
    let cover = thick * (1.0 - mirrors) + mirrors;
    if frame.hide.z != 0u && part_of(in.info) == i32(frame.hide.z) - 1 {
        c = mix(c, frame.highlight.rgb * cover, HIGHLIGHT_STRENGTH);
    }
    let fog = clamp((dist - frame.fog.x) / frame.fog.y, 0.0, frame.fog.z);
    c = mix(c, frame.haze.rgb * cover, fog);
    return vec4f(clamp(c, vec3f(0.0), vec3f(64.0)), cover);
}

// Cloud and water, laid over what is behind them by as much as they cover
// it (w), their light already lessened by that.
@fragment
fn fs_sheer(in: VertexOut) -> @location(0) vec4f {
    let to_eye = frame.eye.xyz - in.world;
    let dist = length(to_eye);
    if in_cell(in.uv, frame.sheer.zw) {
        return water(in, to_eye / dist, dist);
    }
    return cloud(in, to_eye / dist, dist);
}

struct SkyOut {
    @builtin(position) clip: vec4f,
    @location(0) ndc: vec2f,
}

@vertex
fn vs_sky(@builtin(vertex_index) i: u32) -> SkyOut {
    let p = vec2f(f32((i << 1u) & 2u), f32(i & 2u)) * 2.0 - 1.0;
    var out: SkyOut;
    out.clip = vec4f(p, 0.0, 1.0);
    out.ndc = p;
    return out;
}

@fragment
fn fs_sky(in: SkyOut) -> @location(0) vec4f {
    let p = in.ndc - frame.jitter.xy;
    let dir = normalize(
        frame.forward.xyz + frame.right.xyz * (p.x / frame.lens.x) + frame.up.xyz * (p.y / frame.lens.y),
    );
    return vec4f(sky(dir) + glow(dir, 1e5), 1.0);
}
