"""Puts the new name over the old one in the finished textures. python3 rename.py <old art> <fonts> <out art> [name]"""
import sys,cv2,numpy as np
from PIL import Image,ImageDraw,ImageFont
A,F,O=sys.argv[1:4]; NAME='SUPER KARTING GP'; k=2048/1100; ft=F+'/BarlowCondensed-ExtraBoldItalic.ttf'
def word(size=150):
    f=ImageFont.truetype(ft,size); b=f.getbbox(NAME); i=Image.new('L',(b[2]-b[0],b[3]-b[1])); ImageDraw.Draw(i).text((-b[0],-b[1]),NAME,font=f,fill=255); return np.asarray(i)
# suits: channel 3 is the ink, letters are high there and low in the two team colours
p=np.array(Image.open(A+'/driver_paint.png').convert('RGB')); r=np.array(Image.open(A+'/driver_relief.png').convert('RGB'))
S=lambda pts,o,z:np.array([[(o[0]*k+x/z),(o[1]*k+y/z)] for x,y in pts],np.float32)
def wipe(poly,thr=110):
    global p,r
    m=np.zeros(p.shape[:2],np.uint8); cv2.fillPoly(m,[poly.astype(np.int32)],255); m&=((p[...,2]>thr)*255).astype(np.uint8); m=cv2.dilate(m,np.ones((5,5),np.uint8)); p=cv2.inpaint(p,m,4,cv2.INPAINT_TELEA); r=cv2.inpaint(r,m,4,cv2.INPAINT_TELEA)
def put(quad):   # start-top, end-top, end-bottom, start-bottom as you read it
    w=word(); h,W=w.shape; M=cv2.getPerspectiveTransform(np.array([[0,0],[W,0],[W,h],[0,h]],np.float32),quad); big=cv2.GaussianBlur(w,(0,0),2); a=cv2.warpPerspective(big,M,(2048,2048),flags=cv2.INTER_AREA).astype(np.float32)[...,None]/255
    p[:]=(p*(1-a)+np.array([0,0,250],np.float32)*a).astype(np.uint8)
o=(765,600)
L=lambda pts:S([(x-640,y) for x,y in pts],o,3)
wipe(L([(790,155),(830,140),(945,430),(905,455)])); wipe(L([(1200,690),(1290,510),(1312,520),(1235,700)]))
def along(a,b,h):   # reads from a to b, h high, on the middle line
    a,b=np.array(a,float),np.array(b,float); d=(b-a)/np.linalg.norm(b-a); up=np.array([d[1],-d[0]])*h/2; return L([a+up,b+up,b-up,a-up])
put(along((925,455),(818,165),25)); put(along((1232,668),(1300,512),19))
o3=(545,560); wipe(S([(76,140),(196,140),(205,730),(80,730)],o3,3),75)
wipe(S([(x-320,y) for x,y in [(440,130),(530,130),(560,340),(625,400),(590,425),(480,400),(430,280)]],(870,490),3))
wipe(S([(72,1075-830),(200,1075-830),(200,1165-830),(72,1165-830)],(80,900),2))
Image.fromarray(p).save(O+'/driver_paint.png'); Image.fromarray(r).save(O+'/driver_relief.png')
# helmets: over the visor, four under each other, mirrored
h=np.array(Image.open(A+'/driver_helmet.png').convert('RGB')); H=512; s=1024/600
for i in range(4):
    x0,x1,y0,y1=[int(v*s) for v in(255,346,56,81)]; y0+=H*i; y1+=H*i; c=h[y0:y1,x0:x1]
    if i in(1,2): 
        # stripes behind the letters: carry on what is just under them
        c[:]=h[y1+1:y1+2,x0:x1]
    else:
        m=((c[...,2]>110)*255).astype(np.uint8); m=cv2.dilate(m,np.ones((5,5),np.uint8)); c[:]=cv2.inpaint(c,m,4,cv2.INPAINT_TELEA)
    w=cv2.flip(word(),1); W=int(96*s); hh=int(W*w.shape[0]/w.shape[1]); a=cv2.resize(cv2.GaussianBlur(w,(0,0),3),(W,hh),interpolation=cv2.INTER_AREA)[...,None]/255.; X=512-W//2; Y=(y0+y1)//2-hh//2; q=h[Y:Y+hh,X:X+W]; q[:]=(q*(1-a)+np.array([0,0,247])*a).astype(np.uint8)
Image.fromarray(h).save(O+'/driver_helmet.png')
# the backs of the seats
i=Image.new('L',(512,104)); d=ImageDraw.Draw(i); z=90
while d.textlength(NAME,font=ImageFont.truetype(ft,z))>456: z-=1
d.text((256,52),NAME,font=ImageFont.truetype(ft,z),fill=255,anchor='mm'); i.save(O+'/back_word.png')
# the board
b=Image.open(A+'/banners.png').convert('RGB'); d=ImageDraw.Draw(b); d.polygon([(72,513),(1002,513),(954,767),(24,767)],fill=(12,14,17)); z=190
while d.textlength(NAME,font=ImageFont.truetype(ft,z))>1024-190: z-=2
d.text((512,512+128),NAME,font=ImageFont.truetype(ft,z),fill=(255,255,255),anchor='mm'); b.save(O+'/banners.png')
