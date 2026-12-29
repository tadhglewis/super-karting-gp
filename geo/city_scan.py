"""A city, first step: from the laser scan (geo/ept.py) and the map (Overture, see download.py) to small files the next steps read.
python3 geo/city_scan.py <scan.npy> <folder with building.json, segment.json> <out folder>. Metres east and north of the middle."""
import sys,json,os,numpy as np
from scipy.stats import binned_statistic_2d as bs
from scipy.ndimage import distance_transform_edt as edt,gaussian_filter as gf,maximum_filter,median_filter
from shapely.geometry import Polygon,Point,box
from shapely import contains_xy
P=np.load(sys.argv[1]); IN,OUT=sys.argv[2:4]; LON,LAT=json.load(open(OUT+'/place.json'))['middle']; R=json.load(open(OUT+'/place.json')).get('reach',400)
kx,ky=np.cos(np.radians(LAT))*111320,110860; f=lambda c:((c[0]-LON)*kx,(c[1]-LAT)*ky)
def grid(q,v,r,s): n=int(2*R/r); return bs(q[:,1],q[:,0],v,s,[n,n],[[-R,R]]*2)[0]
fill=lambda a:a[tuple(edt(np.isnan(a),return_distances=False,return_indices=True))]
g=P[P[:,4]==2]; H=fill(grid(g,g[:,2],1.,'median')); H=median_filter(H,5); H=gf(H,2.0); MORE={}
if os.path.exists(OUT+'/scan.npz'): z=np.load(OUT+'/scan.npz'); H=z['deck'].astype(float); MORE=dict(bare=z['bare'],level=z['level'])      # Worked out before, with bridges: the road over them, and what lies below
np.savez_compressed(OUT+'/ground.npz',h=np.round(H,2).astype('f4'),**MORE)
top=grid(P[P[:,4]!=7],P[P[:,4]!=7][:,2],1.,'max'); top=np.nan_to_num(top,nan=0)-H; np.savez_compressed(OUT+'/tops.npz',h=np.round(np.clip(top,0,99),1).astype('f2'))
hp=P[(P[:,4]!=2)&(P[:,4]!=7)&(abs(P[:,0])<R)&(abs(P[:,1])<R)]; hp=hp.astype('f8'); hp[:,2]-=H[((hp[:,1]+R)).astype(int).clip(0,2*R-1),((hp[:,0]+R)).astype(int).clip(0,2*R-1)]
order=np.argsort(hp[:,0]); hp=hp[order]
out=[]; roofs=np.zeros((2*R,2*R),bool); yy,xx=np.mgrid[-R:R,-R:R]+.5
for b in json.load(open(IN+'/building.json')):
    for c in ([b['g']['coordinates']] if b['g']['type']=='Polygon' else b['g']['coordinates']):
        q=Polygon([f(p) for p in c[0]]).buffer(0)
        if q.geom_type!='Polygon' or q.area<15: continue
        if R!=400: q=max(getattr(z:=q.intersection(box(2-R,2-R,R-2,R-2)),'geoms',[z]),key=lambda g:g.area)      # Long houses are cut off at the edge
        if q.geom_type!='Polygon' or q.area<15: continue
        x0,y0,x1,y1=q.bounds
        if max(abs(v) for v in q.bounds)>R-1.9: continue
        a,e=np.searchsorted(hp[:,0],[x0,x1]); s=hp[a:e]; s=s[(s[:,1]>y0)&(s[:,1]<y1)]; s=s[contains_xy(q.buffer(-.6),s[:,0],s[:,1])]; s=s[s[:,2]>1.5]
        if len(s)<8: continue
        eave,ridge=np.percentile(s[:,2],[25,92]); q=q.simplify(.35); j0,j1,i0,i1=int(y0+R)-1,int(y1+R)+2,int(x0+R)-1,int(x1+R)+2; roofs[j0:j1,i0:i1]|=contains_xy(q.buffer(1.),xx[j0:j1,i0:i1],yy[j0:j1,i0:i1])
        out.append(dict(p=[[round(v,2) for v in p] for p in list(q.exterior.coords)[:-1]],eave=round(float(eave),1),ridge=round(float(ridge),1),most=round(float(s[:,2].max()),1),name=b.get('name')))
PL=json.load(open(OUT+'/place.json'))
if PL.get('setback'):      # Tall houses: `eave` is the height of the roof right behind the front on the lap's streets, and whatever stands well above that is a house of its own on top
    from shapely.geometry import LineString
    from shapely.ops import unary_union
    L=LineString(PL['route']+PL['route'][:1]); T=np.nan_to_num(grid(P[P[:,4]!=7],P[P[:,4]!=7][:,2],1.,'max'))-H; T=median_filter(T,3); more=[]
    for b in out:
        q=Polygon(b['p']).buffer(0); x0,y0,x1,y1=q.bounds
        if b['most']<22: continue
        gx,gy=np.meshgrid(np.arange(int(x0),x1+1)+.5,np.arange(int(y0),y1+1)+.5); ok=contains_xy(q.buffer(-1.5),gx,gy); xs,ys=gx[ok],gy[ok]
        if len(xs)<20: continue
        h=T[(ys+R).astype(int).clip(0,2*R-1),(xs+R).astype(int).clip(0,2*R-1)]; d=np.array([L.distance(Point(u)) for u in zip(xs,ys)]); d0=L.distance(q)
        near=d<d0+8 if d0<40 else np.ones(len(h),bool); f0=float(np.median(h[near&(h>3)])) if (near&(h>3)).sum()>10 else float(np.median(h)); b['was']=b['eave']; b['eave']=round(f0,1); b['ridge']=round(max(f0,min(b['ridge'],f0+3)),1)
        up=h>f0+max(9,.15*f0)
        while up.sum()>60:
            lv=float(np.median(h[up])); m=up&(h>lv-max(8,.12*lv)); g=unary_union([box(x-.51,y-.51,x+.51,y+.51) for x,y in zip(xs[m],ys[m])]).buffer(1.6,join_style=2).buffer(-3.1,join_style=2).buffer(1.5,join_style=2)
            for w in getattr(g,'geoms',[g]):
                if w.geom_type!='Polygon' or w.area<70: continue
                r=w.minimum_rotated_rectangle; w=r if w.area>.72*r.area else Polygon(w.exterior).simplify(1.6); w=w.intersection(q.buffer(-.4)); 
                if w.geom_type!='Polygon': continue
                more.append(dict(p=[[round(v,2) for v in c] for c in list(w.simplify(.3).exterior.coords)[:-1]],eave=round(lv,1),ridge=round(lv,1),most=round(float(h[m].max()),1),name=None,on=b['name'] or '?'))
            up=up&(h>lv+max(9,.12*lv))
    out+=more; print(len(more),'towers on top')
json.dump(out,open(OUT+'/buildings.json','w'),separators=(',',':'))
# Trees: high points that let some light through and are no roof
veg=np.where(roofs,0,top); s=gf(np.minimum(veg,25),1.); pk=(s==maximum_filter(s,7))&(s>3.0)&(s<24); pk&=gf((veg>2).astype(float),1.2)>PL.get('lone',0); j,i=np.nonzero(pk); json.dump([[int(i_-R),int(j_-R),round(float(s[j_,i_]*1.15),1)] for j_,i_ in zip(j,i)],open(OUT+'/trees.json','w'),separators=(',',':'))
names=set(json.load(open(OUT+'/place.json'))['streets']); st=[]
for q in json.load(open(IN+'/segment.json')):
    if q['g']['type']!='LineString': continue
    p=[f(c) for c in q['g']['coordinates']]
    if q['subtype']=='road' and any(max(abs(a),abs(b))<R for a,b in p): st.append(dict(name=q['name'],kind=q['class'],p=[[round(float(v),1) for v in a] for a in p]))
json.dump(st,open(OUT+'/streets.json','w'),separators=(',',':')); print(len(out),'buildings',len(json.load(open(OUT+'/trees.json'))),'trees',len(st),'streets')
for b in out:
    if b['name'] or b['most']>25: print(b['name'],b['p'][0],b['eave'],b['ridge'],b['most'],len(b['p']))
