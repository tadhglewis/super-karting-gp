"""Builds everything that stands still, from the scan. python3 world.py <godot dir>. Writes world/world.bin and world.json."""
import sys, json, numpy as np
from scipy.interpolate import splprep, splev
D=sys.argv[1]; R=np.random.default_rng(4)
T=json.load(open(D+'/data/track.json')); N=T['n']; LEN=T['length']
near=np.fromfile(D+'/data/near.u16','<u2').reshape(570,580)*0.001-20; far=np.fromfile(D+'/data/far.u16','<u2').reshape(200,200)*0.001-20
ground=np.fromfile(D+'/data/ground.bin','u1').reshape(1140,1160)
def bil(g,u,v):
    h,w=g.shape; u=np.clip(u,0,w-1.001); v=np.clip(v,0,h-1.001); i=u.astype(int); j=v.astype(int); u=u-i; v=v-j
    return (g[j,i]*(1-u)+g[j,i+1]*u)*(1-v)+(g[j+1,i]*(1-u)+g[j+1,i+1]*u)*v
HILLS=np.load(D+'/../geo/hills.npy')      # Real heights 3 km around, every 80 m (geo/, from the open Terrain Tiles)
def hills_(x,n): return bil(HILLS,(x+3360)/80,(n+3360)/80)
def land(x,n):
    x=np.asarray(x,float); n=np.asarray(n,float); a=bil(near,(x+215)*2-.5,(n+80)*2-.5); b=bil(far,(x+400)/4-.5,(n+400)/4-.5)
    c=hills_(x,n); m=np.clip((np.maximum(abs(x),abs(n))-330)/60,0,1); b=b*(1-m)+c*m
    return np.where((x>-214.7)&(x<74.7)&(n>-79.7)&(n<204.7),a,b)
C=np.array(T['c']).reshape(-1,2); L=np.array(T['l']); RR=np.array(T['r']); line=np.array(T['line']); V=np.array(T['v']); K=np.array(T['curv']); KL=np.array(T['kl']); KR=np.array(T['kr'])
d=np.roll(C,-1,0)-np.roll(C,1,0); H=d/np.linalg.norm(d,axis=1)[:,None]; LF=np.stack([-H[:,1],H[:,0]],1)
acc=np.hypot(V*V*K,V*np.gradient(V)); work=np.clip(acc/20,0,1); work=np.convolve(np.r_[work[-6:],work,work[:6]],np.ones(13)/13,'valid')
def edge_gap(x,n):
    """Metres from the edge of the track, below 0 on it."""
    p=np.stack([np.ravel(x),np.ravel(n)],1); out=np.empty(len(p))
    for k in range(0,len(p),4000):
        q=p[k:k+4000]; dd=((q[:,None]-C[None])**2).sum(2); i=dd.argmin(1); lat=((q-C[i])*LF[i]).sum(1); out[k:k+4000]=np.where(np.sqrt(dd[np.arange(len(q)),i])>12,np.sqrt(dd[np.arange(len(q)),i])-5,np.where(lat>0,lat-L[i],-lat-RR[i]))
    return out.reshape(np.shape(x))
# The grid is dead straight, whatever the edges beside it do
sm=np.arange(N)*LEN/N; back=np.minimum(LEN-sm,1e9); g0=(back<100); gb=(back<78)&(back>4); cg=C[gb].mean(0); ax=np.linalg.svd(C[gb]-cg)[2][0]; a0=cg; ax=ax*np.sign((H[gb].mean(0)*ax).sum()); lane=np.zeros(N)
def shift(px,pn,lx,ln): return (ax[0]*(a0[1]-pn)-ax[1]*(a0[0]-px))/(ax[0]*ln-ax[1]*lx)
lane=np.where(g0,shift(C[:,0],C[:,1],LF[:,0],LF[:,1]),0)
lane=lane*np.clip((100-back)/15,0,1); print('lane shift',lane.min(),lane.max()); T['grid']=[round(float(v),5) for v in (*a0,*ax)]; T['lane']=[round(float(v),3) for v in lane]; json.dump(T,open(D+'/data/track.json','w'))
meshes=[]; insts=[]; blob=bytearray(); walls=[]
def put(a,t):
    global blob; b=np.asarray(a,t).tobytes(); o=len(blob); blob+=b; return [o,len(b)]
rnd=lambda a,k: np.round(np.asarray(a,np.float64)*k)/k      # Fewer different numbers make a smaller download; steps are far below what shows
def mesh(mat,v,n,uv,ix,tan=None,uv2=None,col=None,shadow=False):
    """Positions as x, height, north."""
    v=np.asarray(v,np.float32).reshape(-1,3); n=np.asarray(n,np.float32).reshape(-1,3); ix=np.asarray(ix,np.int32).reshape(-1,3)
    if tan is None: tan=np.tile([1,0,0],(len(v),1))
    tan=np.asarray(tan,np.float32).reshape(-1,3)
    f=np.array([1,1,-1],np.float32)
    m=dict(mat=mat,shadow=shadow,v=put(rnd(v*f,512),'<f4'),n=put(rnd(n*f,64),'<f4'),t=put(rnd(np.c_[tan*f,np.ones(len(v))],32),'<f4'),uv=put(rnd(uv,512),'<f4'),i=put(ix,'<i4'),tris=len(ix))
    if uv2 is not None: m['uv2']=put(rnd(uv2,64),'<f4')
    if col is not None: m['col']=put(col,'<f4')
    meshes.append(m)
def normals(x,n):
    e=.5; hx=(land(x+e,n)-land(x-e,n))/(2*e); hn=(land(x,n+e)-land(x,n-e))/(2*e); q=np.stack([-hx,np.ones_like(hx),-hn],-1); return q/np.linalg.norm(q,axis=-1,keepdims=True)
def grid_ix(w,h,keep=None):
    a=np.arange(w*h).reshape(h,w); q=np.stack([a[:-1,:-1],a[1:,:-1],a[1:,1:],a[:-1,1:]],-1)   # south-west, north-west, north-east, south-east
    if keep is not None: q=q[keep]
    q=q.reshape(-1,4); return np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]])
# --- the pits (tools/pits.py)
PJ=json.load(open(D+'/data/pits.json')); pit=np.array(PJ['path']); pit2=np.array(PJ['out']); boxes=PJ['boxes']; HW=PJ['half']
dp=np.gradient(pit,axis=0); dp/=np.linalg.norm(dp,axis=1)[:,None]; op=np.stack([-dp[:,1],dp[:,0]],1)
_at=lambda b: min(range(len(pit)),key=lambda i: float(np.hypot(*(pit[i]+op[i]*PJ['over']/2-b[:2])))); yard0,yard1=_at(boxes[0]),_at(boxes[-1])
pitall=np.vstack([pit,pit2]+[pit[yard0-3:yard1+17]+op[yard0-3:yard1+17]*k for k in (2.,4.,6.)])
from scipy.spatial import cKDTree
pit_tree=cKDTree(pitall); near_pit=lambda p: float(pit_tree.query(np.asarray(p,float))[0]); off_pit=lambda x,n: pit_tree.query(np.stack([np.ravel(x),np.ravel(n)],1))[0].reshape(np.shape(x))
TENTS=[(22.3,47.2),(26.8,55.2),(31.3,63.7),(35.8,71.2),(40.3,78.9)]
# --- the land
xs=np.arange(-215,76); ns=np.arange(-80,206)
X,Y=np.meshgrid(xs,ns); g=edge_gap(X,Y); drop=0.07*(1-np.clip((g-.3)/1.1,0,1)); drop=np.where(g<-1.2,0.25,drop); Z=land(X,Y)-drop-np.where(off_pit(X,Y)<2.1,.16,0)
rim=np.minimum.reduce([X+215,75-X,Y+80,205-Y]); Z=np.where(rim==0,Z-.5,Z); NN=normals(X.astype(float),Y.astype(float))
for a in range(0,290,58):
    for b in range(0,285,57):
        s=np.s_[b:b+58,a:a+59]; x,y,z=X[s],Y[s],Z[s]; h,w=x.shape; inside=g[s]
        c=np.stack([inside[:-1,:-1],inside[1:,:-1],inside[1:,1:],inside[:-1,1:]],-1).max(-1)>-1.6
        mesh('ground',np.stack([x,z,y],-1),NN[s],np.stack([x,y],-1).reshape(-1,2),grid_ix(w,h,c),uv2=np.stack([np.clip(inside,-2,30),0*inside],-1).reshape(-1,2))
# The pit lane on every point of the scan, so that what you see is what the wheels feel, and no ground comes through
xs_=np.arange(-214.75,74.75,.5); ns_=np.arange(-79.75,204.75,.5); qx,qn=np.meshgrid(xs_,ns_); od=off_pit(qx,qn); j0,j1=np.nonzero((od<4).any(1))[0][[0,-1]]; i0_,i1_=np.nonzero((od<4).any(0))[0][[0,-1]]
for a in range(i0_,i1_,60):
    for b in range(j0,j1,60):
        s_=np.s_[b:b+61,a:a+61]; x,y,o_=qx[s_],qn[s_],od[s_]
        if min(x.shape)<2 or (o_>=3.4).all(): continue
        g_=edge_gap(x,y); dr=0.07*(1-np.clip((g_-.3)/1.1,0,1)); dr=np.where(g_<-1.2,.25,dr); z=land(x,y)-dr-.07*np.clip((o_-2.95)/.5,0,1)
        c4=lambda q:np.stack([q[:-1,:-1],q[1:,:-1],q[1:,1:],q[:-1,1:]],-1); keep=(c4(o_).max(-1)<3.7)&(c4(g_).max(-1)>-1.6)
        if keep.any(): mesh('ground',np.stack([x,z,y],-1),normals(x,y),np.stack([x,y],-1).reshape(-1,2),grid_ix(x.shape[1],x.shape[0],keep),uv2=np.stack([np.clip(g_,-2,30)+np.clip(3.4-o_,0,1)*3,0*g_],-1).reshape(-1,2))
xf=np.arange(-400,401,8.); Xf,Yf=np.meshgrid(xf,xf); Zf=land(Xf,Yf); inner=(Xf>-215)&(Xf<75)&(Yf>-80)&(Yf<205); Zf=np.where(inner,Zf-1.2,Zf)
q=np.stack([inner[:-1,:-1],inner[1:,:-1],inner[1:,1:],inner[:-1,1:]],-1).all(-1)
mesh('far',np.stack([Xf,Zf,Yf],-1),normals(Xf,Yf),np.stack([Xf,Yf],-1).reshape(-1,2),grid_ix(101,101,~q))
gh=np.arange(-3360,3361,80.); Xh,Yh=np.meshgrid(gh,gh); Zh=HILLS.astype(float)-.0; ins=(abs(Xh)<=400)&(abs(Yh)<=400); Zh=np.where(ins,Zh-3,Zh); Zh=np.where((abs(Xh)==400)&(abs(Yh)<=400)|(abs(Yh)==400)&(abs(Xh)<=400),land(Xh,Yh)-.3,Zh)
mesh('far',np.stack([Xh,Zh,Yh],-1),normals(Xh,Yh),np.stack([Xh,Yh],-1).reshape(-1,2),grid_ix(85,85,~((abs(gh[:-1]+40)<400)[None]&(abs(gh[:-1]+40)<400)[:,None])))
# --- the track, half a metre at a time
M=N*2; s=np.arange(M+1)/2.; tck,_=splprep([np.r_[C[:,0],C[0,0]],np.r_[C[:,1],C[0,1]]],u=np.arange(N+1),s=0,per=1); px,pn=splev(s%N,tck); tx,tn=splev(s%N,tck,der=1); q=np.hypot(tx,tn); hx,hn=tx/q,tn/q; lx,ln=-hn,hx
def at(a): return np.interp(s,np.arange(N+1),np.r_[a,a[0]])
l,r,li,wk=at(L),at(RR),at(line),at(work); K2=14
f=np.linspace(-1,1,K2-2); lat=np.concatenate([(-r-.30)[:,None],np.where(f<0,f*r[:,None],f*l[:,None]),(l+.30)[:,None]],1)
x=px[:,None]+lx[:,None]*lat; y=pn[:,None]+ln[:,None]*lat; z=land(x,y)+.004; z[:,0]-=.14; z[:,-1]-=.14
nn=normals(x,y); al=np.broadcast_to((s*LEN/N)[:,None],x.shape)
col=np.stack([np.clip((l[:,None]-lat)/2.4,0,1),np.clip((r[:,None]+lat)/2.4,0,1),np.broadcast_to((np.where((N-s)*LEN/N<84,shift(px,pn,lx,ln),0)/8+.5)[:,None],lat.shape),np.ones_like(lat)],-1); u2=np.stack([lat-li[:,None],np.broadcast_to(wk[:,None],lat.shape)],-1)
for a in range(0,M,160):
    e=min(a+160,M); c=np.s_[a:e+1]; w=K2; h=e-a+1
    ix=grid_ix(w,h)[:, [0,2,1]] ; 
    mesh('track',np.stack([x[c],z[c],y[c]],-1),nn[c],np.stack([lat[c],al[c]],-1).reshape(-1,2),ix[:,[0,2,1]][:,::-1] if False else ix,uv2=u2[c].reshape(-1,2),col=col[c].reshape(-1,4))
# --- kerbs, the same shape the physics uses
prof=np.array([0,.12,.26,.44,.52,.60,.68,.80,.88,.95,1.0]); ss=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1)); hi=.006+.018*ss(0,.4,prof)+.022*ss(.46,.68,prof)*np.where(prof<.8,1,np.maximum((.95-prof)/.15,0))-.018*ss(.8,.95,prof); hi[0]=.004; hi[-1]=-.12
for sgn,kk,half in ((1,at(KL),l),(-1,at(KR),r)):
    on=kk>.4; i=0
    while i<M:
        if not on[i]: i+=1; continue
        j=i
        while j<M and on[j]: j+=1
        c=np.arange(i,j+1); la=sgn*(half[c][:,None]+prof); x=px[c][:,None]+lx[c][:,None]*la; y=pn[c][:,None]+ln[c][:,None]*la
        end=np.minimum(1,np.minimum(np.arange(len(c)),np.arange(len(c))[::-1])/3)[:,None]; z=land(x,y)+hi*np.where(hi>0,end,1)
        n1=normals(x,y); sl=np.gradient(hi,prof)*sgn; n1=n1-np.stack([lx[c][:,None]*sl,np.zeros_like(la),ln[c][:,None]*sl],-1)*.9; n1/=np.linalg.norm(n1,axis=-1,keepdims=True)
        ix=grid_ix(len(prof),len(c)); ix=ix[:,[0,2,1]] if sgn>0 else ix
        mesh('kerb',np.stack([x,z,y],-1),n1,np.stack([np.broadcast_to(prof,la.shape),np.broadcast_to((s[c]*LEN/N)[:,None],la.shape)],-1).reshape(-1,2),ix); i=j
# --- helpers for things that stand
SOLID=[]      # Everything that stands: what you can see, you can hit (see the end)
class Kit:
    def __init__(s,mat): s.mat=mat; s.v=[];s.n=[];s.u=[];s.t=[];s.c=[];s.i=[];s.k=0
    def quad(s,p,uv=None,col=(1,1,1)):
        """Four corners, against the clock seen from the front."""
        p=np.asarray(p,float); a=p[1]-p[0]; b=p[3]-p[0]; n=np.cross(a,b); w=np.array([n[0],n[1],n[2]]); w=-w/ (np.linalg.norm(w)+1e-9)
        if uv is None: A,B=np.linalg.norm(a),np.linalg.norm(b); uv=[(0,B),(A,B),(A,0),(0,0)]
        s.v+=list(p); s.n+=[w]*4; s.t+=[a/(np.linalg.norm(a)+1e-9)]*4; s.u+=uv; s.c+=[tuple(col)+(1,)]*4; k=s.k; s.i+=[(k,k+2,k+1),(k,k+3,k+2)]; s.k+=4
    def box(s,c,ax,sx,sy,sz,col=(1,1,1),bottom=False):
        """Middle of the floor, direction of the long side on the ground, then length, height and width."""
        SOLID.append((float(c[0]),float(c[2]),float(c[1]),float(ax[0]),float(ax[1]),sx,sy,sz))
        ax=np.array([ax[0],0,ax[1]],float); ax/=np.linalg.norm(ax); o=np.array([-ax[2],0,ax[0]]); up=np.array([0,1.,0]); c=np.asarray(c,float)
        def P(a,b,h): return c+ax*a*sx/2+o*b*sz/2+up*h*sy
        s.quad([P(-1,-1,0),P(1,-1,0),P(1,-1,1),P(-1,-1,1)],col=col); s.quad([P(1,1,0),P(-1,1,0),P(-1,1,1),P(1,1,1)],col=col)
        s.quad([P(1,-1,0),P(1,1,0),P(1,1,1),P(1,-1,1)],col=col); s.quad([P(-1,1,0),P(-1,-1,0),P(-1,-1,1),P(-1,1,1)],col=col); s.quad([P(-1,-1,1),P(1,-1,1),P(1,1,1),P(-1,1,1)],col=col)
        if bottom: s.quad([P(-1,1,0),P(1,1,0),P(1,-1,0),P(-1,-1,0)],col=col)
    def done(s,shadow=True):
        if s.k: mesh(s.mat,s.v,s.n,s.u,s.i,s.t,col=np.array(s.c),shadow=shadow)
def small(kind,a):
    if kind!='tuft': return rnd(a,2048)
    a=a[np.lexsort((np.round(a[:,3]*4),np.round(a[:,11]*2)))]; s=rnd(a[:,5],16); g=rnd(np.arctan2(a[:,2],a[:,0])*24/np.pi,1)*np.pi/24; c,t=np.cos(g)*s,np.sin(g)*s; a[:,0]=a[:,10]=c; a[:,2]=t; a[:,8]=-t; a[:,5]=s; a[:,[3,11]]=rnd(a[:,[3,11]],64); a[:,7]=rnd(a[:,7],128); a[:,12:]=rnd(a[:,12:],16); return a
def pack(a):
    """Grass is most of the download: whole numbers, one column after the other. world.gd `_grass` turns them back."""
    a=np.array(a); a=a[np.lexsort((np.round(a[:,3]*2),np.round(a[:,11]*2)))]; at=[float(a[:,k].min()) for k in (3,7,11)]; q=lambda k,o,f: np.round((a[:,k]-o)*f).astype('<u2')
    x,y,z=q(3,at[0],64),q(7,at[1],128),q(11,at[2],64); turn=np.round(np.arctan2(a[:,2],a[:,0])*24/np.pi).astype(int)%48; tint=np.round(a[:,12:14]*15).astype(int)
    cols=[x,y,z,turn.astype('u1'),np.clip(np.round(a[:,5]*32),1,255).astype('u1'),(tint[:,0]*16+tint[:,1]).astype('u1'),np.round(a[:,14]*128).astype('u1')]
    dz=np.diff(z.astype(int),prepend=0).astype('<i2'); cols[2]=dz
    b=b''.join(np.frombuffer(c.tobytes(),'u1').reshape(len(a),-1).T.tobytes() for c in cols); return at,b
def inst(kind,rows): 
    if len(rows) and kind=='tuft':
        at,b=pack(rows); insts.append(dict(kind=kind,count=len(rows),b=put(np.frombuffer(b,'u1'),'u1'),o=at,at=[float(np.mean([r[3] for r in rows])),float(np.mean([r[11] for r in rows]))])); return
    if len(rows): insts.append(dict(kind=kind,count=len(rows),b=put(small(kind,np.array(rows)),'<f4'),at=[float(np.mean([r[3] for r in rows])),float(np.mean([r[11] for r in rows]))]))
def xf(x,n,h,ang=0,sc=1,tail=()):
    """Row for a MultiMesh. Angle against the clock from east, seen from above."""
    c,t=np.cos(ang)*sc,np.sin(ang)*sc; return [c,0,t,x,0,sc,0,h,-t,0,c,-n]+list(tail)
def along(P,step):
    P=np.array(P,float); out=[]
    seg=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; k=max(int(round(seg[-1]/step)),1); u=np.linspace(0,seg[-1],k+1)
    return np.stack([np.interp(u,seg,P[:,0]),np.interp(u,seg,P[:,1])],1)
def smooth(P):
    P=np.array(P,float)
    if len(P)<4: return P
    tck,_=splprep(P.T,s=0,k=3); return np.stack(splev(np.linspace(0,1,len(P)*6),tck),1)
B={1:[(-97,188),(-90,189),(-82,188),(-76,183),(-66,170),(-55,155),(-41,145)],2:[(-127,160),(-117,167),(-110,175),(-100,181),(-92,183),(-83,180),(-72,168),(-65,158),(-61,145),(-60,131),(-64,122)],3:[(-83,101),(-71,111.5),(-57,124.5),(-43,139),(-34,143.5),(-25,143),(-10,137),(12,131.5)],4:[(8,136),(15,136),(27,132),(34,127),(38,120),(35,114)],5:[(-55,96),(-45,106),(-32,114),(-20,113),(3,107)],6:[(-116,112),(-125,103),(-138,91),(-147,78),(-152,65),(-159,52)],7:[(-124,59),(-126,53),(-123,43)],8:[(-97,18),(-90,17),(-82,18),(-76,23),(-69,31)],9:[(-161,10),(-150,5),(-140,1),(-125,-3)],10:[(-41,34),(-52,13),(-65,-9)],11:[(-4,92),(-7,84),(-19,70)],12:[(16,87),(27,105)],14:[(-28.2,-3.6),(-45,-30),(-58,-53)],15:[(-122,-27),(-117,-31),(-115,-37)],16:[(-114,-53),(-105,-61),(-95,-66),(-85,-67),(-73,-64)],17:[(-116,-55),(-108,-63),(-100,-70),(-88,-76),(-78,-76)],18:[(-198,60),(-206,40),(-210,21)]}
TYRES={5,6,7,9,16,18,3,8,15}
boards=[]
for k,P in B.items():
    P=smooth(P); t=k in TYRES; q=along(P,.60 if t else 1.02); gp=edge_gap(q[:,0],q[:,1]); ok=gp>.9; run=[]; rows=[]
    for i in range(len(q)-1):
        if not (ok[i] and ok[i+1]): continue
        walls.append([round(float(v),2) for v in (*q[i],*q[i+1])]+[0 if t else 1,.31 if t else .24]); m=(q[i]+q[i+1])/2; dirn=q[i+1]-q[i]; an=np.arctan2(dirn[1],dirn[0])
        if t:
            red=(i//4)%2; tint=.8+.3*R.random()
            rows.append(xf(*(m+R.normal(0,.012,2)),land(*m)-.02,R.random()*6.3,1,(1 if k in (5,6,9) else 0,red,tint,R.random())))
        else: rows.append(xf(*m,land(*m)-.01,an,1,(0,i%2,.85+.25*R.random(),R.random())))
    for a in range(0,len(rows),40): inst('tyres' if t else 'block',rows[a:a+40])
    if k in (1,3,5,6,9,10,14,16,18):
        q=along(P,4.6)
        for i in range(len(q)-1):
            if i%2==0: boards.append((q[i],q[i+1]))
# --- boards of made-up sponsors, behind the barriers, facing the track
bn=Kit('banner'); st=Kit('steel')
def board(a,b,k,lift=.95,high=1.0,back=.75):
    a=np.array(a,float); b=np.array(b,float); d=(b-a)/np.linalg.norm(b-a); m=(a+b)/2; o=np.array([-d[1],d[0]]); 
    if edge_gap(*(m+o*1.))<edge_gap(*(m-o*1.)): o=-o
    a,b=m-d*2+o*back,m+d*2+o*back
    if min(edge_gap(*a),edge_gap(*b))<1.2 or min(near_pit(a*(1-t)+b*t) for t in (0,.25,.5,.75,1))<HW+.6: return      # Never on the track or across the pit lane
    if np.dot([-d[1],d[0]],o)<0: a,b=b,a       # o points away from the track: the picture reads left to right from the other side
    ha,hb=land(*a),land(*b); A=[a[0],ha+lift,a[1]]; BB=[b[0],hb+lift,b[1]]; up=np.array([0,high,0]); v0=k%8/8; v1=v0+1/8
    bn.quad([A,BB,BB+up,A+up],[(0,v1),(1,v1),(1,v0),(0,v0)]); of=np.array([o[0],0,o[1]])*.03
    bn.quad([BB+of,A+of,A+up+of,BB+up+of],[(0,v1),(1,v1),(1,v0),(0,v0)])
    for t in (.06,.5,.94):
        p=a*(1-t)+b*t+o*.06; st.box([p[0],land(*p)-.1,p[1]],d,.05,lift+high+.1,.05,(.6,.6,.62))
for i,(a,b) in enumerate(boards): board(a,b,i*3+i//8)
# --- pit wall, and the wall by the paddock
cw=Kit('concrete')
for P in ([(28.5,98.5),(24,92),(8,60),(-20,14)],):
    q=along(smooth(P),2.0)
    for i in range(len(q)-1):
        m=(q[i]+q[i+1])/2
        if edge_gap(*m)<.8: continue
        dd=q[i+1]-q[i]; cw.box([m[0],land(*m)-.1,m[1]],dd,np.linalg.norm(dd)+.02,.92,.18,(.9,.9,.88)); walls.append([round(float(v),2) for v in (*q[i],*q[i+1])]+[2,.10])
cw.done()
# --- fences
fk=Kit('fence')
for P,wl in (([(-210,20),(-207,45),(-197,75),(-180,107),(-160,116),(-140,140),(-125,162),(-108,190),(-85,200),(-60,190)],1),([(-210,20),(-190,0),(-160,-12),(-140,-40),(-122,-70),(-90,-79),(-62,-79)],1),([(40,128),(44,112),(38,98)],1)):
    q=along(P,2.5)
    for i in range(len(q)-1):
        a,b=q[i],q[i+1]
        if min(edge_gap(*a),edge_gap(*b))<1.5: continue
        ha,hb=land(*a),land(*b); u=i*2.5; fk.quad([[a[0],ha,a[1]],[b[0],hb,b[1]],[b[0],hb+1.8,b[1]],[a[0],ha+1.8,a[1]]],[(u,0),(u+2.5,0),(u+2.5,1.8),(u,1.8)]); st.box([a[0],ha-.1,a[1]],b-a,.055,1.95,.055,(.62,.63,.64))
        walls.append([round(float(v),2) for v in (*a,*b)]+[3,.05])
fk.done(False)
# --- buildings
iron=Kit('iron'); shut=Kit('shutter'); con=Kit('concrete'); glass=Kit('glass'); win=Kit('window'); roof=Kit('iron')
DOORS=[]      # Where people walk in and out: nothing stands in front
def house(P,h,doors=None,colour=(.80,.81,.80),trim=(.10,.11,.13),glazed=False,floors=1,top=(.52,.54,.56),shutters=((.72,.73,.74),(.62,.10,.08),(.72,.73,.74),(.12,.16,.22)),steep=.10,names=True):
    P=np.array(P,float); c=P.mean(0)
    # Longest side first, against the clock
    a=np.arctan2(*(P-c).T[::-1]); P=P[np.argsort(a)]; e=[np.linalg.norm(P[(i+1)%4]-P[i]) for i in range(4)]
    if e[0]<e[1]: P=np.roll(P,-1,0)
    base=min(land(*p) for p in P)-.1; H=h+.1
    for i in range(4):
        a,b=P[i],P[(i+1)%4]; w=np.linalg.norm(b-a); d=(b-a)/w; o=np.array([d[1],-d[0]]); walls.append([round(float(v),2) for v in (*a,*b)]+[2,.05]); iron.quad([[a[0],base,a[1]],[b[0],base,b[1]],[b[0],base+H,b[1]],[a[0],base+H,a[1]]],col=colour)
        q=[a+o*.03,b+o*.03]; con.quad([[q[0][0],base,q[0][1]],[q[1][0],base,q[1][1]],[q[1][0],base+.55,q[1][1]],[q[0][0],base+.55,q[0][1]]],col=(.55,.55,.54))
        q=[a+o*.12,b+o*.12]; iron.quad([[q[0][0],base+H-.35,q[0][1]],[q[1][0],base+H-.35,q[1][1]],[q[1][0],base+H+.12,q[1][1]],[q[0][0],base+H+.12,q[0][1]]],col=trim)
        if doors and i%2==0:
            n=int(w//doors[0])
            for k in range(n):
                m=a+d*(w*(k+.5)/n); p0=m-d*doors[1]/2+o*.05; p1=m+d*doors[1]/2+o*.05; y0=base+.1; y1=y0+doors[2]
                shut.quad([[p0[0],y0,p0[1]],[p1[0],y0,p1[1]],[p1[0],y1,p1[1]],[p0[0],y1,p0[1]]],col=shutters[k%len(shutters)])
        ang=np.arctan2(d[1],d[0]); at=lambda u,y,out=0.:[*(a+d*u+o*out)[:1],y,(a+d*u+o*out)[1]]; bx=lambda kit,u,y,out,wd,hi,dp,col_:kit.box(at(u,y,out),d,wd,hi,dp,col_,True)
        # Corner trims, a gutter with pipes, and a plinth that stands out
        for u in (.05,w-.05): bx(iron,u,base+.5,.035,.16,H-.8,.07,trim)
        bx(iron,w/2,base+H+.10,.20,w+.3,.10,.14,(.62,.63,.64)); 
        for u in np.arange(.6,w,9.5): bx(iron,u,base,.09,.09,H+.1,.09,(.55,.56,.57))
        gr=lambda u:max(float(land(*(a+d*u+o*.6)))-base-.1,0)      # How far the ground has risen here
        def window(u,y0,ww,hh,bars=1,sill=True):
            q=[at(u-ww/2,y0,.012),at(u+ww/2,y0,.012),at(u+ww/2,y0+hh,.012),at(u-ww/2,y0+hh,.012)]; win.quad(q,[(0,0),(ww,0),(ww,hh),(0,hh)],col=(R.random(),R.random(),min(hh/4,1)))
            fc=(.13,.135,.15) if sum(trim)<1 else (.80,.80,.79)
            for e in (-1,1): bx(st,u+e*ww/2,y0-.04,.05,.07,hh+.08,.11,fc)
            for e in (0,hh): bx(st,u,y0+e-.035,.05,ww+.07,.07,.11,fc)
            for e in range(1,bars+1): bx(st,u-ww/2+ww*e/(bars+1),y0,.035,.045,hh,.07,fc)
            if sill: bx(con,u,y0-.10,.10,ww+.24,.06,.22,(.70,.69,.66))
        def door(u,col_):
            DOORS.append(a+d*u)
            b0=base+gr(u); bx(st,u,b0+.12,.05,1.0,2.12,.10,(.16,.165,.18)); bx(iron,u,b0+.14,.085,.86,2.0,.06,col_); bx(st,u+.33,b0+1.08,.14,.12,.035,.06,(.75,.75,.76)); bx(st,u,b0+2.62,.10,.30,.10,.16,(.85,.80,.60)); bx(con,u,b0,.42,1.3,.14,.75,(.6,.6,.58))
        if glazed:
            for fl in range(floors):
                n=max(int(w//2.5),1); y0=base+1.0+fl*3.1; big_=fl==floors-1 and floors>1
                for k in range(n):
                    if fl==0 and k%5==2 and w>6: door(w*(k+.5)/n,[(.55,.07,.05),(.10,.16,.28)][k//5%2]); continue
                    window(w*(k+.5)/n,y0+(gr(w*(k+.5)/n) if fl==0 else 0)-(.25 if big_ else 0),w/n*(.88 if big_ else .68),2.0 if big_ else 1.35,2 if big_ else 1)
        elif not doors or i%2:
            for u in np.arange(2.2,w-1.5,5.2): window(u,base+H-1.75,1.5,.7,1,False)
            if w>5: door(w*.5,(.20,.22,.25))
        if doors and i%2==0:
            n=int(w//doors[0])
            for k in range(n):
                u=w*(k+.5)/n
                for e_ in(-1,1): bx(st,u+e_*(doors[1]/2+.04),base+.05,.06,.12,doors[2]+.12,.12,(.30,.31,.33))
                bx(st,u,base+.1+doors[2],.10,doors[1]+.24,.26,.22,(.45,.46,.48))
                if k%2: bx(st,u+doors[0]/2,base+doors[2]+.35,.18,.34,.12,.22,(.88,.84,.66))
            for k in range(1,n if names else 0,4):      # Names on the wall over the doors
                if H-doors[2]>1.0: q=w*k/n; v0=(k+i)%8/8; y1=base+H-.45; y0=y1-.62; bn.quad([at(q-1.25,y0,.14),at(q+1.25,y0,.14),at(q+1.25,y1,.14),at(q-1.25,y1,.14)],[(0,v0+1/8),(1,v0+1/8),(1,v0),(0,v0)])
    # A low gable along the length
    a,b,c2,d2=[np.array([p[0],base+H,p[1]]) for p in P]; r=min(e)*steep; m0=(b+c2)/2+[0,r,0]; m1=(d2+a)/2+[0,r,0]
    over=.35; 
    iron.quad([a,b,m0,m1],col=top); iron.quad([c2,d2,m1,m0],col=top)
    for t in ((b,c2,m0),(d2,a,m1)): iron.quad([t[0],t[1],t[2],t[2]],col=colour)
house([(-11,7),(0,1),(-48,-77),(-58,-71)],4.0,(4.2,3.4,3.0)); house([(50,88),(57,84),(10,5),(2,10)],3.6,(4.0,3.2,2.8),(.86,.84,.78),(.45,.06,.05))
house([(-2,43),(3,39),(-8,22),(-14,26)],3.4,None,(.88,.88,.86),(.08,.09,.11),True); house([(-15.5,24.5),(-11.5,28),(-7.8,22.8),(-12,19.6)],7.0,None,(.86,.86,.85),(.62,.08,.06),True,2)
house([(54,30),(64,25),(46,-8),(35,-2)],7.2,(6,4.2,4.0),(.60,.64,.68)); 
# The neighbours, where they really stand (geo/around.py)
for q in json.load(open(D+'/../geo/around.json')):
    P=np.array(q['p']); near_=np.hypot(*(P.mean(0)-[0,20]))<260; big_=q['area']>1200; c_=[((.70,.73,.76),(.10,.16,.30)),((.80,.78,.70),(.30,.11,.08)),((.62,.64,.62),(.10,.11,.12)),((.83,.82,.80),(.36,.37,.39))][q['area']%4]
    house(P,max(q['h'],3.4 if not big_ else 5.6),(7,4.2,4.0) if big_ else None,*c_,glazed=not big_)
# Awnings in the paddock
cl=Kit('cloth')
for i,(x0,n0) in enumerate(TENTS):
    c=np.array([x0,n0],float)
    if edge_gap(*c)<5: continue
    ax=np.array([.5,.866]); o=np.array([-ax[1],ax[0]]); h=land(*c); W=1.75; col=[(.75,.06,.05),(.08,.16,.40),(.85,.85,.83),(.06,.06,.07),(.90,.62,.06)][i%5]; q=[c-ax*W-o*W,c+ax*W-o*W,c+ax*W+o*W,c-ax*W+o*W]; top=np.array([c[0],h+3.3,c[1]])
    n_t=7; tuck=np.random.default_rng(i+90)
    for k in range(4):      # Stretched over a frame: it hangs between the poles, with a hem that waves a little
        a,b=q[k],q[(k+1)%4]; st.box([a[0],h-.05,a[1]],ax,.045,2.4,.045,(.75,.75,.76)); droop=tuck.uniform(.10,.19); ph=tuck.uniform(0,6)
        def roof(u,v):      # u along the edge, v up to the top
            e_=a+(b-a)*u; p_=e_*(1-v)+c*v; y_=h+2.36+.96*v-droop*4*v*(1-v)*(.35+.65*4*u*(1-u))-.05*4*u*(1-u)*(1-v); return np.array([p_[0],y_,p_[1]])
        for iu in range(n_t):
            u0,u1=iu/n_t,(iu+1)/n_t
            for iv in range(5):
                v0,v1=iv/5,(iv+1)/5; dye=np.array(col)*(1-.10*(iu%n_t in(0,n_t-1)))*(1.0-.05*((iu+iv)%2)); cl.quad([roof(u0,v0),roof(u1,v0),roof(u1,v1),roof(u0,v1)],col=dye)
            hem=lambda u:np.array([0,.27+.035*np.cos(u*n_t*np.pi*2+ph)*0+.05*abs(np.sin(u*np.pi*4)),0]); out_=np.array([(b-a)[1],0,-(b-a)[0]])/np.linalg.norm(b-a)*.03
            cl.quad([roof(u0,0)-hem(u0)+out_*np.sin(u0*19+ph),roof(u1,0)-hem(u1)+out_*np.sin(u1*19+ph),roof(u1,0),roof(u0,0)],col=np.array(col)*.92)
for k in (iron,shut,con,glass,win,cl): k.done()
huts=[]
# --- vans and trailers in the paddock, posts for the marshals and cones
van=Kit('iron'); vg=Kit('glass'); rub=Kit('concrete')
cars={}; carfeet=[]
def vehicle(k,c,ax,colr,sc=1.):      # 0 van, 1 car, 2 pickup, 3 trailer (tools/cars.py)
    ax=np.array(ax,float); ax/=np.linalg.norm(ax); an=np.arctan2(ax[1],ax[0]); le=[(5.9,2.0,2.6),(4.06,1.8,1.5),(5.3,1.95,1.9),(4.0,2.3,2.4)][k]
    cars.setdefault(k,[]).append(xf(c[0],c[1],float(land(*c))-.01,an,sc,(*colr,0))); carfeet.append([round(float(v),2) for v in (*c,le[0]*sc,le[1]*sc,le[2]*sc,an)])
    e=np.array(ax)*le[0]*sc/2; walls.append([round(float(v),2) for v in (*(c-e),*(c+e))]+[2,round(le[1]*sc/2,2)]) if edge_gap(*c)<30 else 0
def a_van(c,ax,col,long=0.,high=0.): vehicle(0,np.array(c,float),ax,col,1.+high*.12)
def a_trailer(c,ax,col): vehicle(3,np.array(c,float),ax,col)
WHITE=(.86,.86,.85); COL=[WHITE,(.03,.032,.04),WHITE,(.30,.31,.33),(.03,.06,.20),WHITE,(.34,.02,.018),WHITE]
a0,a1=np.array([-51.5,-55.5]),np.array([-17.5,1.5]); dv=(a1-a0)/np.linalg.norm(a1-a0); ov=np.array([-dv[1],dv[0]]); n_=0
for k in range(14):
    if k in (4,9): continue
    c=a0+(a1-a0)*k/13+ov*R.normal(.6,.25); face_=ov*(1 if R.random()<.7 else -1)+dv*R.normal(.12,.06)
    if edge_gap(*c)<6: continue
    if k%5==2: a_trailer(c,-face_,[(.80,.80,.79),(.10,.10,.11)][k%2])
    elif k%5==3: vehicle(2,c,face_,[(.42,.02,.02),(.05,.055,.065),(.33,.35,.37)][k%3])
    elif k%5==0: vehicle(1,c,face_,[(.02,.08,.24),(.38,.39,.40),(.45,.03,.02)][k%3])
    else: a_van(c,face_,COL[k%8],*[(0,0),(.7,.35),(.3,0)][k%3])
    n_+=1
for k,(x,n) in enumerate([(27,24),(24,18.5),(21,13),(31,33),(37,46),(41,53),(45,60)]): a_van((x,n),(-.866,.5) if k%3 else (.866,-.5),COL[(k*3+1)%8],*[(0,0),(.7,.35)][k%2])
for k in range(18):      # A row of cars on the gravel by the shed
    c=np.array([-19.,-11.])+np.array([-.53,-.85])*k*2.7+ov*(-13+R.normal(0,.25))
    if R.random()<.82 and edge_gap(*c)>8: vehicle([1,1,2,1,1,0][k%6],c,ov*(1 if k%4 else -1)+dv*R.normal(0,.04),[(.60,.60,.59),(.02,.022,.026),(.03,.10,.28),(.26,.27,.29),(.36,.02,.02),(.42,.40,.34),(.05,.10,.07)][int(R.integers(7))])
print('vans',n_,sum(map(len,cars.values())))
cone=Kit('cloth')
cones=[]
def a_cone(x,n):
    cones.append((float(x),float(n))); return
    h=float(land(x,n)); cone.box([x,h-.01,n],(1,R.random()),.27,.035,.27,(.05,.05,.05)); t=np.linspace(0,2*np.pi,9)
    for lo,hi,col in ((.03,.20,(.90,.17,.03)),(.20,.31,(.85,.85,.83)),(.31,.46,(.90,.17,.03))):
        r=lambda y:.105*(1-y/.46)+.022
        for i in range(8): 
            g=lambda i,y:[x+r(y)*np.cos(t[i]),h+y,n+r(y)*np.sin(t[i])]; cone.quad([g(i,lo),g(i+1,lo),g(i+1,hi),g(i,hi)],col=col)
posts=0
for sm in range(60,int(LEN)-40,130):
    done_=False
    for ds in (0,12,-12,24,-24):
        for sd in (1,-1):
            i=int((sm+ds)%LEN/LEN*N)%N; o=(L[i] if sd>0 else RR[i])+4.2; p=C[i]+LF[i]*sd*o
            if done_ or not(3.7<float(edge_gap(*p))<4.6) or near_pit(p)<4: continue
            jy,ix_=int((p[1]+80)*4),int((p[0]+215)*4)
            if ground[jy,ix_]!=0: continue
            done_=True; posts+=1; huts.append((np.array(p),np.array(-LF[i]*sd),np.array(H[i]))); g=float(land(*p)); inw=-LF[i]*sd; H_=H[i]; con2=(.62,.62,.60)
            rub.box([p[0]-inw[0]*0,g-.1,p[1]],H_,1.9,.22,1.7,con2)
            wh,dk2,og=(.60,.61,.59),(.10,.105,.11),(.70,.24,.03); at=lambda a,b,y:[p[0]+H_[0]*a+inw[0]*b,g+y,p[1]+H_[1]*a+inw[1]*b]
            for q in (-.8,.8):      # sides with a window each
                van.box(at(q,0,.1),inw,1.4,.95,.05,wh); van.box(at(q,-.52,1.05),inw,.36,.72,.05,wh); van.box(at(q,.52,1.05),inw,.36,.72,.05,wh); van.box(at(q,0,1.77),inw,1.4,.38,.05,wh)
                vg.box(at(q,0,1.05),inw,.70,.72,.012); van.box(at(q,0,1.03),inw,.76,.05,.09,dk2,True); van.box(at(q,0,1.75),inw,.76,.05,.09,dk2,True); van.box(at(q,0,.1),inw,1.42,.22,.062,dk2); van.box(at(q,0,1.90),inw,1.42,.12,.062,og,True)
            # the back: a door with a frame, hinges, a handle and a vent
            van.box(at(0,-.7,.1),H_,1.6,2.05,.05,wh); van.box(at(0,-.7,1.90),H_,1.62,.12,.062,og,True); van.box(at(-.60,-.7,.1),H_,.40,.22,.062,dk2); van.box(at(.60,-.7,.1),H_,.40,.22,.062,dk2)
            van.box(at(0,-.72,.14),H_,.78,1.72,.05,(.40,.42,.42)); [van.box(at(e_,-.73,.12),H_,.05,1.78,.07,dk2) for e_ in(-.41,.41)]; van.box(at(0,-.73,1.86),H_,.87,.05,.07,dk2,True); van.box(at(.30,-.76,1.02),H_,.12,.03,.05,(.62,.63,.64),True)
            [van.box(at(-.38,-.755,y_),H_,.10,.06,.03,dk2,True) for y_ in(.40,1.0,1.6)]; [van.box(at(0,-.75,1.46+.05*y_),H_,.36,.022,.03,dk2,True) for y_ in range(5)]
            [van.box(at(a_,b_,.1),H_,.07,2.06,.07,dk2) for a_ in(-.8,.8) for b_ in(-.7,.68)]     # corner posts
            van.box(at(0,.68,.1),H_,1.6,.95,.05,og); van.box(at(0,.70,1.05),H_,1.64,.04,.16,dk2,True); van.box(at(.98,.45,.35),H_,.14,.42,.14,(.52,.03,.02),True); van.box(at(.98,.45,.77),H_,.05,.08,.05,dk2)
            van.box(at(-.96,.60,.2),H_,.02,1.5,.02,(.5,.5,.5))
            van.box([p[0],g+2.14,p[1]],H_,1.95,.05,1.80,(.20,.21,.22),True); van.box(at(0,.88,2.10),H_,1.95,.09,.04,dk2,True)
    i=int((sm+70)%LEN/LEN*N)%N
    for sd in (1,-1):
        for k in range(3):
            j=(i+int(k*1.6/LEN*N)+k)%N; p=C[j]+LF[j]*sd*((L[j] if sd>0 else RR[j])+1.7+.05*R.normal())
            if sd==(1 if (sm//130)%2 else -1) and float(edge_gap(*p))>1.4: a_cone(*p)
for k in range(9): a_cone(*(np.array([-23.,2.])+np.array([-.53,-.85])*k*2.2+R.normal(0,.1,2)))
print('posts',posts)
for k in (van,vg,rub,cone): k.done()
# --- paint in the pit lane
pn=Kit('paint'); 0
def strip(a,b,w,col=(1,1,1)):
    a=np.array(a,float); b=np.array(b,float); k=max(int(round(np.linalg.norm(b-a)*2)),1); d=(b-a)/np.linalg.norm(b-a); o=np.array([-d[1],d[0]])*w/2
    for i in range(k):
        p,q=a+(b-a)*i/k,a+(b-a)*(i+1)/k; f=lambda t:[t[0],float(land(*t))+.014,t[1]]; pn.quad([f(p-o),f(q-o),f(q+o),f(p+o)],col=col)
def edge_line(P,sd,skip=lambda i:False):
    q=np.gradient(P,axis=0); q/=np.linalg.norm(q,axis=1)[:,None]; q=P+np.stack([-q[:,1],q[:,0]],1)*sd*(HW-.12); g=edge_gap(q[:,0],q[:,1])
    for i in range(len(P)-1):
        if min(g[i],g[i+1])>.35 and not skip(i): strip(q[i],q[i+1],.10)
split=yard1+42-(yard0-3)     # Where the second lane has come back to the first
edge_line(pit,-1); edge_line(pit,1,lambda i: yard0-3<=i<yard1+35); edge_line(pit2[:split],1)
YEL=(1,.72,.05)
for k,(x,y,t) in enumerate(boxes):
    e=np.array([np.cos(t),np.sin(t)]); o=np.array([-e[1],e[0]]); c=np.array([x,y]); 
    for sd in ((-1,1) if k==0 else (-1,)) : strip(c+o*sd*-PJ['wide']/2-e*1.7,c+o*sd*-PJ['wide']/2+e*1.7,.09,YEL)
    strip(c+e*1.05-o*.55,c+e*1.05+o*.55,.09,YEL)      # Stop with the nose here
for i in (int(np.argmax(edge_gap(pit[:,0],pit[:,1])>HW))+3,)+tuple(int(np.argmax(edge_gap(pit[:,0],pit[:,1])>HW))+k for k in (13,23)):      # Arrows into the lane
    p,h_,o=pit[i],dp[i],op[i]; strip(p-h_*1.3,p+h_*1.0,.16)
    for sd in (-1,1): strip(p+h_*1.35,p+h_*.45+o*sd*.55,.16)
pn.done(False)
# --- start lights over the line, panels that show the flags, and lamps
def spot(sm,side,out):
    i=int(sm%LEN/LEN*N)%N; w=(L[i] if side>0 else RR[i])+out; p=C[i]+LF[i]*side*w; return p,H[i],LF[i]*side
p1,h0,_=spot(4,1,1.6); p2,_,_=spot(4,-1,1.6); b0=max(land(*p1),land(*p2))
for p in (p1,p2):
    st.box([p[0],land(*p)-.1,p[1]],h0,.18,5.0,.18,(.25,.26,.28))
m=(p1+p2)/2; w=np.linalg.norm(p1-p2); dk=(.07,.075,.08); al_=(.50,.52,.54)
f3=lambda q,h:[q[0],h,q[1]]; face=-h0*.17; u=(p2-p1)/w     # drivers come from behind the line, so the front looks back along the track
if h0[0]*u[1]-h0[1]*u[0]>0: u=-u
def tube(a,b,r,col):      # A thin beam between any two places
    a,b=np.array(a,float),np.array(b,float); d=(b-a)/np.linalg.norm(b-a); x=np.cross(d,[0,1.,0]); x=x/np.linalg.norm(x) if np.linalg.norm(x)>.1 else np.array([1.,0,0]); y=np.cross(x,d); c=[x*i*r+y*j*r for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]
    for i in range(4): st.quad([a+c[i],b+c[i],b+c[(i+1)%4],a+c[(i+1)%4]],col=col); st.quad([b+c[i],a+c[i],a+c[(i+1)%4],b+c[(i+1)%4]],col=col)
hh_=h0*.19; T0,T1=b0+4.02,b0+4.92      # A truss of aluminium across the road, on two towers
for o in(-hh_,hh_):
    for y in(T0,T1): tube(f3(m-u*w/2+o,y),f3(m+u*w/2+o,y),.028,al_)
    n8=int(w/.9)
    for i in range(n8): a_,b_=m+u*(-w/2+w*i/n8)+o,m+u*(-w/2+w*(i+1)/n8)+o; tube(f3(a_,T0 if i%2 else T1),f3(b_,T1 if i%2 else T0),.014,al_)
for p in(p1,p2):
    g=float(land(*p))
    for o in(-hh_,hh_):
        for v in(-u*.17,u*.17): tube(f3(p+o+v,g-.05),f3(p+o+v,T1),.026,al_)
        for i in range(7): tube(f3(p+o-u*.17*(1 if i%2 else -1),g+.2+i*.66),f3(p+o+u*.17*(1 if i%2 else -1),g+.2+(i+1)*.66),.012,al_)
    st.box([p[0],g-.02,p[1]],h0,.75,.10,.75,(.16,.165,.17)); rub2=None
lamps=[]      # Five boxes with two lamps each, under a hood
for k in range(5):
    q=m+u*((k-2)*.66)-h0*.30; st.box([q[0],T0-.10,q[1]],u,.56,1.10,.20,dk,True); st.box([q[0]-h0[0]*.13,T0+.98,q[1]-h0[1]*.13],u,.56,.03,.20,dk,True); st.box([q[0]-h0[0]*.10,T0+.44,q[1]-h0[1]*.10],u,.50,.02,.13,dk,True)
    for y in(.68,.18): lamps.append([float(q[0]-h0[0]*.11),float(T0+y),float(q[1]-h0[1]*.11)])
for sd in (-1,1):
    c=m-h0*.235+u*sd*(w/2+1.9)/2; aa,bb=c-u*(w/2-1.9)/2,c+u*(w/2-1.9)/2; ln=np.linalg.norm(bb-aa); hi=.80; bn.quad([f3(aa,T0+.05),f3(bb,T0+.05),f3(bb,T0+.05+hi),f3(aa,T0+.05+hi)],[(0,3/8),(1,3/8),(1,2/8),(0,2/8)])
gate_=[float(m[0]),float(b0),float(m[1])]
panels=[]
for sm in range(35,int(LEN)-10,100):
    best=None
    for ds in (0,8,-8,16,-16):
        for side in (1,-1):
            for o in (2.0,2.8,4):
                p,h,_=spot(sm+ds,side,o); e=float(edge_gap(*p)); 
                if e>1.6 and near_pit(p)>3.6 and (best is None): best=(p,h,sm+ds,side)
    if best is None: continue
    p,h,sm2,side=best; g=float(land(*p)); st.box([p[0],g-.1,p[1]],h,.08,1.75,.08,(.3,.3,.32)); st.box([p[0]+h[0]*.05,g+1.55,p[1]+h[1]*.05],h,.10,.95,1.05,(.05,.05,.06),True); st.box([p[0]+h[0]*.108,g+1.60,p[1]+h[1]*.108],h,.016,.85,.95,(.60,.61,.62),True)
    for u_ in(1.74,2.26): st.box([p[0]+h[0]*.125,g+u_,p[1]+h[1]*.125],h,.03,.05,.95,(.34,.35,.37),True)      # Bare metal behind, with two rails
    panels.append([float(p[0]-h[0]*.01),g+2.02,float(p[1]-h[1]*.01),float(h[0]),float(h[1]),float(sm2%LEN)])
poles=[(-98,149),(-138,96),(-88,65),(-166,37),(-42,33),(-1,98),(-76,-24),(13,81),(9.5,66),(-121,6),(-55,129)]
masts=[]
for p in poles:
    if edge_gap(*p)<2.6: continue
    masts.append([p[0],p[1],10.9]); g=float(land(*p)); st.box([p[0],g-.1,p[1]],(1,0),.22,11.,.22,(.55,.56,.57)); st.box([p[0],g+10.8,p[1]],(1,0),2.4,.10,.10,(.5,.5,.52),True)
    for o in (-.9,-.3,.3,.9): st.box([p[0]+o,g+10.9,p[1]],(1,0),.42,.34,.14,(.35,.36,.38),True)
    walls.append([p[0]-.12,p[1],p[0]+.12,p[1],2,.12])
# The real roads around (geo/roads.json, from OpenStreetMap)
rk=Kit('concrete'); wd={'motorway':11,'primary':9,'secondary':9,'tertiary':7.5,'residential':6.5,'service':4.5,'rail':3.2}
for r_ in json.load(open(D+'/../geo/roads.json')):
    q=along(r_['p'],22.); w_=wd.get(r_['c'],6.)/2
    for a_,b_ in zip(q[:-1],q[1:]):
        if min(edge_gap(*a_),edge_gap(*b_))<18 or np.hypot(a_[0]+70,a_[1]-60)>1000: continue
        d_=(b_-a_)/np.linalg.norm(b_-a_); o=np.array([-d_[1],d_[0]])*w_; f=lambda p:[p[0],float(land(*p))+.10,p[1]]; rk.quad([f(a_-o),f(b_-o),f(b_+o),f(a_+o)],col=(.17,.17,.175) if r_['c']!='rail' else (.33,.27,.22))
rk.done(False)
# Power poles along the real roads
for l_ in open(D+'/../geo/osm.txt'):
    if l_[:3] not in('hs|','st|','ht|'): continue
    q=along([tuple(map(float,v.split())) for v in l_.split('|')[2].strip().split(',')],42.); prev=None
    for i in range(len(q)):
        d_=q[min(i+1,len(q)-1)]-q[max(i-1,0)]; d_/=np.linalg.norm(d_)+1e-9; o=np.array([-d_[1],d_[0]]); c=q[i]+o*6; dist=np.hypot(c[0]+70,c[1]-60)
        if dist>430 or edge_gap(*c)<14: prev=None; continue
        g=float(land(*c)); st.box([c[0],g-.2,c[1]],(1,0),.24,10.2,.24,(.20,.15,.11)); st.box([c[0],g+9.1,c[1]],o,2.3,.12,.10,(.20,.15,.11),True); st.box([c[0]+o[0]*.3,g+7.6,c[1]+o[1]*.3],o,.42,.8,.42,(.45,.46,.47),True) if i%3==0 else 0
        for u in(-1.0,0,1.0):
            a=np.array([c[0]+o[0]*u,g+9.35,c[1]+o[1]*u])
            if prev is not None:
                b=prev[u]; pts=[b+(a-b)*t-np.array([0,1.0*4*t*(1-t),0]) for t in np.linspace(0,1,6)]
                for e,f_ in zip(pts[:-1],pts[1:]): w_=np.array([0,.018,0]); st.quad([e-w_,f_-w_,f_+w_,e+w_],col=(.03,.03,.03)); st.quad([f_-w_,e-w_,e+w_,f_+w_],col=(.03,.03,.03))
            cur=globals().setdefault('cur_',{}); cur[u]=a
        prev=dict(cur)
bn.done(); st.done()
# --- water: flat, a little under its shore
wm=(ground==5); jj,ii=np.nonzero(wm)
if len(ii): 
    lev=float(np.percentile(near[(jj//2).clip(0,569),(ii//2).clip(0,579)],40)); x0,x1=-215+ii.min()/4-2,-215+ii.max()/4+60; n0,n1=-80+jj.min()/4-2,-80+jj.max()/4+60; print('water',lev,x0,x1,n0,n1)
    mesh('water',[[x0,lev+.05,n0],[x0,lev+.05,n1],[x1,lev+.05,n1],[x1,lev+.05,n0]],[[0,1,0]]*4,[(0,0)]*4,[(0,1,2),(0,2,3)])
# --- trees
tr=np.array(json.load(open(D+'/data/trees.json'))['trees']); tr=tr[tr[:,3]>2.5]; keep=[]
FIT=json.load(open(D+'/data/trees_fit.json')); gx=edge_gap(tr[:,0],tr[:,1]); tr=tr[(gx>2.5)&(np.array([np.hypot(tr[:,0]-a,tr[:,1]-b) for a,b in poles]).min(0)>5)]
ang=R.random(900)*6.283; rad=R.uniform(385,470,900); ring=np.stack([-70+rad*np.cos(ang),60+rad*np.sin(ang),0*ang,R.uniform(14,24,900)],1); ring[:,2]=land(ring[:,0],ring[:,1])
m_=3600; ang=R.random(m_)*6.283; rad=480+2300*R.random(m_)**1.5      # The woods go on over the real hills, fading into the haze
fx,fn=-70+rad*np.cos(ang),60+rad*np.sin(ang); far_=np.stack([fx,fn,land(fx,fn)-1,R.uniform(17,29,m_)],1)
wave=lambda a,b:.5+.5*np.sin(a*.021+2*np.sin(b*.013))*np.cos(b*.017+1.7*np.sin(a*.011))      # Old woods stand high, young ones low
ring[:,3]=9+17*wave(ring[:,0],ring[:,1])+R.uniform(-2,4,len(ring)); far_[:,3]=11+20*wave(fx*.4,fn*.4)+R.uniform(-2,5,m_)
tr=np.concatenate([tr,ring,far_]); cells={}; close={}; gx=edge_gap(tr[:,0],tr[:,1]); tm=np.array([0,6,12,24])
NEAR=80.; SHAPE={0:(0,1.),1:(1,1.),4:(2,1.),7:(3,1.),6:(4,1.)}      # which cut-out belongs to which real tree
ti=-1
for x,n,b,h in tr:
    ti+=1
    lone=(np.hypot(tr[:,0]-x,tr[:,1]-n)<9).sum()<3
    # Carolina woods: tall pines over broad crowns, and young growth that closes the edge of the wood down to the ground
    k=R.choice([0,1,2,3,4,5,7,6],p=[.13,.13,.13,.06,.17,.16,.16,.06]) if h>11 and not lone else R.choice([4,5,7,8,6])
    if gx[ti]<NEAR:      # Close to the track a real tree stands there, and its picture takes over from 70 m
        k=int((4 if lone else R.choice([0,1,4],p=[.36,.30,.34])) if h>9 else R.choice([4,7,6],p=[.4,.2,.4])); q=(R.random(),R.uniform(.80,1.16),R.random()); close.setdefault((SHAPE[k][0],int(x//45),int(n//45)),[]).append(xf(x,n,b-.12,R.random()*6.283,h,(0,*q))); k+=16
    cells.setdefault((int(x//90),int(n//90)) if abs(x+70)<460 and abs(n-60)<460 else (int(x//900),int(n//900),1),[]).append(xf(x,n,b-.15,0,h/FIT[k%16][1],(k,R.uniform(.92,1.10),R.uniform(.72,1.18),R.random())))
    if not lone and gx[ti]<330:
        for _ in range(2):
            a=R.random()*6.283; r_=R.uniform(1.5,5.5); x2,n2=x+r_*np.cos(a),n+r_*np.sin(a)
            if edge_gap(np.array([x2]),np.array([n2]))[0]<4: continue
            k=int(R.choice([9,10])); h2=R.uniform(2.6,6.0); cells.setdefault((int(x//90),int(n//90)),[]).append(xf(x2,n2,float(land(x2,n2))-.25,0,h2/FIT[k][1],(k,R.uniform(.95,1.3),R.uniform(.62,1.0),R.random())))
for v in cells.values(): inst('tree',v)
for (k,_,_),v in close.items(): inst('real%d'%k,v)
print('real trees',sum(map(len,close.values())))
# --- scanned things (tools/props.py): what stands about at a kart track
CAR,BAR,BAR2,JER,JERG,BOX,BLOCK,CHEST,CART,CHAIR,BIN,OLDT,GEN,EXT,PICNIC,GAS,BAG,STOOL,CRATE,TOOLS,AIR,UTIL,BENCH=range(23)
SZ=[(1.8,4.4,1.4),(.56,.56,.88),(.63,.63,.93),(.27,.34,.32),(.36,.17,.5),(.39,.52,.34),(1.57,.44,1.1),(.69,.41,.65),(1.27,.75,.96),(.64,.63,.88),(.7,.56,.91),(.6,.16,.6),(.82,.56,.58),(.28,.37,.66),(2.24,3.,.75),(.34,.34,.55),(.53,.46,.57),(.53,.55,.44),(.3,.41,.26),(.4,.25,.3),(.8,.37,.93),(.52,.43,1.12),(1.16,.5,.89)]
P_=np.random.default_rng(77); things={}; feet=[]
def prop(k,x,n,ang=0,col=(1,1,1),up=0.,sc=1.,room=3.):
    """ang turns it against the clock seen from above; its front looks south at 0."""
    if edge_gap(np.array([x]),np.array([n]))[0]<room: return
    if near_pit((x,n))<3.9: return      # Never in the pit lane
    h=float(land(x,n)) if not isinstance(up,tuple) else up[0]
    things.setdefault(k,[]).append(xf(x,n,h+(up if not isinstance(up,tuple) else 0)-.01,ang,sc,(*col,0)))
    if up==0.: feet.append([round(float(v),2) for v in (x,n,SZ[k][0]*sc,SZ[k][1]*sc,SZ[k][2]*sc,ang)])
def tyre_pile(x,n,k,lying=True):
    for i in range(k): lay(x+P_.normal(0,.03),n+P_.normal(0,.03),.02+i*.165)
def lay(x,n,y):      # A tyre on its side: turned about the east axis
    a=P_.random()*6.283; c,t=np.cos(a),np.sin(a); g=float(land(x,n)); things.setdefault(OLDT,[]).append([c,-t,0,x,0,0,1,g+y+.08,-t,-c,0,-n,.62,.62,.64,0]); 
    if y<.05: feet.append([round(float(x),2),round(float(n),2),.6,.6,.35,0])
for i,(x0,n0) in enumerate(TENTS):
    c=np.array([x0,n0]); ax=np.array([.5,.866]); o=np.array([-ax[1],ax[0]]); A=np.arctan2(ax[1],ax[0]); w=lambda u,v:c+ax*u+o*v
    t=lambda k,u,v,da=0,**q: prop(k,*w(u,v),A+da,**q)
    t(CHEST,-1.25,-1.35,np.pi/2*0+P_.normal(0,.05)); t(CART,.55+P_.normal(0,.1),-1.45,P_.normal(0,.08)); t(TOOLS,-.3,-.95,P_.random()*6)
    for j in range(2+i%2): t(CHAIR,-1.9-.75*j*.9,1.1+P_.normal(0,.2),P_.normal(1.2,.5),col=[(1,1,1),(.98,.98,1),(.75,.85,1.)][j%3])
    t(STOOL,.9,1.35,P_.random()*6); t(JER if i%2 else JERG,1.55,-.7,P_.random()*6,col=(1,.55,.45) if i%2 else (1,1,1)); t(JERG if i%2 else JER,1.6,-.25,P_.random()*6,col=(1,1,1))
    if i%2==0: t(GEN,2.3,-1.5,P_.normal(.3,.2),col=[(1,1,1),(1,.7,.6)][i//2%2])
    else: t(GAS,2.3,-1.4,0)
    q=w(-2.2,-1.5); tyre_pile(*q,3+i%3); q=w(-2.75,-1.25); tyre_pile(*q,2+i%2)
    t(CRATE,-1.7,-.75,P_.normal(0,.3),col=[(1,.35,.3),(.4,.6,1.2),(1,1,1)][i%3]); t(BOX,1.9,.9,P_.random()*6); 
    if i%2: t(EXT,1.7,-1.75,0)
# along the shed by the pits and the garages: barrels, boxes, bins, cool boxes on the walls
be=Kit(st.mat)
def bench(p,d,o,w=1.75):      # Oak slats on two metal frames, its back to the wall
    if edge_gap(np.array([p[0]]),np.array([p[1]]))[0]<3 or near_pit(p)<3.9: return
    q=lambda u,v:p+d*u+o*v; g=max(float(land(*q(u,0))) for u in(-.6,0,.6)); wood=lambda i:tuple(np.array([(.34,.19,.09),(.38,.22,.11),(.30,.165,.08)][i%3])*P_.uniform(.88,1.12))
    for u in(-w/2+.18,w/2-.18):
        for v,h_ in((.21,.42),(-.20,.86)): a=q(u,v); be.box([a[0],g-.08,a[1]],d,.05,h_+.08,.05,(.06,.065,.07),True)
        a=q(u,0); be.box([a[0],g+.375,a[1]],d,.05,.05,.46,(.06,.065,.07),True); a=q(u,.02); be.box([a[0],g+.62,a[1]],d,.055,.035,.44,(.06,.065,.07),True)
    for i,v in enumerate((.20,.09,-.02,-.13)): a=q(0,v); be.box([a[0],g+.427,a[1]],d,w,.032,.095,wood(i),True)
    for i,(h_,v) in enumerate(((.52,-.165),(.645,-.18),(.77,-.195))): a=q(0,v); be.box([a[0],g+h_,a[1]],d,w,.10,.028,wood(i+1),True)
def by_wall(a,b,off,things_):
    a=np.array(a,float); b=np.array(b,float); d=(b-a)/np.linalg.norm(b-a); o=np.array([d[1],-d[0]]); L_=np.linalg.norm(b-a); face=np.arctan2(d[1],d[0])
    for f,k,*q in things_:
        far=.65+(.9 if k==BENCH else SZ[k][0]/2)
        for q_ in DOORS:
            u=float((q_-a)@d); v=float((q_-a)@o)
            if abs(v)<1.5 and abs(u-L_*f)<far: f=(u+(far if L_*f>=u else -far))/L_
        if k==BENCH: bench(a+d*L_*f+o*(off+.34),d,o); continue
        p=a+d*L_*f+o*(off+SZ[k][1]/2); prop(k,*p,face+(P_.normal(0,.05) if k not in(AIR,UTIL) else 0),**(q[0] if q else {}))
mess=[(.03,UTIL),(.10,BAR),(.115,BAR2),(.127,BAR,dict(col=(.6,.8,1.2))),(.20,AIR),(.27,BIN),(.285,BAG),(.36,BENCH),(.43,AIR),(.50,BOX),(.505,BOX),(.512,CRATE),(.58,BAR2),(.592,BAR2,dict(col=(1.2,.8,.5))),(.66,BENCH),(.72,AIR),(.78,BIN),(.795,BAG),(.806,BAG),(.88,GAS),(.89,GAS),(.95,UTIL)]
by_wall((2,10),(50,88),-.45,[(f,k,*q) for f,k,*q in mess]) if 0 else by_wall((50,88),(2,10),.1,mess)
by_wall((0,1),(-48,-77),.1,mess); by_wall((-58,-71),(-11,7),.1,mess)
by_wall((3,39),(-2,43),.1,[(.2,BIN),(.38,BAG),(.7,BENCH)]); by_wall((-14,26),(-2,43),.1,mess[::2]) ; by_wall((-2,43),(-14,26),.1,[(.1,BIN),(.17,BAG),(.3,BENCH),(.45,BENCH),(.62,AIR),(.8,UTIL)])
be.done()
for x,n,a in [(8.5,45,.5),(12.5,49.5,.7),(5.5,49.5,.4),(-17,33,1.0),(-20.5,30,.9)]: prop(PICNIC,x,n,a,room=5)
for x,n in [(-6,-14),(-3.5,-9.8),(-24,-41)]: prop(CAR,x-9,n+5,.55+P_.normal(0,.05),col=[(1,1,1),(.7,.85,1.1),(1.1,.9,.75)][int(abs(n))%3],room=6)
for i in range(12): p=np.array([-26.,3.])+np.array([-.53,-.85])*i*1.75+P_.normal(0,.05,2); prop(BLOCK,*p,np.arctan2(-.85,-.53)+P_.normal(0,.03),room=2.2)
# --- people behind the barriers, marshals at their posts, and tall flags that move in the wind
W4=np.array([w[:4] for w in walls]); folk={}; flags_=[]; F=np.random.default_rng(21)
def free(p,lo,hi,room=.8):
    if not lo<float(edge_gap(np.array([p[0]]),np.array([p[1]]))[0])<hi: return False
    a,b=W4[:,:2],W4[:,2:]; d=b-a; t=np.clip(((p-a)*d).sum(1)/((d*d).sum(1)+1e-6),0,1); return np.linalg.norm(p-a-d*t[:,None],axis=1).min()>room
stood=[]
def behind(p,q,most=5.5):     # Nobody stands out on the grass: a barrier is right in front of them, towards the track
    a,b=W4[:,:2],W4[:,2:]; r=q-p; e=b-a; k=r[0]*e[:,1]-r[1]*e[:,0]+1e-9; w=a-p; t=(w[:,0]*e[:,1]-w[:,1]*e[:,0])/k; u=(w[:,0]*r[1]-w[:,1]*r[0])/k
    return bool(((t>0)&(t<1)&(u>0)&(u<1)&(t*np.hypot(*r)<most)).any())
def safe(p):     # and that goes for every piece of track nearby, not only the nearest
    d=np.hypot(*(C-p).T); return near_pit(p)>4. and all(behind(p,C[j],1e3) for j in np.nonzero(d<17)[0][::3])
def person(p,k,ht=1.): folk.setdefault((int(p[0]//90),int(p[1]//90)),[]).append(xf(p[0],p[1],float(land(*p))-.02,0,ht,(k,F.uniform(.92,1.08),F.uniform(.85,1.1),F.random())))
for sm,side,n in [(20,1,26),(60,1,20),(95,-1,12),(LEN-40,1,24),(LEN-80,-1,14)]+[(LEN*f,s_,F.integers(5,14)) for f in np.linspace(.12,.88,11) for s_ in(1,-1)]:
    i=int(sm%LEN/LEN*N)%N
    for _ in range(int(n)):
        for _ in range(110):
            j=(i+int(F.normal(0,14)/LEN*N))%N; o=(L[j] if side>0 else RR[j])+6+F.exponential(3.0); p=C[j]+LF[j]*side*o
            if free(p,5.5,22) and behind(p,C[j]) and safe(p) and np.hypot(tr[:,0]-p[0],tr[:,1]-p[1]).min()>2.0 and all(np.hypot(*(p-q))>.85 for q,_ in stood):
                close_={k for q,k in stood if np.hypot(*(p-q))<9}; pick=[k for k in(0,1,2,3,4,6,7,8,10,11,12,13,14,15) if k not in close_] or [int(F.integers(0,4))]; k=int(F.choice(pick)); stood.append((p,k)); person(p,k,F.uniform(.95,1.04)); break
crew=0
for i,(x0,n0) in enumerate(TENTS):      # Mechanics and families by the tents
    for t_ in range(F.integers(3,6)):
        for _ in range(9):
            p=np.array([x0,n0])+F.normal(0,1,2)*(1.5,1.9)
            if edge_gap(*p)>6 and near_pit(p)>3.7 and all(np.hypot(*(p-q_))>.9 for q_,_ in stood): k=int(F.choice([5,9,0,1,2,6,10,12])); stood.append((p,k)); person(p,k,F.uniform(.95,1.04)); crew+=1; break
print('paddock people',crew)
for p,inw,H_ in huts: q=p-inw*.15+H_*F.uniform(-.25,.25); person(q,int(F.choice([5,9])),1.0)
for sm in np.arange(12,LEN,27.):
    for side in (1,-1):
        i=int(sm/LEN*N)%N; p=C[i]+LF[i]*side*((L[i] if side>0 else RR[i])+5.2+F.uniform(0,2))
        if F.random()<.55 and free(p,4.6,9,.5) and near_pit(p)>3: c=[(.80,.05,.04),(.02,.16,.55),(.90,.62,.03),(.02,.02,.025),(.85,.30,.03),(.04,.40,.20)][F.integers(6)]; flags_.append(xf(p[0],p[1],float(land(*p))-.05,F.uniform(-.25,.25)+.35,F.uniform(.92,1.08),(*c,F.random())))
for i in range(0,len(stood),9):      # Bins, benches and bags where people stand
    p=stood[i][0]; q=p+P_.normal(0,1,2)*1.6
    if free(q,8.,22,1.2) and behind(q,C[int(np.argmin(np.hypot(*(C-q).T)))],7): d_=C[int(np.argmin(np.hypot(*(C-q).T)))]-q; prop([BIN,CHAIR,CHAIR,BIN][i//9%4],*q,np.arctan2(d_[1],d_[0])+np.pi/2+P_.normal(0,.2),room=8)
for p,inw,H_ in huts: q=p+H_*1.35-inw*.2; prop(EXT,*q,np.arctan2(H_[1],H_[0]),room=3.2); q=p-H_*1.45; prop(CHAIR,*q,np.arctan2(H_[1],H_[0])+P_.normal(0,.4),room=3.2)
for k,v in things.items(): inst('prop%d'%k,v)
for k,v in cars.items(): inst('car%d'%k,v)
feet+=carfeet
print('things',sum(map(len,things.values())))
for v in folk.values(): inst('folk',v)
inst('sail',flags_)
# --- what you can see, you can hit
LOOSE={JER,JERG,BOX,CHAIR,BIN,BAG,STOOL,CRATE}; n0_=len(walls)
def solid(x,n,ax,sx,sz,kind):
    ax=np.array(ax,float); ax/=np.linalg.norm(ax)+1e-9
    if sz>sx: ax=np.array([-ax[1],ax[0]]); sx,sz=sz,sx
    e=ax*max(sx/2-sz/2,.01); walls.append([round(float(v),2) for v in (x-e[0],n-e[1],x+e[0],n+e[1])]+[kind,round(max(sz/2,.03),2)])
XY=np.array([(q[0],q[1]) for q in SOLID]); near__=edge_gap(XY[:,0],XY[:,1])<48; g_=land(XY[:,0],XY[:,1])
for q,k_,g__ in zip(SOLID,near__,g_):
    if k_ and q[2]<g__+.45 and q[2]+q[6]>g__+.20 and max(q[5],q[7])<60: solid(q[0],q[1],(q[3],q[4]),q[5],q[7],2)
for k,v in things.items():
    if k in LOOSE or k in(EXT,TOOLS,AIR): continue
    for m_ in v:
        x,n=m_[3],-m_[11]
        if edge_gap(np.array([x]),np.array([n]))[0]>48 or m_[7]>float(land(x,n))+.35: continue
        if k==OLDT: solid(x,n,(1,0),.5,.5,0)
        else: a_=np.arctan2(m_[2],m_[0]); solid(x,n,(np.cos(a_),np.sin(a_)),SZ[k][0],SZ[k][1],2)
for m_ in flags_: solid(m_[3],-m_[11],(1,0),.08,.08,3)
for v in folk.values():
    for m_ in v:
        if edge_gap(np.array([m_[3]]),np.array([-m_[11]]))[0]<48: solid(m_[3],-m_[11],(1,0),.34,.34,3)
for k_,v in close.items():
    for m_ in v:
        if edge_gap(np.array([m_[3]]),np.array([-m_[11]]))[0]<48: solid(m_[3],-m_[11],(1,0),.36,.36,2)
for v in cells.values():      # Bushes give way, but they do hold you up
    for m_ in v:
        if m_[12] in(9,10) and edge_gap(np.array([m_[3]]),np.array([-m_[11]]))[0]<26: solid(m_[3],-m_[11],(1,0),.7,.7,3)
lane_=[(round(float(a),1),round(float(b),1),q[4]) for q in walls for a,b in [((q[0]+q[2])/2,(q[1]+q[3])/2)] if near_pit((a,b))<2.6+q[5] or edge_gap(np.array([a]),np.array([b]))[0]<.5]; print('IN THE WAY',lane_)
inst('cone',[xf(x,n,float(land(x,n)),P_.random()*6,1.,(1,1,1,0)) for x,n in cones if near_pit((x,n))>3.4]); print('solid things',len(walls)-n0_,'cones',sum(near_pit(c_)>3.4 for c_ in cones)); print('people',sum(map(len,folk.values())),'flags',len(flags_))
# --- grass that stands up beside the track
cells={}; cnt=0
for i in range(N):
    for side in (1,-1):
        w=(L[i] if side>0 else RR[i])+(1.0 if (KL if side>0 else KR)[i]>.4 else .05)
        for _ in range(165):
            o=w+R.exponential(4.2)+.40; p=C[i]+LF[i]*side*o+H[i]*R.uniform(-.5,.5); 
            jy,ix_=int((p[1]+80)*4),int((p[0]+215)*4)
            if not(0<=jy<1140 and 0<=ix_<1160) or ground[jy,ix_]!=0: continue
            q=C-p; dd=np.einsum('ij,ij->i',q,q).argmin(); la=((p-C[dd])*LF[dd]).sum()
            if -RR[dd]-.05<la<L[dd]+.05: continue
            cells.setdefault(i//24,[]).append(xf(*p,float(land(*p))-.022,R.random()*6.3,min(.30+R.exponential(.13),.95),(R.random(),R.random(),R.uniform(.8,1.15),0))); cnt+=1
# Long grass where the mower does not reach: along tyres, blocks, fences and posts
Q=np.random.default_rng(31); long_=0
def grassy(p):
    jy,ix_=int((p[1]+80)*4),int((p[0]+215)*4); return 0<=jy<1140 and 0<=ix_<1160 and ground[jy,ix_]==0 and edge_gap(np.array([p[0]]),np.array([p[1]]))[0]>.5
for x1,n1,x2,n2,k,t in walls:
    a,b=np.array([x1,n1]),np.array([x2,n2]); w=np.linalg.norm(b-a)+1e-6; o=np.array([-(b-a)[1],(b-a)[0]])/w
    if k==2 and t<.06 and w>8: continue
    for _ in range(int(Q.poisson(w*4.5))):
        p=a+(b-a)*Q.random()+o*(t+abs(Q.normal(0,.10))+.02)*(1 if Q.random()<.5 else -1)
        if not grassy(p): continue
        i=int(np.hypot(C[:,0]-p[0],C[:,1]-p[1]).argmin()); 
        if edge_gap(np.array([p[0]]),np.array([p[1]]))[0]<16: cells.setdefault(i//24,[]).append(xf(*p,float(land(*p))-.03,Q.random()*6.3,Q.uniform(.75,1.5),(Q.random(),Q.random(),Q.uniform(.8,1.1),0))); long_+=1
for v in cells.values(): inst('tuft',v)
# Leaves in drifts, scraps of paper and tear-offs, dandelions and daisies in patches
leaf={}; bloom={}; TX=tr[(tr[:,3]>3)&(np.abs(edge_gap(tr[:,0],tr[:,1]))<60)]
for _ in range(330):
    i=int(Q.integers(N)); sd=Q.choice([-1,1]); w0=(L[i] if sd>0 else RR[i]); c=C[i]+LF[i]*sd*(w0+Q.exponential(3.2)-.5); flower=Q.random()<.34; many=int(Q.integers(6,26)); wide=Q.uniform(.3,1.6)
    for _ in range(many):
        p=c+Q.normal(0,1,2)*wide; e=float(edge_gap(np.array([p[0]]),np.array([p[1]]))[0]); h=float(land(*p)); cell=(int(p[0]//45),int(p[1]//45))
        if flower:
            if e>.9 and grassy(p): bloom.setdefault(cell,[]).append(xf(*p,h-.02,Q.random()*6,Q.uniform(.045,.10),(*((.85,.55,.02) if many%3 else (.80,.80,.74)),0)))
        elif e>-1.1: leaf.setdefault(cell,[]).append(xf(*p,h+.004,Q.random()*6.3,Q.uniform(.045,.085),(*[(.24,.11,.03),(.32,.17,.04),(.17,.09,.04),(.36,.26,.06)][int(Q.integers(4))],0)))
for p0,_ in stood[::2]:
    for _ in range(int(Q.integers(0,3))): p=p0+Q.normal(0,1.6,2); leaf.setdefault((int(p[0]//45),int(p[1]//45)),[]).append(xf(*p,float(land(*p))+.01,Q.random()*6.3,Q.uniform(.08,.17),(*[(.75,.75,.72),(.62,.08,.05),(.70,.66,.55),(.05,.20,.50)][int(Q.integers(4))],0)))
for v in leaf.values(): inst('leaf',v)
for v in bloom.values(): inst('bloom',v)
print('long grass',long_,'leaves',sum(map(len,leaf.values())),'flowers',sum(map(len,bloom.values())))
import gzip
open(D+'/world/world.zst','wb').write(__import__('zstandard').ZstdCompressor(level=22).compress(bytes(blob)))
json.dump(dict(gate=gate_,feet=feet,meshes=meshes,insts=insts,walls=walls,boxes=boxes,pit=[[round(float(a),2),round(float(b),2)] for a,b in pit],lamps=lamps,lamps_dir=[float(-h0[0]),float(-h0[1])],panels=panels,masts=masts),open(D+'/world/world.json','w'))
from collections import Counter
c=Counter(); 
for m in meshes: c[m['mat']]+=m['tris']
print(dict(c)); c=Counter()
for m in insts: c[m['kind']]+=m['count']
print(dict(c),'walls',len(walls),'panels',len(panels),'pit',len(pit),'bytes',len(blob),'tufts',cnt)
