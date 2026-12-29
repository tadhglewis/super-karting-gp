"""Puts the trees of tools/blender/trees.py in the game: one file with their shapes, one picture with sprays, one with bark.
Run: python3 tools/trees.py ~/trees godot"""
import sys,json,gzip,math,numpy as np
from PIL import Image
from scipy.spatial import cKDTree
C,D=sys.argv[1:3]; NAMES=['pine_a','pine_b','jacaranda','island','small']; S=384; R=np.random.default_rng(8)
A=np.zeros((S*5,S*4,4),'f4'); blob=bytearray(); out=[]; pics=[]
import cv2
def put(a,t):
    if t=='<f4': a=np.round(np.asarray(a,float)*2048)/2048
    o=len(blob); b=np.ascontiguousarray(a,t).tobytes(); blob.extend(b); blob.extend(b'\0'*(-len(blob)%4)); return [o,len(b)]
USE=dict(pine_a=[0,1,2,3],pine_b=[0,1,2],jacaranda=[0,2,3],island=[1,2,3],small=[0,1,3]); TONE=dict(pine_a=(.034,.050,.020),pine_b=(.034,.050,.020),jacaranda=(.050,.082,.022),island=(.044,.070,.019),small=(.040,.078,.021))      # the mean colour of its leaves
lin=lambda c:c**2.2
for k,n in enumerate(NAMES):
    for j in range(4):
        q=np.array(Image.open(f'{C}/{n}_{j}.png').convert('RGBA').resize((S,S),Image.LANCZOS)).astype('f4')/255; al=q[...,3]; c=q[...,:3]; b=c*al[...,None]
        near=cv2.GaussianBlur(b,(0,0),3); na=cv2.GaussianBlur(al,(0,0),3)[...,None]; mean=b.sum((0,1))/al.sum(); g=np.array(TONE[n])/lin(mean); c=np.where(al[...,None]>.6,c,near/np.maximum(na,1e-3)*np.clip(na*20,0,1)+mean*(1-np.clip(na*20,0,1)))      # The colour of leaves runs on past their edge
        A[k*S:k*S+S,j*S:j*S+S,:3]=np.clip(lin(np.clip(c,0,1))*g,0,1)**(1/2.2); A[k*S:k*S+S,j*S:j*S+S,3]=al
    z=np.load(f'{C}/{n}.npz',allow_pickle=True); leaves=z['leaves']; top=leaves[:,1].max(); sc=1/top; mid=leaves.mean(0); size=float(z['size']); tr=cKDTree(leaves)
    r=.10*top; half=lambda p,o: np.array([ (np.maximum(((leaves[i]-p[a])*o[a]).sum(1),0)>.15*r).sum() if len(i) else 0 for a,i in enumerate(tr.query_ball_point(p,r))])
    def ao(p):
        o=p-mid; o/=np.linalg.norm(o,axis=1)[:,None]+1e-6; o=o*.6+[0,.8,0]; o/=np.linalg.norm(o,axis=1)[:,None]; h=half(p,o); return h
    wv,wn,wu,wt,wc=[],[],[],[],[]; b0=0
    for i in range(2):
        p=str(z[f'w{i}_pic']); 
        if p not in pics: pics.append(p)
        v=z[f'w{i}_v']; u=z[f'w{i}_u']; nn=z[f'w{i}_n']; t=z[f'w{i}_t']
        if len(t)>5000:      # Still too heavy: weld and thin once more; normals and picture from the nearest corner of before
            import fast_simplification as fs
            _,ix,iv=np.unique(np.round(v/(.055 if n=="jacaranda" else .002)).astype(int),axis=0,return_index=True,return_inverse=True); t2=iv.ravel()[t]; t2=t2[(t2[:,0]!=t2[:,1])&(t2[:,1]!=t2[:,2])&(t2[:,0]!=t2[:,2])]; pv,pt=fs.simplify(v[ix].astype('f4'),t2.astype('i4'),target_count=3600,agg=9); _,ne=cKDTree(v).query(pv); v,nn,u,t=pv,nn[ne],u[ne],pt
        e_=v[t]; L_=np.stack([np.linalg.norm(e_[:,a]-e_[:,(a+1)%3],axis=1) for a in range(3)],1).max(1); alt=np.linalg.norm(np.cross(e_[:,1]-e_[:,0],e_[:,2]-e_[:,0]),axis=1)/(L_+1e-9)
        if i==1: t=t[~((alt>.008*top)&(L_>.02*top))]      # flaps that thinning leaves between branches
        wv.append(v); wn.append(nn); wu.append(u); wt.append(t+b0); wc.append(np.full(len(v),pics.index(p))); b0+=len(v)
    wv,wn,wu,wt,wc=map(np.concatenate,(wv,wn,wu,wt,wc))
    cl=z['c']; m=cl[:,:3]; X=cl[:,3:6]; s1=np.linalg.norm(X,axis=1); X=X/s1[:,None]; X=X*np.where((X*(m-[0,mid[1]*.8,0])).sum(1)<0,-1,1)[:,None]; Y=cl[:,6:9]; Y=Y/np.linalg.norm(Y,axis=1)[:,None]; Z=np.cross(X,Y); H=np.clip(2.15*s1,.85*size,1.7*size)*1.12
    lv,ln,lu,lc,lt=[],[],[],[],[]; q=np.array([[-1,-1],[1,-1],[1,1],[-1,1]]); f=0
    for a in range(len(m)):
        for ang in (0.,1.15):
            y=Y[a]*math.cos(ang)+Z[a]*math.sin(ang); t=R.choice(USE[n]); fl=R.choice([-1,1]); 
            for i,(x_,y_) in enumerate(q):
                lv.append(m[a]+X[a]*x_*H[a]+y*y_*H[a]); lu.append(((t+(x_*.985+1)/2)/4,(k+(1-y_*fl*.985)/2)/5)); lc.append(R.random() if i==0 else lc[-1])
            lt+=[[f,f+1,f+2],[f,f+2,f+3]]; f+=4
    lv=np.array(lv); o=lv-[mid[0],mid[1]-.12*top,mid[2]]; o/=np.linalg.norm(o,axis=1)[:,None]; ln=o*.85+[0,.35,0]; ln/=np.linalg.norm(ln,axis=1)[:,None]
    la=ao(lv); ref=np.percentile(la,85); la=.18+.82*np.exp(-1.1*la/ref); wa=.2+.8*np.exp(-1.0*ao(wv)/ref)
    e=dict(name=n,wood=dict(v=put(wv*sc,'<f4'),n=put(np.round(wn*48)/48,'<f4'),uv=put(wu,'<f4'),i=put(wt,'<i4'),uv2=put(np.c_[wa,wc],'<f4')),leaf=dict(v=put(lv*sc,'<f4'),n=put(np.round(ln*48)/48,'<f4'),uv=put(np.array(lu),'<f4'),i=put(np.array(lt),'<i4'),uv2=put(np.c_[la,np.floor(np.array(lc)*31)+np.clip(lv[:,1]*sc,0,.99)],'<f4')))
    out.append(e); print(n,'height',round(top,1),'wood',len(wt),'leaf cards',len(lt)//2)
Image.fromarray((np.clip(A,0,1)*255).astype('u1')).save(D+'/art/sprays.png')
B=Image.new('RGB',(512,512*len(pics))); [B.paste(Image.open(p).convert('RGB').resize((512,512),Image.LANCZOS),(0,512*i)) for i,p in enumerate(pics)]; B.save(D+'/art/bark.jpg',quality=88)
g=__import__('zstandard').ZstdCompressor(level=22).compress(bytes(blob)); open(D+'/world/trees.zst','wb').write(g); json.dump(dict(size=len(blob),bark=len(pics),trees=out),open(D+'/world/trees.json','w')); print('bytes',len(g),len(pics),'barks')
