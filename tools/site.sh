#!/bin/sh
# tools/site.sh ["what changed"]: builds the game for the web and puts only that on the branch "site", which Devs Listened plays. Then press "Sync with GitHub" on the game's studio page.
# The site has the engine of Godot 4.8 for every game already, so index.wasm must be the one of the official template without threads.
set -e; cd "$(dirname "$0")/.."; tools/export.sh Web; grep -q 'https://devslistened.tadhglewis.com/sdk/v1/multiplayer.js' build/web/index.html
R=${REMOTE:-origin}; git fetch -q "$R" site 2>/dev/null && old=$(git rev-parse FETCH_HEAD) || old=
export GIT_INDEX_FILE="$(mktemp -d)/index"; git --work-tree=build/web add -A -f .; new=$(git commit-tree "$(git write-tree)" ${old:+-p "$old"} -m "${1:-New build}"); git push -q "$R" "$new:refs/heads/site"; echo "site is $new"; git ls-tree -r -l "$new" | awk '{print $4, $5}'
