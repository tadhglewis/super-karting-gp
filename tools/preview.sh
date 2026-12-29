#!/bin/sh
# tools/preview.sh: the Web build as a private Claude artifact (build/preview). #speed in the address shows the frame rate.
cd "$(dirname "$0")/.." && rm -rf build/preview && cp -r build/web build/preview && rm -f build/preview/index.png
cd build/preview; gzip -9 -n -c index.wasm | base64 -w0 > engine.txt; base64 -w0 index.pck | split -n 3 -d -a 1 --additional-suffix=.txt - game; base64 -w0 phone.pck | split -n 2 -d -a 1 --additional-suffix=.txt - phone; for t in *track-*.pck; do base64 -w0 "$t" > "${t%.pck}.txt"; rm "$t"; done; rm index.wasm index.pck phone.pck; cp ../../web/engine-text.js engine-text.js; cd ../..
python3 - <<'E'
p='build/preview/index.html'; s=open(p).read()
s=s.replace('<script src="https://devslistened.tadhglewis.com/sdk/v1/multiplayer.js"></script>','').replace(' src="index.png"','')
s=s.replace('<script src="sheet.js">','<script src="engine-text.js"></script><script src="sheet.js">')
s=s.replace('<title>Super Karting GP</title>','<title>Super Karting GP</title>\n<meta name="claude:search" content="A realistic 3D go-kart racing game: a sprint, an endurance race with a pit stop, or practice, against computer drivers on a track traced from a laser scan. Tyre wear, damage, flags and penalties. Keyboard, controller or touch.">')
s=s.replace('</body>',"""<div id="speed" style="position:fixed;left:8px;bottom:8px;font:14px monospace;color:#fff;background:#000a;padding:4px 8px" hidden></div>
<script>{ const el = document.getElementById('speed'); if (['#speed', '#watch'].includes(location.hash)) setInterval(() => { const k = window.kw; el.hidden = !k; if (k) el.textContent = `${k.fps} fps, physics ${k.physics} ms, frame ${k.process} ms, draws ${k.draws}, size ${k.scale}, ${k.light ? 'plain' : 'full'}` }, 500) }</script>
	</body>""")
open(p,'w').write(s)
E
rm -rf /home/user/kart-preview; mkdir -p /home/user/kart-preview; cp build/preview/* /home/user/kart-preview/; ls -l /home/user/kart-preview
