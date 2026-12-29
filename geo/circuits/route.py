# route.py <id>: rounds our corner points into a lap, measures it and the room between buildings, draws it. Writes <id>_route.json
import json,sys,numpy as np
from shapely.geometry import LineString,Polygon,Point,shape
from shapely.strtree import STRtree
from PIL import Image,ImageDraw,ImageFont
R=dict(
 savannah=dict(o=(-81.0915,32.0755),rad=9,start=(-150,158),p=[(-222,180),(93,82),(-10,-249),(-52,-236),(-73,-303),(-206,-261),(-185,-195),(-223,-183),(-166,-2),(-111,-19),(-90,48),(-248,97)]),
 chicago=dict(o=(-87.6225,41.88),rad=10,start=(-160,-100),p=[(-152,-333),(-166,235),(-306,231),(-301,-52),(-433,-58),(-431,-198),(-298,-193),(-296,-335)]))
k=sys.argv[1]; r=R[k]; lo,la=r['o']; kx=np.cos(np.radians(la))*111320; ky=110900; V=np.array(r['p'],float)
P=[]
for i,v in enumerate(V):
    a=V[i-1]-v; b=V[(i+1)%len(V)]-v; la_,lb=np.hypot(*a),np.hypot(*b); a/=la_; b/=lb; th=np.arccos(np.clip(a@b,-1,1)); t=min(r['rad']/np.tan(th/2),la_*.45,lb*.45); q0,q1=v+a*t,v+b*t
    P+= [q0*(1-u)**2+2*v*u*(1-u)+q1*u*u for u in np.linspace(0,1,12)]
L=LineString(P+[P[0]]); n=int(L.length); C=np.array([L.interpolate(i*L.length/n).coords[0] for i in range(n)])
B=[]
for x in json.load(open(k+'_building.json')):
    g=x['g']
    for q in ([g['coordinates']] if g['type']=='Polygon' else g['coordinates']): B.append(Polygon([((p[0]-lo)*kx,(p[1]-la)*ky) for p in q[0]]))
T=STRtree(B); d=np.array([Point(c).distance(B[T.nearest(Point(c))]) for c in C])
print(k,'length',round(L.length),'corners',len(V),'bounds',C.min(0).round(),C.max(0).round(),'to nearest wall: min',d.min().round(1),'p5',np.percentile(d,5).round(1),'under 6 m at',[(int(i),*C[i].round().astype(int).tolist(),float(d[i].round(1))) for i in np.nonzero(d<6)[0][::12]])
m=C.mean(0)*0+(C.min(0)+C.max(0))/2; print('middle',m, 'lon/lat',lo+m[0]/kx,la+m[1]/ky)
json.dump(dict(origin=[lo,la],route=C.round(2).tolist(),corners=V.tolist(),length=L.length),open(k+'_route.json','w'))
S=3; x0,y0=C.min(0)-70; x1,y1=C.max(0)+70; px=lambda p:((p[0]-x0)*S,(y1-p[1])*S); im=Image.new('RGB',(int((x1-x0)*S),int((y1-y0)*S)),(236,233,226)); D=ImageDraw.Draw(im)
for x in json.load(open(k+'_land_use.json')):
    if x['subtype'] in('park','recreation','cemetery','horticulture'):
        g=x['g']
        for q in ([g['coordinates']] if g['type']=='Polygon' else g['coordinates'] if g['type']=='MultiPolygon' else []): D.polygon([px(((p[0]-lo)*kx,(p[1]-la)*ky)) for p in q[0]],fill=(190,214,170))
for b in B: D.polygon([px(p) for p in b.exterior.coords],fill=(205,198,188),outline=(170,162,150))
for x in json.load(open(k+'_segment.json')):
    if x['subclass']=='rail' or x['class'] in('subway','standard_gauge','light_rail'):
        D.line([px(((p[0]-lo)*kx,(p[1]-la)*ky)) for p in x['g']['coordinates']],fill=(150,150,170),width=2)
q=[px(c) for c in C]+[px(C[0])]; D.line(q,fill=(40,40,48),width=int(8*S),joint='curve'); D.line(q,fill=(230,60,40),width=5,joint='curve')
F=ImageFont.load_default(26); G=ImageFont.load_default(22)
for i,v in enumerate(V,0):
    p=px(v); D.ellipse([p[0]-18,p[1]-18,p[0]+18,p[1]+18],fill=(255,255,255),outline=(230,60,40),width=3); D.text(p,str(i if i else len(V)),fill=(0,0,0),font=G,anchor='mm')
p=px(r['start']); D.text((p[0],p[1]-24),'START',fill=(0,90,200),font=F,anchor='mm'); D.ellipse([p[0]-9,p[1]-9,p[0]+9,p[1]+9],fill=(0,90,200))
im.save(k+'_route.png')
