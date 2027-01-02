#!/bin/sh
# tools/check.sh: run it before every push to main. A race alone, hits between people with delay, and what can happen in a room, all at the same time in about a minute. Prints what is wrong, or "all fine".
cd "$(dirname "$0")/../godot"; G=${GODOT:-godot}; o=$(mktemp -d); command -v "$G" > /dev/null || { echo "No Godot: set GODOT"; exit 1; }
"$G" --headless --import > "$o/import" 2>&1
one() { n=$1; shift; timeout 170 "$G" --headless -s "$@" > "$o/$n" 2>&1 || echo "FAIL  did not finish" >> "$o/$n"; }
one minimap test/minimap.gd --fixed-fps 60 &
one names test/names.gd --fixed-fps 60 &
one addon test/addon.gd &
one craft test/craft.gd &
one lineup test/lineup.gd --fixed-fps 60 &
one saves test/saves.gd --fixed-fps 60 &
one uphill test/uphill.gd &
one race test/race.gd -- 3 0 2 8 &
one talk test/talk.gd --fixed-fps 60 -- 3 0 7 2 &
one feud test/feud.gd &
one wear test/wear.gd &
one sky test/sky.gd &
one heat test/heat.gd &
one flip test/flip.gd &
for k in friends host drop finish many; do one "room-$k" test/net/rooms.gd -- $k & done; wait
for k in public sleep alone away cheat late_cheat shortcut; do one "room-$k" test/net/rooms.gd -- $k & done; one bump test/net/bump.gd -- behind & one after test/net/after.gd -- 55 18 8 0.5 side & one smooth test/net/smooth.gd & one walls test/net/walls.gd & one look test/net/look.gd & one fight test/net/fight.gd -- 100 55 8 stop & one pause test/pause.gd & wait
grep -q "cost" "$o/race" || echo "FAIL  the race did not end" >> "$o/race"; if grep -H "FAIL\|SCRIPT ERROR\|Parse Error" "$o"/*; then echo "Everything they said is in $o"; exit 1; fi
grep -ho "cost .*" "$o/race"; echo "all fine"
