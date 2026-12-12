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
uniform sampler2D atlas;
uniform float cell;
uniform vec3 eye, fog, haze;
uniform vec4 lamp, glow;
uniform bool dark, sky;
uniform float time;
in vec2 uv;
in vec3 world;
flat in vec3 n;
flat in vec3 tint;
flat in int kind;
flat in int bits;
out vec4 color;

vec3 light(vec4 source, vec3 normal) {
  vec3 d = source.xyz-world;
  float falloff = source.w*source.w / max(.01, dot(d,d));
  return vec3(1.,.67,.32)*min(2.,falloff)*(.25+.75*max(0.,dot(normal,normalize(d))));
}

void main() {
  if (sky) {
    vec3 top = dark ? vec3(.05,.08,.15) : vec3(.43,.62,.82);
    color = vec4(mix(haze,top,smoothstep(0.,.58,normalize(world).y)),1.);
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
  vec3 ambient = dark ? vec3(.20,.24,.36) : vec3(.53,.55,.59);
  vec3 direct = dark ? vec3(.23,.28,.4) : vec3(.64,.59,.48);
  vec3 lit = ambient + direct*max(0.,dot(normal,sun));
  if (lamp.w>0. && (bits & 2)!=0) lit = vec3(.21,.16,.12)+light(lamp,normal)*5.;
  lit += light(glow,normal);
  if ((bits & 128)!=0) lit += direct*pow(max(0.,dot(reflect(-sun,normal),normalize(v))),24.);
  if ((bits & 8)!=0) lit = vec3(1.25);
  vec3 rgb = tint*tex.rgb*lit;
  float alpha = 1.;
  vec2 local = st/cell;
  if (kind==1) {
    float wave = sin(world.x*3.+time*1.7)+sin(world.z*4.-time);
    rgb = mix(rgb,haze,.19+.08*wave);
    alpha = .62;
  } else if (kind==2) {
    alpha = tex.a*.55;
  } else if (kind==3 || kind==4) {
    float flicker = sin(time*9.+world.x*4.);
    float radius = length((local-.5)*2.);
    alpha = (1.-smoothstep(.1,.99,radius))*(.88+.12*flicker);
    rgb = kind==3 ? vec3(1.,.65+.28*local.y,.17) : tint;
  }
  float mist = clamp((length(v)-fog.x)/max(.01,fog.y),0.,1.)*fog.z;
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
  const gl = canvas.getContext('webgl2', {alpha: false, antialias: true, stencil: true});
  if (!gl) throw Error('WebGL 2 unavailable');
  const dispose = () => gl.getExtension('WEBGL_lose_context')?.loseContext();
  try {
    return setup(gl, mesh, dispose);
  } catch (error) {
    dispose();
    throw error;
  }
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
  gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);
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
  return {
    dispose,
    animated: material.some(k => k === 1 || k === 3 || k === 4),
    move(data) {
      // GpuWalkRenderer packs moving positions followed by moving normals.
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
      gl.uniform3fv(u('fog'), f.fog);
      gl.uniform4fv(u('lamp'), f.lamp);
      gl.uniform4fv(u('glow'), f.glow);
      gl.uniform1f(u('time'), f.time);
      const haze = f.dark ? [.16,.17,.23] : [.91,.87,.80];
      gl.uniform3fv(u('haze'), haze);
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
