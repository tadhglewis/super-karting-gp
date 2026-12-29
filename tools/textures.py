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
# the sky: 8 bits hold up to 6 times white, as a cube root
a=cv2.imread('src/kloofendal_48d_partly_cloudy_puresky_4k.hdr',-1)[...,::-1]; h,w=a.shape[:2]; l=a.mean(-1); y,x=np.unravel_index(np.argmax(cv2.GaussianBlur(l,(0,0),6)),l.shape); print('sun at',x/w,y/h,l.max())
a=cv2.resize(a,(4096,2048),interpolation=cv2.INTER_AREA)[:1100]; Image.fromarray(np.clip(np.cbrt(np.clip(a/6,0,1))*255+np.random.default_rng(1).uniform(-.5,.5,a.shape[:2]+(1,))+.5,0,255).astype('u1')).save(O+'sky.png')
# trees: 8 pictures in one
T=['out/pine_a_0','out/pine_a_1','out/pine_b_0','out/pine_c_0','out/jacaranda_tree_0','out/tree_small_02_0','out/fir_tree_01_0','out/tree_small_02_1']; A=np.zeros((1024,2048,4),'f4')
for i,t in enumerate(T):
    q=np.array(Image.open(t+'.png').convert('RGBA')).astype('f4')/255; al=q[...,3:]; ys,xs=np.where(al[...,0]>.1); q=q[max(ys.min()-2,0):ys.max()+1]; H=q.shape[0]; k=np.zeros((512,512,4),'f4'); W=int(512*508/H); im=cv2.resize(q,(W,508),interpolation=cv2.INTER_AREA)
    if W>=512: im=im[:,(W-512)//2:(W-512)//2+512]; k[4:]=im
    else: k[4:,(512-W)//2:(512-W)//2+W]=im
    al=k[...,3:]; c=k[...,:3]; b=c*al
    for _ in range(6): b2=cv2.GaussianBlur(b,(0,0),3); a2=cv2.GaussianBlur(al,(0,0),3)[...,None]; f=b2/np.maximum(a2,1e-4); b=np.where(al>.02,c*al,f*np.minimum(a2*3,1)); al2=np.maximum(al,np.minimum(a2*3,1)); c=np.where(al>.3,c,f); al=al if _==5 else al2
    k[...,:3]=c; k[...,3]=np.clip(k[...,3]*1.3,0,1); A[i//4*512:i//4*512+512,i%4*512:i%4*512+512]=k
Image.fromarray((np.clip(A,0,1)*255).astype('u1')).save(O+'trees.png')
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
