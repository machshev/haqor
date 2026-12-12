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
const webgl = process.argv.includes('--webgl');
const profile = await mkdtemp(join(tmpdir(), 'haqor-web-test-'));
const chrome = spawn(process.env.CHROME_EXECUTABLE ?? 'google-chrome', [
  '--headless=new', '--no-sandbox', '--remote-debugging-port=0',
  ...(webgl ? ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] : ['--disable-gpu']),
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
  if (webgl) {
    // A red moving wall in front of a green one. Both face the camera.
    const colors = await evaluate(`(async () => {
      const {createWalk} = await import('./walk_gl.js');
      const wall = x => [x,-2,-2, x,2,0, x,-2,2];
      // An animated water face behind both walls also exercises depth
      // preservation when the opaque shadow pass is reused.
      const renderer = createWalk({
        positions: new Float32Array([...wall(2), ...wall(3), ...wall(5)]),
        normals: new Float32Array([-1,0,0, -1,0,0, -1,0,0]),
        uvs: new Float32Array(18).fill(270,12), cell: 256, columns: 6, water: 7,
        colors: new Int32Array([0xffff0000,0xff00ff00,0xff0000ff]),
        layers: new Uint8Array([1,0,0]), parts: new Int16Array([0,1,2]),
        flags: new Uint8Array(3), motions: new Uint8Array([1,0,0]),
      });
      const center = (hidden = 0, layers = 0, shadows = false) => {
        const pixels = renderer.render({
          shadows, width: 32, height: 32, eye: [0,0,0], yaw: 0, pitch: 0, fov: 1,
          layers: [layers,0], hidden: new Uint8Array([hidden,0]), highlight: -1,
          indoor: false, dark: false, fog: [100,1000,.5], time: 0,
          lamp: [0,0,0,0], glow: [0,0,0,0],
        });
        const i = (16*32+16)*4;
        return [pixels[i], pixels[i+1]];
      };
      try {
        const initial = [center(), center(1), center(0,2)];
        renderer.move(new Float32Array([...wall(4),-1,0,0]));
        initial.push(center());
        // Above the camera frustum, across the sun ray from the green wall.
        renderer.move(new Float32Array([2,1.15,-1.4, 2,2.5,-.7, 2,1.15,.1, -1,0,0]));
        const shadow = center(0,0,true)[1];
        const cached = center(0,0,true)[1];
        const lit = center()[1];
        const hidden = center(1,0,true)[1];
        renderer.move(new Float32Array([...wall(4),-1,0,0]));
        const moved = center(0,0,true)[1];
        return {initial, shadow, cached, lit, hidden, moved, supported: renderer.rayTracing};
      } finally {
        renderer.dispose();
      }
    })()`);
    assert.deepEqual(colors.initial.map(([r,g]) => r > 100 ? 'red' : g > 100 ? 'green' : 'missing'),
      ['red', 'green', 'green', 'green']);
    assert.equal(colors.supported, true);
    assert.ok(colors.shadow + 40 < colors.lit, JSON.stringify(colors));
    assert.equal(colors.cached, colors.shadow);
    assert.equal(colors.hidden, colors.lit);
    assert.equal(colors.moved, colors.lit);
    console.log('WebGL off-screen ray-traced shadows passed.');
    console.log('WebGL depth, part and layer visibility, and movement passed.');
    // A fire outside the camera view lights a grey wall. The screen
    // between them is off the camera's centre ray and the sun ray.
    const fire = await evaluate(`(async () => {
      const {createWalk} = await import('./walk_gl.js');
      const flame = z => [2,-.5,z-.5, 2,1,z, 2,-.5,z+.5];
      const renderer = createWalk({
        positions: new Float32Array([
          6,-5,-5, 6,5,0, 6,-5,5, ...flame(3),
          4,-1,.5, 4,1.5,1.5, 4,-1,2.5,
        ]),
        normals: new Float32Array([-1,0,0, -1,0,0, -1,0,0]),
        uvs: new Float32Array(18).fill(270,6,12), cell: 256, columns: 6, flame: 7,
        colors: new Int32Array([0xff808080,0xffffaa22,0xff333333]),
        layers: new Uint8Array([0,1,0]), parts: new Int16Array([0,1,2]),
        flags: new Uint8Array([0,8,0]), motions: new Uint8Array([0,1,0]),
      });
      function sample({time = 0, screen = false, hide = false, shadows = true,
                       layers = 0, glow = [0,0,0,0]} = {}) {
        const pixels = renderer.render({
          shadows, width: 32, height: 32, eye: [0,0,0], yaw: 0, pitch: 0, fov: 1,
          layers: [layers,0], hidden: new Uint8Array([0,+hide,+!screen]), highlight: -1,
          indoor: false, dark: true, fog: [100,1000,.5], time, lamp: [0,0,0,0], glow,
        });
        const i = (16*32+16)*4;
        return Array.from(pixels.slice(i,i+4));
      }
      try {
        const lit = sample(), flicker = sample({time: .1});
        const hidden = sample({hide: true}), layer = sample({layers: 2});
        const blocked = sample({screen: true}), plain = sample({screen: true, shadows: false});
        renderer.move(new Float32Array([...flame(40),-1,0,0]));
        const moved = sample(), pillar = sample({glow: [2,20,0,2.5]});
        return {lit, flicker, hidden, layer, blocked, plain, moved, pillar};
      } finally {
        renderer.dispose();
      }
    })()`);
    assert.ok(fire.lit[0] > fire.hidden[0]+30 && fire.lit[0] > fire.lit[2], JSON.stringify(fire));
    assert.equal(fire.lit[3], 255);
    assert.notDeepEqual(fire.lit, fire.flicker);
    assert.deepEqual(fire.hidden, fire.layer);
    assert.deepEqual(fire.hidden, fire.blocked);
    assert.deepEqual(fire.hidden, fire.moved);
    assert.ok(fire.plain[0] > fire.hidden[0]+30);
    assert.ok(fire.pillar[0] > fire.hidden[0]+30);
    console.log('WebGL firelight, flicker, visibility, occlusion and movement passed.');
    // Look straight at a gold plate with a stationary lamp between it and
    // the camera. Moving the eye sideways should move the reflection across
    // the plate, while the same matte paint responds only to the lamp.
    const gold = await evaluate(`(async () => {
      const {createWalk} = await import('./walk_gl.js');
      function plate(metal) {
        const renderer = createWalk({
          positions: new Float32Array([6,-12,-30, 6,16,0, 6,-12,30]),
          normals: new Float32Array([-1,0,0]),
          uvs: new Float32Array(6), cell: 256, columns: 6,
          colors: new Int32Array([0xffe3b649]), layers: new Uint8Array(1),
          parts: new Int16Array([0]), flags: new Uint8Array([metal ? 130 : 2]),
          motions: new Uint8Array(1),
        });
        function sample(z) {
          const pixels = renderer.render({
            width: 128, height: 64, eye: [0,0,z], yaw: 0, pitch: 0, fov: 1,
            layers: [0,0], hidden: new Uint8Array(0), highlight: -1,
            indoor: false, dark: false, shadows: true, fog: [100,1000,.5],
            time: 0, lamp: [1,0,0,1], glow: [0,0,0,0],
          });
          // Blue distinguishes bright, nearly white glints from yellow gold.
          const row = Array.from({length: 128}, (_,x) => pixels[(32*128+x)*4+2]);
          const peak = Math.max(...row);
          return {peak, x: row.indexOf(peak), edge: row[4]};
        }
        try {
          return [sample(-3), sample(3)];
        } finally {
          renderer.dispose();
        }
      }
      return {metal: plate(true), matte: plate(false)};
    })()`);
    assert.ok(gold.metal[0].x > 70 && gold.metal[1].x < 58, JSON.stringify(gold));
    for (const [i, glint] of gold.metal.entries()) {
      assert.ok(glint.peak > glint.edge+80, JSON.stringify(gold));
      assert.ok(glint.peak > gold.matte[i].peak+50, JSON.stringify(gold));
    }
    console.log('WebGL view-dependent gold reflections passed.');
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
  // A button by its label, or with `prefix`, by how its label starts: a card
  // reads its title and description as one.
  const click = async (label, {prefix = false} = {}) => {
    for (let i = 0; i < 100; i++) {
      if (await evaluate(`(() => {
        const matches = text => text != null && (${prefix} ? text.startsWith(${JSON.stringify(label)}) : text === ${JSON.stringify(label)});
        const button = [...document.querySelectorAll('[role="button"]')].find(element =>
          matches(element.getAttribute('aria-label')) || matches(element.textContent));
        if (!button) return false;
        button.click(); return true;
      })()`)) return;
      await pause(100);
    }
    throw new Error(`Button not found: ${label}`);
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
  await click('Memorise');
  await waitForText('Choose a passage');
  await click('Back');
  await click('Tutor');
  await waitForText('Before you start');
  await click("No, I'm starting from scratch");
  await waitForText('Learn to read');
  await waitForText('Continue');
  await waitForText('Before we start');
  console.log('Memorise and Tutor screens rendered.');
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
