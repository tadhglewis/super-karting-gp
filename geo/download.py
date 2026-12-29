"""Buildings, streets and parks of a place from Overture Maps, into the folder you are in. python3 geo/download.py <west> <south> <east> <north>"""
import pyarrow.dataset as ds, pyarrow.fs as fs, pyarrow.compute as pc, json, sys
from shapely import from_wkb
from shapely.geometry import mapping
s=fs.S3FileSystem(anonymous=True,region='us-west-2',connect_timeout=30)
B=tuple(map(float,sys.argv[1:5])) if len(sys.argv)>4 else (-90.0690,29.9540,-90.0590,29.9620)      # west south east north
for th,ty,cols in (('buildings','building',['geometry','height','num_floors','roof_shape','facade_color','class','names']),('transportation','segment',['geometry','names','class','subtype','width_rules']),('base','land_use',['geometry','names','class','subtype'])):
    d=ds.dataset(f'overturemaps-us-west-2/release/2026-12-16.0/theme={th}/type={ty}/',filesystem=s,format='parquet')
    f=(pc.field('bbox','xmin')<B[2])&(pc.field('bbox','xmax')>B[0])&(pc.field('bbox','ymin')<B[3])&(pc.field('bbox','ymax')>B[1])
    cols=[c for c in cols if c in d.schema.names]
    t=d.to_table(columns=cols,filter=f).to_pylist(); out=[]
    for r in t:
        g=from_wkb(r.pop('geometry')); n=r.pop('names',None); r['name']=(n or {}).get('primary'); r['g']=mapping(g); out.append(r)
    json.dump(out,open(ty+'.json','w'),default=str); print(ty,len(out))
