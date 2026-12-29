#!/bin/sh
# tools/driver.sh [folder] [all]: the driver from start to finish. "all" also runs the cloth again (90 s); without it the folder must hold d.blend and cloth.npy
D=${1:-/tmp/drv}; mkdir -p "$D"; cd "$(dirname "$0")/.."
[ "$2" = all ] && python3 tools/blender/driver2.py "$D/d.blend"
python3 tools/blender/driver3.py "$D/d.blend" "$D/cloth.npy" "$D" && python3 tools/blender/helmet.py "$D" && python3 tools/driver_paint.py "$D" godot/art && python3 tools/blender/driver_glb.py "$D" godot/models/driver.glb
cd godot && godot --headless --import >/dev/null 2>&1; godot --headless -s tools/bake_driver.gd 2>&1 | grep tris
