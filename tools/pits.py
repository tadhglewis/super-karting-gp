"""The pit lane. python3 tools/pits.py. The scan has the real one: 3 m wide, with grass over its edges. This makes it 5.6 m wide where the real one runs, and flat across,
and lays out boxes at an angle: you turn in from the lane, and leave ahead onto a second lane beside the garages. Reads the scan in geo/, so it can run again and again.
Writes data/pits.json, data/ground.*, data/near.u16 and art/land.png. Then run world.py."""
import json,sys,numpy as np,cv2
from PIL import Image
from scipy.interpolate import splprep,splev
from scipy.ndimage import gaussian_filter1d as soft
D='godot/'; T=json.load(open(D+'data/track.json')); C=np.array(T['c']).reshape(-1,2); L=np.array(T['l']); RR=np.array(T['r']); N=len(C)
d=np.roll(C,-1,0)-np.roll(C,1,0); H=d/np.linalg.norm(d,axis=1)[:,None]; LF=np.stack([-H[:,1],H[:,0]],1)
HALF=2.8; TURN=np.radians(42); R=7.0; OUT=7.1; STEP=4.4; COUNT=8
def edge(p):
    p=np.atleast_2d(p); i=((p[:,None]-C[None])**2).sum(2).argmin(1); lat=((p-C[i])*LF[i]).sum(1); return np.where(lat>0,lat-L[i],-lat-RR[i]),i,np.sign(lat)
def beside(i,gap,side): i%=N; return C[i]+LF[i]*side*((L if side>0 else RR)[i]+gap)
def along(P,step):
    P=np.array(P,float); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; u=np.linspace(0,s[-1],max(int(round(s[-1]/step)),1)+1); return np.stack([np.interp(u,s,P[:,k]) for k in (0,1)],1)
def smooth(P): t,_=splprep(np.array(P,float).T,s=len(P)*.06,k=3); return np.stack(splev(np.linspace(0,1,1500),t),1)
_,a,sa=edge([-37,127]); _,b,sb=edge([-71,-51]); a,b,sa,sb=int(a[0]),int(b[0]),sa[0],sb[0]
ease=lambda t:t*t*(3-2*t)
head=[beside(a+k,-1.9+(HALF+1.9)*ease(np.clip((k+30)/28,0,1)),sa) for k in range(-44,1,4)]
tail=[beside(b+k,HALF-(HALF+1.9)*ease(np.clip((k-4)/26,0,1)),sb) for k in range(6,46,4)]
mid=[(-28,131.2),(-20,130.8),(-10,128.9),(0,126.1),(10,124.3),(18,121.4),(25.5,117),(31,111),(34,104),(33.7,96.5),(30,88),(25.6,80),(20.8,71),(15.8,62),(11.4,53),(8.2,44),(6.2,36),(3,27),(-2.5,18),(-10.5,11.8),(-20,7.6),(-26.2,2.8),(-32.2,-3),(-37.5,-9),(-42.5,-15.6),(-46.7,-21.6),(-50.9,-28),(-54.8,-34),(-58.7,-40),(-63,-46)]
A=along(smooth(head+mid+tail),1.0); hd=np.gradient(A,axis=0); hd/=np.linalg.norm(hd,axis=1)[:,None]; lf=np.stack([-hd[:,1],hd[:,0]],1)
near=lambda p:int(np.hypot(*(A-p).T).argmin())
# The boxes: the nose of the kart points TURN to the left of the lane
i0=near((29,86)); boxes=[]; turn_in=[]
for k in range(COUNT):
    s=i0+k*STEP; i=int(s); f=s-i; p=A[i]*(1-f)+A[i+1]*f; h=hd[i]; o=lf[i]; e=h*np.cos(TURN)+o*np.sin(TURN); c=p+o*OUT/2
    boxes.append([float(c[0]),float(c[1]),float(np.arctan2(e[1],e[0]))]); turn_in.append(s)
last=i0+(COUNT-1)*STEP; first=i0-3; end=last+42
B=[]
for i in range(int(first),len(A)):
    lat=OUT*(1-ease(np.clip((i-last-16)/(end-last-16),0,1))); B.append(A[i]+lf[i]*lat)
B=along(B,1.0)
bend=lambda P:np.abs(np.gradient(np.unwrap(np.arctan2(*np.gradient(P,axis=0).T[::-1]))))/1.0
print('lane',len(A),'tightest',1/soft(bend(A),1)[4:-4].max(),'at',A[4+soft(bend(A),1)[4:-4].argmax()],'second lane',1/soft(bend(B),1)[4:-4].max(),'gap at start/end',edge(A[[0,-1]])[0])
# --- the ground
g=np.array(Image.open('geo/scan_ground.png')); h,w=g.shape; yy,xx=np.mgrid[0:h,0:w]; line=np.zeros((h,w),'u1'); pix=lambda P:np.round(np.stack([(P[:,0]+215)*4-.5,(P[:,1]+80)*4-.5],1)*16).astype('i4').reshape(-1,1,2)
cv2.polylines(line,[pix(A),pix(B)],False,255,1,shift=4); far=cv2.distanceTransform(255-line,cv2.DIST_L2,5)/4
rng=np.random.default_rng(5); rag=cv2.GaussianBlur(rng.normal(size=(h,w)).astype('f4'),(0,0),3); rag/=rag.std()
lane=(far<HALF+.25+.10*rag); yard=np.zeros((h,w),'u1'); cv2.fillPoly(yard,[np.concatenate([pix(A[int(first)-6:int(end)]),pix(B[:int(end-first)])[::-1]])],1,shift=4); lane|=yard>0
new=np.where(lane&((g==0)|(g==5)),2,g); shut=cv2.morphologyEx(((new==1)|(new==2)).astype('u1'),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(5,5))); new=np.where((shut>0)&(new==0)&(far<HALF+3),2,new).astype('u1')
print('new tarmac m2',((new!=g).sum()/16)); Image.fromarray(new).save(D+'data/ground.png'); new.tofile(D+'data/ground.bin')
R0=np.array(Image.open('godot/data/reflect.png')).astype('f4')/255; b_=lambda m,s:cv2.GaussianBlur(m.astype('f4'),(0,0),s)
old=np.array(Image.open(D+'art/land.png')); f_=b_(lane&(g==0),2.); Rn=R0*(1-f_)+.42*f_      # New tarmac is as light as the old, not as light as the grass that was there
out=np.dstack([np.clip((b_((new==2)|(new==1),1.1)-.5)*1.6+.5,0,1),b_(new==4,5),Rn]); print('land.png',old.shape,out.shape); Image.fromarray((np.clip(out,0,1)*255).round().astype('u1')).save(D+'art/land.png')
z=np.fromfile('geo/scan_near.u16','<u2').reshape(570,580)*.001-20; q=cv2.resize(far.astype('f4'),(580,570),interpolation=cv2.INTER_AREA); yd=cv2.resize((yard>0).astype('f4'),(580,570),interpolation=cv2.INTER_AREA); q=np.where(yd>.5,0,q)
m=1-ease(np.clip((q-3.2)/2.2,0,1)); Yn,Xn=np.nonzero(m>0); P=np.stack([Xn/2-214.75,Yn/2-79.75],1); ed=np.concatenate([edge(P[k:k+4000])[0] for k in range(0,len(P),4000)]); m[Yn,Xn]*=ease(np.clip((ed-.3)/2.,0,1))
flat=cv2.GaussianBlur(z.astype('f4'),(0,0),5.); z2=z*(1-m)+flat*m; print('ground moved at most',np.abs(z2-z).max()); np.round((z2+20)*1000).astype('<u2').tofile(D+'data/near.u16')
r=lambda P:[[round(float(v),3) for v in p] for p in P]
json.dump(dict(path=r(A),out=r(B),boxes=boxes,half=HALF,turn=float(TURN),wide=float(STEP*np.sin(TURN)),bend=R,over=OUT),open(D+'data/pits.json','w'))
if len(sys.argv)>1:
    pal=np.array([[70,120,50],[90,90,95],[140,140,145],[190,160,110],[200,80,80],[80,80,200]],'u1'); x0,x1,y0,y1=-110,50,-65,140
    im=pal[new][int((y0+80)*4):int((y1+80)*4),int((x0+215)*4):int((x1+215)*4)][::-1]; im=cv2.resize(im,None,fx=2,fy=2,interpolation=0).copy(); px=lambda p:(int((p[0]-x0)*8),int((y1-p[1])*8))
    for q_ in json.load(open(D+'world/world.json'))['walls']: cv2.line(im,px(q_[:2]),px(q_[2:4]),(255,120,0),2)
    for P,c in ((A,(255,0,0)),(B,(255,255,0))): cv2.polylines(im,[np.array([px(p) for p in P])],False,c,2)
    for x,y,t in boxes: e=np.array([np.cos(t),np.sin(t)]); cv2.line(im,px((x-e[0]*.9,y-e[1]*.9)),px((x+e[0]*.9,y+e[1]*.9)),(255,0,255),8)
    Image.fromarray(im).save(sys.argv[1])

# --- what the game loads: the same, packed. Heights as steps from the one before, low bytes first and then the high ones
import gzip
def pack(name,w):
    v=np.fromfile(D+f'data/{name}.u16','<u2').astype(int); q=((np.diff(v,prepend=0))&0xffff).astype('<u2').view('u1').reshape(-1,2).T; open(D+f'data/{name}.gz','wb').write(gzip.compress(q.tobytes(),9,mtime=0))
pack('near',580); pack('far',200); open(D+'data/ground.gz','wb').write(gzip.compress(open(D+'data/ground.bin','rb').read(),9,mtime=0))
