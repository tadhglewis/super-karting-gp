// How long the graphics chip works on a picture, in the races of the speed test: node tools/gpu.mjs <folder with a Web build> [another to compare] [--level=0]
// What each thing in the picture costs: node tools/gpu.mjs <folder> --debug=probe,full --level=2
// Old against new in one and the same moment, which a Mac that gets hot and slow can't spoil: node tools/gpu.mjs <folder> --debug=probe,full --level=2 --old=origin/main
// Ways to look shadows up for less: node tools/gpu.mjs <folder> --debug=probe,full,steps --level=2
// Runs without a window or sound, on a screen as fine as a phone's, and doesn't wait for the screen, so that what gets quicker shows. CHROME can hold the path of the browser. Races differ a little each time, so give the folders more than once, in turns: old new new old.
import { execFileSync, spawn } from 'node:child_process'; import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs'; import { createServer } from 'node:http'; import os from 'node:os'; import path from 'node:path';

const args = process.argv.slice(2), folders = args.filter((a) => !a.startsWith('--')).map((f) => path.resolve(f)), said = (n, or) => args.find((a) => a.startsWith(`--${n}=`))?.split('=')[1] ?? or;
const chrome = [process.env.CHROME, '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/opt/pw-browsers/chromium', '/usr/bin/google-chrome', '/usr/bin/chromium'].find((f) => f && existsSync(f));
if (!folders.length || !chrome) throw new Error('node tools/gpu.mjs <folder> [folder], and a Chrome');
const TYPES = { html: 'text/html', js: 'text/javascript', wasm: 'application/wasm' };

// After each picture the page waits until the chip is done with it. What it still had to do then is the number that counts: the timer that browsers have for this says 0 on a Mac.
const WATCH = `(() => {
  const t = window.gpu = {}, get = HTMLCanvasElement.prototype.getContext, one = new Uint8Array(4); let gl;
  HTMLCanvasElement.prototype.getContext = function (k, o) { const c = get.call(this, k, o); if (k === 'webgl2' && c && !gl) { gl = c; window.gpuName = (() => { const e = c.getExtension('WEBGL_debug_renderer_info'); return e ? c.getParameter(e.UNMASKED_RENDERER_WEBGL) : '' })() } return c };
  const raf = requestAnimationFrame.bind(window), sync = () => { const was = gl.getParameter(gl.READ_FRAMEBUFFER_BINDING); gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, one); gl.bindFramebuffer(gl.READ_FRAMEBUFFER, was) };
  window.requestAnimationFrame = (cb) => raf((at) => { const race = gl && window.kwDrives, a = performance.now(); cb(at); if (race) { const b = performance.now(); sync(); (t[race] ??= []).push([b - a, performance.now() - b]) } });
})()`;

// Godot looks a shadow up in every step and keeps one answer. This gives its programs a switch, kwOnce, that looks only in the step that counts. It prints how many programs have the switch, so that a Godot that says it in other words shows.
const ONCE = `(() => {
  const all = WebGL2RenderingContext.prototype, was = all.shaderSource, link = all.linkProgram, attach = all.attachShader, mine = new WeakSet(), programs = new Map(); let gl;
  const look = (at) => 'sample_shadow(directional_shadow_atlas, directional_shadows[directional_shadow_index].shadow_atlas_pixel_size, ' + at + ')', line = (n) => 'float shadow' + n + ' = ' + look('shadow_coord' + (n > 1 ? n : '')) + ';';
  const near = 'depth_z < light_split_offsets.x ? shadow_coord : ', both = (n, which) => { const ns = [1, 2, 3, 4].slice(0, n); return 'float ' + ns.map((i) => 'shadow' + i).join(', ') + '; if (kwOnce) { shadow1 = ' + look(near + which) + '; ' + ns.slice(1).map((i) => 'shadow' + i + ' = shadow1;').join(' ') + ' } else { ' + ns.map((i) => line(i).slice(6)).join(' ') + ' }' };
  all.shaderSource = function (shader, text) {
    const at = text.split(line(1));
    if (at.length === 3 && at[1].includes(line(2)) && [2, 3, 4].every((n) => at[2].includes(line(n)))) {
      text = at[0].replace('float sample_shadow(', 'uniform bool kwOnce;\\nfloat sample_shadow(') + both(2, 'shadow_coord2') + at[1] + both(4, 'depth_z < light_split_offsets.y ? shadow_coord2 : depth_z < light_split_offsets.z ? shadow_coord3 : shadow_coord4') + at[2];
      for (const n of [2, 3, 4]) text = text.replaceAll(line(n), (l, i) => /[{;] $/.test(text.slice(0, i)) ? l : ''); mine.add(shader);
    }
    return was.call(this, shader, text);
  };
  all.attachShader = function (p, s) { if (mine.has(s)) { gl = this; programs.set(p, undefined) } return attach.call(this, p, s) };
  window.kwOnce = (on) => { if (!gl) return; const now = gl.getParameter(gl.CURRENT_PROGRAM); let n = 0; for (const [p, at] of programs) { if (!gl.isProgram(p) || !gl.getProgramParameter(p, gl.LINK_STATUS)) continue; const to = at === undefined ? gl.getUniformLocation(p, 'kwOnce') : at; programs.set(p, to); if (to) { gl.useProgram(p); gl.uniform1i(to, on); n++ } } gl.useProgram(now); window.kwSwitches = n };
})()`;
// The shaders that another version has in a different form, with what they include written into them
const show = (ref, f) => { try { return execFileSync('git', ['show', `${ref}:godot/shaders/${f}`], { cwd: path.join(import.meta.dirname, '..'), encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }) } catch { return '' } };
const whole = (ref, f) => show(ref, f).replace(/^#include "res:\/\/shaders\/([^"]+)"/gm, (_, g) => whole(ref, g));
const old = {}; if (said('old')) for (const f of execFileSync('git', ['ls-tree', '--name-only', `${said('old')}:godot/shaders`], { cwd: path.join(import.meta.dirname, '..'), encoding: 'utf8' }).split('\n')) if (f.endsWith('.gdshader') && f !== 'grade.gdshader') { const a = whole(said('old'), f), b = whole('HEAD', f); if (b && a !== b) old[f.slice(0, -9)] = a }

async function measure(folder) {
  const server = createServer((q, r) => { const f = path.join(folder, path.normalize(new URL(q.url, 'http://x').pathname).replace(/\/$/, '/index.html')); if (!f.startsWith(folder) || !existsSync(f)) { r.writeHead(404).end(); return } r.writeHead(200, { 'content-type': TYPES[f.split('.').pop()] ?? 'application/octet-stream' }).end(readFileSync(f)) });
  await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
  const home = mkdtempSync(path.join(os.tmpdir(), 'kart-gpu-')), more = process.platform === 'linux' ? ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] : [];
  const p = spawn(chrome, ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${home}`, '--mute-audio', '--no-first-run', '--no-default-browser-check', '--disable-gpu-vsync', '--disable-frame-rate-limit', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', ...more, 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
  try {
    const address = await new Promise((ok, no) => { let all = ''; p.stderr.on('data', (d) => { all += d; const m = all.match(/ws:\/\/\S+/); if (m) ok(m[0]) }); p.on('exit', () => no(new Error(all.slice(-500)))) });
    const ws = new WebSocket(address), open = new Map(); let n = 0, session; await new Promise((ok) => { ws.onopen = ok });
    ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.id) { const [ok, no] = open.get(m.id); open.delete(m.id); if (m.error) no(new Error(m.error.message)); else ok(m.result) } else if (m.method === 'Inspector.targetCrashed' || m.method === 'Target.detachedFromTarget') { console.log('The page is gone:', JSON.stringify(m.params)); process.exitCode = 1; } else if (m.method === 'Runtime.exceptionThrown') console.error('page:', m.params.exceptionDetails.exception?.description?.slice(0, 300)) };
    const ask = (method, params = {}) => new Promise((ok, no) => { open.set(++n, [ok, no]); ws.send(JSON.stringify({ id: n, method, params, sessionId: session })) });
    const { targetId } = await ask('Target.createTarget', { url: 'about:blank' }); session = (await ask('Target.attachToTarget', { targetId, flatten: true })).sessionId;
    await ask('Runtime.enable'); await ask('Inspector.enable'); await ask('Page.enable'); await ask('Emulation.setDeviceMetricsOverride', { width: 956, height: 440, deviceScaleFactor: Number(said('dots', '3')), mobile: true }); await ask('Emulation.setTouchEmulationEnabled', { enabled: true }); await ask('Page.addScriptToEvaluateOnNewDocument', { source: `window.kwOld = ${JSON.stringify(old)};` + (said('debug', '').includes('steps') ? ONCE + ';' : '') + WATCH });
    await ask('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/?pack=phone&kw-debug=${said('debug', 'speed,full')},level${said('level', '0')}` });
    const see = async (js) => (await ask('Runtime.evaluate', { expression: js, returnByValue: true })).result.value, until = Date.now() + Number(said('secs', 240)) * 1000;
    const probe = said('debug', '').includes('probe'); let told = 0;
    while (Date.now() < until && !(await see('!!(window.kwSpeed||window.kwProbe)'))) {
      await new Promise((ok) => setTimeout(ok, 1000)); if (!probe) continue;
      for (const c of JSON.parse(await see(`JSON.stringify((window.kwProbeSoFar??[]).slice(${told}))`))) { told++; const { everything, ...rest } = c.ms; console.log(`${c.race}, ${c.look}: ${everything} ms. ${said('old') || said('debug', '').includes('steps') ? 'With' : 'Without'}: ${Object.entries(rest).sort((x, y) => x[1] - y[1]).map(([k, v]) => `${k} ${v > everything ? '+' : ''}${(v - everything).toFixed(1)} ±${c.unsure[k]}`).join(', ')}`) }
    }
    if (probe && said('debug').includes('steps')) console.log(`${await see('window.kwSwitches ?? 0')} programs with a switch for one lookup`);
    if (probe) return;
    const mid = (a) => a.sort((x, y) => x - y)[a.length >> 1], gpu = JSON.parse(await see('JSON.stringify(window.gpu)')), races = JSON.parse((await see('JSON.stringify(window.kwSpeed??[])')));
    console.log(`${folder}  ${await see('window.gpuName')}`);
    for (const r of races) { const g = Object.entries(gpu).find(([k]) => k.endsWith(r.says) && (k.startsWith('new_orleans') === (r.track === 'New Orleans')))?.[1] ?? []; console.log(`${r.track}, ${r.says}: graphics ${g.length ? mid(g.map((v) => v[1])).toFixed(2) : '?'} ms, everything ${g.length ? mid(g.map((v) => v[0] + v[1])).toFixed(2) : '?'} ms (${g.length} pictures), ${r.fps.toFixed(0)} a second, slow ${r.slow.toFixed(0)}, longest ${r.worst.toFixed(0)} ms, scripts ${r.step.toFixed(2)} + ${r.scripts.toFixed(2)} + ${r.drawing.toFixed(2)}, ${r.draws} draws, ${(r.triangles / 1000).toFixed(0)} thousand triangles, ${r.pictures.toFixed(0)} + ${r.shapes.toFixed(0)} MB, ${r.look}, opened in ${r.start.toFixed(2)} s`) }
    if (!races.length) console.log('the test did not end');
  } finally { const gone = new Promise((ok) => p.on('exit', ok)); p.kill(); await gone; server.close(); server.closeAllConnections(); rmSync(home, { recursive: true, force: true, maxRetries: 5 }) }
}
for (const f of folders) await measure(f);
