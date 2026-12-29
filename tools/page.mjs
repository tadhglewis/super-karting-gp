// Turns the page that Godot exports into the game's own: one loading screen from the first byte to the menu, and smaller pictures for phones.
import { readFileSync, statSync, writeFileSync } from 'node:fs'; import path from 'node:path';

const STYLE = `
/* The same picture as _loading() in main.gd */
html, body { background: #f5ba0d; }
#status { background: #f5ba0d; }
#status-progress, #status-splash { display: none !important; }
#kw-name { margin: 0; line-height: 0; }
#kw-name svg { width: min(72vw, 110vh); height: auto; }
#status:has(#status-notice[style*="block"]) #kw-name { margin-bottom: 1rem; }
#kw-bar { position: absolute; inset: auto 0 0; height: max(6px, min(2.5vh, 4vw)); background: #0000002e; }
#kw-bar i { display: block; height: 100%; background: #090a0b; transform: scaleX(0); transform-origin: 0 0; transition: transform 0.4s ease-out; }
		</style>
`;

// The page fills the first part of the bar while it downloads, main.gd the rest (kwLoad), and then main.gd takes the screen away (kwReady)
const BAR = `	let initializing = true;
	let sofar = 0;
	// Only ever forwards. The download is the first 60 percent
	window.kwLoad = (f) => { sofar = Math.max(sofar, Math.min(f, 1)); const bar = document.querySelector('#kw-bar i'); if (bar) bar.style.transform = \`scaleX(\${sofar})\`; };
	window.kwReady = () => { statusOverlay.remove(); document.body.style.background = document.documentElement.style.background = '#08090a'; };
	kwLoad(0.02);
`;

const phone = (size) => `// A phone gets the game with smaller pictures. ?pack=phone or ?pack=full in the address picks one.
const pack = new URLSearchParams(location.search).get('pack') ?? (matchMedia('(pointer: coarse)').matches && Math.min(screen.width, screen.height) < 600 ? 'phone' : 'full');
if (pack === 'phone') { GODOT_CONFIG.mainPack = 'phone.pck'; GODOT_CONFIG.fileSizes['phone.pck'] = ${size}; }
`;

/** `logo` is the file that tools/logo.py draws. */
export function page(file, logo) {
  let html = readFileSync(file, 'utf8');
  const put = (from, to) => {
    if (html.split(from).length !== 2) throw new Error(`The page of this Godot looks different, not found once: ${from.slice(0, 60)}`);
    html = html.replace(from, () => to);
  };
  put('		</style>\n', STYLE);
  put('<progress id="status-progress"></progress>', `<h1 id="kw-name" aria-label="Super Karting GP">${readFileSync(logo, 'utf8').trim()}</h1>\n\t\t\t<div id="kw-bar" role="progressbar" aria-label="Loading"><i></i></div>\n\t\t\t<progress id="status-progress"></progress>`);
  put('	let initializing = true;\n', BAR);
  put('					statusProgress.max = total;\n', '					statusProgress.max = total;\n					kwLoad(0.02 + 0.58 * current / total);\n');
  put("			setStatusMode('hidden');\n", '			initializing = false; // The screen stays until the game says that it is ready\n			kwLoad(0.6);\n');
  const small = statSync(path.join(path.dirname(file), 'phone.pck'), { throwIfNoEntry: false });
  if (small) put('const engine = new Engine(GODOT_CONFIG);', `${phone(small.size)}const engine = new Engine(GODOT_CONFIG);`);
  writeFileSync(file, html);
}
