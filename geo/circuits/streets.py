# junctions of named streets, in local metres
import json,sys,numpy as np
from shapely.geometry import LineString
from shapely.ops import unary_union
k,lo,la=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]); kx=np.cos(np.radians(la))*111320; ky=110900
S={}
for x in json.load(open(k+'_segment.json')):
    if x['name'] and x['class'] not in('footway','cycleway','steps','subway','standard_gauge','light_rail','path') and x['subclass']!='rail':
        S.setdefault(x['name'],[]).append(LineString([((p[0]-lo)*kx,(p[1]-la)*ky) for p in x['g']['coordinates']]))
for q in sys.argv[4:]:
    a,b=q.split('/'); A=unary_union([l for n,v in S.items() if a in n for l in v]); B=unary_union([l for n,v in S.items() if b in n for l in v])
    i=A.intersection(B); pts=[(round(g.centroid.x),round(g.centroid.y)) for g in getattr(i,'geoms',[i]) if not g.is_empty]
    print(q,sorted(set(p for p in pts if max(map(abs,p))<480)))
