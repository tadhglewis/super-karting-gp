"""Melbourne's scan comes from photos taken from the air, not from a laser: every point has a colour and none says whether it is ground.
City of Melbourne 3D Point Cloud 2018, CC BY 4.0, tiles of 500 m in EPSG:28355. This does for Melbourne what geo/ept.py does for the other cities, and more:
the ground comes from the streets and the lawns, the river gets its bed, and the houses get the colours of their own walls and roofs.
python3 geo/melbourne/scan.py <folder with <column>_<row>.npy: x-320000, y-5812000, z, class, r, g, b> <map folder> <out.npy>, before geo/city_scan.py. Writes out.npy, and beside place.json scan.npz (ground, ground under the bridges), colours.json, lawns.json, water.json and skyline.json"""
import sys,json,glob,os,numpy as np
from pyproj import Transformer
from shapely.geometry import Polygon,LineString,box,shape
from shapely.ops import unary_union
from shapely import contains_xy,transform
from scipy.ndimage import gaussian_filter as gf,gaussian_filter1d as g1,median_filter,zoom
IN,MAP,OUT=sys.argv[1:4]; HERE=os.path.dirname(os.path.abspath(__file__)); PL=json.load(open(HERE+'/place.json')); LON,LAT=PL['middle']; R0=PL['reach']; R=R0+40; WIDE=1500
kx,ky=np.cos(np.radians(LAT))*111320,110860      # The same metres as the other steps use
here=lambda g:transform(shape(g),lambda p:(p-[LON,LAT])*[kx,ky]); load=lambda f:json.load(open(MAP+'/'+f+'.json'))
t=Transformer.from_crs(4326,28355,always_xy=True); u=np.random.default_rng(1).uniform(-1500,1500,(400,2)); E,N=t.transform(LON+u[:,0]/kx,LAT+u[:,1]/ky); M=np.c_[E-320000,N-5812000,np.ones(400)]
A=np.linalg.lstsq(M,u,rcond=None)[0]; print('off',np.abs(M@A-u).max())
P=[]; F=[]
for f in sorted(glob.glob(IN+'/*_*.npy')):
    a=np.load(f); q=np.c_[a[:,0],a[:,1],np.ones(len(a))].astype('f8')@A+[.25,.75]; m=(abs(q)<R).all(1)      # The map sits that much further north and east than the scan
    if m.any(): P.append(np.c_[q[m],a[m,2],a[m,4:7]/65280.].astype('f4'))
    w=~m&(abs(q)<WIDE).all(1); w&=np.arange(len(w))%4==0
    if w.any(): F.append(np.c_[q[w],a[w,2],a[w,4:7]/65280.].astype('f4'))
P=np.concatenate(P); F=np.concatenate(F); n=2*R; i=(P[:,0]+R).astype(int).clip(0,n-1); j=(P[:,1]+R).astype(int).clip(0,n-1); c=j*n+i
o=np.lexsort((P[:,2],c)); cs=c[o]; first=np.r_[0,np.flatnonzero(np.diff(cs))+1]; num=np.diff(np.r_[first,len(cs)]); low=np.full(n*n,np.nan); at_=o[first+(num*.15).astype(int)]; low[cs[first]]=P[at_,2]; low=low.reshape(n,n); tint=np.zeros((n*n,3),'f4'); tint[cs[first]]=P[at_,3:6]; tint=tint.reshape(n,n,3)
yy,xx=np.mgrid[-R:R,-R:R]+.5; square=box(-R,-R,R,R); inside=lambda g:contains_xy(g,xx,yy)
B=[here(b['g']).buffer(0) for b in load('building')]; near_=[b for b in B if b.intersects(square)]; roof=np.zeros((n,n),bool)
for b in near_:
    g=b.buffer(1.); x0,y0,x1,y1=[int(np.clip(v+R,0,n)) for v in g.bounds]
    if x1>x0 and y1>y0: roof[y0:y1+1,x0:x1+1]|=contains_xy(g,xx[y0:y1+1,x0:x1+1],yy[y0:y1+1,x0:x1+1])
S_=load('segment'); line=lambda s:here(s['g']); roads=[s for s in S_ if s['g']['type']=='LineString' and s['subtype']=='road']
way=unary_union([line(s) for s in roads if s['class'] not in('service','steps','footway','path','cycleway','pedestrian') and s['name']!='CityLink']).buffer(8); BR=[(LineString(b['line']),b['half']) for b in PL['bridges']]; deck=unary_union([l.buffer(h,cap_style=2) for l,h in BR]); street=inside(way.difference(deck.buffer(3)))
river=unary_union([here(w['g']) for w in load('water') if w['subtype'] in('river','water','pond','lake') and w['g']['type'] in('Polygon','MultiPolygon')]).intersection(box(-WIDE,-WIDE,WIDE,WIDE)); big=max(river.geoms,key=lambda g:g.area); wet=inside(big); LEVEL=float(np.median(P[contains_xy(big.buffer(-6),P[:,0],P[:,1])&~contains_xy(deck.buffer(4),P[:,0],P[:,1]),2])); print('river at',round(LEVEL,2))
a,b=PL['country']; open_=(xx-a[0])*(b[1]-a[1])-(yy-a[1])*(b[0]-a[0])>=0; roof|=~street&((xx-a[0])*(b[1]-a[1])-(yy-a[1])*(b[0]-a[0])<0)      # Between the houses there are only yards and light wells; on the other side of the line `country` there's open ground
def soft(ok,S,wide=(60,20,8,3,1.5)):      # Fine where there is ground to see, wider and wider where there isn't
    out=None
    a,b=ok.astype('f4'),np.where(ok,S,0).astype('f4'); blur=lambda q,z:gf(q,z) if z<12 else np.clip(zoom(gf(q.reshape(n//4,4,n//4,4).mean((1,3)),z/4),4,order=1,mode='nearest',grid_mode=True),0,None)
    for z in wide:
        w=blur(a,z); v=blur(b,z)/np.maximum(w,1e-9); m=np.clip(w*12,0,1); out=v if out is None else out*(1-m)+v*m
    return out
S=np.where(roof|wet|inside(deck.buffer(3)),np.nan,low); S=median_filter(np.where(np.isnan(S),999,S),3); there=S<900; S=np.where(there,S,0)
def fit(there):      # What stands on the ground (trees, trams, cars) is always above it, so whatever lies above the last guess is left out of the next
    ok=there
    for wide,up in (((40,),1.5),((40,),.8),((30,),.8),((30,12),.6),((30,12),.5),((30,12,6),.45),((30,12,5),.4),((60,20,8,3),.35)): d=S-soft(ok,S,wide); ok=there&(d<up)&(d>-1.5)
    return ok
ok=fit(there&street)|fit(there&~street); G=soft(ok,S); G=np.maximum(G,LEVEL+.4); bed=gf(wet.astype('f4'),1.2); G=G*(1-bed)+(LEVEL-1.4)*bed      # Streets apart from the railway yard, which lies metres lower
D=G.copy()
for l,h in BR:      # The road over each bridge, as high as the scan has it
    on=inside(l.buffer(h,cap_style=2)); g=inside(l.buffer(h-4,cap_style=2))&~np.isnan(low); d=np.array(l.coords); e=(d[1]-d[0])/l.length; s=lambda m:(xx[m]-d[0,0])*e[0]+(yy[m]-d[0,1])*e[1]; k=(s(g)//3).astype(int); v=np.array([np.median(low[g][k==q]) if (k==q).any() else np.nan for q in range(int(l.length//3)+1)]); v=np.interp(np.arange(len(v)),np.flatnonzero(~np.isnan(v)),v[~np.isnan(v)]); v=g1(median_filter(v,7),2,mode='nearest'); D[on]=np.interp(s(on)/3-.5,np.arange(len(v)),v); print('bridge',v[::4].round(1))
np.savez_compressed(HERE+'/scan.npz',deck=np.round(D[40:-40,40:-40],2).astype('f4'),bare=np.round(G[40:-40,40:-40],2).astype('f4'),level=LEVEL)
h=P[:,2]-D[j,i]; up=(h>.4)&~wet[j,i]; q=P[up]; gj,gi=np.nonzero(ok); np.save(OUT,np.r_[np.c_[gi-R+.5,gj-R+.5,S[ok],np.zeros(ok.sum()),np.full(ok.sum(),2)],np.c_[q[:,:3],q[:,3:6].mean(1),np.ones(up.sum())]].astype('f4'))
# ---- the colours of walls and roofs, by a point inside each house: what the scan sees on the walls below the roof, and on the roof
hexa=lambda c:'#%02x%02x%02x'%tuple(int(np.clip(v,0,1)*255) for v in c); Q=P[up]; hh=h[up]; oq=np.argsort(Q[:,0]); Q,hh=Q[oq],hh[oq]; C=[]
for g in near_:
    for p in getattr(g,'geoms',[g]):
        if p.area<15: continue
        x0,y0,x1,y1=p.bounds; a_,b_=np.searchsorted(Q[:,0],[x0-1.5,x1+1.5]); m=(Q[a_:b_,1]>y0-1.5)&(Q[a_:b_,1]<y1+1.5); s,z=Q[a_:b_][m],hh[a_:b_][m]
        if len(s)<40: continue
        in_=contains_xy(p.buffer(-1.2),s[:,0],s[:,1]); top=float(np.percentile(z[in_],60)) if in_.sum()>15 else float(np.percentile(z,60)); rim=contains_xy(p.buffer(1.),s[:,0],s[:,1])&~contains_xy(p.buffer(-.5),s[:,0],s[:,1])&(z>3)&(z<top-1.2); v=dict(at=[round(float(k),1) for k in p.representative_point().coords[0]])
        if rim.sum()>60: v['wall']=hexa(np.median(s[rim,3:6],0)); v['n']=int(rim.sum())
        if in_.sum()>15: v['roof']=hexa(np.median(s[in_&(z>top-2),3:6],0))
        C.append(v)
json.dump(C,open(HERE+'/colours.json','w'),separators=(',',':')); print('colours',len(C),'with walls',sum('wall' in c for c in C))
# ---- lawns: parks on the map, without their paths, roads, houses and water
paths=unary_union([line(s).buffer({'footway':1.4,'path':1.2,'cycleway':1.6,'steps':1.6,'pedestrian':3}.get(s['class'],4.5)) for s in roads if s['name']!='CityLink'])
L=unary_union([here(l['g']).buffer(0) for l in load('land_use') if l['class'] in('park','garden','grass','recreation_ground','village_green','flowerbed') and l['g']['type'] in('Polygon','MultiPolygon')]).difference(paths).difference(unary_union([b.buffer(.3) for b in near_])).difference(river.buffer(.5)).difference(deck).intersection(box(-R0,-R0,R0,R0)); rings=lambda g:[[[round(x,1),round(y,1)] for x,y,*_ in r.coords] for r in (g.exterior,*g.interiors)]
import cv2      # And whatever else is green from above on the open side of the line, such as the banks of the river
r_,g_,b_=[gf(tint[...,k]*(tint.sum(-1)>0),1.5) for k in range(3)]; green=(g_>r_)&(g_>b_*1.12)&open_&~wet; green=cv2.morphologyEx(cv2.morphologyEx(green.astype('u1'),cv2.MORPH_OPEN,np.ones((5,5))),cv2.MORPH_CLOSE,np.ones((5,5))); more=[]
c_,h_=cv2.findContours(green,cv2.RETR_CCOMP,cv2.CHAIN_APPROX_SIMPLE)
for i,q in enumerate(c_):
    if h_[0][i][3]>=0 or len(q)<4: continue
    g=Polygon(q[:,0]-R+.5).buffer(.6)
    k=h_[0][i][2]
    while k>=0:
        if len(c_[k])>3: g=g.difference(Polygon(c_[k][:,0]-R+.5).buffer(-.6))
        k=h_[0][k][0]
    if g.area>25: more.append(g.buffer(0))
print('green from above',round(sum(g.area for g in more))); wide_=unary_union([line(s).buffer(6.5) for s in roads if s['class'] not in('service','steps','footway','path','cycleway','pedestrian')])
L=unary_union([L,unary_union(more).difference(wide_).difference(paths).difference(unary_union([b.buffer(.3) for b in near_])).difference(river.buffer(.5)).difference(deck).intersection(box(-R0,-R0,R0,R0))]).buffer(.4).buffer(-.4)
json.dump([rings(g) for g in (k.simplify(.4) for k in getattr(L,'geoms',[L])) if g.geom_type=='Polygon' and g.area>12],open(HERE+'/lawns.json','w'),separators=(',',':'))
json.dump(dict(level=round(LEVEL,2),river=[rings(k.simplify(.6)) for k in getattr(big,'geoms',[big])]),open(HERE+'/water.json','w'),separators=(',',':'))
# ---- the real city round about: boxes for the houses further out, with their heights and the colours of their roofs
K=[]; oq=np.argsort(F[:,0]); F=F[oq]
def rect(g,z,hi,col):
    e=np.array(g.minimum_rotated_rectangle.exterior.coords); a,b=e[1]-e[0],e[2]-e[1]; m=e[:4].mean(0); f=np.sqrt(min(g.area/max(g.minimum_rotated_rectangle.area,1),1)); K.append([round(float(m[0])),round(float(m[1])),round(float(np.hypot(*a)*f),1),round(float(np.hypot(*b)*f),1),round(float(hi),1),round(float(np.arctan2(a[1],a[0])),3),hexa(col*.8),round(float(z),1)])
from shapely.geometry import MultiPoint
for g in B:
    g=g.difference(box(-R0+2,-R0+2,R0-2,R0-2)).buffer(0)
    if g.area<60: continue
    x0,y0,x1,y1=g.bounds; a_,b_=np.searchsorted(F[:,0],[x0-12,x1+12]); s=F[a_:b_]; s=s[(s[:,1]>y0-12)&(s[:,1]<y1+12)]
    if len(s)<60: continue
    m=contains_xy(g,s[:,0],s[:,1]); z=float(np.percentile(s[:,2],3)); s=s[m]
    if len(s)<25: continue
    hi=np.percentile(s[:,2],96)-z; mid=float(np.percentile(s[:,2],35)-z); dd=np.hypot((x0+x1)/2,(y0+y1)/2)
    if hi<(8 if dd<800 else 16): continue
    if hi>mid*1.5+8:
        k=s[s[:,2]-z>.6*hi]
        if mid>6: rect(g,z,mid,np.median(s[:,3:6],0))
        if len(k)>12:
            c_=np.median(k[:,:2],0); k=k[np.hypot(*(k[:,:2]-c_).T)<45]; e=MultiPoint(k[:,:2]).convex_hull
            if e.area>60: rect(e,z,hi,np.median(k[:,3:6],0))
    else: rect(g,z,max(mid,hi*.9),np.median(s[:,3:6],0))
json.dump(K,open(HERE+'/skyline.json','w'),separators=(',',':')); print(len(P),'points, ground on',round(ok.mean()*100),'% of the square,',len(K),'houses further out, highest',sorted([k[4] for k in K])[-6:])
