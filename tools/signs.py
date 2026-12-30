"""The way into the pits. python3 tools/signs.py
pit_sign.png: four boards, one under the other: a hundred metres to go, straight on, bear left, bear right.
pit_road.png: what is sprayed on the road through a stencil, one under the other: an arrow straight on, one that bears left, the word. Soft at the edge: shaders/track.gdshader makes it rough."""
import os,numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','godot'); BIG=4
STRAIGHT=[(-.13,0),(.13,0),(.13,.56),(.36,.56),(0,1),(-.36,.56),(-.13,.56)]
BEAR=[(.10,0),(.36,0),(.36,.40),(.06,.70),(.20,.84),(-.36,.98),(-.24,.40),(-.12,.53),(.10,.31)]
def font(name,size): return ImageFont.truetype(f'{G}/fonts/BarlowCondensed-{name}.ttf',size)
def arrow(d,p,x,y,w,h,fill,side=1): d.polygon([(x+side*a*w,y-b*h) for a,b in p],fill=fill)
def word(im,t,f,box,fill):      # As large as the box: from left, from top, wide, high
    a=f.getbbox(t); g=Image.new('L',(a[2]-a[0],a[3]-a[1])); ImageDraw.Draw(g).text((-a[0],-a[1]),t,font=f,fill=255); g=g.resize((int(box[2]),int(box[3])),Image.LANCZOS); im.paste(fill,(int(box[0]),int(box[1])),g)
W,H=512*BIG,256*BIG; im=Image.new('RGB',(W,H*4),(8,62,150)); d=ImageDraw.Draw(im); white=(244,244,244); u=H/256
for k in range(4):
    y=k*H; d.rectangle([9*u,y+9*u,W-9*u,y+H-9*u],outline=white,width=int(8*u)); f=font('ExtraBoldItalic',int(170*u))
    if k==0: word(im,'PITS',f,(40*u,y+70*u,225*u,116*u),white); word(im,'100 m',font('Bold',int(150*u)),(300*u,y+82*u,170*u,96*u),white)
    else: arrow(d,STRAIGHT if k==1 else BEAR,95*u,y+(208 if k==1 else 204)*u,150*u,160*u,white,-1 if k==3 else 1); word(im,'PITS',f,(190*u,y+70*u,270*u,116*u),white)
im.resize((512,1024),Image.LANCZOS).save(G+'/art/pit_sign.png')
S=256*BIG; im=Image.new('L',(S,S*3)); d=ImageDraw.Draw(im)
arrow(d,STRAIGHT,S*.5,S*.95,S*1.0,S*.90,255); arrow(d,BEAR,S*.5,S*1.96,S*1.0,S*.92,255); word(im,'PIT',font('Bold',S),(S*.06,S*2.07,S*.88,S*.86),255)
for y0,y1 in ((.44,.47),(1.60,1.63)): d.rectangle([0,S*y0,S,S*y1],fill=0)      # What holds the stencil together
d.rectangle([S*.0,S*2.485,S,S*2.515],fill=0)
a=np.array(im.resize((256,768),Image.LANCZOS)); a=cv2.GaussianBlur(a,(0,0),3.2); Image.fromarray(a).save(G+'/art/pit_road.png')
