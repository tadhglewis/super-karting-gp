"""Sticker artwork for the karts, drawn by us with made-up sponsors. python3 stickers.py <godot/art>
The colours are masks, so that every livery can use every drawing: black = colour one, red = two, green = three, blue = white, white = black ink.
One 2048 sheet: fairing 0..2048 x 0..640, left pod 0..1024 x 660..1100, right pod 1024..2048 x 660..1100, nassau 0..560 x 1120..2048, odds and ends beside it."""
import sys,math,random
from PIL import Image,ImageDraw,ImageFont
S=2; W=2048; F='/root/kart/godot/fonts/BarlowCondensed-%s.ttf'; ONE,TWO,THREE,WHITE,INK=(0,0,0),(255,0,0),(0,255,0),(0,0,255),(255,255,255)
font=lambda n,h:ImageFont.truetype(F%n,int(h*S))
class Panel:   # draws in its own units: x 0..w, y 0..h, clipped
    def __init__(s,sheet,x,y,w,h): s.sheet,s.x,s.y,s.w,s.h=sheet,x,y,w,h; s.im=Image.new('RGB',(w*S,h*S),ONE); s.d=ImageDraw.Draw(s.im)
    def poly(s,p,c): s.d.polygon([(a*S,b*S) for a,b in p],fill=c)
    def text(s,t,cx,cy,h,c,n='ExtraBoldItalic',edge=None,ew=0,ang=0,wide=None):
        f=font(n,h); b=f.getbbox(t,stroke_width=int(ew*S)); w,hh=b[2]-b[0],b[3]-b[1]; m=Image.new('L',(w+8,hh+8)); ImageDraw.Draw(m).text((4-b[0],4-b[1]),t,font=f,fill=255,stroke_width=int(ew*S),stroke_fill=255); core=Image.new('L',m.size); ImageDraw.Draw(core).text((4-b[0]+0,4-b[1]+0),t,font=f,fill=255)
        if wide: r=(int(wide*S),m.size[1]); m=m.resize(r); core=core.resize(r)
        if ang: m=m.rotate(ang,expand=True,resample=3); core=core.rotate(ang,expand=True,resample=3)
        at=(int(cx*S-m.size[0]/2),int(cy*S-m.size[1]/2))
        if edge is not None: s.im.paste(edge,at,m)
        s.im.paste(c,at,core); s.d=ImageDraw.Draw(s.im)
    def tag(s,t,cx,cy,h,bg,fg,pad=.35):
        f=font('Bold',h); w=f.getlength(t)/S; s.d.rounded_rectangle([(cx-w/2-h*pad)*S,(cy-h*.62)*S,(cx+w/2+h*pad)*S,(cy+h*.62)*S],radius=h*.18*S,fill=bg); s.text(t,cx,cy,h,fg,'Bold')
    def flip(s): s.im=s.im.transpose(0); s.d=ImageDraw.Draw(s.im)
    def done(s): s.sheet.paste(s.im.resize((s.w,s.h),Image.LANCZOS),(s.x,s.y))
def shards(p,rnd,n,cols,y0,y1,slope,wmin,wmax):   # long torn wedges, as on real sticker kits
    for i in range(n):
        x=rnd.uniform(-.05,1.0)*p.w; w=rnd.uniform(wmin,wmax)*p.w; a=rnd.uniform(y0,y1)*p.h; t=rnd.uniform(.08,.30)*p.h; c=cols[i%len(cols)]; k=slope*rnd.uniform(.7,1.3)
        p.poly([(x,a),(x+w*.55,a-k*w*.55-t*.35),(x+w,a-k*w),(x+w*.62,a-k*w*.62+t*.25),(x+w*.7,a-k*w*.7+t*.55),(x+w*.25,a-k*w*.25+t)],c)
def dots(p,x,y,w,h,c,step=14):
    for j in range(int(h/step*1.15)):
        for i in range(int(w/step)):
            r=step*.36*(1-i/(w/step)); X=x+(i+.5*(j%2))*step; Y=y+j*step*.87
            if r>1: p.d.regular_polygon((X*S,Y*S,r*S*1.1),6,fill=c)
KITS=[dict(big='VENTIGO',names=['DUNK & SONS OIL','BOLTRIGHT','SPROCKA','QUILL TYRES','TARRA','NUTMEG TOOLS']),dict(big='MARROK',names=['HUBBA FUEL','LOOPER','DUNK & SONS OIL','GRUNTLE','PIPKIN','TARRA']),dict(big='ZEPPO',names=['QUILL TYRES','NUTMEG TOOLS','LOOPER','BOLTRIGHT','HUBBA FUEL','SPROCKA'])]
def kit(k,out):
    sh=Image.new('RGB',(W,W),ONE); rnd=random.Random(40+k); K=KITS[k]; big,nm=K['big'],K['names']
    # ---- fairing: x across the kart, seen from the front; y 0 at the rear top edge, h at the bottom of the lip
    p=Panel(sh,0,0,2048,640)
    def half(m):
        X=(lambda x:x) if not m else (lambda x:2048-x); q=lambda pts,c:p.poly([(X(a),b) for a,b in pts],c)
        if k==0:
            q([(0,150),(420,60),(760,250),(620,330),(300,250),(0,330)],TWO); q([(0,360),(330,280),(560,370),(420,440),(0,470)],THREE); q([(380,40),(760,0),(860,120),(720,210)],THREE); q([(560,360),(820,250),(900,330),(640,420)],TWO)
            q([(0,130),(420,42),(424,54),(0,144)],INK); q([(640,436),(905,340),(912,350),(660,450)],INK); q([(0,560),(700,520),(1024,600),(1024,640),(0,640)],TWO)
        elif k==1:
            for i in range(7): a=i*150-80; q([(a,470),(a+240,0),(a+320,0),(a+90,470)],TWO if i%2 else THREE)
            q([(0,470),(1024,440),(1024,470),(0,500)],WHITE); q([(0,500),(1024,470),(1024,640),(0,640)],THREE)
        else:
            q([(0,0),(500,0),(900,470),(0,470)],TWO); q([(500,0),(560,0),(960,470),(900,470)],WHITE); q([(560,0),(600,0),(1000,470),(960,470)],THREE); q([(0,300),(640,170),(760,310),(0,470)],THREE); q([(0,560),(1024,560),(1024,640),(0,640)],WHITE)
    half(0); half(1)
    if k==0: dots(p,90,90,300,120,WHITE); p.flip(); dots(p,90,90,300,120,WHITE); p.flip()
    p.text(big,1024,548,120,WHITE,edge=INK,ew=9,wide=760)
    for x in(330,1718): p.text(big,x,545,84,WHITE,edge=INK,ew=6)
    p.tag(nm[0],430,395,46,WHITE,INK); p.tag(nm[1],1618,395,46,WHITE,INK); p.tag(nm[2],690,120,38,INK,WHITE); p.tag(nm[3],1360,120,38,INK,WHITE); p.tag(nm[4],1024,330,40,TWO,WHITE)
    for x in(150,1898): p.tag(nm[5],x,250,34,INK,WHITE)
    p.done()
    # ---- pods: drawn with the front of the kart to the right (right side), y 0 at the top
    for side in(0,1):
        p=Panel(sh,1024*(1-side) if 0 else (0 if side==0 else 1024),660,1024,440); fl=(side==0)   # the left pod has its nose to the left
        X=(lambda x:1024-x) if fl else (lambda x:x); q=lambda pts,c:p.poly([(X(a),b) for a,b in pts],c)
        if k==0:
            q([(330,440),(520,120),(1024,40),(1024,130),(700,220),(610,440)],TWO); q([(640,440),(740,250),(1024,170),(1024,300),(840,330),(800,440)],THREE); q([(300,0),(520,0),(420,110),(330,90)],THREE); q([(530,0),(1024,0),(1024,22),(560,80)],TWO); q([(316,440),(508,108),(1024,26),(1024,36),(516,122),(332,440)],INK)
        elif k==1:
            for i in range(8): a=280+i*120; q([(a,440),(a+190,0),(a+255,0),(a+75,440)],TWO if i%2 else THREE)
            q([(0,370),(1024,340),(1024,440),(0,440)],THREE); q([(0,356),(1024,326),(1024,340),(0,370)],WHITE)
        else:
            q([(300,440),(640,0),(1024,0),(1024,440)],TWO); q([(260,440),(600,0),(640,0),(300,440)],WHITE); q([(620,440),(1024,190),(1024,440)],THREE)
        p.text(big,X(655),250,190,WHITE,edge=INK,ew=9,wide=520); p.tag(nm[0],X(560),395,40,INK,WHITE); p.tag(nm[1],X(880),392,40,WHITE,INK); p.tag(nm[2],X(430),62,34,WHITE,INK); p.tag(nm[4],X(830),66,34,INK,WHITE); p.done()
    # ---- nassau: y 0 at the top, 928 at the tip of the nose
    p=Panel(sh,0,1120,560,928); 
    if k==0:
        p.poly([(0,430),(170,520),(230,928),(0,928)],TWO); p.poly([(560,430),(390,520),(330,928),(560,928)],THREE); p.poly([(0,410),(176,510),(238,928),(224,928),(162,522),(0,432)],INK); p.poly([(560,410),(384,510),(322,928),(336,928),(398,522),(560,432)],INK); p.poly([(0,0),(560,0),(560,50),(0,50)],TWO); p.poly([(60,60),(0,200),(0,60)],THREE); p.poly([(500,60),(560,200),(560,60)],THREE)
    elif k==1:
        for i in range(9): p.poly([(0,330+i*120),(560,180+i*120),(560,236+i*120),(0,386+i*120)],TWO if i%2 else THREE)
    else: p.poly([(0,0),(130,0),(210,928),(0,928)],TWO); p.poly([(560,0),(430,0),(350,928),(560,928)],TWO); p.poly([(130,0),(150,0),(230,928),(210,928)],WHITE); p.poly([(430,0),(410,0),(330,928),(350,928)],WHITE)
    p.text(big,280,34,56,WHITE,edge=INK,ew=4); p.text(big,280,520,110,WHITE,edge=INK,ew=7,wide=330); p.tag(nm[3],280,620,36,INK,WHITE); p.tag(nm[5],280,690,34,WHITE,INK); p.tag(nm[1],280,755,30,INK,WHITE); p.done()
    # ---- stickers for the tank, the floor and the seat
    p=Panel(sh,600,1120,700,300); p.d.rectangle([0,0,1400,600],fill=WHITE); p.tag('HUBBA FUEL',350,95,110,INK,WHITE); p.tag('98 + 4% OIL',350,220,60,TWO,WHITE); p.done()
    p=Panel(sh,600,1440,700,600); p.d.rectangle([0,0,1400,1200],fill=THREE); p.text(big,350,150,190,WHITE,wide=600); p.text(big,350,430,190,TWO,wide=600); p.done()
    sh.save(f'{out}/kart_kit{k}.png',optimize=True)
def detail(out,N=1024):   # R scratches, G grime, B dents (height)
    import numpy as np
    rnd=random.Random(5); a=Image.new('L',(N*2,N*2)); d=ImageDraw.Draw(a)
    for i in range(1500):
        x,y=rnd.random()*2*N,rnd.random()*2*N; t=rnd.gauss(0,.35)+(1.57 if rnd.random()<.12 else 0); l=rnd.expovariate(1/60)+8; b=int(min(255,60+rnd.expovariate(1/70))); w=1 if rnd.random()<.85 else 3
        for ox in(-2*N,0,2*N):
            for oy in(-2*N,0,2*N): d.line([(x+ox,y+oy),(x+ox+l*math.cos(t),y+oy+l*math.sin(t)+rnd.gauss(0,1))],fill=b,width=w)
    sc=np.asarray(a.resize((N,N),Image.LANCZOS)).astype(float)/255
    r=np.random.default_rng(3); fy,fx=np.meshgrid(np.fft.fftfreq(N)*N,np.fft.fftfreq(N)*N,indexing='ij'); f=np.hypot(fx,fy); f[0,0]=1
    def noise(p,lo,hi=1e9): s=np.fft.ifft2(np.fft.fft2(r.normal(size=(N,N)))*f**-p*(f>lo)*(f<hi)).real; s-=s.mean(); return np.clip(.5+s/s.std()*.17,0,1)
    g=np.clip(noise(1.5,2)*.7+noise(.6,40)*.5-.1,0,1); b=noise(2.0,3,60)
    Image.fromarray((np.stack([sc,g,b],-1)*255).astype('uint8')).save(f'{out}/kart_detail.png')
if __name__=='__main__':
    for k in range(3): kit(k,sys.argv[1])
    detail(sys.argv[1])
