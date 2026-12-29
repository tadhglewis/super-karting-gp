# polyhaven.py <folder> tex:name:1k … model:name:1k … hdri:name:2k : fetches CC0 files from Poly Haven
import json,sys,os,urllib.request
from concurrent.futures import ThreadPoolExecutor
def get(u): return urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'asset-fetch'}),timeout=60).read()
def save(u,p):
    if os.path.exists(p): return
    os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(get(u))
def job(a):
    kind,name,res=a.split(':'); f=json.loads(get(f'https://api.polyhaven.com/files/{name}')); d=f'{sys.argv[1]}/{name}'
    if kind=='tex':
        for m,o in (('Diffuse','d'),('nor_gl','n'),('Rough','r'),('Displacement','h')):
            if m in f: save(f[m][res]['jpg' if 'jpg' in f[m][res] else 'png']['url'],f'{d}/{o}.jpg')
    elif kind=='model':
        g=f['gltf'][res]['gltf']; save(g['url'],f'{d}/{name}.gltf')
        for p,i in g['include'].items(): save(i['url'],f'{d}/{p}')
    else: save(f['hdri'][res]['hdr']['url'],f'{sys.argv[1]}/{name}_{res}.hdr')
    return a
with ThreadPoolExecutor(8) as e:
    for r in e.map(lambda a:job(a),sys.argv[2:]): print('ok',r)
