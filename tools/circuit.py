"""Builds everything that stands at a kart circuit. python3 tools/circuit.py <geo/place> <godot/tracks/place>, after geo/city_scan.py, geo/kinds.py and geo/city.py.
Everything is drawn by the lines that draw Mooresville: `part` runs those pieces of tools/world.py. What is different here is where things stand: barriers by a rule, buildings and parked cars from the scan, the rest from place.json. Then run tools/marks.py <folder>."""
import sys,json,os,re,numpy as np,cv2
from scipy.interpolate import splprep,splev
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d as g1,minimum_filter1d
from shapely.geometry import Polygon,LineString,Point
from shapely import contains_xy
IN,OUT=sys.argv[1:3]; HERE=os.path.dirname(os.path.abspath(__file__)); D=OUT; R=np.random.default_rng(4); PL=json.load(open(IN+'/place.json')); SRC=open(HERE+'/world.py').read()
T=json.load(open(D+'/data/track.json')); N=T['n']; LEN=T['length']; road=np.load(IN+'/road.npz'); near,far,ground=road['near'],road['far'],road['ground']; REACH=len(far)*2; x0,x1,y0,y1=[int(v) for v in T['near'][:4]]; GH,GW=ground.shape; MID=np.array(T['c']).reshape(-1,2).mean(0)
SRC=SRC.replace('int((p[1]+80)*4),int((p[0]+215)*4)','int((p[1]-Y0)*4),int((p[0]-X0)*4)').replace('0<=jy<1140 and 0<=ix_<1160','0<=jy<GH and 0<=ix_<GW'); X0,Y0=x0,y0      # world.py has Mooresville's window in it, and uses x0 for other things
def part(a,b,*swap):
    i=SRC.index(a); s=SRC[i:SRC.index(b,i)]
    for u,v in swap: assert u in s,u; s=s.replace(u,v)
    exec(compile(s,'world.py '+a[:30],'exec'),globals())
part('def bil(','HILLS=')
def land(x,n):
    x=np.asarray(x,float); n=np.asarray(n,float); a=bil(near,x-X0-.5,n-Y0-.5); b=bil(far,(x+REACH)/4-.5,(n+REACH)/4-.5); return np.where((x>x0_+.5)&(x<x1_-.5)&(n>y0_+.5)&(n<y1_-.5),a,b)
x0_,x1_,y0_,y1_=x0,x1,y0,y1
part('C=np.array(T','def edge_gap'); RT=cKDTree(C)
def edge_gap(x,n):
    p=np.stack([np.ravel(x),np.ravel(n)],1).astype(float); dd,i=RT.query(p); lat=((p-C[i])*LF[i]).sum(1); return np.where(dd>12,dd-5,np.where(lat>0,lat-L[i],-lat-RR[i])).reshape(np.shape(x))
lane=np.array(T['lane']); a0=np.array(T['grid'][:2]); ax=np.array(T['grid'][2:])
def shift(px,pn,lx,ln): return (ax[0]*(a0[1]-pn)-ax[1]*(a0[0]-px))/(ax[0]*ln-ax[1]*lx)
part('meshes=[]; insts=[]','# --- the pits'); part('PJ=json.load','TENTS=')
# --- the land: every metre and a half near the track and the pits, every four where nobody drives, with a skirt so that no gap shows
def sheet(xs,ns,mat='ground'):
    X,Y=np.meshgrid(xs,ns); g=edge_gap(X,Y); drop=0.07*(1-np.clip((g-.3)/1.1,0,1)); drop=np.where(g<-1.2,.25,drop); Z=land(X,Y)-drop-np.where(off_pit(X,Y)<2.1,.16,0); NN=normals(X,Y)
    c=np.stack([g[:-1,:-1],g[1:,:-1],g[1:,1:],g[:-1,1:]],-1).max(-1)>-1.6; c=np.pad(c,1,mode='edge'); e=lambda a:np.pad(a,((1,1),(1,1)),mode='edge'); Z=e(Z); Z[[0,-1]]-=.5; Z[:,[0,-1]]-=.5; Z[0,0]+=.5; Z[0,-1]+=.5; Z[-1,0]+=.5; Z[-1,-1]+=.5
    mesh(mat,np.stack([e(X),Z,e(Y)],-1),np.pad(NN,((1,1),(1,1),(0,0)),mode='edge'),np.stack([e(X),e(Y)],-1).reshape(-1,2),grid_ix(X.shape[1]+2,X.shape[0]+2,c),uv2=np.stack([np.clip(e(g),-2,30),0*e(g)],-1).reshape(-1,2))
STEP=60
for a in np.arange(x0,x1,STEP):
    for b in np.arange(y0,y1,STEP):
        gx,gy=np.meshgrid(np.linspace(a,a+STEP,21),np.linspace(b,b+STEP,21)); close_=min(float(edge_gap(gx,gy).min()),float(off_pit(gx,gy).min())); st_=1.5 if close_<9 else 4.; clip=lambda v,hi:v[v<=hi]
        xs,ns=np.arange(a,min(a+STEP,x1)+.1,st_),np.arange(b,min(b+STEP,y1)+.1,st_)
        if xs[-1]<min(a+STEP,x1): xs=np.r_[xs,min(a+STEP,x1)]
        if ns[-1]<min(b+STEP,y1): ns=np.r_[ns,min(b+STEP,y1)]
        if len(xs)>1 and len(ns)>1: sheet(xs,ns)
part('xs_=np.arange(-214.75','xf=np.arange',('-214.75,74.75','x0+.25,x1-.25'),('-79.75,204.75','y0+.25,y1-.25'))
q=np.unique(np.r_[np.arange(-400,401,16.),x0,x1,y0,y1,-3400,-1600,-900,-600,600,900,1600,3400]); Xf,Yf=np.meshgrid(q,q); inner=(Xf>=x0)&(Xf<=x1)&(Yf>=y0)&(Yf<=y1); rim=inner&((Xf==x0)|(Xf==x1)|(Yf==y0)|(Yf==y1)); Zf=land(Xf,Yf); Zf=np.where(rim,bil(near,Xf-X0-.5,Yf-Y0-.5)-.05,Zf); c=np.stack([inner[:-1,:-1],inner[1:,:-1],inner[1:,1:],inner[:-1,1:]],-1).all(-1)
mesh('far',np.stack([Xf,Zf,Yf],-1),normals(Xf,Yf),np.stack([Xf,Yf],-1).reshape(-1,2),grid_ix(len(q),len(q),~c))
part('M=N*2; s=np.arange','B={1:')
# --- barriers: old tyres on the outside of a corner, as far out as the next piece of track leaves room for; blocks between two pieces that lie close, and along the pits
walls_=lambda q,t:[walls.append([round(float(v),2) for v in (*q[i],*q[i+1])]+[0 if t else 1,.31 if t else .24]) for i in range(len(q)-1)]
taken=[]; boards=[]; CUR=np.array(T['curv'])
def fits(p,room=1.3): return float(edge_gap(*p))>room and near_pit(p)>HW+1.0 and all(np.hypot(*(p-q))>1.0 for q in taken) and ground[int(np.clip((p[1]-Y0)*4,0,GH-1)),int(np.clip((p[0]-X0)*4,0,GW-1))]!=5
TONES=dict(blue=1,yellow=2,white=3,green=4,maroon=5)
def barrier(P,tyres,red=0,board=False,tones=None):
    q=along(P,.60 if tyres else 1.02); ok=[fits(p) for p in q]; rows=[]; mine=[]
    for i in range(len(q)-1):
        if not(ok[i] and ok[i+1]): continue
        m=(q[i]+q[i+1])/2; e=q[i+1]-q[i]; walls_([q[i],q[i+1]],tyres); mine.append(m); f=float(land(*m))
        rows.append(xf(*(m+R.normal(0,.012,2)),f-.02,R.random()*6.3,1,(red,(i//4)%2,.8+.3*R.random(),R.random())) if tyres else xf(*m,f-.01,np.arctan2(e[1],e[0]),1,(TONES[tones[i//2%len(tones)]] if tones else 0,i%2,.85+.25*R.random(),R.random())))
    for a in range(0,len(rows),40): inst('tyres' if tyres else 'block',rows[a:a+40])
    taken.extend(mine)
    if board:
        q=along(P,4.6)
        for i in range(0,len(q)-1,2): boards.append((q[i],q[i+1]))
def other(i,sd):      # Metres of grass beside the road here before another piece of the lap
    p=C[i]; w=(L[i] if sd>0 else RR[i]); best=40.
    for o in np.arange(1.,40.,1.):
        q=p+LF[i]*sd*(w+o); dd=np.hypot(*(C-q).T); j=int(dd.argmin()); k=min((j-i)%N,(i-j)%N)
        if k>w+o+6 and dd[j]-(L[j]+RR[j])/2<o: best=o; break
        if near_pit(q)-HW<o*.8: best=o*.8; break
    return best
n_=0
BARE=PL.get('bare')      # A circuit with no walls round it but those in place.json
for ap,sg,ang,a,b in T['corners'] if not BARE else []:
    sd=-1 if sg>0 else 1; idx=np.arange(ap-6,ap-6+max(16,int(((b-ap)%N)*.8)+16)); far_out=PL.get('runoff',9.5); o=np.array([min(far_out,other(i%N,sd)) for i in idx]); o=g1(minimum_filter1d(o,9),4); o=np.maximum(o,1.6)
    P=np.array([C[i%N]+LF[i%N]*sd*((L[i%N] if sd>0 else RR[i%N])+w) for i,w in zip(idx,o)]); barrier(P,True,n_%2,board=o.mean()>4); n_+=1
def by_pits(q):      # Along the way through the pits: from which point to which, on which side, how far from the middle of the lane, and then on to other points
    d=np.gradient(pit[:,:2],axis=0); d/=np.linalg.norm(d,axis=1)[:,None]; o=np.stack([-d[:,1],d[:,0]],1)*q['side']; return [*(pit[i,:2]+o[i]*q.get('out',4.6) for i in range(q['pit'][0],q['pit'][1]+1,2)),*(np.array(p) for p in q.get('then',[]))]
lap_=lambda q:by_pits(q) if isinstance(q,dict) and 'pit' in q else [C[i%N]+LF[i%N]*q['side']*((L[i%N] if q['side']>0 else RR[i%N])+q.get('out',4.)) for i in range(q['from'],q['to']+1,2)] if isinstance(q,dict) and 'from' in q else q['p'] if isinstance(q,dict) else q      # Along the lap, so many metres off its edge, or point by point
for P in PL.get('blocks',[]): barrier(lap_(P),False,board=isinstance(P,dict) and P.get('boards',False),tones=P.get('tones') if isinstance(P,dict) else None)
for P in PL.get('tyres',[]): barrier(lap_(P),True,0 if isinstance(P,dict) else 1,board=P.get('boards',False) if isinstance(P,dict) else True)
FIRST=cKDTree(taken+[np.array([1e6,1e6])])
for i0 in range(0,0 if BARE else N,2):      # Two pieces of the lap with nothing between them
    for sd in (1,-1):
        o=other(i0,sd)
        if o<5.2: p=C[i0]+LF[i0]*sd*((L[i0] if sd>0 else RR[i0])+max(o,1.7)); q=p+H[i0]*1.0; barrier([p-H[i0]*.51,p+H[i0]*.51],False) if fits(p,1.5) and FIRST.query(p)[0]>3 else None
part('bn=Kit(','# --- pit wall',)
fk=Kit('fence')
for P in PL.get('fences',[]):
    q=along(P,2.5)
    for i in range(len(q)-1):
        a,b=q[i],q[i+1]
        if min(edge_gap(*a),edge_gap(*b))<1.5: continue
        ha,hb=land(*a),land(*b); u=i*2.5; fk.quad([[a[0],ha,a[1]],[b[0],hb,b[1]],[b[0],hb+1.8,b[1]],[a[0],ha+1.8,a[1]]],[(u,0),(u+2.5,0),(u+2.5,1.8),(u,1.8)]); st.box([a[0],ha-.1,a[1]],b-a,.055,1.95,.055,(.62,.63,.64)); walls.append([round(float(v),2) for v in (*a,*b)]+[3,.05])
fk.done(False)
part('iron=Kit(','house([(-11,7)')
def four(p): r=np.array(Polygon(p).minimum_rotated_rectangle.exterior.coords)[:4]; return r if Polygon(r).exterior.is_ccw else r[::-1]
for h_ in PL.get('houses',[]): house(h_['p'],h_['h'],h_.get('doors'),tuple(h_.get('colour',(.80,.81,.80))),tuple(h_.get('trim',(.10,.11,.13))),h_.get('glazed',False),h_.get('floors',1),**{k:([tuple(c) for c in h_[k]] if k=='shutters' else tuple(h_[k]) if k=='top' else h_[k]) for k in ('top','shutters','steep','names') if k in h_})
own_=[Polygon(h_['p']) for h_ in PL.get('houses',[])]
for k,b in enumerate(json.load(open(IN+'/buildings.json'))):
    p=Polygon(b['p']).buffer(0)
    if any(q.buffer(3).contains(p.centroid) or q.intersection(p).area>10 for q in own_) or any(p.distance(Point(q))<1 for q in PL.get('skip',[])): continue
    big_=p.area>400; c_=PL['walls'][k%len(PL['walls'])] if 'walls' in PL else [((.70,.73,.76),(.10,.16,.30)),((.80,.78,.70),(.30,.11,.08)),((.62,.64,.62),(.10,.11,.12)),((.83,.82,.80),(.36,.37,.39))][k%4]; house(four(b['p']),max(b['ridge'],3.2),(7,4.2,3.4) if big_ else None,*c_[:2],glazed=not big_,**({'top':c_[2]} if len(c_)>2 else {}))
TENTS=[tuple(q) for q in PL.get('tents',[])]; tent_ax=np.array(PL.get('tent_way',[.5,.866])); tent_ax=tent_ax/np.hypot(*tent_ax)
part('cl=Kit(\'cloth\')','huts=[]',('ax=np.array([.5,.866])','ax=tent_ax'))
part('huts=[]','a0,a1=np.array')
def motorhome(c,an,le,wi,hi,k):      # Long ones: a trailer or a motorhome, white with a stripe, on wheels
    d=np.array([np.cos(an),np.sin(an)]); o=np.array([-d[1],d[0]]); g=float(land(*c)); at=lambda u,v,y:[c[0]+d[0]*u+o[0]*v,g+y,c[1]+d[1]*u+o[1]*v]; body=[(.80,.80,.79),(.74,.75,.76),(.07,.075,.09),(.80,.79,.75),(.42,.03,.03)][k%5]; mark=[(.45,.05,.04),(.05,.10,.30),(.55,.56,.58),(.30,.32,.34),(.80,.80,.79)][k%5]
    van.box(at(0,0,.55),d,le,hi-.55,wi,body,True); van.box(at(0,0,1.25),d,le+.02,.22,wi+.03,mark); van.box(at(0,0,hi),d,le-.4,.10,wi-.3,(.62,.63,.64)); rub.box(at(0,0,.25),d,le-.5,.32,wi-.35,(.10,.10,.11))
    for u in (-le*.22,-le*.22-1.0,le*.34):
        for v in (-wi/2+.16,wi/2-.16): rub.box(at(u,v,0.),d,.78,.74,.24,(.045,.045,.05))
    for v in (-1,1):
        for u in np.arange(-le/2+1.6,le/2-1.2,2.3): vg.box(at(u,v*(wi/2+.012),1.75),d,1.0,.62,.03)
        van.box(at(le*.12,v*(wi/2+.01),.75),d,.72,1.75,.04,mark)
    walls.append([round(float(v),2) for v in (*(c-d*le/2),*(c+d*le/2))]+[2,round(wi/2,2)]) if edge_gap(*c)<30 else 0
own_+=[Polygon(b['p']).buffer(1) for b in json.load(open(IN+'/buildings.json'))]; PARK=json.load(open(IN+'/parked.json')) if os.path.exists(IN+'/parked.json') else []; PARK+=PL.get('parked',[]); PAINTS=[(.60,.60,.59),(.02,.022,.026),(.03,.10,.28),(.26,.27,.29),(.36,.02,.02),(.42,.40,.34),(.05,.10,.07),(.80,.80,.79)]
for k,(x,n,le,wi,hi,g) in enumerate(PARK):
    c=np.array([x,n]); an=np.radians(g); d=np.array([np.cos(an),np.sin(an)])
    if edge_gap(*c)<16 or near_pit(c)<5 or any(q.contains(Point(c)) for q in own_): continue
    if le>7.6 and hi>2.2 and wi<6.5: motorhome(c,an,min(le,15.),2.5,min(max(hi,2.7),3.7),k)
    elif hi>2.1: vehicle([0,3,0][k%3],c,d,[WHITE,(.80,.80,.79),(.03,.032,.04),(.30,.31,.33)][k%4])
    elif le<7.5: vehicle(2 if k%3==0 else 1,c,d,PAINTS[int(R.integers(8))])
part("cone=Kit('cloth')",'# --- paint in the pit lane',('for k in range(9): a_cone(*(np.array([-23.,2.])+np.array([-.53,-.85])*k*2.2+R.normal(0,.1,2)))',''))
part('pn=Kit(\'paint\')','poles=['); poles=[]
for q in PL.get('masts',[]): poles.append(tuple(q))
part('masts=[]','# The real roads around')
TAR=np.minimum(PL.get('look',{}).get('tarmac',(1,1,1.03)),2.4); rk=Kit('concrete'); wide_={'motorway':11,'primary':8,'secondary':8,'tertiary':7,'residential':6,'unclassified':5.5,'service':4.5}
box_=lambda p:X0+1<p[0]<x1_-1 and Y0+1<p[1]<y1_-1
for r_ in json.load(open(IN+'/streets.json')):
    q=along(r_['p'],16.); w_=wide_.get(r_['kind'],5.)/2
    for a_,b_ in zip(q[:-1],q[1:]):
        if box_(a_) and box_(b_): continue      # In the window the ground itself shows them
        d_=(b_-a_)/(np.linalg.norm(b_-a_)+1e-9); o=np.array([-d_[1],d_[0]])*w_; f=lambda p:[p[0],float(land(*p))+.12,p[1]]; rk.quad([f(a_-o),f(b_-o),f(b_+o),f(a_+o)],col=tuple(.17*v for v in TAR))
FIELD=np.random.default_rng(12); crop=[(.30,.33,.10),(.36,.31,.13),(.22,.27,.09),(.42,.34,.17),(.27,.22,.14)]
def field(a,b,c,d,col,rows_=0):      # A field of corn, beans or stubble: x and y from, x and y to
    xs,ns=np.linspace(a,c,max(int((c-a)/40),1)+1),np.linspace(b,d,max(int((d-b)/40),1)+1)
    for u0,u1 in zip(xs[:-1],xs[1:]):
        for v0,v1 in zip(ns[:-1],ns[1:]): f=lambda u,v:[u,float(land(u,v))+.35,v]; rk.quad([f(u0,v0),f(u1,v0),f(u1,v1),f(u0,v1)],col=np.array(col)*FIELD.uniform(.94,1.06))
for a,b,c,d,k in PL.get('fields',[]): field(a,b,c,d,crop[k%5])
def lorry(x,n,an,k):      # What drives by on the motorway
    d=np.array([np.cos(an),np.sin(an)]); g=float(land(x,n))+.12; at=lambda u,y:[x+d[0]*u,g+y,n+d[1]*u]; col=[(.80,.80,.79),(.55,.06,.05),(.10,.17,.34),(.72,.70,.62)][k%4]
    st.box(at(-2.5,1.1),d,14.,2.9,2.5,(.80,.80,.79) if k%3 else col,True); st.box(at(6.6,.6),d,3.2,2.7,2.4,col,True); st.box(at(-6.5,.0),d,2.6,1.,2.3,(.04,.04,.045)); st.box(at(5.4,.0),d,4.4,1.,2.2,(.04,.04,.045))
for k,(x,n,an) in enumerate(PL.get('lorries',[])): lorry(x,n,an,k)
if PL.get('paved'):      # Tarmac outside the window, as the scan sees it: other tracks, the big paddock, service roads
    import shapely; K_=(cv2.imread(IN+'/kinds.png',0)[::-1]==2).astype('u1'); K_=np.pad(K_,1); cs,hr=cv2.findContours(K_,cv2.RETR_CCOMP,cv2.CHAIN_APPROX_NONE); sc=lambda c:c[:,0]*.5-REACH-.25; rings=[Polygon(sc(c)).buffer(0) if len(c)>3 else Polygon() for c in cs]; own=shapely.box(x0,y0,x1_,y1_); mine_=[]
    for i,(q,h_) in enumerate(zip(rings,hr[0])):
        if h_[3]>=0 or q.area<400: continue
        k=h_[2]
        while k>=0: q=q.difference(rings[k]) if rings[k].area>40 else q; k=hr[0][k][0]
        mine_.append(q.simplify(.7).buffer(0).difference(own))
    pv=Kit('concrete')
    mine_=[q.difference(LineString(pit).buffer(HW+.5)).difference(LineString(pit2).buffer(HW+.5)) for q in mine_]
    by_=LineString(pit).buffer(8)      # Beside the lane it follows the ground closely: karts drive there
    for q,S_,up_ in [(q.difference(by_),25.,.13) for q in mine_]+[(q.intersection(by_),2.,.02) for q in mine_]:
        for a in np.arange(np.floor(q.bounds[0]/S_)*S_,q.bounds[2],S_) if not q.is_empty else []:
            for b in np.arange(np.floor(q.bounds[1]/S_)*S_,q.bounds[3],S_):
                p=q.intersection(shapely.box(a,b,a+S_,b+S_))
                for g_ in getattr(p,'geoms',[p]):
                    if g_.geom_type!='Polygon' or g_.area<.5*S_/25: continue
                    for t in shapely.constrained_delaunay_triangles(g_).geoms:
                        c=np.array(t.exterior.coords)[:3]; c=c if Polygon(c).exterior.is_ccw else c[::-1]; k=pv.k; pv.v+=[[u,float(land(u,v))+up_,v] for u,v in c]; pv.n+=[[0,1,0]]*3; pv.t+=[[1,0,0]]*3; pv.u+=[(u,v) for u,v in c]; pv.c+=[(*(.19*TAR[k_] for k_ in range(3)),1)]*3; pv.i.append((k,k+2,k+1)); pv.k+=3
    print('paved',pv.k//3,'triangles'); pv.done(False)
if PL.get('tower'):      # A water tower: a stem that opens into a wide, flat bowl
    t_=PL['tower']; c_=t_['at']; g_=float(land(*c_)); H_,w_,s_=t_['high'],t_['wide'],t_['stem']; prof=[(s_,0),(s_,H_*.05),(s_,H_*.585),(s_*1.03,H_*.587),(s_*1.03,H_*.605),(w_*.985,H_*.735),(w_,H_*.745),(w_,H_*.972),(w_*.98,H_*.982),(w_*.5,H_*.995),(.4,H_)]; k_=40; p_=np.array(prof,float); d_=np.gradient(p_,axis=0); d_/=np.hypot(*d_.T)[:,None]; tk=Kit('iron')
    for j,((r_,h_),(a_,b_)) in enumerate(zip(p_,d_)):
        for i in range(k_+1):
            q=i*2*np.pi/k_; e,o=np.cos(q),np.sin(q); flute=1; tk.v.append([c_[0]+e*r_*flute,g_+h_-.2,c_[1]+o*r_*flute]); tk.n.append([e*b_,-a_,o*b_]); tk.t.append([-o,0,e]); tk.u.append((q*r_,h_)); tk.c.append((*(tuple(t_.get('stem_tone',(.74,.79,.83))) if j<5 else tuple(t_.get('bowl_tone',(.74,.79,.83)))),1))
    for j in range(len(prof)-1):
        for i in range(k_): a=j*(k_+1)+i; b=a+k_+1; tk.i+=[(a,b,a+1),(a+1,b,b+1)]
    tk.k=len(tk.v); tk.done(); walls.extend([[round(c_[0]+s_*np.cos(q),2),round(c_[1]+s_*np.sin(q),2),round(c_[0]+s_*np.cos(q+np.pi/4),2),round(c_[1]+s_*np.sin(q+np.pi/4),2),2,.2] for q in np.arange(8)*np.pi/4])
for t_ in PL.get('legged',[]):      # The older kind of water tower: a round tank on slanting legs, with a pipe down the middle
    c_=np.array(t_['at'],float); g_=float(land(*c_)); H_,w_=t_['high'],t_['wide']; k_=20; b_=H_-w_*1.35; prof=[(.5,b_),(w_*.62,b_+w_*.16),(w_*.93,b_+w_*.45),(w_,b_+w_*.68),(w_,b_+w_*.80),(w_*.88,b_+w_*1.05),(w_*.55,b_+w_*1.27),(.2,H_)]; p_=np.array(prof,float); d_=np.gradient(p_,axis=0); d_/=np.hypot(*d_.T)[:,None]; tk=Kit('iron')
    for (r_,h_),(a_,e_) in zip(p_,d_):
        for i in range(k_+1): q=i*2*np.pi/k_; e,o=np.cos(q),np.sin(q); tk.v.append([c_[0]+e*r_,g_+h_,c_[1]+o*r_]); tk.n.append([e*e_,-a_,o*e_]); tk.t.append([-o,0,e]); tk.u.append((q*r_,h_)); tk.c.append((.82,.83,.82,1))
    for j in range(len(prof)-1):
        for i in range(k_): a=j*(k_+1)+i; b=a+k_+1; tk.i+=[(a,b,a+1),(a+1,b,b+1)]
    tk.k=len(tk.v)
    for q in np.arange(6)*np.pi/3:
        e=np.array([np.cos(q),np.sin(q)]); o=np.array([-e[1],e[0]])*.32; f=lambda r_,h_,z:[c_[0]+e[0]*r_+o[0]*z,g_+h_,c_[1]+e[1]*r_+o[1]*z]; tk.quad([f(w_*1.06,-.3,-1),f(w_*1.06,-.3,1),f(w_*.97,b_+w_*.7,1),f(w_*.97,b_+w_*.7,-1)],col=(.80,.81,.80)); tk.quad([f(w_*1.06,-.3,1),f(w_*1.06,-.3,-1),f(w_*.97,b_+w_*.7,-1),f(w_*.97,b_+w_*.7,1)],col=(.80,.81,.80))
    tk.box([c_[0],g_-.2,c_[1]],[1,0],1.1,b_+.6,1.1,(.80,.81,.80)); tk.done(False)
for x,n,h_ in PL.get('antennas',[]):      # A mobile phone mast
    g_=float(land(x,n)); st.box([x,g_-.2,n],[1,0],.75,h_*.55,.75,(.60,.61,.61)); st.box([x,g_+h_*.5,n],[1,0],.5,h_*.5,.5,(.60,.61,.61))
    for z in (.97,.89,.80):
        for q in np.arange(3)*2.094+z*9: d_=np.array([np.cos(q),np.sin(q)]); st.box([x+d_[0]*1.3,g_+h_*z-2,n+d_[1]*1.3],[-d_[1],d_[0]],1.9,2.0,.22,(.72,.73,.73),True)
rk.done(False); bn.done(); st.done()
for q in json.load(open(IN+'/ponds.json')) if os.path.exists(IN+'/ponds.json') else []:
    import shapely; p=Polygon(q['p']).buffer(1.5).simplify(.6); base=float(np.load(IN+'/ground.npz')['h'].min()); rim=np.array(p.exterior.coords)[:-1]; lev=float(np.percentile(land(rim[:,0],rim[:,1]),12)); v=[]; ix=[]
    for t in shapely.constrained_delaunay_triangles(p).geoms:
        c=np.array(t.exterior.coords)[:3]; c=c if Polygon(c).exterior.is_ccw else c[::-1]; k=len(v); v+=[[a,lev,b] for a,b in c]; ix.append((k,k+2,k+1))
    mesh('water',v,[[0,1,0]]*len(v),[(0,0)]*len(v),ix)
# --- trees: the real ones, and in the distance lines of them between the fields
FIT=json.load(open(HERE+'/../godot/data/trees_fit.json')); tr=np.array([(x+.5,n+.5,0,h) for x,n,h in json.load(open(IN+'/trees.json'))],float); tr[:,2]=land(tr[:,0],tr[:,1]); ok=(edge_gap(tr[:,0],tr[:,1])>2.5)&(off_pit(tr[:,0],tr[:,1])>4.5)&np.array([not any(q.contains(Point(a)) for q in own_) for a in tr[:,:2]]); tr=tr[ok]
car_=np.array([q[:2] for q in PARK]+[q[:2] for q in PL.get('masts',[])]+[[1e6,1e6]]); tr=tr[cKDTree(car_).query(tr[:,:2])[0]>3.]
F0=np.random.default_rng(8); far_=[]
for _ in range(PL.get('hedgerows',46)):
    a=F0.random()*6.283; r_=F0.uniform(430,2300); c=MID+r_*np.array([np.cos(a),np.sin(a)]); d=np.array([1.,0]) if F0.random()<.55 else np.array([0,1.]); ln_=F0.uniform(150,620); deep=F0.choice([6,10,70],p=[.45,.3,.25])
    for _ in range(int(ln_/9*(1 if deep<20 else 3))): p=c+d*F0.uniform(-ln_/2,ln_/2)+d[::-1]*F0.uniform(-deep/2,deep/2); far_.append((*p,float(land(*p))-.3,F0.uniform(9,21)))
for _ in range(PL.get('wooded',0)):      # Hills with woods on them
    a=F0.random()*6.283; r_=F0.uniform(470,1500); c=MID+r_*np.array([np.cos(a),np.sin(a)])
    for _ in range(26): p=c+F0.normal(0,55,2); far_.append((*p,float(land(*p))-.3,F0.uniform(14,26)))
far_=np.array(far_); far_=far_[(abs(far_[:,0])>405)|(abs(far_[:,1])>405)]
part('ring=np.stack','tr=np.concatenate') if 0 else None; tr=np.concatenate([tr,far_]); cells={}; close={}; gx=edge_gap(tr[:,0],tr[:,1]); 
part('NEAR=80.;','for v in cells.values(): inst(\'tree\',v)',('abs(x+70)<460 and abs(n-60)<460','abs(x-MID[0])<460 and abs(n-MID[1])<460'))
part("for v in cells.values(): inst('tree',v)",'# --- scanned things')
part('CAR,BAR,BAR2','# along the shed by the pits',('ax=np.array([.5,.866])','ax=tent_ax'))
part('be=Kit(st.mat)','by_wall((2,10)')
for a,b in PL.get('mess',[]): by_wall(a,b,.1,mess)
be.done()
part('W4=np.array','# --- grass that stands up')
part('cells={}; cnt=0','print(dict(c)); c=Counter()',('range(165)','range(%d)'%PL.get('grass_many',105)))
print(dict(c),'meshes',len(meshes),'insts',sum(m['count'] for m in insts),'raw',len(blob)//1024,'packed',os.path.getsize(D+'/world/world.zst')//1024)
