#!/bin/sh
# tools/phone.sh: the same game with smaller pictures for phones, as build/web/phone.pck. The first run takes a minute; it keeps its own copy in build/phone.
G=${GODOT:-godot}; cd "$(dirname "$0")/.."; mkdir -p build/phone/godot; find build/phone/godot -mindepth 1 -maxdepth 1 ! -name .godot -exec rm -rf {} +; (cd godot && tar cf - --exclude=.godot .) | tar xf - -C build/phone/godot
python3 - <<'P'
import glob,re
SMALL={2048:'crowd marks trees sky bark',1024:'props props_n kart_kit0 kart_kit1 kart_kit2 driver_paint driver_relief driver_helmet asphalt sprays cars cars_m light',1600:'folk',512:'grass_n grass2 leaves grass blades'}
want={n:k for k,v in SMALL.items() for n in v.split()}
for f in glob.glob('build/phone/godot/art/*.import')+glob.glob('build/phone/godot/tracks/*/art/*.import'):
    n=f.split('/')[-1].split('.')[0]; s=open(f).read(); t=re.sub(r'process/size_limit=\d+',f'process/size_limit={want.get(n,0)}',s)
    if t!=s: open(f,'w').write(t)
P
cd build/phone/godot; timeout 300 "$G" --headless --import 2>&1 | grep -E "SCRIPT ERROR|ERROR:" | head -5; ../../../tools/packs.sh . ../../web phone-track; "$G" --headless --export-pack Web "../../web/phone.pck" 2>&1 | grep -A2 "SCRIPT ERROR\|Parse Error" | head; ls -l ../../web/phone.pck
