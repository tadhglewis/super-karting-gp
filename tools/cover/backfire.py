"""Finds a moment at night where the kart just ahead brakes hard, close and in clear view, for the backfire: python3 backfire.py <godot> <godot folder of the game> <scratch folder> [seeds, 1-12]
Writes backfire.json beside this file. Look for it on the machine that draws."""
import json,os,re,subprocess,sys
from concurrent.futures import ThreadPoolExecutor
HERE=os.path.dirname(os.path.abspath(__file__)); G,D,W=sys.argv[1:4]; a,b=map(int,(sys.argv[4] if len(sys.argv)>4 else '1-12').split('-')); os.makedirs(W,exist_ok=True)
subprocess.run(['cp',HERE+'/scout.gd',D+'/test/'],check=True)
def race(s):
    f=f'{W}/b{s}.json'; json.dump(dict(seed=s,until=32,opt=dict(cars=11,laps=3,level=2,camera=0,livery=1,style=1,number=40,track='mooresville',sky=0,hour=4)),open(f,'w'))
    out=subprocess.run(['nice',G,'--headless','--path',D,'--fixed-fps','60','--audio-driver','Dummy','-s','test/scout.gd','--',f],capture_output=True,text=True,timeout=300).stdout; R=[]
    for l in out.splitlines():
        m=re.match(r'D (\S+) s(\S+) lat(\S+) v(\S+) a(\S+) g(\S+) rain(\S+) p(\d+) ?(.*)',l)
        if m: R.append((float(m[1]),float(m[2]),float(m[4]),[tuple(map(float,x.split('/'))) for x in m[9].split()]))
    best=[]
    for i in range(30,len(R)-5):
        ok=[]
        for q in R[i:i+5]:
            z=[n for n in q[3] if n[0]>1.5]; n=min(z,key=lambda n:n[0]**2+n[1]**2) if z else None
            ok.append(n if n and 2.3<n[0]<4.6 and .3<n[1]<2.0 and not any(-1.5<d<1.6 and abs(x)<3 for d,x,_ in q[3]) else None)
        if None in ok or R[i][2]<55: continue
        braking=sum(n[2]>.2 for n in ok[:4])
        if braking<2: continue
        best.append((braking-abs(ok[1][0]-2.9)*.5-abs(ok[1][1]-1.5)*.8+R[i][2]/60,s,round(R[i][0],2),R[i][1],R[i][2],ok[1]))
    return best
with ThreadPoolExecutor(4) as pool: all_=sorted((x for r in pool.map(race,range(a,b+1)) for x in r),reverse=True)
for x in all_[:12]: print('score %.1f seed %d t %.2f at %.0f m, %.0f km/h, kart ahead %s'%x)
if all_: json.dump(dict(seed=all_[0][1],t=all_[0][2]),open(HERE+'/backfire.json','w'))
