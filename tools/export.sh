#!/bin/sh
# tools/export.sh [Local|Web]: Local loads the multiplayer SDK from the server it's on, Web from Devs Listened.
G=${GODOT:-godot}; w=${1:-Local}; d=$(echo "$w" | tr 'LW' 'lw')
cd "$(dirname "$0")/../godot" && rm -rf "../build/$d" && mkdir -p "../build/$d" && "$G" --headless --import > /dev/null 2>&1; ../tools/packs.sh . "../build/$d" track || exit 1; "$G" --headless --export-release "$w" "../build/$d/index.html" 2>&1 | grep -A2 "SCRIPT ERROR\|Parse Error\|ERROR:" | head -20; rm -f data/packs.json
cp ../web/sheet.js "../build/$d/"; python3 ../tools/loading.py "../build/$d/index.html"
if [ "$w" = Web ]; then ../tools/phone.sh > /dev/null; sed -i "s|^const engine = new Engine(GODOT_CONFIG);|// A phone gets the game with smaller pictures. ?pack=phone or ?pack=full in the address picks one.\nconst pack = new URLSearchParams(location.search).get('pack') ?? (matchMedia('(pointer: coarse)').matches \&\& Math.min(screen.width, screen.height) < 600 ? 'phone' : 'full');\nif (pack === 'phone') { GODOT_CONFIG.mainPack = 'phone.pck'; GODOT_CONFIG.fileSizes['phone.pck'] = $(stat -c %s "../build/$d/phone.pck"); }\n&|" "../build/$d/index.html"; fi
ls -l "../build/$d" | awk 'NR > 1 {print $5, $9}'
