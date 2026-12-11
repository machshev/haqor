// After the scene: gathering the samples of a view at rest into their mean,
// and toning the light for the screen.

struct Post {
    // x: exposure; y: a seed for the dither.
    tone: vec4f,
}

@group(0) @binding(0) var source: texture_2d<f32>;
@group(0) @binding(1) var<uniform> post: Post;

@vertex
fn vs_full(@builtin(vertex_index) i: u32) -> @builtin(position) vec4f {
    return vec4f(vec2f(f32((i << 1u) & 2u), f32(i & 2u)) * 2.0 - 1.0, 0.0, 1.0);
}

// One sample, blended into the mean by the pipeline's blend constant.
@fragment
fn fs_gather(@builtin(position) at: vec4f) -> @location(0) vec4f {
    return vec4f(textureLoad(source, vec2i(at.xy), 0).rgb, 1.0);
}

fn noise(p: vec2f) -> f32 {
    return fract(52.9829189 * fract(dot(p, vec2f(0.06711056, 0.00583715))));
}

@fragment
fn fs_tone(@builtin(position) at: vec4f) -> @location(0) vec4f {
    let x = textureLoad(source, vec2i(at.xy), 0).rgb * post.tone.x;
    // A filmic curve (Narkowicz's fit of ACES): the bright rolls off and
    // does not clip.
    let c = clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), vec3f(0.0), vec3f(1.0));
    let screen = pow(c, vec3f(1.0 / 2.2));
    // Dithered across the step between two levels of eight bits, so a slow
    // gradient in the dark does not band.
    let d = noise(at.xy + post.tone.y) + noise(at.xy * 1.7 + 31.0 + post.tone.y) - 1.0;
    return vec4f(screen + d / 255.0, 1.0);
}
