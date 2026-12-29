"""Photo above, game below: python3 side.py out.jpg photo.jpg game.png x,y,w,h [photo game crop …]"""
import sys
from PIL import Image
a=sys.argv[2:]; rows=[]
for i in range(0,len(a),3):
    p=Image.open(a[i]).convert('RGB'); g=Image.open(a[i+1]).convert('RGB'); x,y,w,h=map(int,a[i+2].split(',')); g=g.crop((x,y,x+w,y+h)); H=620; rows.append((p.resize((int(p.width*H/p.height),H),1),g.resize((int(w*H/h),H),1)))
W=max(p.width+g.width+10 for p,g in rows); s=Image.new('RGB',(W,630*len(rows)-10),'white')
for i,(p,g) in enumerate(rows): s.paste(p,(0,i*630)); s.paste(g,(p.width+10,i*630))
s.save(sys.argv[1],quality=88)
