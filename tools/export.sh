#!/bin/sh
# tools/export.sh [Local|Web]: Local loads the multiplayer SDK from the server it's on, Web from Devs Listened.
G=${GODOT:-godot}; w=${1:-Local}; d=$(echo "$w" | tr 'LW' 'lw')
cd "$(dirname "$0")/../godot" && rm -rf "../build/$d" && mkdir -p "../build/$d" && "$G" --headless --export-release "$w" "../build/$d/index.html" 2>&1 | grep -A2 "SCRIPT ERROR\|Parse Error\|ERROR:" | head -20
cp ../web/sheet.js "../build/$d/"
if [ "$w" = Web ]; then cp ../web/engine.js "../build/$d/"; gzip -9 -n -c "../build/$d/index.wasm" > "../build/$d/engine.bin"; rm "../build/$d/index.wasm"; fi
ls -l "../build/$d" | awk 'NR > 1 {print $5, $9}'
