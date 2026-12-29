"""Made-up sponsors for the boards round the track, and the signs. python3 banners.py <fonts dir> <out.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
F=sys.argv[1]
W,H=1024,256
items=[("UNDERSTEER & SONS","plumbers. usually go straight on",(20,60,140),(255,255,255),(250,200,40)),
("BENT AXLE COFFEE","strong. wobbly.",(60,32,20),(245,228,200),(230,120,40)),
("SUPER KARTING GP","",(12,14,17),(255,255,255),(236,52,36)),
("GRANNY SLICKS","tyres since you were bald",(235,235,230),(20,20,22),(236,52,36)),
("BLUE FLAG INSURANCE","please let us through",(20,110,220),(255,255,255),(255,220,60)),
("LAST LAP LASAGNE","worth the wait",(180,30,25),(255,240,215),(250,190,60)),
("APEX DENTAL","closer than you think",(240,248,250),(10,110,120),(40,180,170)),
("SPIN CYCLE LAUNDRY","we have all been there",(110,40,150),(255,255,255),(255,150,210))]
im=Image.new('RGB',(W,H*8))
def font(s,b=True): return ImageFont.truetype(F+('/head.ttf' if b else '/text.ttf'),s)
for i,(a,b,bg,fg,ac) in enumerate(items):
    p=Image.new('RGB',(W,H),bg); d=ImageDraw.Draw(p)
    d.polygon([(0,0),(70,0),(20,H),(0,H)],fill=ac); d.polygon([(W,H),(W-70,H),(W-20,0),(W,0)],fill=ac)
    s=190
    while d.textlength(a,font=font(s))>W-190: s-=4
    y=H/2-(26 if b else 0); d.text((W/2,y),a,font=font(s),fill=fg,anchor='mm')
    if b: d.text((W/2,H-44),b,font=font(38,False),fill=ac if sum(abs(x-y) for x,y in zip(ac,bg))>200 else fg,anchor='mm')
    im.paste(p,(0,H*i))
im.save(sys.argv[2])
