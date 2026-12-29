#!/bin/bash
# Draws the moving cover: render.sh <work folder> <godot> <ffmpeg> [size, "[1920,1080]"] [level, 3] [samples, 12] [every nth picture, 1]
# One job at a time and without sound. Pieces that are there already are not drawn again. The opening is drawn by the game as it was
# for the cover picture, so that it starts on exactly that moment, and the rest by a later version that has the cities and the weather.
set -euo pipefail
W=$1; G=$2; F=$3; SIZE=${4:-[1920,1080]}; LEVEL=${5:-3}; SAMPLES=${6:-12}; EVERY=${7:-1}
HERE=$(cd "$(dirname "$0")" && pwd); REPO=$(cd "$HERE" && git rev-parse --show-toplevel); mkdir -p "$W/pieces"; W=$(cd "$W" && pwd)
for v in old:6c06ea3 new:df1818a mel:b665eb5; do
  d=$W/${v%%:*}; [ "$(cat "$d/ready" 2>/dev/null)" = "${v##*:}" ] && continue
  rm -rf "$d"
  mkdir -p "$d"; git -C "$REPO" archive "${v##*:}" godot | tar x -C "$d"
  [ "${v%%:*}" = old ] && cp "$HERE"/art/*.png "$d/godot/art/"      # The later version has the new name already
  python3 - "$d/godot/game/main.gd" <<'P'
import sys; f=sys.argv[1]; s=open(f).read(); s=s.replace('Engine.time_scale = 0.25;','Engine.time_scale = 1.0;').replace('func _is_slow() -> bool:\n','func _is_slow() -> bool:\n\treturn false\n',1); open(f,'w').write(s)
P
  "$G" --headless --path "$d/godot" --import > "$W/import-${v%%:*}.log" 2>&1 || true
  echo "${v##*:}" > "$d/ready"
done
for d in old new mel; do cp "$HERE/cover.gd" "$W/$d/godot/test/"; done
python3 "$HERE/plan.py" "$W/pieces" "$W/old/godot" "$W/new/godot" "$F" "$SIZE" "$LEVEL" "$EVERY" "$SAMPLES"
last=
for p in "$W"/pieces/*.json; do
  n=${p%.json}; before=$last; last=$n.log; [ -f "$n.done" ] && continue
  [ -z "$before" ] || python3 - "$p" "$before" <<'P'
import json,re,sys      # The hands start where they were at the end of the piece before
m=re.search(r"^end steer (\S+)",open(sys.argv[2]).read(),re.M); p=json.load(open(sys.argv[1])); p["clip"]["steer"]=float(m[1]); json.dump(p,open(sys.argv[1],"w"))
P
  echo "$(date +%H:%M:%S) $(basename "$n")"; g=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["game"])' "$p")
  nice -n 10 "$G" --path "$g" --rendering-method gl_compatibility --disable-vsync --audio-driver Dummy --fixed-fps 60 --position 40,60 -s test/cover.gd -- "$p" > "$n.log" 2>&1
  grep -E "^(begin|speed|end)|SCRIPT ERROR" "$n.log" || true; grep -q "^end" "$n.log"; touch "$n.done"
done
if [ "$SAMPLES" -gt 1 ]; then
  : > "$W/list.txt"; for m in "$W"/pieces/*.mkv; do echo "file '$m'" >> "$W/list.txt"; done
  "$F" -v error -y -f concat -safe 0 -i "$W/list.txt" -vf "scale=out_color_matrix=bt709:out_range=tv:flags=lanczos+accurate_rnd+full_chroma_int,format=yuv444p" -r 60 -c:v libx264 -qp 8 -preset fast -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv "$W/master.mkv"
  ls -la "$W/master.mkv"
fi
