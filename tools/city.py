"""Builds everything that stands in a city. python3 tools/city.py <geo/place> <godot/tracks/place>, after geo/city_scan.py and geo/city.py.
The road, its kerbs, the start and the paint in the pits come from the same lines as at Mooresville: `part` runs those pieces of tools/world.py. Houses are the real ones: their outlines from the map, their heights from the scan. Writes world/ and art/light.png."""
import sys,json,os,numpy as np,cv2
from PIL import Image
from scipy.interpolate import splprep,splev
from scipy.spatial import cKDTree,Delaunay
from shapely.geometry import Polygon,LineString,Point,MultiPolygon,box as rect
from shapely.ops import unary_union
from shapely import contains_xy,STRtree,prepare as shp_prepare
IN,OUT=sys.argv[1:3]; HERE=os.path.dirname(os.path.abspath(__file__)); D=OUT; R=np.random.default_rng(4); W=json.load(open(IN+'/place.json')); SRC=open(HERE+'/world.py').read()
def part(a,b): i=SRC.index(a); exec(compile(SRC[i:SRC.index(b,i)],'world.py '+a[:30],'exec'),globals())
T=json.load(open(D+'/data/track.json')); N=T['n']; LEN=T['length']; road=np.load(IN+'/road.npz'); near,far,ground=road['near'],road['far'],road['ground']; BARE=road['bare'] if 'bare' in road else near; REACH=len(far)*2; extra=lambda f:json.load(open(IN+'/'+f)) if os.path.exists(IN+'/'+f) else []; LAWNS=[Polygon(q[0],q[1:]).buffer(0) for q in extra('lawns.json')]; WATER=extra('water.json'); BRIDGES=W.get('bridges',[]); SPAN=unary_union([LineString(b['line']).buffer(b['half'],cap_style=2) for b in BRIDGES]) if BRIDGES else Polygon(); SPAN8=SPAN.buffer(8); shp_prepare(SPAN8); x0,x1,y0,y1=[int(v) for v in T['near'][:4]]
part('def bil(','HILLS=')
def land(x,n):
    x=np.asarray(x,float); n=np.asarray(n,float); a=bil(near,x-x0-.5,n-y0-.5); b=bil(far,(x+REACH)/4-.5,(n+REACH)/4-.5); return np.where((x>x0+.5)&(x<x1-.5)&(n>y0+.5)&(n<y1-.5),a,b)
def below(x,n):      # The land without the bridges over it
    z=land(x,n); return z if not BRIDGES else np.where(contains_xy(SPAN8,x,n),np.minimum(bil(BARE,np.asarray(x,float)-x0-.5,np.asarray(n,float)-y0-.5),z),z)
part('C=np.array(T','def edge_gap')
LANE=np.array(T['lane']); RT=cKDTree(C)
def edge_gap(x,n):
    p=np.stack([np.ravel(x),np.ravel(n)],1).astype(float); dd,i=RT.query(p); lat=((p-C[i])*LF[i]).sum(1); return np.where(dd>12,dd-5,np.where(lat>0,lat-L[i],-lat-RR[i])).reshape(np.shape(x))
lane=LANE; a0=np.array(T['grid'][:2]); ax=np.array(T['grid'][2:])
def shift(px,pn,lx,ln): return (ax[0]*(a0[1]-pn)-ax[1]*(a0[0]-px))/(ax[0]*ln-ax[1]*lx)
part('meshes=[]; insts=[]','# --- the pits'); part('PJ=json.load','TENTS=')
part('M=N*2; s=np.arange','# --- helpers for things'); part('SOLID=[]','B={1:'); TRACK_TRIS=len(meshes)
bn=Kit('banner'); st=Kit('steel')
# --- where the barriers stand: round everything a kart may drive on, road and pits together
off=lambda k:np.where(k>.3,1.28,.69)
ring=lambda A:Polygon(A).buffer(0)
outer,inner=ring(C-LF*(RR+off(KR))[:,None]),ring(C+LF*(L+off(KL))[:,None])
if outer.area<inner.area: outer,inner=inner,outer
yard=Polygon(np.vstack([pit[yard0-3:yard1+4]-op[yard0-3:yard1+4]*2,(pit[yard0-3:yard1+4]+op[yard0-3:yard1+4]*8)[::-1]])).buffer(1.5)
lanes=unary_union([LineString(pit).buffer(HW+.75),LineString(pit2).buffer(HW+.75),yard]); drive=outer.difference(inner).union(lanes).buffer(-.05).buffer(.05); drive=max(drive.geoms,key=lambda g:g.area) if drive.geom_type!='Polygon' else drive
KK=np.array(T['curv']); bends=[(c[0],c[1],c[3],c[4]) for c in T['corners']]
def is_tyres(p):      # Old tyres on the outside of the corners, from the turn-in on
    i=int(RT.query(p)[1]); lat=float((p-C[i])@LF[i])
    for ap,sg,a,b in bends:
        d=(i-ap+N//2)%N-N//2
        lo,hi=(-5,6) if 'tight' in W and min(abs((ap-q[0]+N//2)%N-N//2) for q in bends if q[0]!=ap)<24 else (-9,26)      # One bend after another: only where it matters, they are the dearest thing to draw
        if lo<d<hi and lat*sg<0 and near_pit(p)>4.6: return True
    return False
rows={'tyres':[],'block':[]}; BAR=[]
isles=[g for q in drive.interiors for z in [Polygon(q).buffer(-W.get('tips',0)).buffer(W.get('tips',0))] for g in (z.geoms if hasattr(z,'geoms') else [z]) if g.area>3]      # `tips`: how much to blunt a corner between road and pits that sticks out
for r in [drive.exterior]+[g.exterior for g in isles]:
    q=np.array(r.coords); q=along(q,1.02); ty=[is_tyres((q[i]+q[i+1])/2) for i in range(len(q)-1)]
    for i in range(len(q)-1):
        a,b=q[i],q[i+1]; m=(a+b)/2; d=b-a; an=np.arctan2(d[1],d[0]); BAR.append(m); walls.append([round(float(v),2) for v in (*a,*b)]+[0 if ty[i] else 1,.31 if ty[i] else .24])
        if ty[i]:
            for f in (.25,.75): m2=a+d*f; rows['tyres'].append((m2,xf(*(m2+R.normal(0,.012,2)),float(land(*m2))-.02,R.random()*6.3,1,(1 if (i//5)%2 else 0,(i//2)%2,.8+.3*R.random(),R.random()))))
        else: rows['block'].append((m,xf(*m,float(land(*m))-.01,an,1,(0,i%2,.85+.25*R.random(),R.random()))))
for k,v in rows.items():
    c={}
    for m,row in v: c.setdefault((int(m[0]//60),int(m[1]//60)),[]).append(row)
    for z in c.values(): inst(k,z)
BAR=np.array(BAR); BT=cKDTree(BAR); print('barriers',{k:len(v) for k,v in rows.items()},'gaps in the drive area',len(drive.interiors))
# --- houses, cut back where they would stand on the road
B=json.load(open(IN+'/buildings.json')); clearing=drive.buffer(.42); line=LineString(np.vstack([C,C[:1]])); houses=[]; CLEAR=unary_union([Polygon(q) for q in W.get('clear',[])]); shp_prepare(CLEAR)      # clear: where landmarks.py builds something itself
TOWER=W.get('tower',1e9); SKIP=[Point(q) for q in W.get('skip',[])]; DROP=[Point(q) for q in W.get('drop',[])]      # drop: outlines that are only a gallery. Walls higher than this get the front of a tall building and a flat roof
for b in B:
    p=Polygon(b['p']).buffer(0); near_=p.distance(line)
    if any(p.distance(q)<.3 for q in SKIP): continue
    if any(p.contains(q) for q in DROP): continue
    if near_<20: p=p.difference(clearing)
    if p.intersects(CLEAR): p=p.difference(CLEAR.buffer(.3))
    for g in (p.geoms if hasattr(p,'geoms') else [p]):
        if g.area<12 or g.geom_type!='Polygon': continue
        g=g.simplify(.12 if near_<20 else .8); h=max(b['eave'],b['ridge']-3.2,3.); h=max(b['ridge'],3.) if h>TOWER else h; houses.append(dict(p=g,h=float(h),top=float(max(b['ridge'],h)),near=near_,name=b['name'],most=b['most']))
print('houses',len(houses)); TREE=STRtree([h['p'] for h in houses]); ALL=[h['p'] for h in houses]
HUE=[(.80,.62,.42),(.74,.45,.34),(.86,.80,.68),(.52,.62,.60),(.80,.70,.46),(.63,.36,.28),(.70,.72,.66),(.86,.74,.66),(.50,.56,.66),(.78,.52,.44),(.88,.84,.76),(.58,.64,.50),(.55,.30,.24),(.55,.28,.22)]      # Stucco in the colours of the Quarter, and brick
PAINTED=extra('colours.json'); PTREE=STRtree([Point(q['at']) for q in PAINTED]) if PAINTED else None
def painted(p):      # What the scan saw on the walls and the roof of a house
    k=[int(j) for j in PTREE.query(p) if p.contains(Point(PAINTED[j]['at']))] if PAINTED else []; return PAINTED[k[0]] if k else {}
def floors(h,n=0): n=n or max(1,int(round((h-.6-4.1)/3.7))+1); k=(h-.6)/(4.1+3.7*(n-1)); return n,k
kits={}; HOMES=bool(W.get('homes')); from homes import front as home_front,office as home_office,town as home_town,side as home_side,Pen,style as home_style
def near_kit(mat,p):      # What nobody sees from further away
    k=kits.setdefault((mat,'near',int(p[0]//50),int(p[1]//50)),Kit(mat)); k.far=80; return k
BIG=W.get('cells',110)      # cells: how large the pieces of light materials are. Larger ones mean fewer draws for a phone
def kit(mat,p): z=BIG if mat in('roof','facade','tower','steel','south') else 110; return kits.setdefault((mat,int(p[0]//z),int(p[1]//z)),Kit(mat))
def tower_(x,n,h):
    """Which of the colours in `high` a tower gets. Most of the tallest ones are glass."""
    k=int(abs(x)*3+abs(n)*7); return W['high'].index('glass') if h>75 and k%5<2 and 'glass' in W['high'] else k%len(W['high'])
GAL=[]; stand=[]; CW=[]; HIDE=[]      # HIDE: landmarks that stand in the way of a view, as p and h of a house
HUE=W.get('hues',HUE); KNOWN=W.get('known',{})      # Houses with a look of their own, by a part of their name: colour, seed of the windows, gallery or not, towers
def known(name): return next((v for k,v in KNOWN.items() if k in (name or '')),{})
# --- what the photos say: fronts.json, a list of houses by a point inside each. Anything left out is guessed, as for the houses without photos
#   at [east,north] . parts: where one outline is several houses in the street, a list of these looks from left to right seen from the street, each with `share` of the width; `street`: a point in the street they face; a part may have parts of its own, for a corner
#   floors . h (metres to the eaves, else from the scan) . wall plaster|brick|painted . colour and trim "#rrggbb" . paint (shutters) green|teal|red|black|leaf|blue|white|none . ground doors|shop|plain . arched true|"ground" . pale (white doors and windows) . sash: the first floor with windows and not doors, else the first one without a gallery
#   gallery: the floors that have one, [] for none . posts true|false . iron "#rrggbb" . parapet . dormers and chimneys, how many . roof "#rrggbb" . seen: the photos it comes from
SEEN=json.load(open(IN+'/fronts.json')) if os.path.exists(IN+'/fronts.json') else []
PAINT=dict(green=1,teal=2,red=3,black=4,leaf=5,blue=6,white=7); GROUND=dict(doors=1,shop=2,plain=3); WALL=dict(plaster=1,brick=2,painted=3)
def hexed(c): v=np.array([int(c[i:i+2],16) for i in (1,3,5)])/255; v=np.where(v<.04045,v/12.92,((v+.055)/1.055)**2.4); g=v@np.array([.21,.72,.07]); return tuple(float(x) for x in (g+(v-g)*.52)*.92)      # The game's picture makes colours stronger than a photo does
def code(lk):      # For facade.gdshader: two numbers that ride on the width and the height of the wall
    return 256*(PAINT.get(lk.get('paint'),0)+8*GROUND.get(lk.get('ground'),0)+32*WALL.get(lk.get('wall'),0)+128*min(lk.get('sash',next((f for f in range(1,4) if f not in lk['gallery'] and f<lk.get('floors',0)),0) if 'gallery' in lk else 0),3)),128*(lk.get('floors',0)+8*(bool(lk.get('arched'))+2*(lk.get('paint')=='none')+4*bool(lk.get('pale'))+8*(lk.get('arched')=='ground')))
KIND=dict(windows=1,piers=2,bands=3,glass=4,park=5,shards=6); FOOT=dict(shops=1,arches=2,columns=3)
def high_code(lk): return 256*(KIND.get(lk.get('front'),0)+8*FOOT.get(lk.get('foot'),0)+32*bool(lk.get('eyes'))),512*lk.get('floors',0)      # The same for tower.gdshader: front windows|piers|bands|glass|park|shards . foot shops|arches|columns . eyes: a row of round windows under the roof
def cut(p,lk):
    """One outline as the houses it really is: cut across from the street, by their shares of the front."""
    parts=lk['parts']; st_=lk.get('street'); e=np.array(p.exterior.coords); best=None
    for a,b in zip(e[:-1],e[1:]):
        w=np.hypot(*(b-a)); m=(a+b)/2; dd,j=RT.query(m); to=np.array(st_ if st_ else C[j],float); dd=np.hypot(*(to-m)) if st_ else dd
        if w>3 and (best is None or dd-w*.12<best[0]): best=(dd-w*.12,(b-a)/w,m,to-m)
    d=best[1]; o=best[3]; d=d if d[0]*o[1]-d[1]*o[0]<0 else -d; q=np.array(p.exterior.coords)@d; lo,hi=q.min(),q.max(); f=0.; n=sum(k.get('share',1) for k in parts); out=[]; O=np.array([-d[1],d[0]])      # Left to right for who stands in the street and looks at it
    for k in parts:
        if st_: k.setdefault('street',st_)
        g=f+k.get('share',1)/n; u,v=lo+(hi-lo)*f,lo+(hi-lo)*g; strip=Polygon([d*u-O*999,d*v-O*999,d*v+O*999,d*u+O*999]); z=p.intersection(strip); f=g
        for y in (z.geoms if hasattr(z,'geoms') else [z]):
            if y.geom_type=='Polygon' and y.area>4: out+=cut(y,k) if 'parts' in k else [(y,k)]
    return out
if SEEN:
    new=[]; tree0=STRtree([Point(k['at']) for k in SEEN]); used=set()
    for H_ in houses:
        hit=[int(j) for j in sorted(tree0.query(H_['p'])) if H_['p'].contains(Point(SEEN[j]['at']))]
        if not hit: new.append(H_); continue
        lk=SEEN[hit[0]]; used.update(hit)
        for y,k in (cut(H_['p'],lk) if 'parts' in lk else [(H_['p'],lk)]): h=float(k.get('h',H_['h'])); new.append({**H_,'p':y,'look':k,'h':h,'top':max(H_['top'],h) if 'h' not in k else h+float(k.get('rise',2.6))})
    houses=new; ALL=[h['p'] for h in houses]; TREE=STRtree(ALL); print('houses known from photos',sum('look' in h for h in houses),'not found',[SEEN[j]['at'] for j in range(len(SEEN)) if j not in used])
def dormers(p,z,top,n,col,rc,st=None):
    """Little houses for the windows on the front slope, and what stands behind them."""
    e=np.array(p.exterior.coords); best=None
    for a,b in zip(e[:-1],e[1:]):
        w=np.hypot(*(b-a)); m=(a+b)/2; to=(np.array(st,float) if st else C[RT.query(m)[1]])-m; dd=np.hypot(*to); nn=np.array([-(b-a)[1],(b-a)[0]])/max(w,.01)
        if w>2.5 and abs(nn@to)/dd>.45 and (best is None or dd-w*.3<best[0]): best=(dd-w*.3,a,b)
    if best is None or not n: return
    a,b=best[1:]; w=np.hypot(*(b-a)); d=(b-a)/w; o=(np.array(st,float) if st else C[RT.query((a+b)/2)[1]])-(a+b)/2; O=np.array([-d[1],d[0]]); O=O if O@o>0 else -O; m=(a+b)/2; con,s,r=kit('concrete',m),kit('steel',m),kit('roof',m)
    for i in range(n):
        c=a+d*w*(i+.5)/n-O*2.1; y=z+.3; con.box([c[0],y,c[1]],d,1.25,1.75,2.4,col); f=c+O*1.215; l,g=f-d*.42,f+d*.42; pts=[[l[0],y+.35,l[1]],[g[0],y+.35,g[1]],[g[0],y+1.55,g[1]],[l[0],y+1.55,l[1]]]
        if d[0]*O[1]>d[1]*O[0]: pts=[pts[1],pts[0],pts[3],pts[2]]
        s.quad(pts,col=(.035,.045,.055)); A,B_=c-d*.8+O*1.4,c+d*.8+O*1.4; K,L_=c+O*1.4,c-O*2.2
        for u,v in ((A,K),(K,B_)):
            hu,hv=(y+1.7,y+2.3) if u is A else (y+2.3,y+1.7); q=[[u[0],hu,u[1]],[v[0],hv,v[1]],[v[0]-O[0]*3.4,hv,v[1]-O[1]*3.4],[u[0]-O[0]*3.4,hu,u[1]-O[1]*3.4]]; n_=np.cross(np.subtract(q[1],q[0]),np.subtract(q[3],q[0])); r.quad(q if n_[1]<0 else [q[1],q[0],q[3],q[2]],col=rc)
        tri=[[A[0],y+1.7,A[1]],[B_[0],y+1.7,B_[1]],[K[0],y+2.3,K[1]],[K[0],y+2.3,K[1]]]; con.quad(tri if d[0]*O[1]<d[1]*O[0] else [tri[1],tri[0],tri[2],tri[3]],col=col)
def chimneys(p,z,n,col,rg):
    e=p.exterior
    for i in range(n): c=e.interpolate((rg.random()+i)/n,True); c_=p.representative_point(); q=np.array([c.x,c.y])*.78+np.array([c_.x,c_.y])*.22; kit('concrete',q).box([q[0],z-.2,q[1]],[.78,.63],.75,2.6+rg.random(),.55,col)
def lace(k,a,b,y,hi,v0=0.): w=np.hypot(*(b-a)); k.quad([[a[0],y,a[1]],[b[0],y,b[1]],[b[0],y+hi,b[1]],[a[0],y+hi,a[1]]],[(0,v0),(w,v0),(w,v0+1),(0,v0+1)])
def wall_face(k,a,b,base,h,col,seed,cd=(0,0)):
    w=np.hypot(*(b-a)); q=k.k; k.quad([[a[0],base,a[1]],[b[0],base,b[1]],[b[0],base+h,b[1]],[a[0],base+h,a[1]]],[(0,0),(w,0),(w,h),(0,h)],col); k.w=getattr(k,'w',[]); k.w+=[(w+cd[0],h+cd[1])]*4
    for i in range(4): k.c[q+i]=(*col,seed)
def gallery(a,b,d,o,base,h,seed,g,lk={}):
    """A gallery of cast iron over the pavement, on posts where there is room for them, else a balcony."""
    w=np.hypot(*(b-a)); nf,k=floors(h,lk.get('floors',0)); at=lk.get('gallery') or list(range(1,nf))      # Floors count from the street, which is 0
    if nf<2 or w<(2.4 if lk else 4): return
    m=(a+b)/2; deep=min(g-1.05,2.3); posts=deep>1.05 and lk.get('posts',True); deep=deep if posts else min(max(g-.35,.8),1.0); lc=kit('lace',m); s=kit('steel',m); con=kit('concrete',m); iron=[(.03,.05,.045),(.025,.025,.03),(.05,.09,.075)][int(seed*97)%3]; iron=hexed(lk['iron']) if 'iron' in lk else iron; e0,e1=a+d*.12,b-d*.12; ww=w-.24
    for f in at:
        y=base+(4.1+3.7*(f-1))*k+.25; c=(e0+e1)/2+o*deep/2; con.box([c[0],y-.14,c[1]],d,ww,.14,deep,(.42,.40,.37),True); A,B_=e0+o*(deep-.05),e1+o*(deep-.05); lace(lc,A,B_,y,1.02); lace(lc,e0,A,y,1.02); lace(lc,B_,e1,y,1.02)
        if posts: lace(lc,A,B_,y-.62,.48,2.)
        else:
            for u in np.arange(.5,ww,2.4): p=e0+d*u+o*deep*.45; s.box([p[0],y-.55,p[1]],o,deep*.85,.05,.05,iron,True)
        GAL.append((c,y,d,ww,deep,o))
    if posts:
        top=base+(4.1+3.7*(max(at)-1))*k+.25+(3.1 if lk.get('cover',True) else 0.); n=max(int(round(ww/2.7)),1)
        for i in range(n+1): p=e0+d*ww*i/n+o*(deep-.05); s.box([p[0],base-.05,p[1]],d,.075,top-base+.05,.075,iron); stand.append((p[0],p[1]))
        c=(e0+e1)/2+o*deep/2; r=kit('roof',m)
        if not lk.get('cover',True): return
        A,B_=e0+o*(deep+.15),e1+o*(deep+.15); r.quad([[A[0],top,A[1]],[B_[0],top,B_[1]],[e1[0],top+.5,e1[1]],[e0[0],top+.5,e0[1]]],col=(.30,.30,.31)); con.box([c[0],top-.06,c[1]],d,ww+.1,.05,deep+.1,(.55,.54,.50),True); lace(lc,e0+o*(deep-.05),e1+o*(deep-.05),top-.62,.56,2.)
def roof_on(p,z,top,k,col,flat=False):
    rise=min(max(top-z,0.),4.5); q=p.exterior; n=max(int(q.length/2.5),4); e=np.array([q.interpolate(i/n,True).coords[0] for i in range(n)]); e=np.vstack([e,np.array(q.coords)[:-1]]); bx=p.bounds; gx,gy=np.meshgrid(np.arange(bx[0]+1,bx[2],2.2),np.arange(bx[1]+1,bx[3],2.2)); g=np.c_[gx.ravel(),gy.ravel()]
    g=g[contains_xy(p.buffer(-.8),g[:,0],g[:,1])] if len(g) else g
    if flat: e=np.array(q.coords)[:-1]; g=g[:0]
    v=np.unique(np.round(np.vstack([e,g]),2),axis=0)
    if len(v)<4: return
    t=Delaunay(v).simplices; m=v[t].mean(1); t=t[contains_xy(p,m[:,0],m[:,1])]; ex=p.exterior; hh=np.array([min(ex.distance(Point(q_))*.62,rise) for q_ in v]); X=np.c_[v[:,0],z+hh,v[:,1]]
    A,B_,C_=X[t[:,0]],X[t[:,1]],X[t[:,2]]; nn=-np.cross(B_-A,C_-A); f=nn[:,1]<0; t[f]=t[f][:,[0,2,1]]; A,B_,C_=X[t[:,0]],X[t[:,1]],X[t[:,2]]; nn=-np.cross(B_-A,C_-A); nn/=np.linalg.norm(nn,axis=1)[:,None]+1e-9
    P=np.stack([A,B_,C_],1).reshape(-1,3); q0=k.k; k.v+=list(P); k.n+=list(np.repeat(nn,3,0)); k.t+=[np.array([1.,0,0])]*len(P); k.u+=[(u_[0]*.7,u_[2]*.7) for u_ in P]; k.c+=[(*col,1)]*len(P); k.i+=[(q0+3*i,q0+3*i+2,q0+3*i+1) for i in range(len(t))]; k.k+=len(P)      # Seen from above
STYLE=W.get('style'); HILL=bool(W.get('hill')); PANE=(.62,.61,.57)      # style: a look, as in fronts.json, for the houses nobody has a photo of. hill: walls start at the ground below each of them, and not all at the lowest corner
#   bays: how many bay windows side by side over the ground floor . garage: how many garage doors . door: a front door (all three only on fronts to the street) . flat: a flat roof
def bay(a,b,d,o,y0_,y1_,base,h,at,wide,col,trim,seed,cd,fk,flats):
    """A bay window from the first floor to the roof: a pane to the street and one to each side. Flats: square corners, as on newer houses."""
    m=a+d*at; deep=.95; sl=.05 if flats else .62; P=[m-d*wide/2,m-d*(wide/2-sl)+o*deep,m+d*(wide/2-sl)+o*deep,m+d*wide/2]; c0=kit('concrete',m)
    for u,v in zip(P[:-1],P[1:]):
        w=np.hypot(*(v-u)); q=fk.k; fk.quad([[u[0],base+y0_,u[1]],[v[0],base+y0_,v[1]],[v[0],base+y1_,v[1]],[u[0],base+y1_,u[1]]],[(0,y0_),(w,y0_),(w,y1_),(0,y1_)],col); fk.w=getattr(fk,'w',[]); fk.w+=[(w+cd[0],h+cd[1])]*4
        for i in range(4): fk.c[q+i]=(*col,seed)
    for y,g,hi_ in ((y0_-.16,.10,.18),(y1_,.20,.26)):      # What carries it, and the cornice on top
        Q=[P[0]-d*g,P[1]-d*g*.5+o*g,P[2]+d*g*.5+o*g,P[3]+d*g]
        for u,v in zip(Q[:-1],Q[1:]): c0.quad([[u[0],base+y,u[1]],[v[0],base+y,v[1]],[v[0],base+y+hi_,v[1]],[u[0],base+y+hi_,u[1]]],col=trim)
        f=[[q_[0],base+y+hi_,q_[1]] for q_ in Q]; c0.quad([f[0],f[1],f[2],f[3]],col=trim); c0.quad([[q_[0],base+y,q_[1]] for q_ in Q[::-1]],col=trim)
def foot(a,b,d,o,base,low,lk,rg,trim,w):
    """Garage and front door, each at the height of the pavement in front of it."""
    n=lk.get('garage',0); k=n+int(lk.get('door',1)); s=kit('concrete',(a+b)/2); side=rg.random()<.5; got=[]
    if not k: return
    gw=min(2.7,(w-1.6)/max(n,1)-.3); need=n*(gw+.35)+1.25*(k-n); x=(w-need)/2+.15
    if gw<2: return
    for i in range(k):
        door=(i==0)==side if k-n==1 and n else i>=n
        door=(i==(0 if side else k-1)) if k>n else False; ww=1.05 if door else gw; c=a+d*(x+ww/2)+o*.02; g=max(float(land(*(c+o*.4)))+.12,low); hi_=2.25 if door else 2.2; tone=[(.55,.54,.50),(.30,.20,.13),(.60,.59,.56),(.12,.14,.16),(.42,.40,.36)][int(rg.integers(5))] if not door else [(.20,.09,.05),(.10,.13,.16),(.42,.10,.07),(.12,.17,.12)][int(rg.integers(4))]
        s.box([c[0],g-.6,c[1]],d,ww+.24,hi_+.72,.10,trim); s.box([c[0]+o[0]*.04,g-.6,c[1]+o[1]*.04],d,ww,hi_+.6,.08,tone)
        if not door:
            for z in (.55,1.1,1.65): s.box([c[0]+o[0]*.06,g+z,c[1]+o[1]*.06],d,ww,.035,.07,tuple(v*.45 for v in tone))
        x+=ww+.35
fronts=0; CLIMB=[]
for hi,H_ in enumerate(houses):
    p=H_['p']; q=np.array(p.exterior.coords)[:-1]
    if Polygon(q).exterior.is_ccw is False: q=q[::-1]
    base=float(min(land(q[:,0],q[:,1])))-.15; h=H_['h']; rg=np.random.default_rng(int(abs(q[0,0]*37+q[0,1]*91))); col=HUE[int(rg.integers(len(HUE)))]; col=tuple(np.array(col)*rg.uniform(.85,1.05)); kn=known(H_['name']); church='towers' in kn; seed=float(np.clip(rg.random(),.01,.99))
    col=tuple(kn.get('col',col)); seed=kn.get('seed',seed); lk=H_.get('look',W.get('look',{})); near_=H_['near']<60 and not church and h<=TOWER
    if STYLE and near_ and not lk: lk={**STYLE,'wall':'brick' if rg.random()<(STYLE.get('red',STYLE.get('brick',0)) if col[0]>2*col[1] else STYLE.get('brick',0)) else STYLE.get('wall','plaster'),'auto':True}
    if W.get('shops') and lk.get('auto') and LineString(W['shops']).distance(p)<17: lk.update(ground='shop',shops=True)
    if HILL: h=float(np.mean(land(q[:,0],q[:,1])))+h-base if 'h' not in lk or lk.get('auto') else float(np.min(land(*C[RT.query(q.mean(0))[1]])))+h-base
    pt=painted(p) if 'colour' not in lk else {}; col=hexed(pt['wall']) if 'wall' in pt else col
    cd=code(lk) if lk else (0,0); trim=hexed(lk['trim']) if 'trim' in lk else None
    if 'colour' in lk: col=hexed(lk['colour'])
    if lk.get('front')=='own' or kn.get('own'): continue      # Built by hand in landmarks.py
    c=q.mean(0)
    if W.get('high') and h>34 and 'front' not in lk and (H_['near']>W.get('homes',0) or h>90): tk=W['high'][tower_(*c,h)]; lk={**lk,'front':'glass' if tk=='glass' else ['piers','bands','windows'][int(abs(c[0]))%3],'colour':'#3f5a72' if tk=='glass' else tk}; col=hexed(lk['colour'])      # high: colours of the towers
    high=h>TOWER or 'front' in lk; fk=kit('tower' if high else 'facade',c)
    if high and 'seed' in lk: seed=lk['seed']
    elif high and 'seed' not in kn: seed=float(rg.uniform(.74,.99) if rg.random()<(.60 if h>95 else .16) else rg.uniform(.01,.70))
    OFF=W.get('offices'); office_=bool(HOMES) and H_['near']<W.get('homes',0) and (lk.get('front')=='office' or bool(OFF) and 'front' not in lk and OFF['least']<h<OFF['most'] and rg.random()<OFF.get('share',1.) or bool(OFF) and 'upper' in OFF and lk.get('front') in ('windows','piers','bands') and not lk.get('auto'))      # offices: from how high to how high houses get a stone or brick office front, and which share of them
    if office_:
        if not lk or lk.get('auto'): brick_=rg.random()<OFF.get('brick',.4); lk={**OFF.get('look',{}),'auto':True,'colour':str(rg.choice(OFF.get('bricks',['#8f5a45','#a87a58','#7a4638']) if brick_ else OFF.get('stones',['#b9b09d','#a8a294','#c4b89c','#9c978c']))),'wall':'brick' if brick_ else 'plaster','trim':str(rg.choice(['#b9b09d','#a8a294','#c4b89c'])),'age':str(rg.choice(['old','old','deco','plain']))}
        elif 'age' not in lk: lk={**lk,'age':'old'}
        if OFF and OFF.get('cuts') and 'cut' not in lk: lk={**lk,'cut':OFF['cuts'][int(abs(c[0]*7+c[1]*3))%len(OFF['cuts'])]}      # cuts: which kinds of windows there are, tools/homes.py, loft
        if W.get('verandahs') and 'verandah' not in lk and rg.random()<W['verandahs'].get('share',.7): lk['verandah']=W['verandahs'].get('how','rods')
    elif HOMES and lk and W.get('verandahs') and lk.get('ground')=='shop' and 'verandah' not in lk and rg.random()<W['verandahs'].get('share',.7): lk={**lk,'verandah':W['verandahs'].get('how','posts')}
    if office_ or HOMES and H_['near']<W['homes'] and not high and not church:      # Real shapes, tools/homes.py. The bays that the outline shows are drawn as bays, so off with them first
        tall_=lk.get('upper',OFF.get('upper',999)) if OFF else 999; up_=tall_ if office_ and OFF and h>tall_*1.35 else 0; hc_=high_code({'floors':0,**lk,'front':lk['front'] if lk.get('front') in ('windows','piers','bands') else ('windows','piers','windows','bands')[int(abs(c[0])*3)%4],'foot':'none'}) if up_ else 0      # upper: from this height on, a tall office house is drawn by the shader of the towers, because nobody drives past up there
        if up_ and lk.get('floors'): fl_=lk['floors']; lk={**lk,'floors':max(1,round((up_-5.8)/(h/fl_)))}; hc_=high_code({**lk,'foot':'none','front':lk['front'] if lk.get('front')!='office' else 'windows','floors':max(1,round(fl_*(h-up_)/h))})
        z=p.buffer(-1.75,join_style=2).buffer(1.75,join_style=2); z=max(z.geoms,key=lambda v:v.area) if hasattr(z,'geoms') and len(z.geoms) else z; z=z if z.geom_type=='Polygon' and z.area>.72*p.area else p; z=z.simplify(.55); Q=np.array(z.exterior.coords)[:-1]; Q=Q if Polygon(Q).exterior.is_ccw else Q[::-1]; sty=home_style(rg,lk,hexed,HUE); sty['kind']=('brick' if sty['wall'][0]>2*sty['wall'][1] else 'stucco') if STYLE and 'red' in STYLE and 'colour' not in lk else sty['kind']; hk=kit('home',c); hk.fine=near_kit('home',c); sty['signs']=near_kit('shops',c); E=[]
        for i in range(len(Q)):
            a,b=Q[i],Q[(i+1)%len(Q)]; w=float(np.hypot(*(b-a)))
            if w<.05: continue
            d=(b-a)/w; o=np.array([d[1],-d[0]]); m=(a+b)/2; g=float(edge_gap(*m)); to=C[int(RT.query(m)[1])]-m; to/=np.hypot(*to)+1e-9; hit=lambda f: any(ALL[j].contains(Point(m+o*f)) and j!=hi for j in TREE.query(Point(m+o*f))); E.append((up_ and w>8 and g<60 and to@o>-.4 and not hit(1.2) or lk.get('all') and w>2.4 and not hit(1.2) or w>3 and g<(30 if 'colour' in lk else 19) and to@o>(.45 if 'colour' in lk else .55) and not hit(1.2),a,b,d,o,w,m,g,to@o,hit(1.)))
        for is_,a,b,d,o,w,m,g,face,shut_ in E:
            pav=lambda x: float(land(*(a+d*x+o*.7)))+.10; low=min(float(land(*z)) for z in (a,m,b))-.4; top=base+h
            if up_:
                wt=tuple(np.array(sty['wall'])); wall_face(kit('tower',c),a,b,base+up_,h-up_,wt,min(seed,.6),hc_); top=base+up_
                if w>3: kit('concrete',c).box([m[0]+o[0]*.12,base+h-.7,m[1]+o[1]*.12],d,w+.5,1.3,.8,tuple(np.minimum(np.array(sty['trim'])*1.1,1.)))
            if is_ and top-max(pav(.3),pav(w-.3))>3.2: fronts+=1; (home_office if office_ else home_town if W.get('fronts')=='town' and lk.get('ground')!='shop' else home_front)(hk,      # fronts: town for houses with stairs up to the door
                a,b,d,o,low,top,pav,lk,sty,rg,seed,min(g,near_pit(m)-HW-.3)); CLIMB.append((a,b,d,o,w,low,top)) if lk.get('climber') and face>.6 else 0
            else: home_side(hk,a,b,d,o,low,top,pav,lk,sty,rg,seed,face>-.3 and H_['near']<45,None if not shut_ else max(float(land(*(m+o)))+houses[j]['h'] for j in TREE.query(Point(m+o)) if j!=hi and ALL[j].contains(Point(m+o))))
        if 'roof' in lk: n0=hk.k; roof_on(z.buffer(.5,join_style=2),base+h,base+h+2.4,hk,sty['roof']); hk.w+=[(0,1)]*(hk.k-n0); hk.c[n0:]=[(*sty['roof'],6.5/16)]*(hk.k-n0)
        else: roof_on(z,base+h+.1,base+h+.3,kit('roof',c),(.30,.30,.30),True)
        continue
    for i in range(len(q)):
        a,b=q[i],q[(i+1)%len(q)]; w=np.hypot(*(b-a))
        if w<.05: continue
        d=(b-a)/w; o=np.array([d[1],-d[0]]); m=(a+b)/2; low=base if not HILL else min(float(land(*z)) for z in (a,m,b))-.15; hh=base+h-low; wall_face(fk,a,b,low,hh+.15,col,seed,high_code(lk) if high else cd)
        if 'beams' in lk and w>3:      # Timber on the walls, between the windows and at every floor
            s=kit('steel',m); bc=hexed(lk['beams']); nf,k=floors(hh,lk.get('floors',0)); q0=max(1,int(w/2.55+.5)); fl_=[.25+(4.1+3.7*f)*k for f in range(nf)]+[hh]
            for i_ in range(q0+1): c_=a+d*(.08+(w-.16)*i_/q0)+o*.03; s.box([c_[0],low+fl_[0],c_[1]],d,.17,hh-fl_[0],.07,bc)
            for y_ in fl_: c_=m+o*.03; s.box([c_[0],low+y_-.1,c_[1]],d,w,.19,.08,bc,True)
        if lk.get('parapet') and w>1: t_=m-o*.12; kit('concrete',m).box([t_[0],base+h,t_[1]],d,w,.85,.24,tuple(np.minimum(np.array(trim or col)*(1.35 if lk.get('auto') else .95),1.15)))
        if H_['near']<22 and w>3:
            g=float(edge_gap(*m)); i_=int(RT.query(m)[1]); to=C[i_]-m; to/=np.hypot(*to)+1e-9
            if g<17 and to@o>.75:
                mid=m+o*1.2; hit=[j for j in TREE.query(Point(mid)) if ALL[j].contains(Point(mid))]
                if hit: continue
                room=min(float(edge_gap(*z)) for z in (a+d*.3,m,b-d*.3)); room=min(room,near_pit(m)-HW-.3)
                fronts+=1
                for u,col2 in ((.0,.9),): kit('concrete',m).box([m[0]+o[0]*.09,base+h-.28,m[1]+o[1]*.09],d,w+.1,.34,.22,tuple(trim or np.array(col)*.9+.06),True)
                if not church and not high and (bool(lk['gallery']) if 'gallery' in lk else rg.random()<kn.get('gallery',W.get('gallery',.78))): gallery(a,b,d,o,base+.15,h,seed,room,lk)
                if STYLE and not high and lk and w>4:
                    nf,k=floors(hh,lk.get('floors',0)); n=lk.get('bays',None if lk.get('auto') else 0); y0_=.25+4.1*k; n=(int(min(max(round(w/rg.uniform(3.9,5.6)),1),5)) if rg.random()<STYLE.get('bay',.7)*(.45 if lk.get('shops') else 1) else 0) if n is None else n; edge_=tuple(trim or np.minimum(np.array(col)*.6+.6,1.2)); cd2=code({**lk,'ground':'plain','floors':nf}); square=lk.get('square',rg.random()<.4)
                    if nf>1 and room>1.6:
                        for i in range(n): bay(a,b,d,o,y0_,hh+.1,low,hh+.15,w*(i+.5)/n,min(w/n-.5,3.1),col,edge_,seed,cd2,fk,square)
                    if lk.get('ground','plain')=='plain': foot(a,b,d,o,base,low,{**lk,'garage':lk.get('garage',int(min(max(w//6.5,1),3)) if w<26 else 0)},rg,edge_,w)
    if lk.get('flat',0): roof_on(p,base+h+.13,base+h+.4,kit('roof',c),(.30,.30,.30),True)
    else: roof_on(p,base+h+.13,base+(H_['top'] if not HILL else h+max(H_['top']-H_['h'],0)),kit('roof',c),hexed(lk.get('roof') or pt['roof']) if 'roof' in lk or 'roof' in pt else [(.20,.20,.21),(.26,.22,.20),(.17,.18,.20),(.24,.17,.14)][int(rg.integers(4))]) if H_['near']<120 and not high else roof_on(p.simplify(1.5),base+h+.13,base+h+.5,kit('roof',c),hexed(pt['roof']) if 'roof' in pt else (.2,.2,.21),True)
    if lk: dormers(p,base+h,base+h+max(H_['top']-H_['h'],0),lk.get('dormers',0),trim or (.70,.68,.62),hexed(lk['roof']) if 'roof' in lk else (.2,.2,.21),lk.get('street')); chimneys(p,base+h+min(H_['top']-h,4.5)*.4,lk.get('chimneys',0),(.24,.11,.08),rg)
print('street fronts',fronts,'galleries',len(GAL))
# --- an elevated railway: a deck on girders over the street, on frames that stand clear of the barriers, and its stations
from stone import beam,put as put_
INK=(.120,.056,.042); DECK=5.9
def bent(q): return along(smooth(q) if len(q)>3 else q,1.)
for q in W.get('rail',[]):
    q=bent(q); hd_=np.gradient(q,axis=0); hd_/=np.linalg.norm(hd_,axis=1)[:,None]; ol=np.stack([-hd_[:,1],hd_[:,0]],1); legs=0
    for i in range(0,len(q)-1,6):
        j=min(i+6,len(q)-1); m=(q[i]+q[j])/2; d=q[j]-q[i]; w=np.hypot(*d)
        if w<.5: continue
        d=d/w; o=np.array([-d[1],d[0]]); y=float(land(*m))+DECK; s=kit('steel',m); t=kit('concrete',m)
        for k in (-1.0,1.0): c=m+o*k; s.box([c[0],y+.35,c[1]],d,w+.02,.7,.24,INK,True)
        for k in (-3.05,3.05):      # The outer girders: two flanges with a lattice between them
            c=m+o*k; s.box([c[0],y-.35,c[1]],d,w+.02,.16,.34,INK,True); s.box([c[0],y+.88,c[1]],d,w+.02,.17,.34,INK,True); hk=kit('home',m); P0_=c-d*w/2; n_=4
            for e_ in range(n_): a_,b_=P0_+d*w*e_/n_,P0_+d*w*(e_+1)/n_; lo,hi_=(y-.27,y+.95) if e_%2 else (y+.95,y-.27); beam(hk,[a_[0],lo,a_[1]],[b_[0],hi_,b_[1]],.13,INK)
            s.box([P0_[0],y-.3,P0_[1]],d,.16,1.25,.2,INK)
        for e_ in np.arange(.4,w,.8): c=m+d*(e_-w/2); t.box([c[0],y+1.05,c[1]],d,.36,.18,6.5,(.17,.135,.105),True)      # Sleepers with daylight between them
        s.box([m[0],y+.45,m[1]],o,6.,.3,.2,INK,True)
        for k in (-2.4,-.95,.95,2.4): c=m+o*k; s.box([c[0],y+1.21,c[1]],d,w+.02,.16,.08,(.38,.33,.30))
        for k in (-3.2,3.2):
            c=m+o*k; s.box([c[0],y+1.2,c[1]],d,.07,1.1,.07,INK)
            for v in (1.7,2.25): s.box([c[0],y+v,c[1]],d,w+.02,.06,.06,INK)
    for i in range(4,len(q)-4,14):
        for z in (0,2,-2,4,-4,5,-5):
            ii=i+z
            if not 0<=ii<len(q): continue
            m,o,d=q[ii],ol[ii],hd_[ii]; ends=[]
            for sd in (1,-1):
                for k in np.arange(3.0,10.5,.25):
                    c=m+o*sd*k
                    if float(edge_gap(*c))<1.75 or near_pit(c)<4.2 or drive.distance(Point(c))<.75 or any(ALL[j].distance(Point(c))<.3 for j in TREE.query(Point(c).buffer(1.))): continue
                    ends.append(c); break
            if len(ends)==2: break
        if len(ends)<2: continue
        a,b=ends; mid=(a+b)/2; g=float(land(*m)); s=kit('steel',m); s.box([mid[0],g+DECK-.75,mid[1]],o,np.hypot(*(a-b))+.4,.95,.34,INK,True); legs+=1
        hk=kit('home',m)
        for c,to_ in ((a,b-a),(b,a-b)):      # Curved braces between the posts and the beam
            u_=to_/np.hypot(*to_); R_=1.7; y_=g+DECK-.75; cen=(R_+.18,-R_); an=np.linspace(np.pi/2,np.pi,6); arc=[(cen[0]+R_*np.cos(v),cen[1]+R_*np.sin(v)) for v in an]
            for (xa_,ha_),(xb_,hb_) in zip(arc[:-1],arc[1:]):
                T3_=[c+u_*.18,c+u_*xa_,c+u_*xb_]; H3_=[y_,y_+ha_,y_+hb_]; tri=[(q_[0],hh_,q_[1]) for q_,hh_ in zip(T3_,H3_)]
                for sg in (1,-1): nn_=np.array([d[0],0,d[1]])*sg; put_(hk,[v+nn_*.05 for v in np.array(tri)],INK,'iron',[(0,0),(1,0),(1,1)],tuple(nn_))
        for c in ends: h0_=float(land(*c)); s.box([c[0],h0_-.05,c[1]],d,.36,g+DECK-h0_,.36,INK); s.box([c[0],h0_-.05,c[1]],d,.62,.55,.62,INK); stand.append((float(c[0]),float(c[1])))
    print('railway',len(q),'m on',legs,'frames')
for q,y in W.get('station',[]):      # A platform beside the rails: outline and height, with a roof on posts
    e=np.array(Polygon(q).minimum_rotated_rectangle.exterior.coords); a,b=e[1]-e[0],e[2]-e[1]
    if np.hypot(*a)<np.hypot(*b): a,b=b,a
    L_,B_w=np.hypot(*a),np.hypot(*b); d=a/L_; c=e[:4].mean(0); y+=float(land(*c)); t=kit('concrete',c); s=kit('steel',c); f_=kit('roof',c); o=np.array([-d[1],d[0]]); t.box([c[0],y-.35,c[1]],d,L_,.35,B_w,(.42,.38,.32),True); s.box([c[0],y-.9,c[1]],d,L_,.55,.3,INK,True); f_.box([c[0],y+3.1,c[1]],d,L_*.82,.18,B_w+.5,(.24,.27,.26),True)
    for u in np.arange(-L_*.4,L_*.41,6.): p=c+d*u; s.box([p[0],y,p[1]],d,.14,3.1,.14,(.12,.22,.18))
    for sd in (1,-1): p=c+o*sd*(B_w/2-.05); s.box([p[0],y+1.0,p[1]],d,L_,.06,.06,INK)
# --- churches: towers along the front, with spires of slate, as high as the scan has them. Each tower: side of the front (-1 to 1), width, then its walls and its tip as parts of the full height (walls 0: just above the eaves)
for H_ in houses:
    kn=known(H_['name']); tc=tuple(kn.get('tower',(.80,.76,.66)))
    if 'towers' not in kn: continue
    tcd=code({**H_['look'],'floors':0}) if 'look' in H_ else (0,0)
    q=np.array(H_['p'].exterior.coords)[:-1]; e=kn['front']; e=np.array(e)/np.hypot(*e); s_=q@e; f=s_.max(); t=np.array([-e[1],e[0]]); fr=q[s_>f-4]; u=fr@t; mid=(u.min()+u.max())/2; wide=u.max()-u.min(); base=float(land(*(e*f+t*mid)))-.1; k=kit('facade',e*f+t*mid); sl=kit('roof',e*f+t*mid); cc=kit('concrete',e*f+t*mid); print(H_['name'],'front',round(wide,1),'high',H_['most'])
    for x,w,hi_,sp in [(q_[0]*(wide/2-2.7),q_[1],H_['most']*q_[2] if q_[2] else H_['h']+3.5,H_['most']*q_[3]) for q_ in kn['towers']]:
        c=e*(f-w/2+.35)+t*(mid+x); P=[c+e*i*w/2+t*j*w/2 for i,j in ((1,-1),(1,1),(-1,1),(-1,-1))]
        if ((P[1]-P[0])[0]*(P[2]-P[1])[1]-(P[1]-P[0])[1]*(P[2]-P[1])[0])<0: P=P[::-1]
        for i in range(4): wall_face(k,P[i],P[(i+1)%4],base,hi_,tc,.31,tcd)
        for y in (hi_-.4,H_['h']+.6): cc.box([c[0],base+y,c[1]],e,w+.5,.45,w+.5,(.74,.70,.62),True)
        n8=8; rr=w*.50; an=np.arange(n8)*np.pi/4+np.arctan2(e[1],e[0])+np.pi/8; y=base+hi_
        for i in range(n8):
            g=lambda j,r_,y_:[c[0]+r_*np.cos(an[j%n8]),y_,c[1]+r_*np.sin(an[j%n8])]; j=i+1
            wall_face(k,np.array(g(i,rr*.86,0))[[0,2]],np.array(g(j,rr*.86,0))[[0,2]],y,2.6,tc,.31,tcd); sl.quad([g(i,rr,y+2.6),g(j,rr,y+2.6),g(j,.05,base+sp),g(i,.05,base+sp)],col=(.17,.19,.22))
        st.box([c[0],base+sp-.2,c[1]],e,.07,1.9,.07,(.6,.5,.25)); st.box([c[0],base+sp+1.0,c[1]],t,.8,.07,.07,(.6,.5,.25),True)
LEVEL=float(W.get('level',np.median(far))); MOUND=W.get('mounds',[])      # mounds: hills further out than the map, each [east, north, how wide, how high]
def rise(x,n): return LEVEL+sum(h_*np.exp(-((x-a)**2+(n-b)**2)/(2*r_*r_)) for a,b,r_,h_ in MOUND)
def card(p,g,w,h,u,v,a,c,n,lean=0.,light=(.3,1.)):
    """One card from art/south.png: u and v say which of its four pictures, a which way it faces."""
    k=kit('south',p); k.w=getattr(k,'w',[]); d=np.array([np.cos(a),np.sin(a)])*w/2; o=np.array([-d[1],d[0]])*lean; q=k.k; A_,B_=np.array(p)-d,np.array(p)+d; k.quad([[A_[0],g,A_[1]],[B_[0],g,B_[1]],[B_[0]+o[0],g+h,B_[1]+o[1]],[A_[0]+o[0],g+h,A_[1]+o[1]]],[(u+.004,v+.496),(u+.496,v+.496),(u+.496,v+.004),(u+.004,v+.004)],c); k.w+=[(0,light[0])]*2+[(0,light[1])]*2; k.n[q:q+4]=[tuple(n)]*4
def hang(p,top,w,h,r_): t_=r_.uniform(.52,.85); a=r_.uniform(0,np.pi); card(p,top-h,w,h,int(r_.integers(2))*.5,0.,a,(t_,t_*.98,t_*.93),(-np.sin(a)*.9,.45,np.cos(a)*.9),0.,(.8,.6))
def bed(p,size,bloom,r_,cards=3):
    """A clump of ferns, or an azalea in bloom."""
    a=r_.uniform(0,np.pi); t_=r_.uniform(.8,1.2)
    for i in range(cards): card(np.array(p)+r_.uniform(-.1,.1,2),float(land(*p))-.06,size*(1.15 if bloom else 1.3),size*(.85 if bloom else .9),.5*bloom,.5,a+np.pi*i/cards,(t_,t_*r_.uniform(.92,1.05),t_*.95),(0,1,0),r_.uniform(-.25,.25))
# --- for landmarks.py: towers out of blocks
def block(c,ax,w,l,y0,y1,front,col,seed=.3,cut=0.,roof_=(.20,.21,.22)):
    """A tower or a part of one: its middle, the way its first side runs, how long both sides are, from which height up to which. cut: corners cut off."""
    d=np.array(ax,float); d/=np.hypot(*d); o=np.array([-d[1],d[0]]); a,b=w/2,l/2; P=[(-a,-b),(a,-b),(a,b),(-a,b)] if not cut else [(-a+cut,-b),(a-cut,-b),(a,-b+cut),(a,b-cut),(a-cut,b),(-a+cut,b),(-a,b-cut),(-a,-b+cut)]; P=[np.array(c,float)+d*x+o*y for x,y in P]
    for p,q in zip(P,P[1:]+P[:1]): wall_face(kit('tower',c),p,q,y0,y1-y0,hexed(col),seed,high_code(dict(front=front)))
    roof_on(Polygon(P),y1,y1+.3,kit('roof',c),roof_,True)
def mast(c,y0,y1,w,rods=()):
    """A lattice of four posts with rungs, and thin rods on top of it."""
    s=kit('steel',c); g=(.42,.43,.44)
    for x,y in ((-1,-1),(1,-1),(1,1),(-1,1)): s.box([c[0]+x*w/2,y0,c[1]+y*w/2],(1,0),.5,y1-y0,.5,g)
    for h in np.arange(y0+3,y1,5.5): s.box([c[0],h,c[1]],(1,0),w+.5,.7,w+.5,g,True)
    for dx,top in rods: s.box([c[0]+dx,y1,c[1]],(1,0),.7,top-y1,.7,(.75,.75,.74))
if os.path.exists(IN+'/landmarks.py'): exec(compile(open(IN+'/landmarks.py').read(),'landmarks.py','exec'),dict(globals()))
# --- the land, fine beside the road and coarse behind the houses
ON=np.array([1.,0]); solid_=unary_union([h['p'].buffer(-.3) for h in houses if h['near']<200]); shp_prepare(solid_)
def even_(a,b,sz,off):      # Large squares only where the land is flat enough for them, or there would be gaps beside the small ones
    if sz<=1: return sz
    gx,gy=np.meshgrid(np.arange(a,a+10.1,1.25),np.arange(b,b+10.1,1.25)); z=below(gx,gy)
    for k in [k for k in (10,5,2.5) if k<=sz]:
        n=int(k/1.25); c=z[::n,::n]; f=np.arange(9)/n; i=np.minimum(f.astype(int),len(c)-2); u=f-i; r=c[:,i]*(1-u)+c[:,i+1]*u; r=r[i]*(1-u[:,None])+r[i+1]*u[:,None]
        if abs(r-z).max()<off: return k
    return 1.25
GT=W.get('tiles',60); FINE=W.get('fine',[[12,1]])      # tiles: how wide one piece of land is. fine: up to how far from the road its squares are how large, 5 m past the last
for X0 in range(x0,x1,GT):
    for Y0 in range(y0,y1,GT):
        V_,NN_,U_,I_=[],[],[],[]; k=0
        for a in range(X0,min(X0+GT,x1),10):
            for b in range(Y0,min(Y0+GT,y1),10):
                c=(a+5,b+5); d=min(float(edge_gap(*c)),near_pit(c)-3)
                if d>14 and solid_.contains(rect(a,b,a+10,b+10)): continue
                sz=next((z for f,z in FINE if d<f),5); sz=even_(a,b,sz,.10 if d<14 else .3) if 'fine' in W else sz; gx,gy=np.meshgrid(np.arange(a,a+10.1,sz),np.arange(b,b+10.1,sz)); g=edge_gap(gx,gy); z=below(gx,gy)-.045*(1-np.clip((g-.3)/.9,0,1))-np.where(g<-1.2,.25,0)-(.01*(sz>1)+.04*(sz>5))
                n_=gx.shape[0]; q=np.stack([g[:-1,:-1],g[1:,:-1],g[1:,1:],g[:-1,1:]],-1).max(-1)>-1.6; ix=grid_ix(n_,n_,q); V_.append(np.stack([gx,z,gy],-1).reshape(-1,3)); NN_.append(normals(gx.astype(float),gy.astype(float)).reshape(-1,3)); U_.append(np.stack([gx,gy],-1).reshape(-1,2)); I_.append(ix+k); k+=n_*n_
        if k: v=np.vstack(V_); mesh('ground',v,np.vstack(NN_),np.vstack(U_),np.vstack(I_),uv2=np.tile([30.,0],(len(v),1)))
gx,gy=np.meshgrid(np.arange(-REACH,REACH+1,10.),np.arange(-REACH,REACH+1,10.)); inn=(gx>x0)&(gx<x1)&(gy>y0)&(gy<y1); z=land(gx,gy)-np.where(inn,1.,.05); z=np.where(gx*W['river']['to'][0]+gy*W['river']['to'][1]>W['river']['shore'],LEVEL-3.,z) if 'shore' in W.get('river',{}) else z; q=np.stack([inn[:-1,:-1],inn[1:,:-1],inn[1:,1:],inn[:-1,1:]],-1).all(-1); mesh('ground',np.stack([gx,z,gy],-1),normals(gx,gy),np.stack([gx,gy],-1).reshape(-1,2),grid_ix(*gx.shape,~q),uv2=np.tile([30.,0],(gx.size,1)))
g_=np.array([-3200,-REACH,REACH,3200.]); gx,gy=np.meshgrid(g_,g_); mesh('ground',np.stack([gx,0*gx+LEVEL-.6,gy],-1),np.tile([0,1.,0],(16,1)),np.stack([gx,gy],-1).reshape(-1,2),grid_ix(4,4,~np.eye(3,dtype=bool)[1][None]*~np.eye(3,dtype=bool)[1][:,None] if 0 else np.array([[1,1,1],[1,0,1],[1,1,1]],bool)),uv2=np.tile([30.,0],(16,1)))
# --- pavements: raised, from the barriers to the houses, along every street the race runs through
pave=drive.buffer(4.6).difference(drive.buffer(.30)); pave=pave.difference(unary_union([ALL[j] for j in TREE.query(pave)]).buffer(-.1))
for q in W['grass']: pave=pave.difference(Polygon(q))
if LAWNS: pave=pave.difference(unary_union(LAWNS))
if BRIDGES: pave=pave.difference(SPAN).union(SPAN.difference(drive.buffer(.30)))
def walk(v):      # How high the pavement lies: over a bridge as high as its middle
    for b in BRIDGES:
        l=LineString(b['line'])
        if l.buffer(b['half']+.05,cap_style=2).contains(Point(v)): q=l.interpolate(l.project(Point(v))); return float(land(q.x,q.y))
    return float(land(*v))
for name_ in W.get('open',[]): pave=pave.difference(Polygon(name_))
con=Kit('concrete'); nrm_=0
for g in (pave.geoms if hasattr(pave,'geoms') else [pave]):
    if g.area<2: continue
    for cx in range(int(g.bounds[0]//30)*30,int(g.bounds[2])+1,30):
        for cy in range(int(g.bounds[1]//30)*30,int(g.bounds[3])+1,30):
            z=g.intersection(rect(cx,cy,cx+30,cy+30))
            for p in (z.geoms if hasattr(z,'geoms') else [z]):
                if p.geom_type!='Polygon' or p.area<.5: continue
                e=np.vstack([np.array(r.segmentize(3.).coords)[:-1] for r in [p.exterior,*p.interiors]]); e=np.unique(np.round(e,2),axis=0)
                if len(e)<3: continue
                t=Delaunay(e).simplices; m=e[t].mean(1); t=t[contains_xy(p,m[:,0],m[:,1])]
                for tri in t:
                    a,b,c=e[tri]; 
                    if (b-a)[0]*(c-a)[1]-(b-a)[1]*(c-a)[0]<0: b,c=c,b
                    con.quad([[v[0],walk(v)+.13,v[1]] for v in (a,b,c,c)],[tuple(v*.5) for v in (a,b,c,c)],(.62,.60,.56)); 
    for r in [g.exterior,*g.interiors]:
        q=np.array(r.segmentize(3.).coords); q=q if Polygon(q).exterior.is_ccw==(r is g.exterior) else q[::-1]
        for a,b in zip(q[:-1],q[1:]):
            if np.hypot(*(b-a))>.05: ha,hb=walk(a),walk(b); con.quad([[a[0],ha-.1,a[1]],[b[0],hb-.1,b[1]],[b[0],hb+.13,b[1]],[a[0],ha+.13,a[1]]],col=(.50,.49,.47))
if BRIDGES:      # The strip between the road and its barriers, where a bridge has no land under it
    g=SPAN.intersection(drive.buffer(.5)).difference(drive.buffer(-2.2))
    for p in getattr(g,'geoms',[g]):
        if p.geom_type!='Polygon' or p.area<.2: continue
        e=np.unique(np.round(np.vstack([np.array(r.segmentize(3.).coords)[:-1] for r in [p.exterior,*p.interiors]]),2),axis=0); t=Delaunay(e).simplices; m=e[t].mean(1)
        for tri in t[contains_xy(p,m[:,0],m[:,1])]:
            a,b,c=e[tri]
            if (b-a)[0]*(c-a)[1]-(b-a)[1]*(c-a)[0]<0: b,c=c,b
            con.quad([[v[0],float(land(*v))-.06,v[1]] for v in (a,b,c,c)],[tuple(v*.5) for v in (a,b,c,c)],(.30,.29,.28))
# --- bridges: stone arches between piers, with a parapet on each side, over whatever lies below
def rim_(p,y): return float(land(*p))-.25 if float(edge_gap(*p))<1. or near_pit(p)<HW+.6 else y      # Where the road runs over the side of a bridge, the side ends below the road
for b in BRIDGES:
    if b.get('own'): continue      # landmarks.py builds this one
    p,q=np.array(b['line'],float); w=np.hypot(*(q-p)); d=(q-p)/w; o=np.array([-d[1],d[0]]); n=b['arches']; col=hexed(b['colour']); dark=tuple(np.array(col)*.55); hf=b['half']; top=lambda s:float(land(*(p+d*s)))+.10; pier=b.get('pier',2.6); span=(w-pier*(n-1))/n; low=-1.6
    for k in range(n):
        s0=k*(span+pier); u=np.linspace(0,1,15); y=[.9+(top(s0+span*t)-1.7-.9)*np.sqrt(max(1-(2*t-1)**2,0)) for t in u]; s=s0+span*u
        for i in range(14):
            for sd in (1,-1):
                e=o*sd*hf; A,B_=p+d*s[i]+e,p+d*s[i+1]+e; f=[[A[0],y[i],A[1]],[B_[0],y[i+1],B_[1]],[B_[0],rim_(B_,top(s[i+1])),B_[1]],[A[0],rim_(A,top(s[i])),A[1]]]; con.quad(f if sd<0 else [f[1],f[0],f[3],f[2]],col=col)
            A,B_=p+d*s[i],p+d*s[i+1]; a_,b_=A-o*hf,A+o*hf; c_,d_=B_+o*hf,B_-o*hf; con.quad([[b_[0],y[i],b_[1]],[a_[0],y[i],a_[1]],[d_[0],y[i+1],d_[1]],[c_[0],y[i+1],c_[1]]],col=dark)
        if k<n-1: m=p+d*(s0+span+pier/2); con.box([m[0],low,m[1]],d,pier,top(s0+span+pier/2)-low-.45,hf*2,col); [con.box([z[0],low,z[1]],d,pier*.9,top(s0+span)-low-1.2,2.4,col) for z in (m+o*(hf+.9),m-o*(hf+.9))]
    for z in (p-d*.4,q+d*.4): con.box([z[0],low,z[1]],d,.8,min(float(land(*(z+o*hf*u))) for u in np.linspace(-1,1,25))-low-.35,hf*2,col)      # Under the road, also where it leans
    for sd in (1,-1):
        for i in range(int(w//6)+1):
            a_,b_=i*w/(w//6+1),(i+1)*w/(w//6+1); m=p+d*(a_+b_)/2+o*sd*(hf-.2)
            if LineString([p+d*a_+o*sd*(hf-.2),p+d*b_+o*sd*(hf-.2)]).distance(drive)<.6: continue
            con.box([m[0],top((a_+b_)/2)-.35,m[1]],d,b_-a_+.02,1.45,.36,tuple(np.array(col)*1.05)); z=p+d*a_+o*sd*(hf-.2); con.box([z[0],top(a_)-.35,z[1]],d,.6,1.75,.55,col)
# --- the square: lawns behind an iron fence, and the lamps of the Quarter
lc=Kit('lace'); lamp_=Kit('steel'); gl=Kit('lampglass')
for qi,q in enumerate(W['grass']):
    if qi not in W.get('fences',range(99)): continue
    P=np.array(q,float); 
    for a,b in zip(P,np.roll(P,-1,0)):
        s_=along([a,b],3.)
        for u,v in zip(s_[:-1],s_[1:]):
            m=(u+v)/2
            if float(edge_gap(*m))<1.2: continue
            h=float(land(*m)); lace(lc,u,v,h-.05,1.75,1.); st.box([u[0],h-.05,u[1]],(1,0),.09,1.95,.09,(.03,.035,.035))
BUSH=[tuple(q) for q in W.get('bushes',[])]; CARS_=[]
def plant(p,g,size,kind,r_,cards=3):
    """A plant of the garden on cards that cross each other: pink or blue hydrangea, a leafy shrub, a tall one (art/plants.png)."""
    k=kit('plant',p); k.w=getattr(k,'w',[]); t0=r_.uniform(0,np.pi); u,v=(kind%2)*.5,(kind//2)*.5; c=tuple(r_.uniform(.88,1.12)*np.array([r_.uniform(.94,1.08),1,.95])*(.80 if kind<2 else .74)); hi=size*(1.0 if kind<3 else 1.25)
    for i in range(cards):
        a=t0+np.pi*i/cards; d=np.array([np.cos(a),np.sin(a)])*size/2; o=np.array([-d[1],d[0]])*r_.uniform(-.25,.25); q=k.k; A_,B_=p-d+o,p+d+o; k.quad([[A_[0],g,A_[1]],[B_[0],g,B_[1]],[B_[0]+o[0]*.6,g+hi,B_[1]+o[1]*.6],[A_[0]+o[0]*.6,g+hi,A_[1]+o[1]*.6]],[(u+.004,v+.496),(u+.496,v+.496),(u+.496,v+.004),(u+.004,v+.004)],c); k.w+=[(0,.25),(0,.25),(0,1),(0,1)]
        for j,z in enumerate((-d,d,d,-d)): n_=np.array([z[0]/size*1.2,.55 if j<2 else 1.2,z[1]/size*1.2]); k.n[q+j]=n_/np.linalg.norm(n_)
for a,b,d,o,w,low,top in CLIMB:      # Bougainvillea up a wall
    r_=np.random.default_rng(3)
    for i in range(34): f=r_.random(); x=w*(.10+.34*r_.random()*(.35+f)); plant(a+d*x+o*r_.uniform(.15,.55),low+2.2+(top-low-3.2)*f,r_.uniform(1.3,2.1),0,r_,2); k=kit('plant',a+d*x); k.c[-8:]=[(.62,.12,.62,1)]*8
if 'beds' in W:      # Flower beds along a street: round bushes, some of them in bloom
    r_=np.random.default_rng(8); a_,b_=[np.array(q,float) for q in W['beds']]; L_=np.hypot(*(b_-a_)); e_=(b_-a_)/L_; o_=np.array([-e_[1],e_[0]]); free_=drive.buffer(1.15); shut=unary_union([ALL[j] for j in TREE.query(LineString([a_,b_]).buffer(12))]).buffer(.6); done_=[]
    for _ in range(26000):
        if len(done_)>=1900: break
        p=a_+e_*r_.uniform(0,L_)+o_*r_.uniform(-10.5,10.5); shrub=len(done_)<70; w=r_.uniform(.55,.8) if shrub else r_.uniform(.45,.72)
        if free_.distance(Point(p))<w*.35 or free_.contains(Point(p)) or shut.contains(Point(p)) or (done_ and min(np.hypot(*(p-q)) for q in done_)<(1.25 if shrub else .52)): continue
        done_.append(p); g=float(land(*p))-.05
        plant(p,g,w*r_.uniform(1.9,2.3) if shrub else w*2.1,int(r_.integers(2,4)) if shrub else (2 if r_.random()<.30 else int(r_.random()<.45)),r_)
    a_=int(np.argmin(((C-a_)**2).sum(1))); b_=int(np.argmin(((C-b_)**2).sum(1)))      # And a clipped hedge behind the barriers
    for sd in (1,-1):
        run=[]
        for i in [*range(a_,b_,3),None]:
            p=None if i is None else C[i]+LF[i]*sd*((L if sd>0 else RR)[i]+1.95)
            if p is None or float(edge_gap(*p))<1.8 or shut.distance(Point(p))<.5 or (run and np.hypot(*(p-run[-1]))<.7):
                if p is not None and run and np.hypot(*(p-run[-1]))<.7: continue
                run=[]; continue
            if run:
                a,b=run[-1],p; k=kit('hedge',p); k.w=getattr(k,'w',[]); side_=lambda q,i_: np.array(LF[i_]); g_=lambda q,h: [q[0],h,q[1]]; oa,ob=LF[i-3]*.44,LF[i]*.44; ha,hb=float(land(*a))-.12,float(land(*b))-.12; l0=getattr(k,'far_',0.); l1=l0+float(np.hypot(*(b-a))); k.far_=l1; c_=(.8,.78,.8); tl=1.05
                prof=[(1.02,0.),(1.0,.80),(.72,1.02),(-.72,1.02),(-1.0,.80),(-1.02,0.)]; v_=0.
                for (z0,y0_),(z1,y1_) in zip(prof[:-1],prof[1:]):
                    dv=float(np.hypot((z1-z0)*.44,y1_-y0_)); P_=[g_(a+oa*z0,ha+y0_),g_(b+ob*z0,hb+y0_),g_(b+ob*z1,hb+y1_),g_(a+oa*z1,ha+y1_)]; uv=[(l0/tl,-v_/tl),(l1/tl,-v_/tl),(l1/tl,-(v_+dv)/tl),(l0/tl,-(v_+dv)/tl)]; n_=np.cross(np.subtract(P_[1],P_[0]),np.subtract(P_[3],P_[0])); want=np.array([oa[0]*(z0+z1)/2,(y0_+y1_)/2-.4,oa[1]*(z0+z1)/2]); flip=(-n_)@want<0; k.quad(P_[::-1] if flip else P_,uv[::-1] if flip else uv,c_); sh=[min(.35+.65*y/.8,1.) for y in (y0_,y0_,y1_,y1_)]; k.w+=[(0,x_) for x_ in (sh[::-1] if flip else sh)]; v_+=dv
            run.append(p); stand.append((float(p[0]),float(p[1])))
    print('bushes',len(done_))
def lantern(p):
    g=float(land(*p)); G=(.025,.05,.042)
    for hi_,w in ((.0,.42),(.35,.26),(.9,.16)): lamp_.box([p[0],g+hi_,p[1]],(1,0),w,.9 if hi_>.5 else .55,w,G)
    lamp_.box([p[0],g+1.7,p[1]],(1,0),.09,2.0,.09,G); lamp_.box([p[0],g+3.55,p[1]],(1,0),.8,.06,.06,G,True); lamp_.box([p[0],g+3.55,p[1]],(0,1),.8,.06,.06,G,True)
    for dx,dy,y in ((.4,0,3.6),(-.4,0,3.6),(0,.4,3.6),(0,-.4,3.6)): gl.box([p[0]+dx,g+y,p[1]+dy],(1,0),.17,.34,.17,(1,1,1)); lamp_.box([p[0]+dx,g+y+.34,p[1]+dy],(1,0),.21,.07,.21,G)
    stand.append((float(p[0]),float(p[1])))
LAMPS=[]
for sm in np.arange(10,LEN,24.):
    i=int(sm/LEN*N)%N; k=int(sm//24)%2; 
    for sd in (1,-1) if k else (-1,1):
        p=C[i]+LF[i]*sd*((L if sd>0 else RR)[i]+1.45); 
        if near_pit(p)<4.2 or float(edge_gap(*p))<1.2: continue
        if any(ALL[j].distance(Point(p))<.45 for j in TREE.query(Point(p).buffer(1.))) or min([np.hypot(p[0]-a,p[1]-b) for a,b in stand[-400:]]+[9])<.6: continue
        lantern(p); LAMPS.append(p); break
print('lanterns',len(LAMPS))
# --- paint in the pit lane, the start, and panels that show the flags
part('pn=Kit(\'paint\')','# --- start lights'); part('def spot(sm','panels=[]')
panels=[]
for sm in range(35,int(LEN)-10,100):
    for ds,side in ((0,1),(0,-1),(8,1),(-8,-1),(16,1),(-16,-1)):
        p,h,_=spot(sm+ds,side,1.12); i=int(((sm+ds)%LEN)/LEN*N)%N
        if near_pit(p)<4.2 or (KL if side>0 else KR)[i]>.1 or float(edge_gap(*p))<.9: continue
        g=float(land(*p)); st.box([p[0],g-.1,p[1]],h,.08,1.75,.08,(.3,.3,.32)); st.box([p[0]+h[0]*.05,g+1.55,p[1]+h[1]*.05],h,.10,.95,1.05,(.05,.05,.06),True); panels.append([float(p[0]-h[0]*.01),g+2.02,float(p[1]-h[1]*.01),float(h[0]),float(h[1]),float((sm+ds)%LEN)]); break
# --- boards of made-up sponsors, on the barriers
for j,sm in enumerate(np.arange(20,LEN,31.)):
    i=int(sm/LEN*N)%N; sd=1 if j%2 else -1; h=H[i]; o=LF[i]*sd; half=(L if sd>0 else RR)[i]
    if max(abs(K[(i+np.arange(-6,7))%N]))>1/60: continue
    p=C[i]+o*(half+.98)
    if near_pit(p)<5: continue
    a,b=(p-h*2,p+h*2); g=float(land(*p)); 
    if np.dot([-(b-a)[1],(b-a)[0]],o)<0: a,b=b,a
    v0=(j*3%8)/8; bn.quad([[a[0],g+.62,a[1]],[b[0],g+.62,b[1]],[b[0],g+1.42,b[1]],[a[0],g+1.42,a[1]]],[(0,v0+1/8),(1,v0+1/8),(1,v0),(0,v0)]); a,b=a+o*.03,b+o*.03; bn.quad([[b[0],g+.62,b[1]],[a[0],g+.62,a[1]],[a[0],g+1.42,a[1]],[b[0],g+1.42,b[1]]],[(0,v0+1/8),(1,v0+1/8),(1,v0),(0,v0)])
    for u in (-1.8,0,1.8): z=p+h*u+o*.05; st.box([z[0],g-.05,z[1]],h,.05,1.5,.05,(.5,.5,.52))
# --- trees where the scan has them
FIT=json.load(open(HERE+'/../godot/data/trees_fit.json')); SHAPE={0:0,1:1,4:2,7:3,6:4}; cells={}; close={}; cover=[]; KINDS={}; tr=[t for t in json.load(open(IN+'/trees.json')) if t[2]>=W.get('tree',0)]
own_=set(); tr=[t for t in tr if not any(Point(t[:2]).within(Polygon(q)) for q in W.get('fell',[])) ]      # fell: trees that make room for something from landmarks.py
for row in W.get('rows',[]):      # Street trees in a row beside the road: from and to in metres of the lap, side, how far from the edge, step, height, which kinds. The scan sees them too, but not one by one
    a_,b_=row['from'],row['to']; tr=[t for t in tr if not (float(edge_gap(t[0],t[1]))<7 and a_<int(RT.query(t[:2])[1])*LEN/N<b_)]
    for sd in row['sides']:
        for s_ in np.arange(a_,b_,row['step']):
            i=int((s_+R.uniform(-.8,.8)+(row['step']/2 if sd<0 else 0))/LEN*N)%N; q=C[i]+LF[i]*sd*((L if sd>0 else RR)[i]+row.get('off',2.6)); t=(float(q[0]),float(q[1]),float(R.uniform(*row['high']))); tr.append(t); own_.add(t[:2]); KINDS[t[:2]]=int(R.choice(row['kinds']))
R2_=np.random.default_rng(77)
for x,n,h in tr:
    p=Point(x,n); g=min(float(edge_gap(x,n)),near_pit((x,n))-HW)
    if g<1.6 or drive.buffer(1.1).contains(p) or any(ALL[j].distance(p)<.6 for j in TREE.query(p.buffer(1.))): continue
    k=int(R.choice(W.get('oaks',[4,4,1,0]))) if h>8 else int(R.choice([4,7,6])); k=KINDS.get((x,n),k); b=float(land(x,n)); h=min(h,W.get('tall',15.))
    if g<80: q=(R.random(),R.uniform(.80,1.16)*W.get('leaf',1.),R.random()); close.setdefault((SHAPE[k],int(x//60),int(n//60)),[]).append(xf(x,n,b-.12,R.random()*6.283,h,(0,*q))); k+=16; walls.append([x-.05,n,x+.05,n,2,.2]) if g<14 else 0; cover.append((x,n,h))
    if W.get('moss') and h>7.5 and g<45 and R2_.random()<W['moss']:      # moss: which share of the big trees has Spanish moss hanging from it
        for _ in range(int(h*2.6)):      # Each curtain is a card from art/south.png that hangs from the crown
            t_=R2_.uniform(0,6.283); f__=np.sqrt(R2_.uniform(.03,1)); r__=h*.37*f__; hy=b+h*(R2_.uniform(.50,.74)-.12*f__*f__); hi_=min(R2_.uniform(1.4,3.4),hy-b-2.7)
            if hi_>.8: hang((x+r__*np.cos(t_),n+r__*np.sin(t_)),hy,hi_*R2_.uniform(.6,1.0),hi_,R2_)
    cells.setdefault((int(x//(130 if BIG<=110 else BIG)),int(n//(130 if BIG<=110 else BIG))),[]).append(xf(x,n,b-.15,0,h/FIT[k%16][1],(k,R.uniform(.92,1.10),R.uniform(.80,1.12)*W.get('leaf',1.),R.random())))
for x,n,h in BUSH:      # A bush is a small tree with its trunk in the ground
    k=int(R.choice([7,6])); b=float(land(x,n))-.42*h; q=(R.random(),R.uniform(.9,1.2),R.random()); close.setdefault((SHAPE[k],int(x//60),int(n//60)),[]).append(xf(x,n,b,R.random()*6.283,h,(0,*q)))
for v in cells.values(): inst('tree',v)
for (k,_,_),v in close.items(): inst('real%d'%k,v)
print('trees',sum(map(len,cells.values())),'of them real',sum(map(len,close.values())))
for row in W.get('cars',[]):      # Cars parked at the kerb behind the barriers, each as steep as the street
    r_=np.random.default_rng(5); PAINTS=[(.55,.56,.57),(.62,.62,.60),(.03,.03,.035),(.10,.11,.13),(.30,.03,.03),(.04,.09,.20),(.20,.21,.22),(.10,.16,.12),(.42,.36,.24)]; got={}
    for sd in row['sides']:
        for s_ in np.arange(row['from'],row['to'],row['step']):
            if r_.random()>row.get('share',.8): continue
            i=int((s_+(row['step']/2 if sd>0 else 0))/LEN*N)%N; p=C[i]+LF[i]*sd*((L if sd>0 else RR)[i]+row.get('off',2.1)); d=C[(i+3)%N]-C[i-3]; d/=np.hypot(*d); box_=LineString([p-d*2.3,p+d*2.3]).buffer(.95)
            if any(ALL[j].intersects(box_) for j in TREE.query(box_)) or drive.buffer(.5).intersects(box_) or near_pit(p)<HW+1.6 or any(box_.contains(Point(q)) for q in stand): continue
            z_=[float(land(*(p+d*f))) for f in (-1.4,1.4)]; X=np.array([d[0],(z_[1]-z_[0])/2.8,d[1]]); X/=np.linalg.norm(X); side_=np.array([-d[1],0,d[0]]); Yv=np.cross(side_,X); Yv=Yv if Yv[1]>0 else -Yv; g_=lambda v:(v[0],v[1],-v[2]); X,Yv=np.array(g_(X)),np.array(g_(Yv)); Z=np.cross(X,Yv); kind=int(r_.choice([1,1,1,1,2,0])); c_=PAINTS[int(r_.integers(len(PAINTS)))]
            got.setdefault((kind,int(p[0]//60),int(p[1]//60)),[]).append([X[0],Yv[0],Z[0],p[0],X[1],Yv[1],Z[1],sum(z_)/2+.02,X[2],Yv[2],Z[2],-p[1],*c_,0]); stand+=[(float(q[0]),float(q[1])) for q in (p-d*1.6,p,p+d*1.6)]
            CARS_.append(box_)
    for (kind,_,_),v in got.items(): inst('car%d'%kind,v)
    print('parked',sum(map(len,got.values())))
# --- people on the pavements and up on the galleries
F=np.random.default_rng(21); folk={}; stood=[]
CROWD=W.get('crowd',70)      # Metres of one group of spectators. Whole groups are drawn as real people close by, so large ones cost triangles
def person(p,h,k): folk.setdefault((int(p[0]//CROWD),int(p[1]//CROWD)),[]).append(xf(p[0],p[1],h-.02,0,F.uniform(.94,1.05),(k,F.uniform(.92,1.08),F.uniform(.85,1.1),F.random()))); stood.append(p)
def free(p,r=.62): return not any(b.distance(Point(p))<.25 for b in CARS_) and (not stood or min(np.hypot(p[0]-q[0],p[1]-q[1]) for q in stood[-260:])>r)
kinds=[0,1,2,3,4,6,7,8,10,11,12,13,14,15]; up=0
for c,y,d,w,deep,o in GAL:
    if F.random()<.45 or float(edge_gap(*c))>9: continue
    for _ in range(int(F.integers(1,max(2,min(int(w/1.6),6)+1)))): p=c+d*F.uniform(-w/2+.4,w/2-.4)+o*(deep/2-.35); (person(p,y,int(F.choice(kinds))),globals().__setitem__('up',up+1)) if free(p) else 0
for _ in range(2600):
    if len(stood)-up>520: break
    s_=F.uniform(0,LEN) if F.random()<.6 else F.choice([F.normal(LEN-10,45),*[c[0]+F.normal(0,22) for c in T['corners']]]); i=int((s_%LEN)/LEN*N)%N; sd=F.choice([-1,1]); p=C[i]+LF[i]*sd*((L if sd>0 else RR)[i]+1.75+F.exponential(1.1))
    if float(edge_gap(*p))<1.65 or near_pit(p)<4.3 or not free(p) or drive.distance(Point(p))<.65 or any(ALL[j].distance(Point(p))<.35 for j in TREE.query(Point(p).buffer(1.))) or min(np.hypot(p[0]-a,p[1]-b) for a,b in stand)<.4: continue
    person(p,float(land(*p))+.13,int(F.choice(kinds)))
for v in folk.values(): inst('folk',v)
print('people',len(stood),'on galleries',up)
# --- the rest of the town, as shapes in the haze
z0=LEVEL; fk=Kit('tower' if TOWER<20 or 'high' in W else 'facade'); rk=Kit('roof')
for a_,b_,r_,h_ in MOUND:
    g_=np.linspace(-3*r_,3*r_,25); gx,gy=np.meshgrid(a_+g_,b_+g_); X=np.stack([gx,rise(gx,gy)-.9,gy],-1); gz,gn=np.gradient(X[...,1],g_,g_); nn=np.stack([-gn,1+0*gn,gz],-1); nn/=np.linalg.norm(nn,axis=-1)[...,None]; mesh('ground',X,nn,np.stack([gx,gy],-1).reshape(-1,2),grid_ix(25,25,(X[:-1,:-1,1]>LEVEL-.8)&((abs(gx[:-1,:-1])>REACH)|(abs(gy[:-1,:-1])>REACH))),uv2=np.tile([30.,0],(625,1)))
def shape(x,n,w,l,h,an,col,seed=None,cd=(0,0),z0=None):
    z0=float(rise(x,n)) if z0 is None else z0
    d=np.array([np.cos(an),np.sin(an)]); o=np.array([-d[1],d[0]]); P=[np.array([x,n])+d*i*w/2+o*j*l/2 for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))]
    for i in range(4): wall_face(fk,P[i],P[(i+1)%4],z0-1,h,col,float(R.uniform(.01,.3)) if seed is None else seed,cd)
    rk.quad([[p[0],z0-1+h,p[1]] for p in P],col=(.2,.2,.2))
an0=np.arctan2(*W['pits']['along'][1][::-1]); CITY=extra('skyline.json')
for x,n,w,l,h,an,c_,b in CITY:      # The real houses further out
    if CLEAR.contains(Point(x,n)): continue
    g=(abs(x)*7+abs(n)*3)%97/98+.005; q=[int(c_[i:i+2],16) for i in (1,3,5)]; mid_=W['mid'][int(abs(x)*3+abs(n)*7)%len(W['mid'])] if 'mid' in W and 12<h<=60 else None; tall_=W.get('high') if h>34 and not mid_ else None; tk=tower_(x,n,h) if tall_ else 0; blue=h>28 and q[2]>q[0]+3 and not mid_ if not tall_ else tall_[tk]=='glass'; shape(x,n,w,l,h+1,an,(.10+.10*g,.16+.12*g,.22+.13*g) if blue else hexed(mid_ or (tall_[tk] if tall_ else c_)),g,high_code(dict(front='glass')) if blue else high_code(dict(front='windows')) if mid_ else (0,0),b-WATER['level'])
    if tall_ and h>60:      # What stands on the roof, so that not every tower ends flat
        z_=b-WATER['level']+h; part_=[(.62,.62,5.)]+([(.34,.4,10.)] if int(abs(x))%2 else []); [shape(x,n,w*u_,l*v_,e_h+1,an,(.16,.17,.18),.2,high_code(dict(front='bands')),z_) for u_,v_,e_h in part_]
for _ in range(0 if CITY else 620):
    a=R.random()*6.283; r=430+R.random()**1.6*900; x,n=r*np.cos(a),r*np.sin(a)
    if 'river' in W and np.array([x,n])@np.array(W['river']['to'])>W['river'].get('bank',W['river']['from']): continue
    shape(x,n,R.uniform(10,24),R.uniform(10,30),R.uniform(*W.get('town',(7,16))),an0+(R.normal(0,.05) if TOWER>20 else 0),HUE[int(R.integers(len(HUE)))])
for x,n,w,l,h,*q in W.get('skyline',[]): 
    g=(abs(x)*7+abs(n)*3)%97/98+.005
    if W.get('high') and q and len(q)<2:      # Colours and fronts of the towers from high, as for skyline.json
        t_=W['high'][tower_(x,n,h)]; gl__=t_=='glass'; shape(x,n,w,l,h,an0,(.13+.10*g,.20+.12*g,.27+.13*g) if gl__ else hexed(t_),g,high_code(dict(front='glass' if gl__ else ('piers','bands','windows')[int(abs(x))%3])))
        if h>120: z_=float(rise(x,n))-1+h; shape(x,n,w*.6,l*.6,7,an0,(.16,.17,.18),.2,high_code(dict(front='bands')),z_)
    else: shape(x,n,w,l,h,an0,*((hexed(q[0]),g,high_code(dict(front=q[1])) if len(q)>1 else (0,0)) if q else ((.52,.54,.56),)))
for a_,b_,hi_,deep,col_ in W.get('ridges',[]):      # Hills or an island far off, as a jagged ridge from one point to the other: height above the water, how deep, colour
    k=Kit('home'); k.w=[]; pn=Pen(k,(0,0),(1,0),(0,1)); a_,b_=np.array(a_,float),np.array(b_,float); m_=48; t_=np.linspace(0,1,m_+1); r_=np.random.default_rng(int(abs(a_[0]))); w_=np.interp(t_,np.linspace(0,1,9),np.r_[0,r_.uniform(.45,1,7),0]); w_=np.convolve(np.pad(w_,2,'edge'),np.ones(5)/5,'valid')*(1+.025*r_.standard_normal(m_+1)); w_[[0,-1]]=0; P_=a_+(b_-a_)*t_[:,None]; n_=np.array([-(b_-a_)[1],(b_-a_)[0]])/np.hypot(*(b_-a_)); n_=n_ if n_@(C.mean(0)-a_)>0 else -n_
    for i in range(m_):
        for f0_,f1_,g0_,g1_ in ((1.,.55,.0,.42),(.55,0.,.42,1.)):
            pt=lambda j,f,g: [P_[j][0]+n_[0]*deep*f,z0-.3+hi_*max(w_[j],.0)*g*(1+.10*np.sin(j*1.1+f*9)*(0<g<1)),P_[j][1]+n_[1]*deep*f]; q_=[pt(i,f0_,g0_),pt(i+1,f0_,g0_),pt(i+1,f1_,g1_),pt(i,f1_,g1_)]
            if (-np.cross(np.subtract(q_[1],q_[0]),np.subtract(q_[3],q_[0])))[1]<0: q_=[q_[1],q_[0],q_[3],q_[2]]
            pn.quad(q_,tuple(col_),'roof')
    kits[('ridge',a_[0],a_[1])]=k
if 'river' in W: q=np.array(W['river']['to'],float); f0=W['river']['from']; t=np.array([-q[1],q[0]]); P=[q*f0-t*3000,q*(f0+W['river'].get('wide',700))-t*3000,q*(f0+W['river'].get('wide',700))+t*3000,q*f0+t*3000]; mesh('water',[[p[0],z0-.35,p[1]] for p in P],[[0,1,0]]*4,[(0,0)]*4,[(0,1,2),(0,2,3)] if (P[1]-P[0])[0]*(P[2]-P[0])[1]-(P[1]-P[0])[1]*(P[2]-P[0])[0]<0 else [(0,2,1),(0,3,2)])
if WATER:
    import shapely
    V=[]; 
    for g in WATER['river']:
        for t_ in shapely.constrained_delaunay_triangles(Polygon(g[0],g[1:]).buffer(1.2).simplify(.4)).geoms:
            e=np.array(t_.exterior.coords)[:3]; e=e if (e[1]-e[0])[0]*(e[2]-e[0])[1]-(e[1]-e[0])[1]*(e[2]-e[0])[0]<0 else e[[0,2,1]]; V+=[[v[0],0.,v[1]] for v in e]
    mesh('water',V,[[0,1,0]]*len(V),[(0,0)]*len(V),np.arange(len(V)).reshape(-1,3))
for x,n,r_,h_ in W.get('columns',[]):      # A round tower far off: fluted, with an arcade under its crown
    k=Kit('concrete'); y=float(rise(x,n))-1; an=np.arange(17)*np.pi/8; ring_=lambda rr,y_:[[x+rr*np.cos(t),y_,n+rr*np.sin(t)] for t in an]
    for (r0,y0_),(r1,y1_),c_ in (((r_*1.5,0),(r_*1.5,h_*.08),.62),((r_*1.5,h_*.08),(r_,h_*.09),.6),((r_,h_*.09),(r_*.93,h_*.80),.66),((r_*.86,h_*.80),(r_*.86,h_*.89),.16),((r_*.97,h_*.89),(r_*.97,h_*.93),.66),((r_*.78,h_*.93),(r_*.78,h_),.62),((r_*.78,h_),(.1,h_),.5)):
        A,B_=ring_(r0,y+y0_),ring_(r1,y+y1_)
        for i in range(16): k.quad([A[i+1],A[i],B_[i],B_[i+1]],col=tuple(v*(c_ if i%2 else c_*.93) for v in (1,.98,.92)))
    kits[('column',x,n)]=k
for x,n,dx,dy in W.get('trams',[]):      # A cable car that waits: a closed cabin behind, open seats in front, the deck round it and a raised roof
    p=np.array([x,n],float); d=np.array([dx,dy],float); d/=np.hypot(*d); o=np.array([-d[1],d[0]]); k=Kit('steel'); hs=[float(land(*(p+d*u))) for u in (-3.6,3.6)]; slope=(hs[1]-hs[0])/7.2; red,cream,wood,dark,brass=(.26,.030,.035),(.62,.55,.38),(.20,.095,.04),(.03,.03,.035),(.55,.42,.16)
    k=kits[('tram',x,n)]=Kit('home'); k.w=[]; Y=lambda u: (hs[0]+hs[1])/2+slope*u      # Everything leans with the hill
    def slab(u0,u1,w0,w1,y0,y1,c_,kind='trim',sh=1.):      # A block from u0 to u1 along, w0 to w1 across, y0 to y1 up
        P=lambda u,w_,y: (lambda q:[q[0],Y(u)+y,q[1]])(p+d*u+o*w_); pen=Pen(k,p,d,o)
        for f in ([(u1,w1),(u0,w1)],[(u0,w0),(u1,w0)],[(u1,w0),(u1,w1)],[(u0,w1),(u0,w0)]):
            q=[P(*f[0],y0),P(*f[1],y0),P(*f[1],y1),P(*f[0],y1)]; pen.quad(q,c_,kind,shade=[sh]*4)
        pen.quad([P(u0,w0,y1),P(u1,w0,y1),P(u1,w1,y1),P(u0,w1,y1)],c_,kind); pen.quad([P(u0,w1,y0),P(u1,w1,y0),P(u1,w0,y0),P(u0,w0,y0)],c_,kind,shade=[.4]*4)
    def glass(u0,u1,w_,y0,y1,s_):
        P=lambda u,y: (lambda q:[q[0],Y(u)+y,q[1]])(p+d*u+o*w_*s_); q=[P(u1,y0),P(u0,y0),P(u0,y1),P(u1,y1)] if s_>0 else [P(u0,y0),P(u1,y0),P(u1,y1),P(u0,y1)]; Pen(k,p,d,o).quad(q,((u1-u0)/6,(y1-y0)/6,6.5/8),'glass',[(0,0),(u1-u0,0),(u1-u0,y1-y0),(0,y1-y0)],own=.3)
    red,cream,wood,dark,brass,blue=(.25,.028,.03),(.56,.49,.33),(.22,.105,.045),(.03,.03,.035),(.50,.36,.12),(.05,.16,.27)
    slab(-4.1,4.1,-1.12,1.12,.36,.52,wood); slab(-3.0,3.0,-.8,.8,.10,.36,dark,'iron',.6); slab(-4.2,-4.05,-1.0,1.0,.30,.52,dark,'iron'); slab(4.05,4.2,-1.0,1.0,.30,.52,dark,'iron')
    for u in (-2.6,-1.7,1.7,2.6): slab(u-.28,u+.28,-.62,.62,.02,.5,dark,'iron',.6)
    for s_ in (1,-1):      # The closed cabin: panels below, a row of windows with posts, and a board with lettering above
        a_,b_=sorted((1.02*s_,1.10*s_)); slab(-3.55,.55,a_,b_,.52,1.05,red,'trim'); slab(-3.55,.55,a_,b_,1.05,1.40,cream,'trim'); slab(-3.55,.55,a_,b_*1.0,2.32,2.72,red,'trim'); slab(-3.6,.6,*sorted((1.10*s_,1.13*s_)),1.38,1.44,brass); slab(-3.6,.6,*sorted((1.10*s_,1.13*s_)),2.29,2.34,brass)
        for i in range(6): u=-3.55+4.02*i/5; slab(u,u+.08,a_,b_,1.40,2.32,wood)
        glass(-3.5,.5,1.05,1.40,2.32,s_)
        for u in (1.25,2.1,2.95,3.75): slab(u-.03,u+.03,*sorted((1.06*s_,1.11*s_)),.52,2.72,brass if u<3.7 else wood)
        slab(.8,3.5,*sorted((.28*s_,.72*s_)),.52,.95,wood); slab(.8,3.5,*sorted((.24*s_,.30*s_)),.95,1.55,wood); slab(.6,4.1,a_,b_,2.50,2.72,red)      # Benches that look out to the side
    for u in (-3.55,.5): slab(u,u+.07,-1.02,1.02,.52,1.40,red); slab(u,u+.07,-1.02,1.02,2.32,2.72,red); [slab(u,u+.07,w_,w_+.08,1.4,2.32,wood) for w_ in (-1.02,-.38,.30,.94)]
    slab(3.98,4.05,-1.02,1.02,.52,1.42,red); slab(4.05,4.07,-.45,.45,.78,1.24,cream); slab(3.98,4.05,-1.02,1.02,2.34,2.72,cream); [slab(3.98,4.05,w_,w_+.07,1.42,2.34,wood) for w_ in (-1.02,-.36,.29,.95)]; slab(4.05,4.16,-.13,.13,1.46,1.72,brass); slab(-3.62,-3.55,-.5,.5,2.40,2.66,cream)
    slab(-4.15,4.15,-1.22,1.22,2.72,2.80,cream); slab(-3.9,3.9,-.62,.62,2.80,3.08,wood); slab(-4.05,4.05,-.80,.80,3.08,3.15,cream)
    for i in range(9): u=-3.7+7.4*i/9; [slab(u+.08,u+.72,*sorted((.62*s_,.635*s_)),2.86,3.02,(.10,.13,.14)) for s_ in (1,-1)]
    q=[p+d*i*4.1+o*j*1.2 for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))]; walls+=[[*map(float,q[i]),*map(float,q[(i+1)%4]),1,.1] for i in range(4)]
for q in W.get('wires',[]):      # The wires of the trolleybuses: two for each way, held by spans between poles on both pavements
    k=None; a_,b_=q['from'],q['to']; hi_=q.get('high',6.0); ink=(.025,.025,.03); spots=np.arange(a_,b_+1,q.get('step',30)); last=None
    for s_ in spots:
        i=int((s_%LEN)/LEN*N)%N; ends=[next((z for z in (C[i]+LF[i]*sd*((L if sd>0 else RR)[i]+f) for f in np.arange(1.35,12,.5)) if near_pit(z)>HW+1.1 and float(edge_gap(*z))>1.2),None) for sd in (1,-1)]; real_=[z is not None for z in ends]; ends=[z if z is not None else C[i]+LF[i]*sd*((L if sd>0 else RR)[i]+12) for z,sd in zip(ends,(1,-1))]; g_=float(land(*C[i])); k=near_kit('steel',C[i]); k.far=140; mid=(ends[0]+ends[1])/2; now=[mid+LF[i]*v for v in (2.3,1.7,-1.7,-2.3)]
        for e_,ok_ in zip(ends,real_):
            if ok_: k.box([e_[0],float(land(*e_))-.1,e_[1]],LF[i],.17,7.4,.17,(.05,.07,.065)); stand.append((float(e_[0]),float(e_[1]))); walls.append([float(e_[0])-.05,float(e_[1]),float(e_[0])+.05,float(e_[1]),2,.15])
        def line(a,ya,b,yb,t=.022):
            d=(b-a)/np.hypot(*(b-a)); o=np.array([d[1],-d[0]])*t/2
            for f in (1,-1): u,v=(a+o*f,b+o*f) if f>0 else (b+o*f,a+o*f); yu,yv=(ya,yb) if f>0 else (yb,ya); k.quad([[u[0],yu-t/2,u[1]],[v[0],yv-t/2,v[1]],[v[0],yv+t/2,v[1]],[u[0],yu+t/2,u[1]]],col=ink)
            u,v=a-o,b-o; w_=b+o; z_=a+o; k.quad([[u[0],ya,u[1]],[v[0],yb,v[1]],[w_[0],yb,w_[1]],[z_[0],ya,z_[1]]],col=ink)
        line(ends[0],g_+hi_+.75,mid,g_+hi_+.08); line(mid,g_+hi_+.08,ends[1],g_+hi_+.75)
        if last is not None:
            for u,v in zip(last[0],now): line(u,last[1],v,g_+hi_)
        last=(now,g_+hi_)
# --- out with it
def finish(k):
    """The thin parts of landmarks (stone.py) and long things like kerbs go into pieces of their own, so that only what is close gets drawn."""
    if not k.k: return
    ix=np.array(k.i); at=np.array(k.v)[ix].mean(1)[:,[0,2]]; part=np.zeros(len(ix),bool)
    for a,b in getattr(k,'thin',[]): part[a:b]=True
    long_=k.mat in ('concrete','steel') and W.get('homes') and not hasattr(k,'far') and np.ptp(at,0).max()>300
    if (part.any() or long_) and not hasattr(k,'cut'):
        for sel,size,far_ in ((part,120 if BIG>110 and k.mat=='steel' else 60,150),(~part,max(150,BIG) if long_ else 1e6,getattr(k,'far',None))):
            if not sel.any(): continue
            cell=np.floor(at[sel]/size).astype(int); rows=ix[sel]
            for c in np.unique(cell,axis=0):
                r=rows[(cell==c).all(1)]; use,new=np.unique(r,return_inverse=True); q=Kit(k.mat); q.cut=True; q.k=len(use); q.i=new.reshape(-1,3)
                for n in 'vnutc': setattr(q,n,np.array(getattr(k,n),dtype=float)[use])
                if hasattr(k,'w'): q.w=np.array(k.w)[use]
                if far_: q.far=far_
                finish(q)
        return
    mesh(k.mat,k.v,k.n,k.u,k.i,k.t,uv2=np.array(k.w) if hasattr(k,'w') else None,col=np.array(k.c),shadow=not hasattr(k,'far') and k.mat in('home','hedge','facade','tower','roof','steel','concrete','lace'))
    if hasattr(k,'far'): meshes[-1]['far']=k.far
for k in [*kits.values(),bn,st,con,lc,lamp_,gl,fk,rk]: finish(k)
for w in walls: w[:4]=[round(float(v),2) for v in w[:4]]
lane_=[w for w in walls if near_pit(((w[0]+w[2])/2,(w[1]+w[3])/2))<HW+w[5]-.05 or float(edge_gap((w[0]+w[2])/2,(w[1]+w[3])/2))<w[5]-.05]; print('IN THE WAY',len(lane_),lane_[:4])
import zstandard; open(D+'/world/world.zst','wb').write(zstandard.ZstdCompressor(level=19).compress(bytes(blob)))
sys.path.insert(0,HERE); import see
json.dump(dict(gate=gate_,see=see.seen(meshes,insts,bytes(blob),houses+HIDE,land,C,LF,(x0,x1,y0,y1),np.array(pit)),feet=[],meshes=meshes,insts=insts,walls=walls,boxes=boxes,pit=[[round(float(a),2),round(float(b),2)] for a,b in pit],lamps=lamps,lamps_dir=[float(-h0[0]),float(-h0[1])],panels=panels,size=len(blob)),open(D+'/world/world.json','w'),separators=(',',':'))
from collections import Counter
c=Counter()
for m in meshes: c[m['mat']]+=m['tris']
print(dict(c)); c=Counter()
for m in insts: c[m['kind']]+=m['count']
print(dict(c),'walls',len(walls),'meshes',len(meshes),'raw',len(blob)//1024,'KB, packed',os.path.getsize(D+'/world/world.zst')//1024,'KB')
# --- light on the land: which part of it the sun reaches past the houses, and how much sky it sees
S=2; w,h=(x1-x0)*S,(y1-y0)*S; tall=np.zeros((h,w),'f4'); Q=lambda p:((np.asarray(p,float)-[x0,y0])*S*16).round().astype('i4').reshape(-1,1,2)
for H_ in sorted(houses,key=lambda q:q['h']): cv2.fillPoly(tall,[Q(H_['p'].exterior.coords)],float(H_['top']*.7+H_['h']*.3),shift=4)
for c_,y,d,ww,deep,o in GAL: cv2.fillPoly(gal:=np.zeros((1,1),'f4'),[Q([(0,0),(1,0),(1,1)])],0.) if 0 else None
sun=np.array([-.52,.29,.42]); to=np.array([sun[0],-sun[2]]); el=sun[1]/np.hypot(*to); to/=np.hypot(*to); lit=np.ones((h,w),'f4')
for dist in np.arange(.5,W.get('shade',75),.5):
    M_=np.float32([[1,0,-to[0]*dist*S],[0,1,-to[1]*dist*S]]); mv=cv2.warpAffine(tall,M_,(w,h)); lit=np.minimum(lit,np.clip(1-(mv-dist*el)/(.25+dist*.018),0,1))
trees=np.zeros((h,w),'f4')
for x,n,ht in cover: cv2.circle(trees,tuple(int(v) for v in ((np.array([x,n])-to*ht*.6/el-[x0,y0])*S)),max(int(ht*.33*S),1),.7,-1)
under=np.zeros((h,w),'f4')
for q in W.get('rail',[]): q=bent(q); cv2.polylines(trees,[Q(q-to*6.6/el)],False,.8,int(6.4*S),shift=4); cv2.polylines(under,[Q(q)],False,1.,int(6.4*S),shift=4)
lit*=1-cv2.GaussianBlur(trees,(0,0),2.2); occ=np.zeros((h,w),'f4')
for rad,wt in ((1.5,.2),(4,.3),(9,.35)): occ+=wt*np.clip(cv2.GaussianBlur(tall,(0,0),rad*S)/(rad*1.6),0,1)
sky=np.clip(1-.45*occ,.66,1)*(1-.35*cv2.GaussianBlur(under,(0,0),4.8)); Image.fromarray((np.dstack([cv2.GaussianBlur(lit,(0,0),.7),sky,0*sky])*255).astype('u1')).save(D+'/art/light.png'); m=ground==1; m=cv2.resize(m.astype('u1'),(w,h),interpolation=0)>0; print('road in the sun',lit[m].mean().round(2),'sky',sky[m].mean().round(2))
