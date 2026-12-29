"""The pieces of the moving cover, in order. python3 plan.py <out> <godot folder at 6c06ea3> <godot folder of main> <ffmpeg> '[1920,1080]' <level> <every nth picture> <samples>"""
import json,os,sys
HERE=os.path.dirname(os.path.abspath(__file__))
R=lambda **k:k
OUT,OLD,NEW,FF=sys.argv[1:5]; size=json.loads(sys.argv[5]); level,every,samples=map(int,sys.argv[6:9])
base=dict(cars=11,laps=3,level=2,livery=1,style=1,number=40)
def seat(track,sky,hour,seed,t,secs,**k): return dict(game=NEW,seed=seed,opt=dict(base,track=track,sky=sky,hour=hour),clip=dict(kind='seat',t=t,secs=secs,**k))
P=[('0open',dict(game=OLD,seed=8,opt=dict(cars=11,laps=3,level=2,camera=1,livery=11,style=0,number=20),clip=dict(kind='open',t=7.2,secs=4.5,who=1,eye=[2.7,.55,3.9],at=[-.32,.4,-2],fov=39,hold=1.2,swing=2.3,dive=1.4,move=3.0))),
('1nola_night',seat('new_orleans',0,4,4,12.6,.45)),
('2moo_rain',seat('mooresville',2,0,3,5.0,.45)),
('3sav_morn',seat('savannah',0,1,5,14.6,.45)),
('4moo_fire',seat('mooresville',0,4,7,5.9,.55,bang=[[.08,1.0],[.2,.8],[.35,.9]])),
('5nola_sun',seat('new_orleans',0,3,6,5.6,.45)),
('6sav_rain',seat('savannah',2,4,7,17.0,.45)),
('7moo_sun',(lambda d:(d['clip'].update(kind='out'),d)[1])(seat('mooresville',0,3,8,18.0,2.3,out=1.35,burst=1.12,tyre=1,eye=[2.05,.5,2.7],at=[-.1,.36,-.6],fov=44,hold=0,swing=2.3,dive=1.4,move=3.0)))]
if os.path.exists(HERE+'/moments.json'):      # {piece: seconds}, where this machine's race needs another moment
    for n,t in json.load(open(HERE+'/moments.json')).items(): dict(P)[n]['clip']['t']=t
if os.path.exists(HERE+'/backfire.json'): e=json.load(open(HERE+'/backfire.json')); f=dict(P)['4moo_fire']; f['seed']=e['seed']; f['clip']['t']=e['t']-.1
if os.path.exists(HERE+'/ending.json'): e=json.load(open(HERE+'/ending.json')); P[-1][1]['seed']=e['seed']; P[-1][1]['clip']['t']=e['t']
os.makedirs(OUT,exist_ok=True)
for i,(n,p) in enumerate(P):
    p.update(out=f'{OUT}/{n}',size=size,level=level,samples=samples,shutter=.011,ffmpeg=FF); p['clip']['every']=every
    if n=='0open': p['blur']=[1.2,2.6]
    else: p['blur']=[-2,-1]
    json.dump(p,open(f'{OUT}/{n}.json','w'))
