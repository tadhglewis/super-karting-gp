// Builds the game for the web: node tools/build.mjs [Web|Local] [folder]
// Web is what players get, in dist unless a folder is given. Local loads the multiplayer SDK from the server it is on, and has no files for phones.
// It needs nothing but Node: engine.mjs fetches Godot where there is none, and the web template is in godot/engine.
import { spawn } from 'node:child_process'; import { createHash } from 'node:crypto'; import { copyFileSync, cpSync, existsSync, mkdirSync, readdirSync, readFileSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs'; import { availableParallelism } from 'node:os'; import path from 'node:path';
import { engine } from './engine.mjs'; import { page } from './page.mjs';

const root = path.resolve(import.meta.dirname, '..'), kind = process.argv[2] ?? 'Web', out = path.resolve(process.argv[3] ?? path.join(root, 'dist'));
if (!['Web', 'Local'].includes(kind)) throw new Error('node tools/build.mjs [Web|Local] [folder]');
const godot = await engine(), began = Date.now(), say = (what) => console.log(`${((Date.now() - began) / 1000).toFixed(0)} s  ${what}`);

/** Runs Godot on a copy of the game. A script that doesn't work stops the build, as the game would stop with it. */
function run(game, args) {
  return new Promise((done, fail) => {
    const p = spawn(godot, ['--headless', '--path', game, ...args]); let log = '';
    for (const s of [p.stdout, p.stderr]) s.on('data', (d) => { log += d; });
    p.on('error', fail);
    p.on('close', (code) => {
      const lines = log.split('\n'), at = lines.findIndex((l) => /SCRIPT ERROR|Parse Error|Failed to load script/.test(l));
      if (code || at >= 0) fail(new Error(`Godot ${args[0]} ${at >= 0 ? `found a mistake:\n${lines.slice(at, at + 12).join('\n')}` : `stopped with ${code}:\n${log.slice(-1500)}`}`)); else done(log);
    });
  });
}

/** Every track but the first as a file of its own, <name>-<id>-<start of its sum>.pck, and data/packs.json in the game, which says which files belong to this build. The exports leave tracks/ out. */
async function tracks(game, name) {
  const list = {};
  for (const id of ids(game)) {
    const file = path.join(out, `${name}-${id}.pck`); await run(game, ['-s', path.join(root, 'tools/pack.gd'), '--', id, file]);
    const bytes = readFileSync(file), sha = createHash('sha256').update(bytes).digest('hex'), final = `${name}-${id}-${sha.slice(0, 8)}.pck`;
    renameSync(file, path.join(out, final)); list[id] = { file: final, size: bytes.length, sha };
  }
  writeFileSync(path.join(game, 'data/packs.json'), JSON.stringify(list));
}

/** Pictures and shapes in small files, in packed/ of the game (tools/small.gd). Shapes take half a minute a track, so those of tracks that didn't change come from the last build. */
const ids = (game) => readdirSync(path.join(game, 'tracks')).filter((id) => existsSync(path.join(game, 'tracks', id, 'data/track.json'))).sort(), small = (game, ...what) => run(game, ['-s', path.join(root, 'tools/small.gd'), '--', ...what]);
async function pictures(game) { for (const id of [undefined, ...ids(game)]) await small(game, 'pictures', ...(id ? [id] : [])); }
async function shapes(game) {
  const kept = path.join(root, 'build/shapes'), todo = [undefined, ...ids(game)], used = [], every = [path.join(root, 'tools/small.gd'), ...['game/packed.gd', 'game/world.gd', 'game/track.gd', 'project.godot'].map((f) => path.join(game, f)), ...readdirSync(path.join(game, 'shaders')).sort().filter((f) => !f.endsWith('.uid')).map((f) => path.join(game, 'shaders', f))];
  const one = async (id) => {
    const from = id ? [`tracks/${id}/world`, `tracks/${id}/data`] : ['world', 'models', 'data'], to = id ? [`tracks/${id}/world`] : ['world', 'models'], h = createHash('sha256').update(await engine());
    for (const f of [...every, ...from.flatMap((d) => readdirSync(path.join(game, d)).sort().filter((f) => !['packs.json', 'outlines.json'].includes(f)).map((f) => path.join(game, d, f)))]) h.update(readFileSync(f));
    const at = path.join(kept, `${id ?? 'game'}-${h.digest('hex').slice(0, 16)}`); used.push(path.basename(at));
    if (existsSync(at)) { cpSync(at, path.join(game, 'packed'), { recursive: true }); return; }
    await small(game, 'shapes', ...(id ? [id] : [])); for (const d of to) cpSync(path.join(game, 'packed', d), path.join(`${at}.new`, d), { recursive: true }); renameSync(`${at}.new`, at);
  };
  await Promise.all(Array.from({ length: Math.min(4, availableParallelism()) }, async () => { while (todo.length) await one(todo.shift()); }));
  for (const f of readdirSync(kept)) if (!used.includes(f)) rmSync(path.join(kept, f), { recursive: true });
}

/** data/outlines.json: the small maps on the track cards of the menu. A track comes with its own download, but its map has to be there before that. */
function outlines(game) {
  const out = {}, add = (id, file) => {
    if (!existsSync(file)) return;
    const it = JSON.parse(readFileSync(file, 'utf8')), every = Math.max(Math.floor(it.n / 110), 1), points = [], box = [Infinity, Infinity, -Infinity, -Infinity];
    for (let i = 0; i < it.n; i += every) { const x = Math.round(it.c[i * 2]), y = 0 - Math.round(it.c[i * 2 + 1]); points.push(x, y); box[0] = Math.min(box[0], x); box[1] = Math.min(box[1], y); box[2] = Math.max(box[2], x); box[3] = Math.max(box[3], y); }
    out[id] = { length: Math.round(it.length), box, points };
  };
  add('mooresville', path.join(game, 'data/track.json'));
  for (const id of readdirSync(path.join(game, 'tracks')).sort()) add(id, path.join(game, 'tracks', id, 'data/track.json'));
  writeFileSync(path.join(game, 'data/outlines.json'), JSON.stringify(out));
}

// How large the pictures are at most on a phone. The others stay as they are
const SMALL = { 2048: 'crowd marks trees sky bark', 1024: 'props props_n kart_kit0 kart_kit1 kart_kit2 driver_paint driver_relief driver_helmet asphalt sprays cars cars_m light', 1600: 'folk', 512: 'grass_n grass2 leaves grass blades' };
const most = Object.fromEntries(Object.entries(SMALL).flatMap(([size, names]) => names.split(' ').map((n) => [n, size])));

/** The same game with smaller pictures, in a copy that keeps what Godot made of them for the next time. */
function forPhones(game, copy) {
  mkdirSync(copy, { recursive: true });
  for (const f of readdirSync(copy)) if (f !== '.godot') rmSync(path.join(copy, f), { recursive: true });
  for (const f of readdirSync(game)) if (f !== '.godot') cpSync(path.join(game, f), path.join(copy, f), { recursive: true, preserveTimestamps: true });
  for (const dir of ['art', ...readdirSync(path.join(copy, 'tracks')).map((id) => `tracks/${id}/art`)]) {
    if (!existsSync(path.join(copy, dir))) continue;
    for (const f of readdirSync(path.join(copy, dir))) if (f.endsWith('.import')) {
      const at = path.join(copy, dir, f), was = readFileSync(at, 'utf8'), now = was.replace(/process\/size_limit=\d+/, `process/size_limit=${most[f.split('.')[0]] ?? 0}`);
      if (now !== was) writeFileSync(at, now);
    }
  }
}

const game = path.join(root, 'godot'), index = path.join(out, 'index.html');
rmSync(out, { recursive: true, force: true }); mkdirSync(out, { recursive: true });
outlines(game); rmSync(path.join(game, 'packed'), { recursive: true, force: true });
try {
  await run(game, ['--import']); say('imported');
  await Promise.all([shapes(game), pictures(game)]); say('shapes and pictures');
  await tracks(game, 'track'); say('tracks');
  await run(game, ['--export-release', kind, index]); say('game');
  copyFileSync(path.join(root, 'web/sheet.js'), path.join(out, 'sheet.js'));
  if (kind === 'Web') {
    const copy = path.join(root, 'build/phone/godot'); forPhones(game, copy);
    await run(copy, ['--import']); await pictures(copy); say('imported for phones');
    await tracks(copy, 'phone-track'); await run(copy, ['--export-pack', 'Web', path.join(out, 'phone.pck')]); say('phones');
  }
} finally { rmSync(path.join(game, 'data/packs.json'), { force: true }); rmSync(path.join(game, 'packed'), { recursive: true, force: true }); }      // The game itself and its tests go by art/, models/ and world/
page(index, path.join(game, 'art/logo_ink.svg'));
for (const f of readdirSync(out).sort()) console.log(statSync(path.join(out, f)).size, f);
