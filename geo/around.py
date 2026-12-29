# around.py <buildings.json> : footprints of the real buildings near the track, from Overture Maps (built on OpenStreetMap, ODbL), as rectangles in metres. Writes geo/around.json
import json,sys,numpy as np
from shapely.geometry import Polygon
LON,LAT=-80.7912,35.6408; k=np.cos(np.radians(LAT))*111320; out=[]
for x in json.load(open(sys.argv[1])):
    g=x['g']; r=g['coordinates'][0] if g['type']=='Polygon' else g['coordinates'][0][0]; p=[((a-LON)*k,(b-LAT)*110950) for a,b in r]; q=Polygon(p); m=list(q.minimum_rotated_rectangle.exterior.coords)[:4]; c=np.mean(m,0)
    if q.area<40 or np.hypot(*(c-[-70,60]))>640: continue
    out.append(dict(p=[[round(float(v),1) for v in a] for a in m],h=round(float(x['h'] or (6 if q.area>1500 else 3.6)),1),area=round(q.area)))
json.dump(out,open('geo/around.json','w')); print(len(out))
