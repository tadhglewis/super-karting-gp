import sys,json,time,pyarrow.dataset as ds,pyarrow.fs as fs,pyarrow.compute as pc,math
from shapely import wkb
s=fs.S3FileSystem(anonymous=True,region='us-west-2')
rel=sorted(f.base_name for f in s.get_file_info(fs.FileSelector('overturemaps-us-west-2/release')) )[-1]; print(rel)
P=dict(savannah=(-81.0915,32.0755,900),chicago=(-87.6235,41.8800,1200),newcastle=(-85.327,39.899,3000),pitt=(-80.335,40.847,3000))
T=[('buildings','building',['height','num_floors','roof_shape','names','class']),('buildings','building_part',['height','min_height','roof_shape']),('transportation','segment',['class','subclass','names','road_surface','width_rules']),('base','land_use',['subtype','class','names']),('base','water',['subtype','names']),('base','infrastructure',['subtype','class','names'])]
for th,ty,cols in T:
    t0=time.time(); D=ds.dataset(f'overturemaps-us-west-2/release/{rel}/theme={th}/type={ty}/',filesystem=s,format='parquet')
    cols=[c for c in cols if c in D.schema.names]; F=None
    for k,(lo,la,h) in P.items():
        dy=h/111000; dx=dy/math.cos(math.radians(la)); b=pc.field('bbox')
        f=(pc.field('bbox','xmin')<lo+dx)&(pc.field('bbox','xmax')>lo-dx)&(pc.field('bbox','ymin')<la+dy)&(pc.field('bbox','ymax')>la-dy); F=f if F is None else F|f
    R=D.to_table(columns=['id','geometry']+cols,filter=F).to_pylist(); out={k:[] for k in P}
    for r in R:
        g=wkb.loads(r.pop('geometry')); c=g.centroid; k=min(P,key=lambda k:abs(P[k][0]-c.x)+abs(P[k][1]-c.y)); n=r.pop('names',None); r['name']=(n or {}).get('primary'); r['g']=g.__geo_interface__; out[k].append(r)
    for k in P: json.dump(out[k],open(f'{k}_{ty}.json','w'),default=str)
    print(ty,{k:len(v) for k,v in out.items()},round(time.time()-t0),flush=True)
