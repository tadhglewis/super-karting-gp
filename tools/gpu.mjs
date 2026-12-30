// How long the graphics chip works on a picture, in the races of the speed test: node tools/gpu.mjs <folder with a Web build> [another to compare] [--level=0]
// Runs without a window or sound, on a screen as fine as a phone's, and doesn't wait for the screen, so that what gets quicker shows. CHROME can hold the path of the browser. A computer without a graphics card gives no numbers worth reading.
import { spawn } from 'node:child_process'; import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs'; import { createServer } from 'node:http'; import os from 'node:os'; import path from 'node:path';

const args = process.argv.slice(2), folders = args.filter((a) => !a.startsWith('--')).map((f) => path.resolve(f)), said = (n, or) => args.find((a) => a.startsWith(`--${n}=`))?.split('=')[1] ?? or;
const chrome = [process.env.CHROME, '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/opt/pw-browsers/chromium', '/usr/bin/google-chrome', '/usr/bin/chromium'].find((f) => f && existsSync(f));
if (!folders.length || !chrome) throw new Error('node tools/gpu.mjs <folder> [folder], and a Chrome');
const TYPES = { html: 'text/html', js: 'text/javascript', wasm: 'application/wasm' };

// Measures whole pictures, and counts what they are made of
const WATCH = `(() => {
  const t = window.gpu = {}, get = HTMLCanvasElement.prototype.getContext; let gl, ext, now = null, wait = [];
  HTMLCanvasElement.prototype.getContext = function (k, o) { const c = get.call(this, k, o); if (k === 'webgl2' && c && !gl) { gl = c; ext = c.getExtension('EXT_disjoint_timer_query_webgl2'); window.gpuName = (() => { const e = c.getExtension('WEBGL_debug_renderer_info'); return e ? c.getParameter(e.UNMASKED_RENDERER_WEBGL) : '' })() } return c };
  const raf = requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (cb) => raf((at) => {
    const race = window.kwDrives;
    if (gl && ext) { wait = wait.filter((w) => { if (!gl.getQueryParameter(w.q, gl.QUERY_RESULT_AVAILABLE)) return true; if (!gl.getParameter(ext.GPU_DISJOINT_EXT)) (t[w.race] ??= []).push(gl.getQueryParameter(w.q, gl.QUERY_RESULT) / 1e6); gl.deleteQuery(w.q); return false }) }
    const q = race && gl && ext && wait.length < 8 ? gl.createQuery() : null; if (q) gl.beginQuery(ext.TIME_ELAPSED_EXT, q);
    cb(at); if (q) { gl.endQuery(ext.TIME_ELAPSED_EXT); wait.push({ q, race }) }
  });
})()`;

async function measure(folder) {
  const server = createServer((q, r) => { const f = path.join(folder, path.normalize(new URL(q.url, 'http://x').pathname).replace(/\/$/, '/index.html')); if (!f.startsWith(folder) || !existsSync(f)) { r.writeHead(404).end(); return } r.writeHead(200, { 'content-type': TYPES[f.split('.').pop()] ?? 'application/octet-stream' }).end(readFileSync(f)) });
  await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
  const home = mkdtempSync(path.join(os.tmpdir(), 'kart-gpu-')), more = process.platform === 'linux' ? ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] : [];
  const p = spawn(chrome, ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${home}`, '--mute-audio', '--no-first-run', '--no-default-browser-check', '--disable-gpu-vsync', '--disable-frame-rate-limit', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', ...more, 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
  try {
    const address = await new Promise((ok, no) => { let all = ''; p.stderr.on('data', (d) => { all += d; const m = all.match(/ws:\/\/\S+/); if (m) ok(m[0]) }); p.on('exit', () => no(new Error(all.slice(-500)))) });
    const ws = new WebSocket(address), open = new Map(); let n = 0, session; await new Promise((ok) => { ws.onopen = ok });
    ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.id) { const [ok, no] = open.get(m.id); open.delete(m.id); if (m.error) no(new Error(m.error.message)); else ok(m.result) } else if (m.method === 'Runtime.exceptionThrown') console.error('page:', m.params.exceptionDetails.exception?.description?.slice(0, 300)) };
    const ask = (method, params = {}) => new Promise((ok, no) => { open.set(++n, [ok, no]); ws.send(JSON.stringify({ id: n, method, params, sessionId: session })) });
    const { targetId } = await ask('Target.createTarget', { url: 'about:blank' }); session = (await ask('Target.attachToTarget', { targetId, flatten: true })).sessionId;
    await ask('Runtime.enable'); await ask('Page.enable'); await ask('Emulation.setDeviceMetricsOverride', { width: 956, height: 440, deviceScaleFactor: Number(said('dots', '3')), mobile: true }); await ask('Emulation.setTouchEmulationEnabled', { enabled: true }); await ask('Page.addScriptToEvaluateOnNewDocument', { source: WATCH });
    await ask('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/?pack=phone&kw-debug=${said('debug', 'speed,full')},level${said('level', '0')}` });
    const see = async (js) => (await ask('Runtime.evaluate', { expression: js, returnByValue: true })).result.value, until = Date.now() + Number(said('secs', 240)) * 1000;
    while (Date.now() < until && !(await see('!!window.kwSpeed'))) await new Promise((ok) => setTimeout(ok, 1000));
    const mid = (a) => a.sort((x, y) => x - y)[a.length >> 1], gpu = JSON.parse(await see('JSON.stringify(window.gpu)')), races = JSON.parse((await see('JSON.stringify(window.kwSpeed??[])')));
    console.log(`${folder}  ${await see('window.gpuName')}`);
    for (const r of races) { const g = Object.entries(gpu).find(([k]) => k.endsWith(r.says) && (k.startsWith('new_orleans') === (r.track === 'New Orleans')))?.[1] ?? []; console.log(`${r.track}, ${r.says}: graphics ${g.length ? mid(g).toFixed(2) : '?'} ms (${g.length} pictures), ${r.fps.toFixed(0)} a second, slow ${r.slow.toFixed(0)}, longest ${r.worst.toFixed(0)} ms, scripts ${r.step.toFixed(2)} + ${r.scripts.toFixed(2)} + ${r.drawing.toFixed(2)}, ${r.draws} draws, ${(r.triangles / 1000).toFixed(0)} thousand triangles, ${r.pictures.toFixed(0)} + ${r.shapes.toFixed(0)} MB, ${r.look}, opened in ${r.start.toFixed(2)} s`) }
    if (!races.length) console.log('the test did not end');
  } finally { const gone = new Promise((ok) => p.on('exit', ok)); p.kill(); await gone; server.close(); server.closeAllConnections(); rmSync(home, { recursive: true, force: true, maxRetries: 5 }) }
}
for (const f of folders) await measure(f);
