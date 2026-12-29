# Makes the game's textures from the CC0 sources in art/src. Run in art/.
import numpy as np,cv2,glob,os
from PIL import Image,ImageDraw,ImageFont
O='../godot/art/'
from scipy.ndimage import gaussian_filter
wrap=lambda d,q:gaussian_filter(d,(q,q)+(0,)*(d.ndim-2),mode='wrap',truncate=2)
def rd(p,s=1024): return cv2.resize(cv2.imread(p),(s,s),interpolation=cv2.INTER_AREA)[...,::-1].astype('f4')/255
def sv(a,n): Image.fromarray((np.clip(a,0,1)*255).astype('u1')).save(O+n)
def pack(name,out,gain=1.,s=1024,mix=None):      # red, green: slope. blue: brightness round 0.5
    d=rd(f'src/{name}/d.jpg',s).mean(-1); n=rd(f'src/{name}/n.jpg',s); d=d/wrap(d,s/6)*.5; sv(np.dstack([n[...,0],n[...,1],np.clip((d-.5)*gain+.5,0,1)]),out)
d=cv2.imread('src2/asphalt_pit_lane/d.jpg').astype('f4').mean(-1)/255; n=cv2.imread('src2/asphalt_pit_lane/n.jpg')[...,::-1].astype('f4')/255; d=d/wrap(d,300)*.5; d=np.clip((d-.5)*1.5+.5,0,1); sv(cv2.resize(np.dstack([n[...,0],n[...,1],d]),(1536,1536),interpolation=cv2.INTER_AREA),'asphalt.png')
pack('corrugated_iron_02','iron.png',1.,512); pack('painted_metal_shutter','shutter.png',1.2,512); pack('denim_fabric_03','cloth.png',1.,512); pack('painted_concrete','concrete.png',.7,512)
def grass(name,tint,sat,out):
    d=rd(f'src2/{name}/d.jpg' if os.path.exists(f'src2/{name}') else f'src/{name}/d.jpg'); g=d.mean(-1,keepdims=True); d=g+(d-g)*sat; d=d/wrap(d,200)*np.array(tint); sv(d,out)
grass('leafy_grass',(.30,.345,.165),.75,'grass.png'); grass('grass_ground',(.40,.36,.215),.9,'grass2.png'); grass('forest_leaves_03',(.27,.20,.12),.9,'leaves.png'); n=rd('src/sparse_grass/n.jpg'); sv(n,'grass_n.png')
# the sky: 8 bits hold up to 8 times white, as a cube root
a=cv2.imread('src/kloofendal_overcast_puresky_4k.hdr',-1)[...,::-1]; h,w=a.shape[:2]; l=a.mean(-1); y,x=np.unravel_index(np.argmax(cv2.GaussianBlur(l,(0,0),6)),l.shape); print('sun at',x/w,y/h,l.max())
a=cv2.resize(a,(4096,2048),interpolation=cv2.INTER_AREA)[:1100]; Image.fromarray(np.clip(np.cbrt(np.clip(a/8,0,1))*255+np.random.default_rng(1).uniform(-.5,.5,a.shape[:2]+(1,))+.5,0,255).astype('u1')).save(O+'sky.png')
# trees: 8 of them, one more and three bushes in one picture of 4 by 3. trees_fit.json says how much of its cell each fills: across, up
import json
T=['pine_a_0','pine_b_0','pine_c_0','fir_tree_01_0','jacaranda_tree_0','island_tree_01_0','tree_small_02_0','island_tree_01_1','island_tree_02_1','bush','bush2','shrubs']; S=640; A=np.zeros((S*3,S*4,4),'f4'); fit=[]
for i,t in enumerate(T):
    f={'bush':'island_tree_01_1','bush2':'jacaranda_tree_1'}.get(t,t); q=np.array(Image.open(f'out/{f}.png').convert('RGBA')).astype('f4')/255
    if t=='shrubs': q=q[:,512:1024]
    ys,xs=np.where(q[...,3]>.1); q=q[ys.min():ys.max()+1,xs.min():xs.max()+1]
    if t[:4]=='bush':      # Only the crown, thinned to a ragged foot
        q=q[:int(q.shape[0]*(.60 if t=='bush' else .66))]
    H,W=q.shape[:2]; k=(S-14)/max(H,W); w,h=int(W*k),int(H*k); im=cv2.resize(q,(w,h),interpolation=cv2.INTER_AREA if k<1 else cv2.INTER_CUBIC); im=np.clip(im,0,1); c=np.zeros((S,S,4),'f4'); x0=(S-w)//2; c[S-h:,x0:x0+w]=im; fit.append([w/S,h/S])
    al=c[...,3:]; c=c[...,:3]; m=(c*al).sum((0,1))/al.sum(); l=float(m@[.3,.6,.1]); g=.17 if i<4 else .215; c=c*np.clip(g/l,.6,2.4); g=c.mean(-1,keepdims=True)
    warm=np.array([1.02,1.05,.74]) if i>3 else np.array([.98,1.04,.80]); c=c*warm if i!=6 else c*np.array([1.18,1.02,.80])
    b=c*al; aa=al
    for s in (1.5,4,12,40):      # The colour of the leaves runs on under the gaps, so that no dark rim shows
        b2=cv2.GaussianBlur(b,(0,0),s); a2=cv2.GaussianBlur(aa,(0,0),s)[...,None]; q=b2/np.maximum(a2,1e-4); g=np.clip(aa*3,0,1); b=np.where(aa>.0,b,0)+q*np.minimum(a2*4,1)*(1-g)*1.; aa=np.maximum(aa,np.minimum(a2*4,1)*(1-g)); 
    c=np.where(al>.45,c,b/np.maximum(aa,1e-3)); A[i//4*S:i//4*S+S,i%4*S:i%4*S+S]=np.dstack([c,al])
sv(A,'trees.png'); json.dump(fit,open('../godot/data/trees_fit.json','w'))
q=np.array(Image.open('out/folk.png')).astype('f4')/255; sv(q,'folk.png')
# numbers 0 to 99
f=ImageFont.truetype(glob.glob('/usr/share/fonts/**/*Bold*.ttf',recursive=True)[0],92); N=Image.new('L',(1280,1280),255); d=ImageDraw.Draw(N)
for i in range(100): d.text((i%10*128+64,i//10*128+64),str(i),fill=0,font=f,anchor='mm')
N.save(O+'numbers.png')
# clouds of noise for everything that shouldn't look new
r=np.random.default_rng(4)
def noise(s,b):
    F=np.fft.fft2(r.normal(size=(s,s))); k=np.hypot(*np.meshgrid(np.fft.fftfreq(s),np.fft.fftfreq(s)))+1/s; q=np.real(np.fft.ifft2(F/k**b)); q=(q-q.min())/(q.max()-q.min()); return np.clip((q-.5)*1.5+.5,0,1)
sv(np.dstack([noise(512,1.3),noise(512,1.),noise(512,.6)]),'noise.png')
# the ground by the track: red paved, green bare earth, blue how light the real grass and asphalt are in the scan
g=np.array(Image.open('../godot/data/ground.png')); R=np.array(Image.open('../godot/data/reflect.png')).astype('f4')/255
b=lambda m,s:cv2.GaussianBlur(m.astype('f4'),(0,0),s); w=(g==1)|(g==3)
sv(np.dstack([np.clip((b((g==2)|(g==1),1.1)-.5)*1.6+.5,0,1),b(g==4,5),R]),'land.png')
