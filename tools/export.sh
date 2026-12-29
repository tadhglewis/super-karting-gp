#!/bin/sh
# tools/export.sh [Local|Web]: build.mjs into build/local or build/web, where the tests look for it. GODOT=<path> uses that Godot.
cd "$(dirname "$0")/.." && exec node tools/build.mjs "${1:-Local}" "build/$(echo "${1:-Local}" | tr LW lw)"
