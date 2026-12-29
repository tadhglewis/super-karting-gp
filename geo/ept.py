# Metres north are true ones (110860 to a degree, as the map steps use), not those of a globe, which are 0.4% too long
# ept.py name url lon lat halfsize(m) : downloads EPT laz tiles over a box, saves npz (x,y local metres, z, i, class, returns)
import sys,json,urllib.request,io,numpy as np,laspy,math
from pyproj import Transformer
from concurrent.futures import ThreadPoolExecutor
name,url,lon,lat,h=sys.argv[1],sys.argv[2],*map(float,sys.argv[3:6]); base=url.rsplit('/',1)[0]
get=lambda p:urllib.request.urlopen(base+'/'+p,timeout=60).read()
m=json.loads(get('ept.json')); srs=m['srs']; print(srs.get('horizontal'),m['span'],m['dataType'],[ (s['name'],s.get('scale')) for s in m['schema']][:4])
b=m['bounds']; cx,cy=Transformer.from_crs(4326,3857,always_xy=True).transform(lon,lat); k=1/math.cos(math.radians(lat)); H=h*k
q=(cx-H,cy-H,cx+H,cy+H); keys={}
def box(D,X,Y,Z):
    s=(b[3]-b[0])/2**D; return b[0]+X*s,b[1]+Y*s,b[0]+(X+1)*s,b[1]+(Y+1)*s
hit=lambda a:a[0]<q[2] and a[2]>q[0] and a[1]<q[3] and a[3]>q[1]
def walk(k0):
    d=json.loads(get(f'ept-hierarchy/{k0}.json')); sub=[]
    for k1,n in d.items():
        if not hit(box(*map(int,k1.split('-')))): continue
        if n==-1: sub.append(k1)
        elif n>0: keys[k1]=n
    for s in sub:
        if s!=k0: walk(s)
walk('0-0-0-0'); print(len(keys),'tiles',sum(keys.values()),'points')
def one(k1):
    for t in range(3):
        try: L=laspy.read(io.BytesIO(get(f'ept-data/{k1}.laz'))); break
        except Exception as e: err=e
    else: raise err
    x,y=np.array(L.x),np.array(L.y); o=(x>q[0])&(x<q[2])&(y>q[1])&(y<q[3])
    return np.stack([(x[o]-cx)/k,(y[o]-cy)/k*110860/111319.5,np.array(L.z)[o],np.array(L.intensity)[o],np.array(L.classification)[o],np.array(L.return_number)[o],np.array(L.number_of_returns)[o]],1).astype('f4')
with ThreadPoolExecutor(16) as e: P=np.concatenate(list(e.map(one,keys)))
np.save(name+'.npy',P); print(P.shape,P.min(0),P.max(0))
from scipy.stats import binned_statistic_2d as bs
g=P[(P[:,4]==2)]; n=int(2*h/0.5)
from PIL import Image
im=bs(g[:,1],g[:,0],g[:,3],'mean',[n,n],[[-h,h]]*2)[0][::-1]
lo,hi=np.nanpercentile(im,[2,98]); Image.fromarray(np.nan_to_num(np.clip((im-lo)/(hi-lo)*255,0,255)).astype('u1')).save(name+'_int.png')
