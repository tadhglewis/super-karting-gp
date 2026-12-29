"""What the ground is at a kart circuit, from the laser scan alone: tarmac gives little light back, a pond none at all.
python3 geo/kinds.py <scan.npy> <geo/place>, after geo/city_scan.py. Writes kinds.png, half a metre a pixel, north up: 0 grass, 2 tarmac, 4 bare earth, 5 water; and ponds.json, their shores and how high they stand."""
import sys,json,numpy as np,cv2
from scipy.stats import binned_statistic_2d as bs
from scipy.ndimage import gaussian_filter as gf,label,binary_fill_holes
from shapely.geometry import Polygon
P=np.load(sys.argv[1]); IN=sys.argv[2]; W=json.load(open(IN+'/place.json')); R=W['reach']; r=.5; n=int(2*R/r); K=W.get('kinds',{})
g=P[(P[:,4]==2)&(abs(P[:,0])<R)&(abs(P[:,1])<R)].astype('f8')
for lo,hi in zip(*(lambda q:(q[:-1],q[1:]))([-R,*K.get('seams',[]),R])):      # The strips of the flight are not equally bright: the grass of each is 1
    m=(g[:,0]>=lo)&(g[:,0]<hi); g[m,3]/=np.percentile(g[m,3],K.get('grass',70))
s,c=[bs(g[:,1],g[:,0],g[:,3],k,[n,n],[[-R,R]]*2)[0] for k in ('sum','count')]; s=np.nan_to_num(s); soft=lambda a,k:gf(a.astype('f8'),k)
light=soft(s,2.2)/np.maximum(soft(c,2.2),1e-3); some=soft(c,2.5)
tar=(light<K.get('dark',.82)); wet=light<K.get('wet',.38); tar=cv2.morphologyEx(tar.astype('u1'),cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(5,5))); tar=cv2.morphologyEx(tar,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(7,7)))
if K.get('woods'): q=np.load(IN+'/tops.npz')['h']; q=cv2.resize((soft(q>3.5,3.)>K['woods']).astype('u1'),(n,n),interpolation=cv2.INTER_NEAREST); tar[q>0]=0      # Under trees the ground looks dark too
lab,k=label(tar); big=np.bincount(lab.ravel()); tar=(big[lab]>K.get('least',500)*4)&(lab>0); hole,k=label(~tar); big=np.bincount(hole.ravel()); tar|=(big[hole]<60*4)
out=np.where(tar,2,0).astype('u1')
houses=np.zeros((n,n),'u1'); px=lambda q:((np.asarray(q,float)+R)/r*16-8).round().astype('i4').reshape(-1,1,2)
for b in json.load(open(IN+'/buildings.json')): cv2.fillPoly(houses,[px(b['p'])],1,shift=4)
none=((some<.012)|wet)&(cv2.dilate(houses,np.ones((9,9)))==0); none=cv2.morphologyEx(none.astype('u1'),cv2.MORPH_OPEN,np.ones((9,9),'u1')); lab,k=label(none); H=np.load(IN+'/ground.npz')['h']; ponds=[]
for i in range(1,k+1):
    m=lab==i
    if m.sum()*r*r<K.get('pond',900): continue
    m=binary_fill_holes(m); m=cv2.dilate(m.astype('u1'),np.ones((5,5),'u1')); rim=cv2.dilate(m,np.ones((9,9),'u1'))-m; j,x=np.nonzero(rim); lev=float(np.percentile(H[(j*r).astype(int).clip(0,2*R-1),(x*r).astype(int).clip(0,2*R-1)],15)); out[m>0]=5
    q=max(cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)[0],key=cv2.contourArea)[:,0]*r-R+r/2; q=Polygon(q).simplify(.8); ponds.append(dict(p=[[round(float(v),1) for v in c] for c in list(q.exterior.coords)[:-1]],level=round(lev,2)))
shore=(out==2)&(cv2.dilate((out==5).astype('u1'),np.ones((13,13),'u1'))>0); out[shore&(cv2.erode((out==2).astype('u1'),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(9,9)))==0)]=0      # Mud, not a path
json.dump(ponds,open(IN+'/ponds.json','w'),separators=(',',':')); cv2.imwrite(IN+'/kinds.png',out[::-1]); print('tarmac m2',int((out==2).sum()*r*r),'ponds',[(len(q['p']),q['level'],round(Polygon(q['p']).area)) for q in ponds])
if len(sys.argv)>3: cv2.imwrite(sys.argv[3],np.array([[60,140,80],[0,0,0],[90,90,90],[0,0,0],[60,100,140],[200,120,40]],'u1')[out][::-1])
if 'paddock' in W:      # Cars, vans and trailers that stood there on the day of the flight: x, y, long, wide, high, which way
    a,b,c,d=W['paddock']; t=np.load(IN+'/tops.npz')['h'].astype('f4'); S=np.zeros((2*R,2*R),'u1')
    for q in json.load(open(IN+'/buildings.json')): cv2.fillPoly(S,[(np.array(q['p'])+R).round().astype('i4')],1)
    m=((t>1.1)&(t<4.8)&(cv2.dilate(S,np.ones((5,5),'u1'))==0)).astype('u1'); yy,xx=np.mgrid[-R:R,-R:R]; m&=((xx>a)&(xx<c)&(yy>b)&(yy<d)).astype('u1'); k,l,st,_=cv2.connectedComponentsWithStats(m,connectivity=4); car=[]
    for i in range(1,k):
        j,x=np.nonzero(l==i)
        if len(j)<6: continue
        (cx,cy),(u,v),g_=cv2.minAreaRect(np.stack([x,j],1).astype('f4')); u,v,g_=(u,v,g_) if u>=v else (v,u,g_+90); car.append([round(cx-R+.5,1),round(cy-R+.5,1),round(u+1,1),round(v+1,1),round(float(np.percentile(t[l==i],80)),1),round(g_)])
    json.dump(car,open(IN+'/parked.json','w'),separators=(',',':')); print('parked',len(car))
