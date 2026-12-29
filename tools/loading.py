"""tools/loading.py <index.html>: gives the web page the game's own loading screen, so there is only one: it stays, with one bar, from the first byte to the menu.
The page fills the first part of the bar while it downloads, main.gd the rest (kwLoad), and then main.gd takes the screen away (kwReady). export.sh runs this.
The logo is the one that tools/logo.py draws."""
import os, sys
p = sys.argv[1]; s = open(p).read(); logo = open(os.path.join(os.path.dirname(__file__), '../godot/art/logo_ink.svg')).read().strip()
def put(a, b):
    global s
    if s.count(a) != 1: sys.exit(f'loading.py: the page of this Godot looks different, not found once: {a[:60]}')
    s = s.replace(a, b)
put('		</style>\n', '''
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
''')
put('<progress id="status-progress"></progress>', '<h1 id="kw-name" aria-label="Super Karting GP">' + logo + '</h1>\n\t\t\t<div id="kw-bar" role="progressbar" aria-label="Loading"><i></i></div>\n\t\t\t<progress id="status-progress"></progress>')
put("	let initializing = true;\n", """	let initializing = true;
	let sofar = 0;
	// Only ever forwards. The download is the first 60 percent
	window.kwLoad = (f) => { sofar = Math.max(sofar, Math.min(f, 1)); const bar = document.querySelector('#kw-bar i'); if (bar) bar.style.transform = `scaleX(${sofar})`; };
	window.kwReady = () => { statusOverlay.remove(); document.body.style.background = document.documentElement.style.background = '#08090a'; };
	kwLoad(0.02);
""")
put("					statusProgress.max = total;\n", "					statusProgress.max = total;\n					kwLoad(0.02 + 0.58 * current / total);\n")
put("			setStatusMode('hidden');\n", "			initializing = false; // The screen stays until the game says that it is ready\n			kwLoad(0.6);\n")
open(p, 'w').write(s)
