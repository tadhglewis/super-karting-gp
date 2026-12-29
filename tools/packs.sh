#!/bin/sh
# tools/packs.sh <folder of an imported game> <out folder> [name]: every track but the first as a file of its own, <name>-<id>-<start of its sum>.pck, and data/packs.json in the game, which says which files belong to this build. export.sh and phone.sh run this before they export; the exports leave tracks/ out.
set -e; G=${GODOT:-godot}; src=$(cd "$1" && pwd); mkdir -p "$2"; out=$(cd "$2" && pwd); n=${3:-track}; here=$(cd "$(dirname "$0")" && pwd); rm -f "$out/$n"-*.pck; cd "$src"
python3 "$here/outlines.py" . # The maps on the track cards
for d in tracks/*/; do id=$(basename "$d"); [ -f "$d/data/track.json" ] && "$G" --headless -s "$here/pack.gd" -- "$id" "$out/$n-$id.pck" 2>&1 | grep -E "FAIL|ERROR" && exit 1; done
python3 - "$out" "$n" <<'P'
import glob,hashlib,json,os,sys
o,n=sys.argv[1:]; it={}
for f in sorted(glob.glob(f'{o}/{n}-*.pck')):
    b=open(f,'rb').read(); h=hashlib.sha256(b).hexdigest(); i=os.path.basename(f)[len(n)+1:-4]; to=f'{n}-{i}-{h[:8]}.pck'; os.rename(f,f'{o}/{to}'); it[i]=dict(file=to,size=len(b),sha=h)
json.dump(it,open('data/packs.json','w')); print({k:v['size'] for k,v in it.items()})
P
