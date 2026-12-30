"""A city, second step: the road through it. python3 geo/city.py <geo/place> <godot/tracks/place>. Reads what geo/city_scan.py made and place.json, where the route is written down.
Writes data/ (track, heights, ground, pits) and art/land.png. Then run tools/city.py for everything that stands, and tools/marks.py <folder> marks."""
import sys,json,gzip,os,numpy as np,cv2
from scipy.ndimage import gaussian_filter as gf,gaussian_filter1d as g1,label,find_objects
from scipy.optimize import lsq_linear
from scipy.sparse import coo_matrix,vstack,identity
from scipy.spatial import cKDTree
from shapely.geometry import Polygon,LineString,Point
from shapely.ops import unary_union
from PIL import Image
IN,OUT=sys.argv[1:3]; W=json.load(open(IN+'/place.json')); os.makedirs(OUT+'/data',exist_ok=True); os.makedirs(OUT+'/art',exist_ok=True); os.makedirs(OUT+'/world',exist_ok=True)
HZ=np.load(IN+'/ground.npz'); H0=HZ['h'].astype(float); REACH=len(H0)//2; BASE=np.percentile(H0,1) if 'level' not in HZ else float(HZ['level']); H0=H0-BASE; BARE=HZ['bare']-BASE if 'bare' in HZ else None; LAWNS=json.load(open(IN+'/lawns.json')) if os.path.exists(IN+'/lawns.json') else []; B=json.load(open(IN+'/buildings.json')); B=[b for b in B if not any(Point(q).distance(Polygon(b['p']).buffer(0))<.3 for q in W.get('skip',[]))]; polys=[Polygon(b['p']).buffer(0) for b in B];      # `skip`: a corner of each thing the map calls a house but that hangs over the street
for r_ in W.get('ramps',[]):      # Where two streets only meet by steps: from the height at one end of a line down to that at the other, `left` and `right` metres wide, and back to the land over `soft`
    y_,x_=np.mgrid[-REACH:REACH,-REACH:REACH]+.5; p_,e_=np.array(r_['line'][0],float),np.array(r_['line'][1],float); w_=np.hypot(*(e_-p_)); d_=(e_-p_)/w_; u_=(x_-p_[0])*d_[0]+(y_-p_[1])*d_[1]; v_=-(x_-p_[0])*d_[1]+(y_-p_[1])*d_[0]; z0_,z1_=[float(np.median(H0[int(q[1]+REACH)-3:int(q[1]+REACH)+4,int(q[0]+REACH)-3:int(q[0]+REACH)+4])) for q in (p_,e_)]
    t_=np.clip(u_/w_,0,1); k_=.2; t_=np.where(t_<k_,t_*t_/(2*k_),np.where(t_>1-k_,1-k_-(1-t_)**2/(2*k_),t_-k_/2))/(1-k_); S_=lambda q:np.clip(q,0,1)**2*(3-2*np.clip(q,0,1)); m_=S_(1-np.maximum(v_-r_['left'],-v_-r_['right'])/r_['soft'])*S_(1+u_/6)*S_(1-(u_-w_)/12); H0=H0*(1-m_)+(z0_+(z1_-z0_)*t_)*m_; BARE=BARE*(1-m_)+(z0_+(z1_-z0_)*t_)*m_ if BARE is not None else None; print('ramp from',round(z0_,1),'to',round(z1_,1),'in',round(w_),'m')
KIND=cv2.imread(IN+'/kinds.png',0)[::-1] if os.path.exists(IN+'/kinds.png') else None      # geo/kinds.py: what the ground is, half a metre a pixel
if KIND is not None: q=cv2.resize((KIND==5).astype('f4'),(2*REACH,2*REACH),interpolation=cv2.INTER_AREA); H0=H0-1.1*gf(q,1.2)*q      # Ponds have a bed
U=unary_union([q for q in polys if q.distance(LineString(W['route']+W['route'][:1]))<45]).simplify(.05)
def at(A,x0,y0,r,p):
    p=np.asarray(p,float); u=(p[...,0]-x0)/r-.5; v=(p[...,1]-y0)/r-.5; h,w=A.shape; u=np.clip(u,0,w-1.001); v=np.clip(v,0,h-1.001); i=u.astype(int);j=v.astype(int);u=u-i;v=v-j
    return (A[j,i]*(1-u)+A[j,i+1]*u)*(1-v)+(A[j+1,i]*(1-u)+A[j+1,i+1]*u)*v
def nrm(C): T=np.roll(C,-1,0)-np.roll(C,1,0); T/=np.hypot(*T.T)[:,None]; return T,np.c_[-T[:,1],T[:,0]]
def even(P,step=1.):
    P=np.vstack([P,P[:1]]); s=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; n=int(round(s[-1]/step)); u=np.arange(n)*s[-1]/n; return np.c_[np.interp(u,s,P[:,0]),np.interp(u,s,P[:,1])]
# ---- the middle: the streets' own, moved over where the houses on one side stand closer, then round corners
def clear(C,far=16.):
    _,N=nrm(C); out=[]
    for p,n in zip(C,N):
        r=[]
        for k in (1,-1): h=LineString([p,p+k*n*far]).intersection(U); r.append(far if h.is_empty else Point(p).distance(h))
        out.append(r)
    return np.array(out)
def arcs(V,sharp,rad):
    out=[]; n=len(V); each=dict(zip(sharp,rad)) if isinstance(rad,list) else {}
    for i in range(n):
        a,b,c=V[i-1],V[i],V[(i+1)%n]
        if i not in sharp: out.append(b[None]); continue
        rad=each.get(i,rad); u=(a-b)/np.hypot(*(a-b)); w=(c-b)/np.hypot(*(c-b)); th=np.arccos(np.clip(u@w,-1,1)); d=rad/np.tan(th/2); m=(u+w)/np.hypot(*(u+w)); o=b+m*rad/np.sin(th/2); p,q=b+u*d,b+w*d; a0=np.arctan2(*(p-o)[::-1]); a1=np.arctan2(*(q-o)[::-1]); da=(a1-a0+np.pi)%(2*np.pi)-np.pi; t=a0+da*np.linspace(0,1,16); out.append(o+rad*np.c_[np.cos(t),np.sin(t)])
    return np.vstack(out)
V=np.array(W['route'],float); sharp=W['corners']
legs=[]      # Each street between two corners is moved as a whole, so that it stays straight
for k,i in enumerate(sharp):
    j=sharp[(k+1)%len(sharp)]; idx=[i]
    while idx[-1]!=j: idx.append((idx[-1]+1)%len(V))
    Q=V[idx]; s=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))]; u=np.arange(12,s[-1]-12,2.); p=np.c_[np.interp(u,s,Q[:,0]),np.interp(u,s,Q[:,1])]; d=np.gradient(p,axis=0); d/=np.hypot(*d.T)[:,None]; n=np.c_[-d[:,1],d[:,0]]
    c=[]
    for a,m in zip(p,n): c.append([min(9.,Point(a).distance(h)) if not (h:=LineString([a,a+z*m*9]).intersection(U)).is_empty else 9. for z in (1,-1)])
    c=np.array(c); off=float(np.median((c[:,0]-c[:,1])/2)); off=0. if k in W.get('stay',[]) else np.clip(off,-1.6,1.6); print('street',k,'length',round(s[-1]),'moved left',round(off,2),'room',np.percentile(c.sum(1),[2,50]).round(1)); legs.append((Q,off))
def shifted(Q,o):
    d=np.diff(Q,axis=0); d/=np.hypot(*d.T)[:,None]; n=np.c_[-d[:,1],d[:,0]]; m=np.vstack([n[:1],(n[1:]+n[:-1])/2,n[-1:]]); return Q+m*o
L2=[shifted(q,o) for q,o in legs]; V2=[]; sh=[]
def cross(p,q,a,b):
    r,s=q-p,b-a; t=((a-p)[0]*s[1]-(a-p)[1]*s[0])/(r[0]*s[1]-r[1]*s[0]); return p+r*t
for k in range(len(L2)): prev=L2[k-1]; sh.append(len(V2)); V2.append(cross(prev[-2],prev[-1],L2[k][0],L2[k][1])); V2+=list(L2[k][1:-1])
TRACED=np.load(os.path.join(IN,W['trace'])) if W.get('trace') else None      # trace: a real circuit, its middle and half widths from geo/circuits/trace.py, in place of streets and corners
if W.get('backwards'): TRACED=dict(C=TRACED['C'][::-1],a=TRACED['b'][::-1],b=TRACED['a'][::-1])      # The trace was drawn against the way they race
C=even(arcs(np.array(V2),sh,W['radius']),.25) if TRACED is None else even(TRACED['C'],.25)
for _ in range(2 if TRACED is None else 1): C=np.c_[g1(C[:,0],8,mode='wrap'),g1(C[:,1],8,mode='wrap')]
C=even(C); k=np.argmin(np.hypot(*(C-np.array(W['start'],float)).T)); C=np.roll(C,-k,0); n=len(C); T,N=nrm(C); LEN=np.hypot(*(np.roll(C,-1,0)-C).T).sum(); step=LEN/n
def curv(Q,sm=2):
    d=np.gradient(np.vstack([Q[-6:],Q,Q[:6]]),axis=0); h=np.unwrap(np.arctan2(d[:,1],d[:,0])); ds=np.hypot(*d.T); return g1(np.gradient(h)/ds,sm)[6:-6],ds[6:-6]
# ---- how wide: what the houses leave, with a wall and a little pavement on each side
c=clear(C); from scipy.ndimage import percentile_filter
def soft(v): return g1(percentile_filter(v,30,41,mode='wrap'),9,mode='wrap')
most=W.get('most',4.7); a,b=[np.clip(soft(np.minimum(c[:,k],9))-1.5,W.get('least',3.45),most) for k in (0,1)]
for x_,y_,X_,Y_,h_ in W.get('tight',[]):      # A lane narrower than the houses beside it leave room for
    m=np.clip(np.minimum.reduce([C[:,0]-x_,X_-C[:,0],C[:,1]-y_,Y_-C[:,1]])/8,0,1); m=m*m*(3-2*m); a=np.minimum(a,most+(h_-most)*m); b=np.minimum(b,most+(h_-most)*m)
if TRACED is not None: q_=cKDTree(TRACED['C']).query(C)[1]; a,b=[g1(TRACED[k][q_],3,mode='wrap') for k in 'ab']
kc,_=curv(C,3)
print('lap',round(LEN,1),'half width',np.percentile(np.r_[a,b],[0,10,50,100]).round(2),'tightest bend',round(1/abs(kc).max(),1),'houses cut back at',int(((c[:,0]<a+1.5)|(c[:,1]<b+1.5)).sum()),'m of road')
# ---- racing line, speeds and corners, as geo/build.py does it
i=np.arange(n); s_=4; M=coo_matrix((np.r_[np.ones(n),-2*np.ones(n),np.ones(n)],(np.r_[i,i,i],np.r_[(i-s_)%n,i,(i+s_)%n])),(n,n)).tocsr(); al=np.zeros(n)
for _ in range(2):
    S=vstack([M.multiply(N[:,0][None,:]),M.multiply(N[:,1][None,:]),identity(n)*.004]).tocsr(); al=lsq_linear(S,np.r_[-(M@C[:,0]),-(M@C[:,1]),np.zeros(n)],bounds=(-(b-.95),a-.95),max_iter=30,lsmr_tol='auto',tol=1e-7).x
al=g1(al,2.5,mode='wrap'); R=C+N*al[:,None]; kr,ds=curv(R); TOP=31.5; up=9.81*g1(np.gradient(g1(at(H0,-REACH,-REACH,1.,R),3,mode='wrap'))/ds,3,mode='wrap')      # What a hill takes away or gives
GRIP=1.95*9.81*(1+1.1*np.minimum(up/9.81,0)); v=np.minimum(np.sqrt(GRIP/np.maximum(abs(kr),1e-4)),TOP)
for _ in range(3):
    for j in range(2*n-1,-1,-1): j%=n; j2=(j+1)%n; lat=min(1,(v[j2]**2*abs(kr[j2])/GRIP[j2])**2); v[j]=min(v[j],np.sqrt(v[j2]**2+2*(7.+min(up[j],0)*1.2)*np.sqrt(1-lat*.92)*ds[j]))
    for j in range(2*n): j%=n; j0=(j-1)%n; acc=max(min(6.5,19500/max(v[j0],4)/160)-.0023*v[j0]**2*.9-up[j],-9); v[j]=min(v[j],np.sqrt(max(v[j0]**2+2*acc*ds[j0],9)))
print('ideal lap',round((ds/v).sum(),1),'top',round(v.max()*3.6),'slowest',round(v.min()*3.6))
turn=abs(curv(C,4)[0])>1/38; lab,m=label(np.r_[turn,turn]); corners=[]; K=np.zeros((n,2))
for sl in find_objects(lab):
    i0,i1=sl[0].start,sl[0].stop
    if i0>=n or i1-i0<7: continue
    seg=np.arange(i0,i1)%n; z=1 if kc[seg].mean()>0 else -1; ang=abs(kc[seg].sum())
    if ang<.35: continue
    ap=seg[np.argmax(g1(abs(kr[seg]),3))]; corners.append((int(ap),int(z),float(ang),int(seg[0]),int(seg[-1]))); w=max(5,int((i1-i0)*.36)); K[(ap+np.arange(-w,w+1))%n,0 if z>0 else 1]=1
    K[(seg[-1]+np.arange(-2,12))%n,1 if z>0 else 0]=1
K=g1(K,1.2,axis=0,mode='wrap'); corners.sort(); print(len(corners),'corners',[(q[0],'L' if q[1]>0 else 'R',round(np.degrees(q[2]))) for q in corners],'kerb m',int((K>.5).sum()))
# ---- the window the fine maps cover
PT=W['pits']; o,e=[np.array(q,float) for q in PT.get('along',[[0,0],[1,0]])]; r_=np.array([e[1],-e[0]]); A=lambda u,w: o+e*u+r_*w      # u along the straight, w to its right, away from the houses
pad=36; x0,y0=np.floor((C.min(0)-pad)/10)*10; x1,y1=np.ceil((C.max(0)+pad)/10)*10; x0,y0,x1,y1=[int(q) for q in W.get('window',(x0,y0,x1,y1))]; print('window',x0,y0,x1,y1)
finer=lambda H,s:gf(at(H,-REACH,-REACH,1.,np.stack(np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5),-1)),s); near=finer(H0,2.5 if BARE is None else 1.5); bare=near if BARE is None else finer(BARE,1.); q_=REACH//2
if W.get('hill'):      # A street on a hill is level from side to side, whatever a wall or a park beside it does
    gx,gy=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); q=np.c_[gx.ravel(),gy.ravel()]; zc=g1(at(H0,-REACH,-REACH,1.,C),3.,mode='wrap'); dd,kk=cKDTree(C).query(q,k=6); w_=1/(dd**2+.5); w_*=dd<dd[:,:1]+4; flat=(zc[kk]*w_).sum(1)/w_.sum(1); m=np.clip((9.5-dd[:,0])/3.5,0,1); m=m*m*(3-2*m); near=(near.ravel()*(1-m)+flat*m).reshape(near.shape); near=gf(near,.8)
if 'level_out' in W:      # The scan's bumps under the wheels, smoothed along the lap over so many metres; the land beside the road moves with it
    from scipy.ndimage import gaussian_filter1d; from scipy.spatial import cKDTree
    z_=at(near,x0,y0,1.,C); dz=gaussian_filter1d(z_,W['level_out'],mode='wrap')-z_; gx_,gy_=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); dd_,k_=cKDTree(C).query(np.c_[gx_.ravel(),gy_.ravel()],distance_upper_bound=22.); m_=dd_<22; o_=np.zeros(gx_.size); f_=np.clip((dd_[m_]-9)/13,0,1); o_[m_]=dz[k_[m_]]*(1-f_*f_*(3-2*f_)); near=near+gf(o_.reshape(gx_.shape),1.); print('levelled by at most',round(float(abs(dz).max()),2))
farv=gf(H0 if BARE is None else BARE,3.).reshape(q_,4,q_,4).mean((1,3))
# ---- the pits, in the open beside the straight: the way in, eight boxes at an angle, a second lane behind them and the way back (as tools/pits.py)
HALF=2.8; TURN=np.radians(42); BEND=7.; OVER=7.1; STEP=4.4; COUNT=8; ease=lambda t:t*t*(3-2*t)
def along(P,step):
    P=np.array(P,float); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; u=np.linspace(0,s[-1],max(int(round(s[-1]/step)),1)+1); return np.stack([np.interp(u,s,P[:,k]) for k in (0,1)],1)
def rounded(P,rad):
    P=[np.array(p,float) for p in P]; out=[P[0]]
    for a_,b_,c_,q in zip(P,P[1:],P[2:],rad):
        u=(a_-b_)/np.hypot(*(a_-b_)); w=(c_-b_)/np.hypot(*(c_-b_)); th=np.arccos(np.clip(u@w,-1,1)); d=q/np.tan(th/2); t=np.linspace(0,1,24)[:,None]; m=(u+w)/np.hypot(*(u+w)); O=b_+m*q/np.sin(th/2); p1,p2=b_+u*d,b_+w*d; f0=np.arctan2(*(p1-O)[::-1]); f1=np.arctan2(*(p2-O)[::-1]); da=(f1-f0+np.pi)%(2*np.pi)-np.pi; g=f0+da*t[:,0]; out+=list(O+q*np.c_[np.cos(g),np.sin(g)])
    return np.vstack([np.array(out),P[-1][None]])
ii,jj=(0,0) if 'path' in PT else [int(np.argmin(np.hypot(*(C-A(u,0)).T))) for u in (PT['back'][0],PT['back'][1])]
if 'path' not in PT: lastleg=(np.array(V2[sh[0]])-np.array(L2[-1][-2])); lastleg/=np.hypot(*lastleg); rt=np.array([lastleg[1],-lastleg[0]]); corner=np.array(V2[sh[0]]); ent=PT['enter']
w0=PT.get('deep',0)
def meet(p,d,u_,w_): return cross(p,p+d,A(0,w_),A(1,w_))
if 'path' in PT: P=PT['path']      # Or the whole lane, point by point, with a radius for each bend
elif len(ent)==4 and np.ndim(ent)==1: P=[corner-lastleg*ent[0]+rt*ent[1],corner-lastleg*ent[2]+rt*ent[3]]; P+=[meet(P[-1],lastleg,0,w0)]      # In before the last corner
else: P=[A(*q) for q in ent]      # Or along the straight itself
if 'path' not in PT:
    P+=[A(PT['narrow'][0],w0),A(PT['narrow'][1],PT['narrow'][2])]; i=int(np.argmin(np.hypot(*(C-A(PT['back'][0],0)).T))); 
    P+=[C[i]-N[i]*(b[i]-1.9)]; i=(i+16)%n; P+=[C[i]-N[i]*(b[i]-1.9)]
AA=along(rounded(P,PT.get('round',[30,10,40,40,60])),1.0); hd=np.gradient(AA,axis=0); hd/=np.linalg.norm(hd,axis=1)[:,None]; lf=np.stack([-hd[:,1],hd[:,0]],1)
i0=int(np.hypot(*(AA-(A(PT['first'],w0) if 'path' not in PT else np.array(PT['first']))).T).argmin()); boxes=[]
for k in range(COUNT):
    s=i0+k*STEP; i=int(s); f=s-i; p=AA[i]*(1-f)+AA[i+1]*f; ed=hd[i]*np.cos(TURN)+lf[i]*np.sin(TURN); q=p+lf[i]*OVER/2; boxes.append([float(q[0]),float(q[1]),float(np.arctan2(ed[1],ed[0]))])
last=i0+(COUNT-1)*STEP; first=i0-3; end=last+PT.get('merge',42); BB=[]
for i in range(int(first),len(AA)): BB.append(AA[i]+lf[i]*OVER*(1-ease(np.clip((i-last-16)/(end-last-16),0,1))))
BB=along(BB,1.0); bend=lambda P:g1(np.abs(np.gradient(np.unwrap(np.arctan2(*np.gradient(P,axis=0).T[::-1])))),1)[4:-4].max()
trk=cKDTree(C)
def edge(p):
    p=np.atleast_2d(p); d,i=trk.query(p); lat=((p-C[i])*N[i]).sum(1); return np.where(d>12,d-5,np.where(lat>0,lat-a[i],-lat-b[i]))
print('pit lane',len(AA),'m, tightest',round(1/bend(AA),1),'second',round(1/bend(BB),1),'leaves the road at',int(np.argmax(edge(AA)>.6)),'edge at both ends',edge(AA[[0,-1]]).round(1),'least room to houses',round(min(U.distance(Point(p)) for p in np.vstack([AA,BB])),1),'second lane to the road',edge(BB[:int(end-first)]).min().round(1))
# ---- what the ground is: 0 grass, 1 track, 2 everything a city is paved with, 3 kerb
rb=.25; nx,ny=int((x1-x0)/rb),int((y1-y0)/rb); G=np.full((ny,nx),2,'u1'); X,Y=np.meshgrid(x0+(np.arange(nx)+.5)*rb,y0+(np.arange(ny)+.5)*rb)
px=lambda P,r=rb:np.round((np.asarray(P,float)-[x0,y0])/r*16-8).astype('i4').reshape(-1,1,2)
if W.get('gardens'):      # Whatever lies this far from the middle of a street and is no house is green
    G[:]=0
    for q in json.load(open(IN+'/streets.json')):
        if q['kind'] in ('residential','tertiary','secondary','primary','unclassified','living_street'): cv2.polylines(G,[px(q['p'])],False,2,int(2*W['gardens']/rb),shift=4)
        elif q['kind']=='service': cv2.polylines(G,[px(q['p'])],False,2,int(5/rb),shift=4)
if KIND is not None: q=lambda m:cv2.GaussianBlur(cv2.resize(m.astype('f4'),None,fx=2,fy=2,interpolation=cv2.INTER_LINEAR),(0,0),2.5)[int((y0+REACH)*4):int((y1+REACH)*4),int((x0+REACH)*4):int((x1+REACH)*4)]>.5; G[:]=0; G[q(KIND==2)]=2; G[q(KIND==5)]=5
for q in W['grass']: cv2.fillPoly(G,[px(q)],0,shift=4)
for q in LAWNS: cv2.fillPoly(G,[px(r) for r in q],0,shift=4)
if W.get('banks'):      # What slopes down to a river is grass
    w_=np.zeros_like(G); [cv2.fillPoly(w_,[px(r) for r in q],1,shift=4) for q in json.load(open(IN+'/water.json'))['river']]; z=cv2.resize(near.astype('f4'),(nx,ny),interpolation=cv2.INTER_LINEAR); gy_,gx_=np.gradient(cv2.GaussianBlur(z,(0,0),4),rb); G[(cv2.distanceTransform(1-w_,cv2.DIST_L2,5)*rb<W['banks'])&(np.hypot(gx_,gy_)>.16)]=0
f=np.linspace(0,1,4,endpoint=False); fine=np.concatenate([C+(np.roll(C,-1,0)-C)*z for z in f]); fi=np.concatenate([np.arange(n)+z for z in f]); D,j=cKDTree(fine).query(np.c_[X.ravel(),Y.ravel()],distance_upper_bound=9); ok=np.isfinite(D); jo=np.where(ok,j,0); j0=np.floor(fi[jo]).astype(int)%n; lat=((np.c_[X.ravel(),Y.ravel()]-fine[jo])*N[j0]).sum(1)
aa,bb=a[j0],b[j0]; kerb=((lat>=aa)&(lat<aa+.95)&(K[j0,0]>.5))|((lat<=-bb)&(lat>-bb-.95)&(K[j0,1]>.5)); g=G.ravel(); g[ok&kerb]=3; g[ok&(lat<aa)&(lat>-bb)]=1; G=g.reshape(ny,nx)
lay=np.zeros_like(G); cv2.polylines(lay,[px(AA),px(BB)],False,1,int(2*(HALF+.4)/rb),shift=4); cv2.fillPoly(lay,[np.concatenate([px(AA[int(first)-6:int(end)]),px(BB[:int(end-first)])[::-1]])],1,shift=4); G[(lay>0)&(G==0)]=2      # Pits are paved, also where they cross a lawn
print('ground',np.bincount(G.ravel())/G.size)
# ---- the files
TICK=W.get('tick',.001)      # Metres in one step of the heights; .001 reaches 45 m above the lowest ground, .002 reaches 111
def pack(name,H): assert H.max()<65535*TICK-20,'too high for tick'; q=np.clip((H+20)/TICK,0,65535).astype(int).ravel(); q=((np.diff(q,prepend=0))&0xffff).astype('<u2').view('u1').reshape(-1,2).T; open(f'{OUT}/data/{name}.gz','wb').write(gzip.compress(q.tobytes(),9,mtime=0))
pack('near',near); pack('far',farv); open(OUT+'/data/ground.gz','wb').write(gzip.compress(G.tobytes(),9,mtime=0))
sm=np.arange(n)*step; back=LEN-sm; gb=(back<78)&(back>4); cg=C[gb].mean(0); ax=np.linalg.svd(C[gb]-cg)[2][0]; ax=ax*np.sign((T[gb].mean(0)*ax).sum()); lane=np.where(back<100,(ax[0]*(cg[1]-C[:,1])-ax[1]*(cg[0]-C[:,0]))/(ax[0]*N[:,1]-ax[1]*N[:,0]),0)*np.clip((100-back)/15,0,1); print('grid off the middle at most',abs(lane).max().round(2))
rd=lambda A,k=3:[round(float(q),k) for q in np.ravel(A)]
json.dump({'length':LEN,'n':n,'c':rd(C),'l':rd(a),'r':rd(b),'z':rd(at(near,x0,y0,1.,C)),'line':rd(al),'v':rd(v,2),'kl':rd(K[:,0],2),'kr':rd(K[:,1],2),'curv':rd(kr,4),'corners':corners,'near':[x0,x1,y0,y1,1.],'far':[-REACH,REACH,-REACH,REACH,4],'tick':TICK,**{k:[int(np.argmin(np.hypot(*(C-np.array(q,float)).T)))*step for q in W[k]] for k in ('bricks','cable','tram') if k in W},**({'look':{'tarmac':W['tarmac']}} if 'tarmac' in W else {}),**{k:W[k] for k in ('haze','white','moss','brown','look') if k in W and 'paint' not in (W[k] if k=='look' else ())},**({'streets':W['asphalt']} if 'asphalt' in W else {}),'ground':[x0,x1,y0,y1,rb],'grid':rd(np.r_[cg,ax],5),'lane':rd(lane)},open(OUT+'/data/track.json','w'),separators=(',',':'))
r=lambda P:[[round(float(z),3) for z in p] for p in P]; json.dump(dict(path=r(AA),out=r(BB),boxes=boxes,half=HALF,turn=float(TURN),wide=float(STEP*np.sin(TURN)),bend=BEND,over=OVER),open(OUT+'/data/pits.json','w'))
np.savez_compressed(IN+'/road.npz',near=near,bare=bare,far=farv,ground=G,first=first,end=end,i0=i0,last=last)
g=np.random.default_rng(3); nz=cv2.resize(g.normal(size=(ny//40,nx//40)).astype('f4'),(nx//2,ny//2),interpolation=cv2.INTER_CUBIC); G2=G[::2,::2]; b_=lambda m,s:cv2.GaussianBlur(m.astype('f4'),(0,0),s)
light=.40
if W.get('tones'):      # tones: how light the pavements and the streets between the houses are
    m_=np.zeros(G.shape,'u1'); [cv2.polylines(m_,[px(q['p'])],False,1,int({'primary':9,'secondary':9,'tertiary':8,'service':4}.get(q['kind'],7)/rb),shift=4) for q in json.load(open(IN+'/streets.json')) if q['kind'] in ('primary','secondary','tertiary','residential','unclassified','living_street','service')]; light=W['tones'][0]+(W['tones'][1]-W['tones'][0])*b_(m_[::2,::2],1.)
Image.fromarray((np.dstack([np.clip((b_(G2>0,.6)-.5)*1.6+.5,0,1),np.zeros(G2.shape),np.clip(light+.05*nz+.25*(G2==0),0,1)])*255).round().astype('u1')).save(OUT+'/art/land.png')
if len(sys.argv)>3:      # A picture of it all, to look at
    r=4; im=np.full(((y1-y0)*r,(x1-x0)*r,3),(225,225,222),'u1'); Q=lambda P:((np.asarray(P,float)-[x0,y0])*r*16).round().astype('i4').reshape(-1,1,2)
    for q in polys: cv2.fillPoly(im,[Q(q.exterior.coords)],(170,190,205),shift=4)
    for q in W['grass']: cv2.fillPoly(im,[Q(q)],(140,200,150),shift=4)
    cv2.fillPoly(im,[Q(np.vstack([C+N*a[:,None],C[:1]+N[:1]*a[0]])),Q(np.vstack([C-N*b[:,None],C[:1]-N[:1]*b[0]]))],(70,70,75),shift=4); cv2.polylines(im,[Q(R)],True,(40,40,230),2,shift=4)
    for q,c_ in ((AA,(230,110,20)),(BB,(230,190,20))): cv2.polylines(im,[Q(q)],False,c_,3,shift=4)
    for x,y,t in boxes: d=np.array([np.cos(t),np.sin(t)]); cv2.polylines(im,[Q([(x-d[0],y-d[1]),(x+d[0],y+d[1])])],False,(200,0,200),6,shift=4)
    for q in corners: cv2.circle(im,tuple(int(z) for z in ((C[q[0]]-[x0,y0])*r)),6,(0,0,0),-1)
    cv2.imwrite(sys.argv[3],im[::-1])
