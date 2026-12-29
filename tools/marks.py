"""What years of karts leave on the track, and where the sun does not reach. python3 marks.py <godot dir> (after world.py).
marks.png: four strips of a quarter lap each, side by side. Across: 5.5 m left to 5.5 m right. Red rubber, green patches and dust (0.5 is plain), blue skid marks.
light.png: the land from above. Red how much sun, green how much sky."""
import sys,json,numpy as np,cv2
from PIL import Image
D=sys.argv[1]; T=json.load(open(D+'/data/track.json')); N=T['n']; LEN=T['length']; R=np.random.default_rng(11)
C=np.array(T['c']).reshape(-1,2); L=np.array(T['l']); RR=np.array(T['r']); line=np.array(T['line']); V=np.array(T['v']); K=np.array(T['curv'])
W=384; H=4096; TOT=H*4; HALF=5.5; PX=W/(2*HALF); PY=TOT/LEN
s=np.arange(TOT)/PY; at=lambda a:np.interp(s*N/LEN,np.arange(N+1),np.r_[a,a[0]])
def blur(a,k):
    k=int(k*N/LEN)|1; g=np.hanning(k+2)[1:-1]; g/=g.sum(); return np.convolve(np.r_[a[-k:],a,a[:k]],g,'same')[k:-k]
acc=V*np.gradient(V)*N/LEN; brake=np.clip(-blur(acc,7)/7,0,1); lat=np.clip(np.abs(V*V*K)/18,0,1); lat=blur(lat,9); go=np.clip(blur(acc,7)/4,0,1)
li,br,la,vv=at(line),at(brake),at(lat),at(V); x=HALF-(np.arange(W)+.5)/PX      # to the left is plus, as in the shader's UV.x
X=x[None]-li[:,None]
def streaks(seed,wide,long):
    q=np.random.default_rng(seed).normal(size=(TOT//long,int(W/wide))).astype('f4'); q=cv2.resize(q,(W,TOT),interpolation=cv2.INTER_CUBIC); return q/q.std()
st=.6*streaks(1,2,160)+.5*streaks(2,5,420)+.4*streaks(3,1,60)
sd=.55+.5*(1-la)[:,None]; core=np.exp(-(np.abs(X)/(sd*1.35))**2.6); wide=np.exp(-(X/2.3)**2)
rub=core*(.42+.30*la+.26*br)[:,None]*(1+.24*st)+wide*(.13+.20*la+.16*br)[:,None]*(1+.45*st)
# Skid marks: pairs, as far apart as the rear wheels, where karts brake and where they slide out of a corner
sk=np.zeros((TOT,W),'f4')
def stroke(s0,length,o0,o1,width,a,wob):
    n=max(int(length/.5),4); t=np.linspace(0,1,n); ss=s0+t*length; idx=(ss*PY).astype(int); ok=idx<TOT-2; o=np.interp(ss*N/LEN,np.arange(N),line)+o0+(o1-o0)*t**1.6+wob*np.sin(t*3+R.random()*6)
    im=np.zeros((TOT_ROI:=int(length*PY)+8,W),'f4'); y0=int(s0*PY); pts=np.stack([(HALF-o)*PX*16,(idx-y0)*16],1)[ok].astype('i4')
    for i in range(len(pts)-1): cv2.line(im,tuple(map(int,pts[i])),tuple(map(int,pts[i+1])),float(a*np.sin(np.pi*min(1,(i+1)/len(pts)*.9+.1))**.6),max(int(round(width*PX)),2),cv2.LINE_AA,4)
    y1=min(y0+im.shape[0],TOT); sk[y0:y1]=1-(1-sk[y0:y1])*(1-im[:y1-y0])
zones=np.where(brake>.35)[0]; slides=np.where(lat>.62)[0]
for k in range(230):
    i=int(R.choice(zones)) if k<130 else int(R.choice(slides)); s0=i*LEN/N-R.uniform(0,6); 
    if s0<2 or s0>LEN-25: continue
    o=R.normal(0,.75 if k<130 else .9); ln=R.uniform(3,15) if k<130 else R.uniform(4,17); drift=-np.sign(K[i])*R.uniform(0,1.6)*(k>=130)+R.normal(0,.25); a=R.uniform(.25,.85); g=.57 if R.random()<.7 else .48
    stroke(s0,ln,o-g,o-g+drift,R.uniform(.10,.15),a,.04); 
    if R.random()<.75: stroke(s0+R.uniform(-.6,.6),ln*R.uniform(.7,1.1),o+g,o+g+drift,R.uniform(.10,.15),a*R.uniform(.5,1),.04)
sk*=1+.25*np.clip(streaks(7,1,14),-2,2)
# Patches of newer asphalt, seams, dust that collects where nobody drives, oil
pl=np.full((TOT,W),.5,'f4'); big=cv2.resize(R.normal(size=(TOT//260,9)).astype('f4'),(W,TOT),interpolation=cv2.INTER_CUBIC); pl+=.045*big
for _ in range(26):
    a=int(R.uniform(0,TOT-900)); h=int(R.uniform(2,22)*PY); c0=int(R.uniform(-.1,.8)*W); w=int(R.uniform(1,4.5)*PX); v=R.uniform(-.15,.10); pl[a:a+h,max(c0,0):c0+w]+=v; cv2.rectangle(pl,(c0,a),(c0+w,a+h),.24,2)
edge=np.minimum(at(L)[:,None]-x[None],at(RR)[:,None]+x[None]); off=np.clip((np.abs(X)-2.0)/1.6,0,1)*(1-.5*core)
dust=np.clip(off*.55+np.clip(.9-edge,0,1)*.6,0,1)*(1+.35*streaks(9,8,130)); pl+=.17*np.clip(dust,0,1.3)
for _ in range(80):
    a=int(R.uniform(0,TOT)); c0=int((HALF-li[a]-R.normal(0,1.3))*PX); r=R.uniform(.05,.32); cv2.ellipse(pl,(c0,a),(max(int(r*PX),1),max(int(r*PY*R.uniform(1,2.5)),1)),0,0,360,float(R.uniform(.22,.36)),-1,cv2.LINE_AA)
for _ in range(70):      # Cracks, filled with tar
    y,c0=R.uniform(0,TOT-1200),R.uniform(20,W-20); g=R.uniform(-.25,.25) if R.random()<.6 else R.uniform(-3,3); q=[]
    for i in range(int(R.uniform(12,60))): q.append((int(c0*16),int(y*16))); y+=R.uniform(4,9); c0+=g*5+R.normal(0,2.2)
    cv2.polylines(pl,[np.array(q,'i4')],False,float(R.uniform(.16,.3)),1 if R.random()<.7 else 2,cv2.LINE_AA,4)
out=np.clip(np.dstack([rub,pl,sk]),0,1); out=np.concatenate([out[i*H:(i+1)*H] for i in range(4)],1); Image.fromarray((out*255).astype('u1')).save(D+'/art/marks.png')
if len(sys.argv)>2: sys.exit()      # A city works its light out itself (tools/city.py)
# --- light on the land
X0,X1,N0,N1=[int(v) for v in T['near'][:4]]; S=7 if X1-X0<300 else 5; w,h=(X1-X0)*S,(N1-N0)*S; J=json.load(open(D+'/world/world.json')); sun=np.array([-.52,.29,.42]); sun/=np.linalg.norm(sun); per=-sun/sun[1]     # metres along the ground for each metre of height, in x and south
tall=np.zeros((h,w),'f4')      # rows go south to north
P=lambda a,b:((a-X0)*S,(b-N0)*S)
for x1,n1,x2,n2,k,t in J['walls']:
    if k==3: continue
    cv2.line(tall,tuple(int(v) for v in P(x1,n1)),tuple(int(v) for v in P(x2,n2)),float({0:.62,1:.56,2:.95 if .06<t<.11 else (4 if t<.06 else 0)}[int(k)]),max(int(t*2*S),1))
for x,n,a,b,ht,g in J['feet']:
    c,t=np.cos(g),np.sin(g); q=[(x+c*u*a/2-t*v*b/2,n+t*u*a/2+c*v*b/2) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]; cv2.fillPoly(tall,[np.array([P(*e) for e in q]).round().astype('i4')],float(ht))
raw=np.frombuffer(__import__('zstandard').ZstdDecompressor().decompress(open(D+'/world/world.zst','rb').read()),'u1'); TR=Image.open(__file__.rsplit('/',2)[0]+'/godot/art/trees.png' if '/' in __file__ else '../godot/art/trees.png'); al=np.array(TR)[...,3].astype('f4')/255
sunv=np.ones((h,w),'f4'); cover=np.zeros((h,w),'f4')
for m in J['insts']:
    if m['kind']!='tree': continue
    b=raw[m['b'][0]:m['b'][0]+m['b'][1]].view('<f4').reshape(-1,16)
    for r in b:
        tx,tn,ht=r[3],-r[11],r[5]; k=int(r[12]+.5)%16
        if not(X0-25<tx<X1+25 and N0-30<tn<N1+25): continue
        c=al[k//4*640:k//4*640+640,k%4*640:k%4*640+640]; c=cv2.resize(c,(96,96),interpolation=cv2.INTER_AREA)[::-1]   # from the ground up
        q=np.array([-sun[2],sun[0]]); q=np.array([sun[2],sun[0]]); q/=np.linalg.norm(q); q=q*r[13]     # across the light: east, north
        o=np.array(P(tx,tn)); up=np.array([per[0],-per[2]])*ht*S; sd=q*ht*S*.5
        src=np.float32([[0,0],[96,0],[0,96]]); dst=np.float32([o-sd,o+sd,o-sd+up]); lo=np.floor(np.min([o-sd,o+sd,o-sd+up,o+sd+up],0)).astype(int)-1; hi=np.ceil(np.max([o-sd,o+sd,o-sd+up,o+sd+up],0)).astype(int)+2
        a,b2=np.maximum(lo,0),np.minimum(hi,[w,h])
        if (b2<=a).any(): continue
        M=cv2.getAffineTransform(src,dst-np.float32(a)); im=cv2.warpAffine(c,M,(int(b2[0]-a[0]),int(b2[1]-a[1])),flags=cv2.INTER_LINEAR); im=cv2.GaussianBlur(im,(0,0),.5+ht*.035); s_=np.s_[a[1]:b2[1],a[0]:b2[0]]; sunv[s_]*=1-.93*np.clip(im*1.25,0,1)
        rr=int(ht*.30*S); cv2.circle(cover,tuple(int(v) for v in o),rr,1.,-1)
# Sky that walls and trees hide
occ=np.zeros((h,w),'f4')
for rad,wt in ((.25,.30),(.7,.30),(1.8,.25),(5,.25)): b=cv2.GaussianBlur(tall,(0,0),rad*S); occ+=wt*np.clip(b/(rad*1.1+.15),0,1)
sky=np.clip(1-.75*occ,0,1)*(1-.55*cv2.GaussianBlur(cover,(0,0),2.5*S))
print('sun',sunv.mean(),'sky',sky.mean(),out.shape); Image.fromarray((np.dstack([sunv,sky,np.zeros_like(sky)])*255).astype('u1')).save(D+'/art/light.png')
