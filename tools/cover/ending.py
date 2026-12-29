"""Finds a moment for the ending with nobody between the camera and the kart: python3 ending.py <godot> <godot folder of the game> <scratch folder> [seeds, 8-31]
A race goes another way on another kind of processor, so look for it on the machine that draws. Writes ending.json beside this file."""
import json,os,re,subprocess,sys
from concurrent.futures import ThreadPoolExecutor
HERE=os.path.dirname(os.path.abspath(__file__)); G,D,W=sys.argv[1:4]; a,b=map(int,(sys.argv[4] if len(sys.argv)>4 else '8-31').split('-')); os.makedirs(W,exist_ok=True)
subprocess.run(['cp',HERE+'/scout.gd',D+'/test/'],check=True)
def race(s):
    f=f'{W}/{s}.json'; json.dump(dict(seed=s,until=48,opt=dict(cars=11,laps=3,level=2,camera=0,livery=1,style=1,number=40,track='mooresville',sky=0,hour=3)),open(f,'w'))
    out=subprocess.run(['nice',G,'--headless','--path',D,'--fixed-fps','60','--audio-driver','Dummy','-s','test/scout.gd','--',f],capture_output=True,text=True,timeout=300).stdout; R=[]
    for l in out.splitlines():
        m=re.match(r'D (\S+) s(\S+) lat(\S+) v(\S+) a(\S+) g(\S+) rain(\S+) p(\d+) ?(.*)',l)
        if m: R.append((float(m[1]),float(m[2]),float(m[4]),float(m[5]),int(m[8]),[tuple(map(float,x.split('/'))) for x in m[9].split()]))
    best=[]
    for i in range(30,len(R)-24):
        w=R[i:i+24]
        if min(x[2] for x in w[:12])<84 or min(x[2] for x in w)<65 or max(abs(x[3]) for x in w[:4])>.05: continue
        if any(-1<d<5 and -4.5<x<-.7 or 0<d<7 and abs(x)<2 for q in w[4:] for d,x,_ in q[5]): continue      # the camera's place, in front and to the left, and the way the kart slides
        ahead=sum(1 for d,x,_ in w[14][5] if 1<d<13)
        best.append((min(ahead,3)*.4+w[8][2]/60,s,round(w[0][0],2),w[0][2],w[-1][2],ahead))
    return best
with ThreadPoolExecutor(2) as pool: all_=sorted((x for r in pool.map(race,range(a,b+1)) for x in r),reverse=True)
for x in all_[:12]: print('score %.1f seed %d t %.2f, %.0f to %.0f km/h, %d ahead'%x)
if all_: json.dump(dict(seed=all_[0][1],t=all_[0][2]),open(HERE+'/ending.json','w'))
