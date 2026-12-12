// Upload the mesh once. Only moving vertices change between views.
const vertex = `#version 300 es
layout(location=0) in vec3 position;
layout(location=1) in vec2 texCoord;
layout(location=2) in vec3 normal;
layout(location=3) in uint argb;
layout(location=4) in int part;
layout(location=5) in uint raw_layer;
layout(location=6) in uint raw_flags;
layout(location=7) in uint raw_material;
uniform highp usampler2D hidden;
uniform uvec2 layers;
uniform int highlight;
uniform bool hideIndoor;
uniform bool sky;
uniform vec3 eye;
uniform mat3 basis;
uniform vec2 scale;
out vec2 uv;
out vec3 world;
flat out vec3 n;
flat out vec3 tint;
flat out int kind;
flat out int bits;

void main() {
  if (sky) {
    vec2 xy = vec2(gl_VertexID == 1 ? 3. : -1., gl_VertexID == 2 ? 3. : -1.);
    gl_Position = vec4(xy,1.,1.);
    world = basis * vec3(xy/scale,1.);
    return;
  }
  int layer = int(raw_layer), flags = int(raw_flags), material = int(raw_material);
  bool back = dot(normal, eye-position) < 0.;
  uint mask = layer < 32 ? layers.x : layers.y;
  if ((back && (flags & 1)==0) ||
      ((mask >> (layer & 31)) & 1u)!=0u ||
      (hideIndoor && (flags & 2)!=0) ||
      (part >= 0 && texelFetch(hidden,ivec2(part & 255,part >> 8),0).r != 0u)) {
    gl_Position = vec4(2.,2.,2.,1.);
    return;
  }
  world = position;
  uv = texCoord;
  n = back ? -normal : normal;
  kind = material;
  bits = flags;
  tint = vec3((argb >> 16) & 255u, (argb >> 8) & 255u, argb & 255u) / 255.;
  if (part >= 0 && part == highlight) tint = mix(tint,vec3(1.,.75,.12),.55);
  vec3 view = (world-eye) * basis;
  // Infinite far plane, near = .04. Invert Y for readPixels' bottom row first.
  float lead = (flags & 32)!=0 ? 1.004 : (flags & 4)!=0 ? 1.0006 : 1.;
  gl_Position = vec4(view.xy*scale,view.z-.08*lead,view.z);
}`;

const fragment = `#version 300 es
precision highp float;
precision highp int;
uniform sampler2D atlas, background;
uniform bool restore;
uniform float cell;
uniform vec3 eye, fog, haze;
uniform int lightCount;
uniform vec4 lightAt[16];
uniform vec2 lightPower[16];
uniform bool inside, cacheLight;
uniform bool dark, sky;
uniform float time, exposure;
in vec2 uv;
in vec3 world;
flat in vec3 n;
flat in vec3 tint;
flat in int kind;
flat in int bits;
out vec4 color;

uniform highp sampler2D tree;
uniform highp usampler2D hidden;
uniform uvec2 layers;
uniform bool hideIndoor, shadows;
uniform int fixedEnd, mobileStart, mobileEnd;

vec4 readTree(int i) {
  return texelFetch(tree, ivec2(i & 1023, i >> 10), 0);
}

// Möller–Trumbore, double-sided. Do not shadow a sunken surface with
// the uncut ground above it, matching the rasterizer's stencil passes.
bool hits(int i, vec3 start, vec3 dir, float reach) {
  vec4 a = readTree(i), b = readTree(i+1), c = readTree(i+2);
  vec3 p = cross(dir,c.xyz);
  float det = dot(b.xyz,p);
  if (abs(det) < 1e-8) return false;
  vec3 s = start-a.xyz;
  float u = dot(s,p)/det;
  if (u < 0. || u > 1.) return false;
  vec3 q = cross(s,b.xyz);
  float v = dot(dir,q)/det;
  float t = dot(c.xyz,q)/det;
  if (v < 0. || u+v > 1. || t <= .002 || t >= reach) return false;
  int part = int(a.w), layer = int(b.w), flags = int(c.w);
  uint mask = layer < 32 ? layers.x : layers.y;
  if (((mask >> (layer & 31)) & 1u)!=0u || (hideIndoor && (flags & 2)!=0) ||
      ((bits & 64)!=0 && (flags & 20)!=0)) return false;
  return part < 0 || texelFetch(hidden,ivec2(part & 255,part >> 8),0).r == 0u;
}

bool blocked(vec3 normal, vec3 dir, float reach) {
  if (!shadows || reach <= 0. || dot(normal,dir) <= 0.) return false;
  vec3 start = world + normal*.008;
  vec3 inv = 1./mix(dir,vec3(1e-9),lessThan(abs(dir),vec3(1e-9)));
  int i = 0;
  // Limit worst-case work for overlapping geometry on browser GPUs.
  for (int step = 0; step < 256; step++) {
    if (i == fixedEnd) i = mobileStart;
    if (i >= mobileEnd) break;
    vec4 lo = readTree(i), hi = readTree(i+1);
    vec3 a = (lo.xyz-start)*inv, b = (hi.xyz-start)*inv;
    vec3 nearT = min(a,b), farT = max(a,b);
    if (max(max(nearT.x,nearT.y),max(nearT.z,0.)) >
        min(min(farT.x,farT.y),min(farT.z,reach))) {
      i = int(lo.w);
      continue;
    }
    i += 2;
    for (int j = 0; j < int(hi.w); j++) {
      if (hits(i,start,dir,reach)) return true;
      i += 3;
    }
  }
  return false;
}

// Match the two scales of beaten-metal relief in walk_gpu/scene.wgsl.
// Anchor them in world space so the glints move with the viewing angle.
vec3 drift(vec3 p) {
  vec3 cellIndex = floor(p);
  vec3 u = smoothstep(vec3(0.),vec3(1.),fract(p));
  vec3 sum = vec3(0.);
  for (int k = 0; k < 8; k++) {
    vec3 corner = vec3(k & 1, (k >> 1) & 1, k >> 2);
    vec3 c = cellIndex + corner;
    vec3 h = fract(sin(vec3(
      dot(c,vec3(127.1,311.7,74.7)),
      dot(c,vec3(269.5,183.3,246.1)),
      dot(c,vec3(113.5,271.9,124.6))))*43758.5453);
    vec3 w = mix(1.-u,u,corner);
    sum += (h*2.-1.)*w.x*w.y*w.z;
  }
  return sum;
}

vec3 fresnel(vec3 albedo, float cosine) {
  return albedo + (1.-albedo)*pow(clamp(1.-cosine,0.,1.),5.);
}

// GGX reflection for a directional light. The native shader's incident
// radiance and distribution contain cancelling factors of pi.
vec3 gleam(vec3 normal, vec3 view, vec3 dir, vec3 albedo, float roughness) {
  float nl = dot(normal,dir);
  if (nl <= 0.) return vec3(0.);
  float nv = max(dot(normal,view),.001);
  vec3 halfDir = normalize(dir+view);
  float nh = max(dot(normal,halfDir),0.);
  float a = roughness*roughness;
  float d = nh*nh*(a*a-1.)+1.;
  float visibility = .5/(nl*(nv*(1.-a)+a)+nv*(nl*(1.-a)+a));
  return fresnel(albedo,dot(view,halfDir))*(a*a*visibility*nl/(d*d));
}

vec3 metalLight(vec3 normal, vec3 view, vec3 sun, bool shade, vec3 albedo) {
  if (inside && (bits & 2)!=0) {
    vec3 room = dark ? vec3(.030,.026,.022) : vec3(.115,.100,.078);
    return room*albedo*(.35+1.5);
  }
  vec3 ground = dark ? vec3(.005,.006,.009) : vec3(.30,.26,.20);
  vec3 skyLight = dark ? vec3(.012,.017,.030) : vec3(.42,.55,.82);
  vec3 direct = dark ? vec3(.050,.064,.100) : vec3(3.2,2.85,2.3);
  if (shade) direct = vec3(0.);
  vec3 diffuse = mix(ground,skyLight,.5+.5*normal.y)+direct*max(0.,dot(normal,sun));
  vec3 reflected = reflect(-view,normal);
  vec3 horizon = pow(haze,vec3(2.2))*(dark ? .55 : .75)/exposure;
  vec3 top = pow(dark ? vec3(.05,.08,.15) : vec3(.43,.62,.82),vec3(2.2))
    *(dark ? .55 : .8)/exposure;
  vec3 above = mix(horizon,top,smoothstep(0.,1.,reflected.y));
  vec3 mirror = mix(horizon*.6,above,smoothstep(-.3,.15,reflected.y));
  return .35*albedo*diffuse + direct*gleam(normal,view,sun,albedo,.3)
    + .55*mirror*fresnel(albedo,dot(normal,view));
}

// The native post pass rolls intense reflections toward white before
// display conversion. Limit this to metals to preserve other materials.
vec3 metalTone(vec3 linear) {
  vec3 x = linear*exposure;
  vec3 c = x*(2.51*x+.03)/(x*(2.43*x+.59)+.14);
  return pow(clamp(c,0.,1.),vec3(1./2.2));
}

// Direct warm illumination. Power and reach are in the same cubit units as
// the native renderer. Skip shadow rays for lights too faint to matter.
vec3 firelight(vec3 normal, vec3 view, vec3 albedo, bool metal, vec3 geometric) {
  vec3 result = vec3(0.);
  for (int i = 0; i < lightCount; i++) {
    vec4 source = lightAt[i];
    float strength = lightPower[i].x;
    int type = int(lightPower[i].y);
    if (!shadows && type != 2 && (type == 1) != ((bits & 2)!=0)) continue;
    vec3 delta = source.xyz-world;
    float d2 = dot(delta,delta);
    float d = sqrt(d2);
    vec3 dir = delta/max(d,.0001);
    float within = 0.;
    if (type == 2) {
      float radius = source.w*.5;
      within = 1.-smoothstep(.7*radius,1.3*radius,d);
      d2 = max(d2,radius*radius);
    }
    float toward = dot(normal,dir);
    float facing = mix(toward,.775+.225*toward,within);
    float power = strength/(1.+d2)-.02;
    if (facing <= 0. || power <= 0.) continue;
    float shadow = smoothstep(.04,.12,power*facing);
    if (shadow > 0. && blocked(geometric,dir,d-.2-source.w)) power *= 1.-shadow;
    vec3 response = vec3(facing);
    if (metal) {
      vec3 whence = normalize(mix(dir,reflect(-view,normal),within));
      response = .35*albedo*facing + gleam(normal,view,whence,albedo,mix(.3,.7,within));
    }
    result += vec3(1.,.56,.24)*power*response;
  }
  return result;
}

// Opaque pixels cache their firelight fraction in alpha. This keeps the
// light moving without retracing every ray for each flicker.
vec3 flicker(vec3 rgb, float fraction) {
  float wave = .09*sin(time*9.7)+.06*sin(time*23.1)+.05*sin(time*4.1);
  return rgb*(1.+fraction*wave*vec3(1.,.8,.55));
}

void main() {
  if (sky) {
    if (restore) {
      vec4 base = texelFetch(background,ivec2(gl_FragCoord.xy),0);
      color = vec4(flicker(base.rgb,base.a),1.);
      return;
    }
    vec3 top = dark ? vec3(.05,.08,.15) : vec3(.43,.62,.82);
    color = vec4(mix(haze,top,smoothstep(0.,.58,normalize(world).y)),cacheLight ? 0. : 1.);
    return;
  }
  vec3 v = eye-world;
  vec3 normal = normalize(n);
  vec2 size = vec2(textureSize(atlas,0));
  vec2 dx = dFdx(uv), dy = dFdy(uv);
  float margin = clamp(max(length(dx),length(dy)),1.,32.);
  vec2 origin = floor(uv/cell)*cell;
  vec2 st = clamp(uv-origin,vec2(margin),vec2(cell-margin));
  vec4 tex = textureGrad(atlas,(origin+st)/size,dx/size,dy/size);
  vec3 sun = normalize(vec3(-.5,.82,-.36));
  bool metal = (bits & 128)!=0;
  bool emissive = (bits & 8)!=0;
  vec3 view = normalize(v);
  vec3 albedo = metal ? pow(tint,vec3(2.2)) : tint;
  vec3 surface = normal;
  if (metal) surface = normalize(normal+.022*drift(world*2.3)+.03*drift(world*9.));
  bool shade = !emissive && blocked(normal,sun,1e5);
  vec3 fire = emissive ? vec3(0.) : firelight(surface,view,albedo,metal,normal);
  vec3 rgb;
  float fraction;
  if (metal) {
    vec3 base = metalLight(surface,view,sun,shade,albedo);
    vec3 total = base+fire;
    fraction = fire.r/max(.001,total.r);
    rgb = metalTone(total*pow(tex.rgb,vec3(2.2)));
  } else {
    vec3 ambient = dark ? vec3(.20,.24,.36) : vec3(.53,.55,.59);
    vec3 direct = dark ? vec3(.23,.28,.4) : vec3(.64,.59,.48);
    vec3 lit = ambient + (shade ? vec3(0.) : direct*max(0.,dot(normal,sun)));
    if (inside && (bits & 2)!=0) lit = vec3(.21,.16,.12);
    if (emissive) lit = vec3(1.25);
    vec3 total = sqrt(lit*lit+fire);
    fraction = 1.-lit.r/max(.001,total.r);
    rgb = tint*tex.rgb*total;
  }
  float alpha = 1.;
  vec2 local = st/cell;
  if (kind==1) {
    float wave = sin(world.x*3.+time*1.7)+sin(world.z*4.-time);
    rgb = mix(rgb,haze,.19+.08*wave);
    alpha = .62;
  } else if (kind==2) {
    alpha = tex.a*.55;
  } else if (kind==3 || kind==4) {
    float pulse = sin(time*9.+world.x*4.);
    float radius = length((local-.5)*2.);
    alpha = (1.-smoothstep(.1,.99,radius))*(.88+.12*pulse);
    rgb = kind==3 ? vec3(1.,.65+.28*local.y,.17) : tint;
  }
  float mist = clamp((length(v)-fog.x)/max(.01,fog.y),0.,1.)*fog.z;
  if (cacheLight && kind==0) alpha = fraction*(1.-mist);
  else rgb = flicker(rgb,fraction);
  color = vec4(mix(rgb,haze,mist),alpha);
}`;

function program(gl) {
  const result = gl.createProgram();
  for (const [type, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(shader));
    gl.attachShader(result, shader);
    gl.deleteShader(shader);
  }
  gl.linkProgram(result);
  if (!gl.getProgramParameter(result, gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(result));
  gl.useProgram(result);
  return result;
}

export function createWalk(mesh) {
  const canvas = document.createElement('canvas');
  const gl = canvas.getContext('webgl2', {alpha: true, premultipliedAlpha: false, antialias: true, stencil: true, preserveDrawingBuffer: true});
  if (!gl) throw Error('WebGL 2 unavailable');
  const dispose = () => gl.getExtension('WEBGL_lose_context')?.loseContext();
  try {
    return setup(gl, mesh, dispose);
  } catch (error) {
    dispose();
    throw error;
  }
}

// Stackless bounding volume hierarchy in preorder. Each node stores two
// RGBA32F texels: bounds, the address after the subtree and a triangle count.
// A leaf follows these with three texels per triangle (origin, two edges,
// and the part, layer and flags used by the visibility controls).
const treeWidth = 1024;

function buildTree(mesh, ids, positions, base, data) {
  const order = Uint32Array.from(ids.keys());
  let cursor = 0;
  function node(begin, end) {
    const address = cursor;
    cursor += 8;
    const low = [Infinity, Infinity, Infinity];
    const high = [-Infinity, -Infinity, -Infinity];
    for (let i = begin; i < end; i++) {
      const p = order[i]*9;
      for (let j = p; j < p+9; j += 3) {
        for (let k = 0; k < 3; k++) {
          low[k] = Math.min(low[k], positions[j+k]);
          high[k] = Math.max(high[k], positions[j+k]);
        }
      }
    }
    data.set(low, address);
    data.set(high, address+4);
    if (end-begin <= 4) {
      data[address+7] = end-begin;
      for (let i = begin; i < end; i++) {
        const index = order[i];
        const t = ids[index];
        const p = index*9;
        for (let k = 0; k < 3; k++) {
          data[cursor+k] = positions[p+k];
          data[cursor+4+k] = positions[p+3+k]-positions[p+k];
          data[cursor+8+k] = positions[p+6+k]-positions[p+k];
        }
        data[cursor+3] = mesh.parts[t];
        data[cursor+7] = mesh.layers[t];
        data[cursor+11] = mesh.flags[t];
        cursor += 12;
      }
    } else {
      data[address+7] = 0;
      let axis = 0;
      for (let k = 1; k < 3; k++) {
        if (high[k]-low[k] > high[axis]-low[axis]) axis = k;
      }
      const split = 1.5*(low[axis]+high[axis]);
      let mid = begin;
      for (let i = begin; i < end; i++) {
        const p = order[i]*9+axis;
        if (positions[p]+positions[p+3]+positions[p+6] < split) {
          const tmp = order[mid];
          order[mid++] = order[i];
          order[i] = tmp;
        }
      }
      // Bound recursion even for coincident faces or one very distant outlier.
      if (Math.min(mid-begin, end-mid) < (end-begin)/8) mid = (begin+end) >> 1;
      node(begin, mid);
      node(mid, end);
    }
    data[address+3] = base + cursor/4;
  }
  if (ids.length) node(0, ids.length);
  return base + cursor/4;
}

function shadowTree(gl, mesh, material, u) {
  const fixed = [], mobile = [], slots = [];
  let slot = 0;
  for (let t = 0; t < material.length; t++) {
    if (!material[t] && !(mesh.flags[t] & 8)) {
      if (mesh.motions[t]) {
        mobile.push(t);
        slots.push(slot);
      } else {
        fixed.push(t);
      }
    }
    if (mesh.motions[t]) slot++;
  }
  // At most two nodes and three vertex texels per triangle. Float offsets
  // must remain exact, including the end sentinel.
  const rows = count => Math.ceil(7*count/treeWidth);
  const base = rows(fixed.length)*treeWidth;
  const height = Math.max(1, rows(fixed.length)+rows(mobile.length));
  const texture = gl.createTexture();
  gl.activeTexture(gl.TEXTURE2);
  gl.bindTexture(gl.TEXTURE_2D, texture);
  gl.uniform1i(u('tree'), 2);
  for (const filter of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) {
    gl.texParameteri(gl.TEXTURE_2D, filter, gl.NEAREST);
  }
  const fits = height <= gl.getParameter(gl.MAX_TEXTURE_SIZE) && height*treeWidth <= 2**24;
  if (fits) gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA32F, treeWidth, height);
  if (!fits || gl.getError() !== gl.NO_ERROR) {
    // A complete sampler is still required for the unshadowed shader.
    gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
    gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, 1, 1);
    gl.deleteTexture(texture);
    gl.activeTexture(gl.TEXTURE1);
    return null;
  }
  function upload(ids, offset, positions, data) {
    const end = buildTree(mesh, ids, positions, offset, data);
    if (end > offset) {
      gl.activeTexture(gl.TEXTURE2);
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, offset/treeWidth, treeWidth,
        Math.ceil((end-offset)/treeWidth), gl.RGBA, gl.FLOAT, data);
    }
    gl.activeTexture(gl.TEXTURE1);
    return end;
  }
  function gather(ids, source = mesh.positions) {
    const positions = new Float32Array(ids.length*9);
    for (let i = 0; i < ids.length; i++) {
      for (let j = 0; j < 9; j++) positions[i*9+j] = source[ids[i]*9+j];
    }
    return positions;
  }
  const fixedEnd = upload(fixed, 0, gather(fixed), new Float32Array(base*4));
  gl.uniform1i(u('fixedEnd'), fixedEnd);
  gl.uniform1i(u('mobileStart'), base);
  const scratch = new Float32Array(rows(mobile.length)*treeWidth*4);
  function update(positions) {
    gl.uniform1i(u('mobileEnd'), upload(mobile, base, positions, scratch));
  }
  update(gather(mobile));
  return data => {
    if (mobile.length) update(gather(slots, data));
  };
}

// Match walk_gpu::flames. Combine nearby flame shells and coals using
// area-weighted centroids. Keep independently hideable parts separate.
function collectFires(mesh, material) {
  const faces = [];
  let slot = 0;
  for (let t = 0; t < material.length; t++) {
    const mobile = mesh.motions[t] ? slot++ : -1;
    if ((mesh.flags[t] & 8) && (!material[t] || material[t] === 3)) {
      faces.push({t, mobile});
    }
  }
  function group(changes) {
    const fires = [];
    for (const {t, mobile} of faces) {
      const moved = changes && mobile >= 0;
      const p = moved ? changes : mesh.positions;
      const i = 9*(moved ? mobile : t);
      const x = p[i], y = p[i+1], z = p[i+2];
      const ax = p[i+3]-x, ay = p[i+4]-y, az = p[i+5]-z;
      const bx = p[i+6]-x, by = p[i+7]-y, bz = p[i+8]-z;
      const area = .5*Math.hypot(ay*bz-az*by, az*bx-ax*bz, ax*by-ay*bx);
      if (!area) continue;
      const mid = [x+(ax+bx)/3, y+(ay+by)/3, z+(az+bz)/3];
      const part = mesh.parts[t], layer = mesh.layers[t], indoor = !!(mesh.flags[t] & 2);
      let fire = fires.find(f => f.part === part && f.layer === layer && f.indoor === indoor &&
        mid.every((value,k) => value > f.lo[k]-5 && value < f.hi[k]+5));
      if (!fire) {
        fire = {part, layer, indoor, lo: [...mid], hi: [...mid], sum: [0,0,0], area: 0};
        fires.push(fire);
      }
      fire.area += area;
      for (let k = 0; k < 3; k++) {
        fire.sum[k] += mid[k]*area;
        fire.lo[k] = Math.min(fire.lo[k],mid[k]);
        fire.hi[k] = Math.max(fire.hi[k],mid[k]);
      }
    }
    return fires.map(f => ({
      part: f.part, layer: f.layer, indoor: f.indoor,
      at: f.sum.map(v => v/f.area),
      radius: Math.min(2.5,Math.max(.3,...f.hi.map((v,k) => v-f.lo[k]))),
      power: Math.min(700,Math.max(20,20*(f.area/3)**.6)),
    }));
  }
  let fires = group();
  const moves = faces.some(face => face.mobile >= 0);
  return {
    animated: faces.length > 0,
    move(data) { if (moves) fires = group(data); },
    lights(f) {
      const distance2 = (a,b) => (a[0]-b[0])**2 + (a[1]-b[1])**2 + (a[2]-b[2])**2;
      const lights = [];
      for (const fire of fires) {
        const {part,layer,indoor,at,radius,power} = fire;
        if ((indoor && f.indoor) || f.hidden[part] || (f.layers[layer >> 5] & (1 << (layer & 31)))) continue;
        lights.push({at, radius, power, kind: indoor ? 1 : 0, score: power/(400+distance2(at,f.eye))});
      }
      // The explicit lamp fills in for models without a nearby lamp flame.
      if (f.lamp[3] && !lights.some(l => l.kind === 1 && distance2(l.at,f.lamp) < 64)) {
        lights.push({at: f.lamp, radius: .6, power: 160, kind: 1, score: Infinity});
      }
      if (f.glow[3]) {
        lights.push({at: f.glow, radius: f.glow[3], power: 2500, kind: 2, score: Infinity});
      }
      return lights.sort((a,b) => b.score-a.score).slice(0,16);
    },
  };
}

// Match the native camera exposure near lamps and at night.
function metalExposure(f, lights) {
  const inside = Boolean(f.lamp[3]);
  if (!inside && !f.dark) return .33;
  let about = 0;
  for (const {at, radius, power, kind} of lights) {
    if (kind !== 2 && (kind === 1) !== inside) continue;
    let d2 = (at[0]-f.eye[0])**2 + (at[1]-f.eye[1])**2 + (at[2]-f.eye[2])**2;
    if (kind === 2) d2 = Math.max(d2/6.25, .25*radius*radius);
    about += power/(d2+25);
  }
  return (inside ? 1.15 : 1.5)/(1+1.6*about);
}

function setup(gl, mesh, dispose) {
  const pipeline = program(gl);
  const uniforms = new Map();
  function u(name) {
    if (!uniforms.has(name)) uniforms.set(name, gl.getUniformLocation(pipeline, name));
    return uniforms.get(name);
  }
  function upload(index, data, type, components = 1) {
    const buffer = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
    gl.bufferData(gl.ARRAY_BUFFER, data, gl.STATIC_DRAW);
    gl.enableVertexAttribArray(index);
    if (type === gl.FLOAT) gl.vertexAttribPointer(index, components, type, false, 0, 0);
    else gl.vertexAttribIPointer(index, components, type, 0, 0);
    return buffer;
  }
  // Per-face data is constant over all three vertices.
  function expand(data, size = 1) {
    const result = new data.constructor(data.length * 3);
    for (let i = 0; i < data.length; i++) {
      const offset = 3*i - 2*(i % size);
      result[offset] = result[offset+size] = result[offset+size*2] = data[i];
    }
    return result;
  }
  const triangles = mesh.colors.length;
  const material = new Uint8Array(triangles);
  const moving = [];
  for (let t = 0; t < triangles; t++) {
    const cell = Math.floor(mesh.uvs[6*t]/mesh.cell) + mesh.columns*Math.floor(mesh.uvs[6*t+1]/mesh.cell);
    if (cell === mesh.water) material[t] = 1;
    else if (cell === mesh.cloud) material[t] = 2;
    else if (mesh.flags[t] & 8) {
      if (cell === mesh.flame) material[t] = 3;
      if (cell === mesh.glow) material[t] = 4;
    }
    if (mesh.motions[t]) moving.push(t);
  }
  const positions = upload(0, mesh.positions, gl.FLOAT, 3);
  upload(1, mesh.uvs, gl.FLOAT, 2);
  const normals = upload(2, expand(mesh.normals, 3), gl.FLOAT, 3);
  upload(3, expand(mesh.colors), gl.UNSIGNED_INT);
  upload(4, expand(mesh.parts), gl.SHORT);
  upload(5, expand(mesh.layers), gl.UNSIGNED_BYTE);
  upload(6, expand(mesh.flags), gl.UNSIGNED_BYTE);
  upload(7, expand(material), gl.UNSIGNED_BYTE);

  gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, mesh.width || 1, mesh.height || 1, 0,
    gl.RGBA, gl.UNSIGNED_BYTE, mesh.atlas ?? new Uint8Array([255,255,255,255]));
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAX_LEVEL, 5);
  gl.generateMipmap(gl.TEXTURE_2D);
  gl.uniform1f(u('cell'), mesh.cell);

  // Parts are signed 16-bit IDs. One byte per non-negative ID.
  const mask = new Uint8Array(256*128);
  gl.activeTexture(gl.TEXTURE1);
  gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
  gl.texStorage2D(gl.TEXTURE_2D, 1, gl.R8UI, 256, 128);
  for (const filter of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) {
    gl.texParameteri(gl.TEXTURE_2D, filter, gl.NEAREST);
  }
  gl.uniform1i(u('hidden'), 1);
  gl.enable(gl.DEPTH_TEST);
  gl.depthFunc(gl.LEQUAL);
  gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE);
  // Keep the same stencil order as walk_gpu. A visible sunken pool or
  // tunnel masks the uncut terrain above it.
  const passes = {ground: [], sunk: [], terrain: [], solid: [], sheer: []};
  for (let t = 0; t < triangles; t++) {
    const flags = mesh.flags[t];
    const pass = material[t] ? passes.sheer : flags & 16 ? passes.terrain :
      flags & 4 ? passes.ground : flags & 64 ? passes.sunk : passes.solid;
    pass.push(t*3, t*3+1, t*3+2);
  }
  const ranges = {};
  const indices = new Uint32Array(triangles*3);
  let start = 0;
  for (const [name, list] of Object.entries(passes)) {
    indices.set(list, start);
    ranges[name] = {count: list.length, offset: start*4};
    start += list.length;
  }
  gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, indices, gl.STATIC_DRAW);
  function draw(name) {
    const {count, offset} = ranges[name];
    if (count) gl.drawElements(gl.TRIANGLES, count, gl.UNSIGNED_INT, offset);
  }
  const updateTree = shadowTree(gl, mesh, material, u);
  const fires = collectFires(mesh, material);
  const animated = fires.animated || material.some(k => k === 1 || k === 4);
  // Preserve depth and restore opaque colors and firelight before blending
  // the transparent geometry for each new animation frame.
  let backgroundKey = null;
  gl.activeTexture(gl.TEXTURE3);
  gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
  gl.uniform1i(u('background'), 3);
  gl.activeTexture(gl.TEXTURE1);
  return {
    rayTracing: updateTree !== null,
    dispose,
    animated,
    move(data) {
      // GpuWalkRenderer packs moving positions followed by moving normals.
      backgroundKey = null;
      fires.move(data);
      updateTree?.(data);
      const movedNormals = expand(data.subarray(moving.length*9), 3);
      for (const [buffer, values] of [[positions, data], [normals, movedNormals]]) {
        gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
        for (let i = 0; i < moving.length;) {
          const start = i++;
          while (i < moving.length && moving[i] === moving[i-1]+1) i++;
          gl.bufferSubData(gl.ARRAY_BUFFER, moving[start]*9*4, values,
            start*9, (i-start)*9);
        }
      }
    },
    render(f) {
      const {width, height, yaw, pitch} = f;
      if (gl.canvas.width !== width) gl.canvas.width = width;
      if (gl.canvas.height !== height) gl.canvas.height = height;
      if (gl.isContextLost() || gl.drawingBufferWidth !== width || gl.drawingBufferHeight !== height) {
        throw Error('WebGL drawing buffer unavailable');
      }
      gl.viewport(0,0,width,height);
      mask.fill(0);
      mask.set(f.hidden.subarray(0, mask.length));
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0,0,256,128,gl.RED_INTEGER,gl.UNSIGNED_BYTE,mask);
      const c = Math.cos(yaw), s = Math.sin(yaw), a = Math.cos(pitch), b = Math.sin(pitch);
      const focal = 1/Math.tan(f.fov/2);
      gl.uniformMatrix3fv(u('basis'), false, [-s,0,c, -b*c,a,-b*s, a*c,b,a*s]);
      gl.uniform2f(u('scale'), focal*height/width, -focal);
      gl.uniform3fv(u('eye'), f.eye);
      gl.uniform2uiv(u('layers'), f.layers);
      gl.uniform1i(u('highlight'), f.highlight);
      gl.uniform1i(u('hideIndoor'), f.indoor);
      gl.uniform1i(u('dark'), f.dark);
      gl.uniform1i(u('shadows'), Boolean(updateTree && f.shadows));
      gl.uniform3fv(u('fog'), f.fog);
      gl.uniform1i(u('inside'), Boolean(f.lamp[3]));
      gl.uniform1f(u('time'), f.time);
      const haze = f.dark ? [.16,.17,.23] : [.91,.87,.80];
      gl.uniform3fv(u('haze'), haze);
      const key = animated && updateTree && f.shadows
        ? JSON.stringify({...f, time: undefined}) : null;
      if (!key || key !== backgroundKey) {
        const lights = fires.lights(f);
        gl.uniform1f(u('exposure'), metalExposure(f, lights));
        gl.uniform1i(u('lightCount'), lights.length);
        if (lights.length) {
          gl.uniform4fv(u('lightAt[0]'), lights.flatMap(l => [...l.at.slice(0,3),l.radius]));
          gl.uniform2fv(u('lightPower[0]'), lights.flatMap(l => [l.power,l.kind]));
        }
        gl.uniform1i(u('cacheLight'), Boolean(key));
        gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT | gl.STENCIL_BUFFER_BIT);
        gl.uniform1i(u('sky'), 1);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        gl.uniform1i(u('sky'), 0);
        if (f.groundHides) draw('ground');
        gl.enable(gl.STENCIL_TEST);
        gl.stencilFunc(gl.ALWAYS, 1, 1);
        gl.stencilOp(gl.KEEP, gl.KEEP, gl.REPLACE);
        draw('sunk');
        gl.stencilFunc(gl.EQUAL, 0, 1);
        gl.stencilOp(gl.KEEP, gl.KEEP, gl.KEEP);
        draw('terrain');
        if (!f.groundHides) draw('ground');
        gl.disable(gl.STENCIL_TEST);
        draw('solid');
        backgroundKey = key;
        if (key) {
          gl.activeTexture(gl.TEXTURE3);
          gl.copyTexImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 0, 0, width, height, 0);
          gl.activeTexture(gl.TEXTURE1);
        }
      }
      if (key) {
        gl.uniform1i(u('cacheLight'), 0);
        gl.disable(gl.DEPTH_TEST);
        gl.uniform1i(u('restore'), 1);
        gl.uniform1i(u('sky'), 1);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        gl.uniform1i(u('sky'), 0);
        gl.uniform1i(u('restore'), 0);
        gl.enable(gl.DEPTH_TEST);
      }
      if (ranges.sheer.count) {
        gl.enable(gl.BLEND);
        gl.depthMask(false);
        draw('sheer');
        gl.depthMask(true);
        gl.disable(gl.BLEND);
      }
      const pixels = new Uint8Array(width*height*4);
      gl.readPixels(0,0,width,height,gl.RGBA,gl.UNSIGNED_BYTE,pixels);
      const error = gl.getError();
      if (error !== gl.NO_ERROR) throw Error('WebGL error '+error);
      return pixels;
    },
  };
}
