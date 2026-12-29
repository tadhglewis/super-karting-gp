# Turns the public-domain laser scan (USGS 3DEP, Iredell County 2017) and the traced asphalt into what the game reads. Run in ~/geo after ept.py, zoom.py and trace.py.
import numpy as np, json, sys
from scipy.stats import binned_statistic_2d as bs
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as gf, gaussian_filter1d, maximum_filter, median_filter, map_coordinates, label, binary_opening, binary_closing, find_objects, binary_dilation
from scipy.optimize import lsq_linear
from scipy.sparse import coo_matrix
from PIL import Image
OUT=sys.argv[1]; P=np.load('moor.npy'); BASE=262.0
def fill(a):
    i=edt(np.isnan(a),return_distances=False,return_indices=True); return a[tuple(i)]
def grid(g,v,b,r,s='mean'):
    x0,x1,y0,y1=b; return bs(g[:,1],g[:,0],v,s,[round((y1-y0)/r),round((x1-x0)/r)],[[y0,y1],[x0,x1]])[0]
at=lambda A,b,r,p,o=1:map_coordinates(A,[(p[...,1]-b[2])/r-.5,(p[...,0]-b[0])/r-.5],order=o,mode='nearest')
g=P[P[:,4]==2]
# ---- the track, clockwise as it is raced, starting at the painted line
t=np.load('track.npz'); C=t['C'][::-1]; a,b=t['b'][::-1],t['a'][::-1]      # a: left half, b: right half, in the new direction
line=np.array([-29.,29.5]); k=np.argmin(np.hypot(*(C-line).T)); C=np.roll(C,-k,0);a=np.roll(a,-k);b=np.roll(b,-k)
a=np.clip(a,3.5,5.6);b=np.clip(b,3.5,5.6); n=len(C)
def nrm(C):
    T=np.roll(C,-1,0)-np.roll(C,1,0); T/=np.hypot(*T.T)[:,None]; return T,np.c_[-T[:,1],T[:,0]]   # tangent, left
T,N=nrm(C); L=np.hypot(*(np.roll(C,-1,0)-C).T).sum()
# ---- heights: fine near the track, coarse to the horizon
B=(-215,75,-80,205); r=.5; gn=g[(g[:,0]>-217)&(g[:,0]<77)&(g[:,1]>-82)&(g[:,1]<207)]
H=gf(fill(grid(gn,gn[:,2],B,r)),1.6)-BASE
BF=(-400,400,-400,400); HF=gf(fill(grid(g,g[:,2],BF,4.)),.6)-BASE
# ---- racing line: least curvature inside the white lines, kart half width 0.7 m
al=np.zeros(n)
for it in range(6):
    q=C+N*al[:,None]; i=np.arange(n); 
    s=4; M=coo_matrix((np.r_[np.ones(n),-2*np.ones(n),np.ones(n)],(np.r_[i,i,i],np.r_[(i-s)%n,i,(i+s)%n])),(n,n)).tocsr()
    A=M.multiply(1).tocsr(); Ax=A.multiply(N[:,0][None,:]).tocsr(); Ay=A.multiply(N[:,1][None,:]).tocsr()
    from scipy.sparse import vstack,identity
    S=vstack([Ax,Ay,identity(n)*.004]).tocsr(); rhs=np.r_[-(A@C[:,0]),-(A@C[:,1]),np.zeros(n)]
    al=lsq_linear(S,rhs,bounds=(-(b-.8),a-.8),max_iter=60).x; break
al=gaussian_filter1d(al,2.5,mode='wrap'); R=C+N*al[:,None]
def curv(Q,sm=2):
    d=np.gradient(np.vstack([Q[-6:],Q,Q[:6]]),axis=0); h=np.unwrap(np.arctan2(d[:,1],d[:,0])); ds=np.hypot(*d.T); return (gaussian_filter1d(np.gradient(h)/ds,sm))[6:-6],ds[6:-6]
kr,ds=curv(R)
def speeds(mu,top,brake,pw):
    v=np.minimum(np.sqrt(mu*9.81/np.maximum(abs(kr),1e-4)),top)
    for _ in range(3):
        for j in range(2*n-1,-1,-1):
            j%=n; j2=(j+1)%n; lat=min(1,(v[j2]**2*abs(kr[j2])/(mu*9.81))**2); v[j]=min(v[j],np.sqrt(v[j2]**2+2*brake*np.sqrt(1-lat*.92)*ds[j]))
        for j in range(2*n):
            j%=n; j0=(j-1)%n; acc=max(min(6.5,pw/max(v[j0],4)/160)-.0023*v[j0]**2*.9,0); v[j]=min(v[j],np.sqrt(v[j0]**2+2*acc*ds[j0]))
    return v
v=speeds(float(sys.argv[2]) if len(sys.argv)>2 else 1.95,31.5,7.0,19500); print('length',round(L,1),'ideal lap',(ds/v).sum(),'top km/h',v.max()*3.6,'slowest',v.min()*3.6)
# ---- kerbs: at the apex inside and at the exit outside of each corner
kc,_=curv(C,4); K=np.zeros((n,2)) # 0..1 presence left, right
turn=abs(kc)>1/38; lab,m=label(np.r_[turn,turn]); corners=[]
for sl in find_objects(lab):
    i0,i1=sl[0].start,sl[0].stop
    if i0>=n or i1-i0<7: continue
    seg=np.arange(i0,i1)%n; s=1 if kc[seg].mean()>0 else -1; ang=abs((kc[seg]).sum()); 
    if ang<.35: continue
    ap=seg[np.argmax(gaussian_filter1d(abs(kr[seg]),3))]; corners.append((int(ap),int(s),float(ang),int(seg[0]),int(seg[-1])))
    ins,out=(0,1) if s>0 else (1,0); w=max(6,int((i1-i0)*.38))
    K[(ap+np.arange(-w,w+1))%n,ins]=1; e=seg[-1]; K[(e+np.arange(-3,17))%n,out]=1
K=gaussian_filter1d(K,1.2,axis=0,mode='wrap'); corners=sorted(corners); print(len(corners),'corners',[(c[0],'L' if c[1]>0 else 'R',round(np.degrees(c[2]))) for c in corners])
# ---- what the ground is, 0.25 m: 0 grass, 1 track, 2 other asphalt, 3 kerb, 4 dirt under trees, 5 water
z=np.load('zoom.npz'); I=gf(z['I'],2.4); rb=.25; ny,nx=I.shape
yy,xx=np.mgrid[0:ny,0:nx]; p=np.stack([B[0]+(xx+.5)*rb,B[2]+(yy+.5)*rb],-1)
from scipy.spatial import cKDTree
F=np.linspace(0,1,4,endpoint=False); fine=np.concatenate([C+(np.roll(C,-1,0)-C)*f for f in F]); fi=np.concatenate([np.arange(n)+f for f in F])
D,j=cKDTree(fine).query(p.reshape(-1,2)); si=fi[j]; j0=np.floor(si).astype(int)%n; dl=p.reshape(-1,2)-fine[j]; lat=(dl*N[j0]).sum(1)
s_map=si.reshape(ny,nx); lat=lat.reshape(ny,nx); D=D.reshape(ny,nx); aa=a[j0].reshape(ny,nx);bb=b[j0].reshape(ny,nx);kl=K[j0,0].reshape(ny,nx);kx=K[j0,1].reshape(ny,nx)
KW=.95
S=np.zeros((ny,nx),'u1'); pav=binary_opening((I<31500)&(I>9000),iterations=3); lb,m=label(pav); 
sz=np.bincount(lb.ravel()); sz[0]=0; pav=sz[lb]>2200; X,Y=p[...,0],p[...,1]
wood=gf((np.nan_to_num(grid(g,(g[:,3]<30000).astype(float),B,.25*1)) if 0 else (gf(z['I'],14)<30000)).astype(float),3)>.5
infield=(D<26)
S[wood&~infield]=4; S[pav&((D<16)|((X-Y*.56>-52)))]=2
# the lake to the north-east
S[(I<9000)&(Y>118)&(X>-52)]=5
on=(lat<aa)&(lat>-bb)&(D<9); 
kerb=((lat>=aa)&(lat<aa+KW)&(kl>.5))|((lat<=-bb)&(lat>-bb-KW)&(kx>.5)); S[kerb&(D<9)]=3; S[on]=1
print('ground',np.bincount(S.ravel())/S.size)
Image.fromarray(S).save(f'{OUT}/ground.png')
# ---- the look of the ground: real reflectance of grass, worn patches and paint
J=np.clip((gf(z['I'],.8)-6000)/46000*255,0,255).astype('u1'); Image.fromarray(J).save(f'{OUT}/reflect.png')
# heights as 16 bit: value/100-20 m, near and far
(np.clip((H+20)*1000,0,65535).astype('<u2')).tofile(f'{OUT}/near.u16'); (np.clip((HF+20)*1000,0,65535).astype('<u2')).tofile(f'{OUT}/far.u16')
# ---- trees: tops in the canopy
veg=P[(P[:,5]==1)]; CH=np.nan_to_num(grid(veg,veg[:,2],BF,1.,'max'),nan=0)-BASE-np.kron(HF,np.ones((4,4)))
np.save('ch.npy',CH); cs=gf(np.maximum(CH,0),1.0); pk=(cs==maximum_filter(cs,5))&(cs>3.2); yy,xx=np.where(pk); hgt=cs[yy,xx]*1.12; tx=xx-399.5; ty=yy-399.5
# leave out buildings: flat roofs
rough=gf((CH-gf(CH,1.5))**2,1.5)[yy,xx]
dd,_=cKDTree(C).query(np.c_[tx,ty]); paved=np.zeros(len(tx),bool); inn=(tx>B[0]+1)&(tx<B[1]-1)&(ty>B[2]+1)&(ty<B[3]-1)
paved[inn]=np.isin(S[((ty[inn]-B[2])/rb).astype(int),((tx[inn]-B[0])/rb).astype(int)],[1,2,3,5])
ok=(dd>14)&~paved&(rough>.6)&~((tx>-60)&(tx<75)&(ty>-85)&(ty<115)); print('trees',ok.sum(),'of',len(ok),np.percentile(hgt[ok],[5,50,95]))
tr=np.c_[tx,ty,np.array([0.]*len(tx)),hgt][ok]; tr[:,2]=at(HF,BF,4.,tr[:,:2]); 
json.dump({'trees':[[round(float(q),1) for q in w] for w in tr]},open(f'{OUT}/trees.json','w'),separators=(',',':'))
zc=at(H,B,r,C); 
rd=lambda A,k=3:[round(float(q),k) for q in np.ravel(A)]
json.dump({'length':L,'n':n,'c':rd(C),'l':rd(a),'r':rd(b),'z':rd(zc),'line':rd(al),'v':rd(v,2),'kl':rd(K[:,0],2),'kr':rd(K[:,1],2),'curv':rd(kr,4),'corners':corners,'near':[*B,r],'far':[*BF,4],'ground':[*B,rb]},open(f'{OUT}/track.json','w'),separators=(',',':'))
print('height along the lap',zc.min(),zc.max(),'steepest %',100*abs(gaussian_filter1d(np.gradient(zc),4)).max())
Image.fromarray((np.array([[60,120,50],[70,70,75],[110,110,120],[200,40,40],[60,50,30],[30,60,120]],'u1')[S])[::-1]).save('ground_view.png')
Image.fromarray(np.clip(CH*8,0,255).astype('u1')[::-1]).save('canopy.png')
