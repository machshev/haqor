// Run after tool/build-web.sh. Node 22+ and Chrome/Chromium are required.
// Use the build’s base path so the test imports the same Rust module as Rinf.
import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {mkdtemp, readFile, rm} from 'node:fs/promises';
import {createServer} from 'node:http';
import {tmpdir} from 'node:os';
import {extname, join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const root = fileURLToPath(new URL('../build/web/', import.meta.url));
const index = await readFile(join(root, 'index.html'), 'utf8');
const base = index.includes('<base href="/">') ? '/' : '/haqor/';
const manifest = await readFile(new URL('../pubspec.yaml', import.meta.url), 'utf8');
const version = manifest.match(/^version: (\S+)$/m)[1];
const types = {'.html': 'text/html', '.js': 'text/javascript',
  '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json'};
const server = createServer(async (request, response) => {
  const pathname = new URL(request.url, 'http://localhost').pathname;
  const path = resolve(root, `.${pathname.replace(/^\/haqor/, '')}`, pathname.endsWith('/') ? 'index.html' : '');
  if (!path.startsWith(root)) {response.writeHead(404).end(); return;}
  try {
    const bytes = await readFile(path);
    response.writeHead(200, {'Content-Type': types[extname(path)] ?? 'application/octet-stream'});
    response.end(bytes);
  } catch {response.writeHead(404).end();}
});
await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
const dart2js = process.argv.includes('--dart2js');
const webgpu = process.argv.includes('--webgpu');
const profile = await mkdtemp(join(tmpdir(), 'haqor-web-test-'));
const chrome = spawn(process.env.CHROME_EXECUTABLE ?? 'google-chrome', [
  '--headless=new', '--no-sandbox', '--remote-debugging-port=0',
  ...(webgpu ? ['--enable-gpu', '--use-angle=vulkan', '--enable-features=Vulkan'] : ['--disable-gpu']),
  `--user-data-dir=${profile}`, 'about:blank',
], {stdio: ['ignore', 'ignore', 'pipe']});
let ws;
const deadline = setTimeout(() => {console.error('Web runtime test timed out'); chrome.kill();}, 90000);
try {
  let log = '';
  const endpoint = await new Promise((resolve, reject) => {
    chrome.stderr.on('data', bytes => {
      log += bytes;
      const match = log.match(/DevTools listening on (ws:\/\/\S+)/);
      if (match) resolve(match[1]);
    });
    chrome.on('error', reject);
    chrome.on('exit', code => reject(new Error(`Chrome exited ${code}: ${log}`)));
  });
  ws = new WebSocket(endpoint);
  await new Promise(resolve => ws.addEventListener('open', resolve, {once: true}));
  let next = 0;
  const pending = new Map();
  const exceptions = [];
  const consoleMessages = [];
  ws.addEventListener('message', event => {
    const message = JSON.parse(event.data);
    if (message.method === 'Runtime.consoleAPICalled') consoleMessages.push(message.params.args.map(arg => arg.value ?? arg.description ?? '').join(' '));
    if (message.method === 'Runtime.exceptionThrown') exceptions.push(message.params.exceptionDetails);
    if (!message.id) return;
    const promise = pending.get(message.id);
    pending.delete(message.id);
    message.error ? promise.reject(message.error) : promise.resolve(message.result);
  });
  ws.addEventListener('close', () => {
    for (const promise of pending.values()) promise.reject(new Error('Browser disconnected'));
  });
  const call = (method, params = {}, sessionId) => new Promise((resolve, reject) => {
    const id = ++next;
    pending.set(id, {resolve, reject});
    ws.send(JSON.stringify({id, method, params, sessionId}));
  });
  const {targetId} = await call('Target.createTarget', {url: 'about:blank'});
  const {sessionId} = await call('Target.attachToTarget', {targetId, flatten: true});
  const send = (method, params) => call(method, params, sessionId);
  const evaluate = async expression => {
    const result = await send('Runtime.evaluate', {expression, returnByValue: true, awaitPromise: true});
    assert.equal(result.exceptionDetails, undefined, JSON.stringify(result.exceptionDetails));
    return result.result.value;
  };
  const pause = ms => new Promise(resolve => setTimeout(resolve, ms));
  await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', {width: 1280, height: 1000, deviceScaleFactor: 1, mobile: false});
  await send('Runtime.enable');
  await send('Page.addScriptToEvaluateOnNewDocument', {source: `
    document.addEventListener('DOMContentLoaded', () => {
      window.haqorLoadingVersion = document.getElementById('haqor-boot-version')?.innerText;
    });
  `});
  await send('Page.navigate', {url: `http://127.0.0.1:${server.address().port}${base}?test-service-worker${dart2js ? '&test-dart2js' : ''}`});
  for (let i = 0; i < 60; i++) {
    if (await evaluate('window.haqorBoot?.isDone() === true')) break;
    await pause(1000);
  }
  assert.equal(await evaluate('window.haqorBoot?.isDone() === true'), true, 'App did not paint');
  assert.equal(await evaluate('crossOriginIsolated'), true);
  if (webgpu) {
    const result = await evaluate(`(${walkPixels.toString()})()`);
    const {front, hidden, layer, behind, shadow, lit, gone, moved, fire, metal, matte} = result;
    assert.ok(front[0] > front[1] && hidden[1] > hidden[0]);
    assert.deepEqual(hidden, layer);
    assert.deepEqual(hidden, behind);
    assert.ok(shadow[1]+30 < lit[1]);
    assert.deepEqual(gone, lit);
    assert.deepEqual(moved, lit);
    assert.ok(fire.lit[0] > fire.hidden[0]+30 && fire.lit[0] > fire.lit[2]);
    assert.equal(fire.lit[3], 255);
    assert.notDeepEqual(fire.lit, fire.flicker);
    assert.deepEqual(fire.hidden, fire.layer);
    assert.ok(fire.plain[0] > fire.blocked[0]+30);
    assert.ok(fire.moved[0] < fire.lit[0]-30);
    assert.ok(fire.pillar[0] > fire.hidden[0]+30);
    assert.ok(metal[0].x > 70 && metal[1].x < 58);
    for (const [i, glint] of metal.entries()) {
      assert.ok(glint.peak > glint.edge+80 && glint.peak > matte[i].peak+50);
    }
    console.log('WebGPU depth, visibility, shadows, motion, firelight and gold passed.');
  }
  assert.equal(await evaluate('haqorLoadingVersion'), `Haqor ${version}`);
  assert.equal(await evaluate('new URL(location.href).searchParams.has("_haqor_coi_retry")'), false);
  await evaluate(`(() => {
    window.haqorReplies = [];
    const original = rinfBindings.rinf_send_rust_signal_extern;
    rinfBindings.rinf_send_rust_signal_extern = (endpoint, message, binary) => {
      haqorReplies.push({endpoint, bytes: Array.from(message)});
      original(endpoint, message, binary);
    };
  })()`);
  for (const [request, message, expected] of [
    ['get_verse_text', [1, 1, 1, 0, 0, 0], 'VerseText'],
    ['get_games', [1, 0, 0, 0], 'Games'],
    ['get_cross_references', [1, 1, 1, 0, 0, 0, 0], 'CrossReferences'],
    ['get_memory_passages', [], 'MemoryPassages'],
    ['get_memory_stats', [0, 0, 0, 0, 0, 0, 0, 0], 'MemoryStats'],
    ['get_next_study_item', [], 'StudyItem'],
    ['get_tutor_stats', [], 'TutorStats'],
    ['get_verse_text', [1, 1, 2, 0, 0, 0], 'VerseText'],
  ]) {
    await evaluate(`window.haqorReplies = []; import('./pkg/hub.js').then(module =>
      module.rinf_send_dart_signal_${request}(new Uint8Array(${JSON.stringify(message)}), new Uint8Array(0)))`);
    let replies;
    for (let i = 0; i < 300; i++) {
      replies = await evaluate('haqorReplies');
      if (replies.some(reply => reply.endpoint === expected || reply.endpoint === 'RequestFailed')) break;
      await pause(100);
    }
    assert.ok(replies.some(reply => reply.endpoint === expected), `${request}: ${JSON.stringify(replies)}`);
    console.log(`${request}: ${expected}`);
  }
  if (dart2js) {
    assert.equal(await evaluate("performance.getEntriesByType('resource').some(entry => entry.name.endsWith('/main.dart.js'))"), true, 'JavaScript fallback was not loaded');
  }
  await evaluate("document.querySelector('flt-semantics-placeholder')?.click()");
  // A button or menu entry by its label, or with `prefix`, by how its label starts: a card
  // reads its title and description as one.
  const tryClick = async (label, {prefix = false, tries = 100} = {}) => {
    for (let i = 0; i < tries; i++) {
      if (await evaluate(`(() => {
        const matches = text => text != null && (${prefix} ? text.startsWith(${JSON.stringify(label)}) : text === ${JSON.stringify(label)});
        const button = [...document.querySelectorAll('[role="button"], [role="menuitem"]')].find(element =>
          matches(element.getAttribute('aria-label')) || matches(element.textContent));
        if (!button) return false;
        button.click(); return true;
      })()`)) return true;
      await pause(100);
    }
    return false;
  };
  const click = async (label, options) => {
    if (!await tryClick(label, options)) throw new Error(`Button not found: ${label}`);
  };
  // A click on the bar while the page before is still closing opens no menu, so open it again.
  const choose = async (menu, item) => {
    for (let i = 0; i < 5; i++) {
      await click(menu);
      if (await tryClick(item, {tries: 30})) return;
      console.log(`${menu} did not open; trying again.`);
    }
    throw new Error(`Menu item not found: ${menu} > ${item}`);
  };
  const waitForText = async text => {
    for (let i = 0; i < 300; i++) {
      if (await evaluate(`document.querySelector('flt-semantics-host')?.textContent.includes(${JSON.stringify(text)}) === true`)) return;
      await pause(100);
    }
    throw new Error(`Screen text not found: ${text}: ${await evaluate("document.querySelector(\'flt-semantics-host\')?.textContent")}`);
  };
  // A fresh install opens on the welcome question; keep the defaults.
  await waitForText('How familiar are you with Hebrew and Greek?');
  await click('Reading Hebrew', {prefix: true});
  await choose('Learn', 'Memorise');
  await waitForText('Choose a passage');
  await click('Back');
  await choose('Learn', 'Tutor');
  await waitForText('Before you start');
  await click("No, I'm starting from scratch");
  await waitForText('Learn to read');
  await waitForText('Continue');
  await waitForText('Before we start');
  console.log('Memorise and Tutor screens rendered.');
  // The word cloud page is its own, though the app's offline worker serves it.
  await send('Page.navigate', {url: `http://127.0.0.1:${server.address().port}${base}wordcloud/#book=John&from=1&to=3`});
  let clouded = 0;
  for (let i = 0; i < 100 && !clouded; i++) {
    await pause(100);
    clouded = await evaluate("document.querySelectorAll('#cloud text').length");
  }
  assert.ok(clouded > 10, `Word cloud drew ${clouded} words`);
  assert.equal(await evaluate('navigator.serviceWorker.controller !== null'), true);
  console.log('Word cloud page drawn.');
  assert.deepEqual(exceptions, [], 'Uncaught WASM/browser exceptions');
  assert.ok(!consoleMessages.some(message => /Unsupported operation|Another exception was thrown|EXCEPTION CAUGHT/.test(message)), consoleMessages.join('\n'));
  console.log('Release web startup, references, passages and tutor passed.');
} finally {
  clearTimeout(deadline);
  ws?.close();
  chrome.kill();
  await new Promise(resolve => server.close(resolve));
  await rm(profile, {recursive: true, force: true, maxRetries: 5, retryDelay: 100});
}

// Drive the same Rinf signals as GpuWalkRenderer and examine the returned
// RGBA bytes. This function runs in the page via DevTools.
async function walkPixels() {
  const hub = await import('./pkg/hub.js');
  const original = rinfBindings.rinf_send_rust_signal_extern;
  let reply;
  rinfBindings.rinf_send_rust_signal_extern = (endpoint, message, binary) => {
    if (endpoint !== 'GpuWalkFrameDone') return original(endpoint, message, binary);
    reply({message: message.slice(), pixels: binary.slice()});
  };
  function load({positions, normals, colors, parts, layers, flags, motions, uvs, flame = -1, water = -1}) {
    const n = colors.length;
    const header = new Int32Array([n, 0, 0, flame, flame, -1, -1, -1, -1, water, water]);
    const arrays = [new Float32Array(positions), uvs ?? new Float32Array(n*6),
      new Float32Array(normals), new Uint32Array(colors), new Int16Array(parts),
      new Uint8Array(layers), new Uint8Array(flags), new Uint8Array(motions)];
    const binary = new Uint8Array(n*81);
    let offset = 0;
    for (const array of arrays) {
      binary.set(new Uint8Array(array.buffer), offset);
      offset += array.byteLength;
    }
    hub.rinf_send_dart_signal_gpu_walk_load(new Uint8Array(header.buffer), binary);
  }
  function move(face, normal) {
    const data = new Float32Array([...face,...normal]);
    hub.rinf_send_dart_signal_gpu_walk_moved(new Uint8Array(), new Uint8Array(data.buffer));
  }
  // GpuWalkFrame's little-endian bincode fields in signals/mod.rs order.
  async function render({width = 32, height = 32, eye = [0,0,0], yaw = 0, hidden = [],
                         layers = 0, lamp, glow, time = 0, dark = false, shadows = true} = {}) {
    const bytes = new DataView(new ArrayBuffer(256));
    let offset = 0;
    const u32 = v => { bytes.setUint32(offset, v, true); offset += 4; };
    const f64 = v => { bytes.setFloat64(offset, v, true); offset += 8; };
    const byte = v => bytes.setUint8(offset++, v);
    u32(width); u32(height);
    [...eye,yaw,0,1].forEach(f64);
    u32(layers); u32(0);
    u32(hidden.length); u32(0); hidden.forEach(byte); u32(-1);
    byte(!!lamp); (lamp ?? [0,0,0]).forEach(f64);
    byte(!!glow); (glow ?? [0,0,0,0]).forEach(f64);
    byte(dark); byte(false); byte(false);
    [100,1000,.5].forEach(f64);
    byte(shadows); u32(0); u32(0); u32(1); f64(time);
    const done = new Promise(resolve => { reply = resolve; });
    hub.rinf_send_dart_signal_gpu_walk_frame(new Uint8Array(bytes.buffer,0,offset), new Uint8Array());
    const {message, pixels} = await done;
    const text = new TextDecoder().decode(message.subarray(18));
    if (!text.includes('WebGPU') || !message[17] || pixels.length !== width*height*4) {
      throw Error('Unexpected GPU response ' + text);
    }
    return pixels;
  }
  try {
    // A moving red face in front of green, with water behind both.
    const wall = x => [x,-2,-2, x,2,0, x,-2,2];
    load({
      positions: [...wall(4),...wall(3),...wall(1)], normals: [1,0,0, 1,0,0, 1,0,0],
      colors: [0xffff0000,0xff00ff00,0xff0000ff], layers: [1,0,0], parts: [0,1,2],
      flags: [0,0,0], motions: [1,0,0], water: 256, uvs: new Float32Array(18).fill(270,12),
    });
    const center = async options => {
      const pixels = await render(options);
      const i = (16*32+16)*4;
      return Array.from(pixels.slice(i,i+4));
    };
    const wallPixel = options => center({eye: [6,0,0], yaw: Math.PI, ...options});
    const front = await wallPixel(), hidden = await wallPixel({hidden:[1]}), layer = await wallPixel({layers:2});
    move(wall(2),[1,0,0]);
    const behind = await wallPixel();
    // Above the frustum on the sun ray from the green wall.
    move([4,1.6,.3, 4,3.6,1.3, 4,1.6,2.3],[1,0,0]);
    const shadow = await wallPixel(), lit = await wallPixel({shadows:false});
    const gone = await wallPixel({hidden:[1]});
    move(wall(2),[1,0,0]);
    const moved = await wallPixel();

    // A fire and an intervening screen outside the camera view.
    const flame = z => [2,-.5,z-.5, 2,1,z, 2,-.5,z+.5];
    load({
      positions: [6,-5,-5, 6,5,0, 6,-5,5, ...flame(3), 4,-1,.5, 4,1.5,1.5, 4,-1,2.5],
      normals: [-1,0,0, -1,0,0, -1,0,0], colors: [0xff808080,0xffffaa22,0xff333333],
      layers: [0,1,0], parts: [0,1,2], flags: [0,8,0], motions: [0,1,0],
      flame: 256, uvs: new Float32Array(18).fill(270,6,12),
    });
    const firePixel = options => center({dark:true,hidden:[0,0,1], ...options});
    const fire = {
      lit: await firePixel(), flicker: await firePixel({time:.1}),
      hidden: await firePixel({hidden:[0,1,1]}), layer: await firePixel({layers:2}),
      blocked: await firePixel({hidden:[]}), plain: await firePixel({hidden:[],shadows:false}),
    };
    move(flame(40),[-1,0,0]);
    fire.moved = await firePixel();
    fire.pillar = await firePixel({glow:[2,2,0,2.5]});

    // The glint on beaten gold moves across the plate as the eye moves.
    async function plate(metal) {
      load({
        positions: [6,-12,-30, 6,16,0, 6,-12,30], normals: [-1,0,0],
        colors: [0xffe3b649], layers: [0], parts: [0], flags: [metal ? 130 : 2], motions: [0],
      });
      const peaks = [];
      for (const z of [-3,3]) {
        const pixels = await render({width:128, height:64, eye:[0,0,z], lamp:[1,0,0]});
        const row = Array.from({length:128}, (_,x) => pixels[(32*128+x)*4+2]);
        const peak = Math.max(...row);
        peaks.push({peak, x:row.indexOf(peak), edge:row[4]});
      }
      return peaks;
    }
    return {front, hidden, layer, behind, shadow, lit, gone, moved, fire,
      metal:await plate(true), matte:await plate(false)};
  } finally {
    rinfBindings.rinf_send_rust_signal_extern = original;
  }
}
