"""The buildings and squares of Savannah everybody knows, built by hand: places and heights from the map and the scan, shapes from looking at photos. tools/city.py runs this with its own names in reach; the shapes come from tools/stone.py. Metres east, north, and up."""
from stone import *
import shapely
from shapely import box as B4
def home(p): k=kit('home',p); k.fine=near_kit('home',p); return k
def pen(a,b): a,b=np.array(a,float),np.array(b,float); w=float(np.hypot(*(b-a))); d=(b-a)/w; return Pen(home((a+b)/2),a,d,np.array([d[1],-d[0]])),w      # a is on the left for who stands in front of it
WHITE=(.68,.665,.62); TAN=(.42,.33,.225); VERD=(.115,.20,.175); SLATE=(.15,.16,.165); DK=(.018,.018,.02); BRONZE=(.075,.10,.085); GREEN=(.045,.15,.12)
def around(p,least=.6): e=np.array(p.simplify(least).exterior.coords)[:-1]; e=e if Polygon(e).exterior.is_ccw else e[::-1]; return [(a,b) for a,b in zip(e,np.roll(e,-1,0)) if np.hypot(*(b-a))>.4]
# ---- The cathedral: white walls, brown edges, two spires with green tips
D=np.array([96.5,-174.7])-np.array([104.4,-149.4]); D/=np.hypot(*D); O=np.array([D[1],-D[0]]); A0=np.array([104.4,-149.4]); at=lambda u,z:A0+D*u+O*z; Y=float(land(97,-160))-.1
def light(p,x,y,w,h,z=0,frame=.28,mull=1,own=.3):
    o=lancet(x,y,w,h); slab(p,lancet(x,y-.2,w+2*frame,h+.2).difference(o),z-.05,z+.16,TAN,'trim'); glass(p,o,z+.03,0,own,(0,0),DK,0)
    for i in range(mull): q=x-w/2+w*(i+1)/(mull+1); slab(p,B4(q-.09,y,q+.09,y+h+w).intersection(o),z,z+.12,WHITE,'stucco')
def gablet(p,x,y,w,h,z0,z1,col=WHITE,edge=.28):
    g=Polygon([(x-w/2,y),(x+w/2,y),(x,y+h)]); slab(p,g,z0,z1,col,'stucco'); slab(p,g.difference(shapely.affinity.translate(shapely.affinity.scale(g,1-2.2*edge/w,1-2.2*edge/w,origin=(x,y)),0,-.02)),z1,z1+.13,TAN,'trim')
def butt(p,x,w,y,steps):
    """A buttress that gets thinner with every step, with a small brown gable on each."""
    y0=y
    for (h,z),nx in zip(steps,[*steps[1:],(0,.05)]): p.box(x-w/2,x+w/2,y0,h,0,z,WHITE,'stucco','lr'); p.quad([p.at(x-w/2-.08,z+.08,h-.05),p.at(x+w/2+.08,z+.08,h-.05),p.at(x+w/2+.08,nx[1],h+(z-nx[1])*1.4+.3),p.at(x-w/2-.08,nx[1],h+(z-nx[1])*1.4+.3)],TAN,'trim'); y0=h
def pin(k,c,y,r,h,col=WHITE,t=0.): lathe(k,c,[(r,y),(r,y+h*.42)],4,col,'stucco',t,False); lathe(k,c,[(r*1.3,y+h*.42),(r*1.3,y+h*.47),(.03,y+h)],4,TAN,'trim',t,False)
TURN=np.arctan2(D[1],D[0])+np.pi/4
def portal(p,x,w,h,out):
    o=lancet(x,Y,w,h); g=Polygon([(x-w*.98,Y-.5),(x+w*.98,Y-.5),(x+w*.98,Y+h+.5),(x,Y+h+w*1.75),(x-w*.98,Y+h+.5)]); slab(p,g.difference(o),0,out,WHITE,'stucco'); e=Polygon([(x-w*1.05,Y+h+.4),(x,Y+h+w*1.86),(x+w*1.05,Y+h+.4),(x+w*.90,Y+h+.4),(x,Y+h+w*1.58),(x-w*.90,Y+h+.4)]); slab(p,e,out,out+.2,TAN,'trim'); slab(p,lancet(x,Y,w+.7,h).difference(o),out-.02,out+.12,TAN,'trim'); flat(p,o,.05,(.06,.030,.018),'door')
    [pin(p.k,np.array(p.at(x+s*w*.98,out*.6,0))[[0,2]],Y+h+.2,.42,4.6,WHITE,TURN) for s in (-1,1)]
def spire(u,w,front):
    c=at(u,-w/2+.2); k=home(c); W0=Y+35.
    for o,d in ((O,D),(-O,-D),(D,-O),(-D,O)):
        p=Pen(k,c+o*w/2-d*w/2,d,o); flat(p,B4(0,Y-1.,w,W0),0,WHITE,'stucco')
        for x in (.8,w-.8): butt(p,x,1.6,Y-1,[(Y+11.4,1.25),(Y+21.5,.9),(Y+31.,.5)])
        for y in (11.2,21.6): p.run(0,w,[(0,Y+y),(.2,Y+y+.1),(.2,Y+y+.4),(0,Y+y+.6)],TAN)
        light(p,w/2,Y+13.4,1.15,4.2,mull=0,own=.2); [light(p,w/2+j*1.25,Y+23.6,1.35,4.0,mull=1,own=.5+.2*j) for j in (-1,1)]; [gablet(p,w/2+j*1.25,Y+29.2,2.5,2.2,0,.1) for j in (-1,1)]
        gablet(p,w/2,W0-1.,w*.62,4.8,-.6,.12)
        if o is O and front: portal(p,w/2,2.5,3.6,1.0)
    for i in (-1,1):
        for j in (-1,1): v=c+(D*i+O*j)*(w/2-.55); pin(k,v,W0-2.5,.78,8.2,WHITE,TURN); [pin(k,v+(D*i*a+O*j*b)*1.0,W0-7.,.34,4.2,WHITE,TURN) for a,b in ((1,0),(0,1))]
    t8=np.arctan2(D[1],D[0])+np.pi/8; r=w*.36; lathe(k,c,[(r,W0-.5),(r,W0+8.4)],8,WHITE,'stucco',t8,False); lathe(k,c,[(r+.25,W0+8.2),(r+.25,W0+8.7),(r*.9,W0+8.9)],8,TAN,'trim',t8,False)
    for i in range(8):      # The lantern: an opening in each of its eight sides, and gables over them
        an=t8+np.pi/8+i*np.pi/4; o=np.array([np.cos(an),np.sin(an)]); d=np.array([-o[1],o[0]]); ap=r*np.cos(np.pi/8); q=Pen(k,c+o*ap-d*1.0,d,o); light(q,1.0,W0+1.6,.95,4.0,mull=0,frame=.16,own=.1*i); gablet(q,1.0,W0+7.6,2.1,2.4,-.2,.12,WHITE,.2)
    lathe(k,c,[(r*.92,W0+8.6),(r*.60,W0+16.5),(r*.58,W0+16.6)],8,(.33,.36,.345),'tile',t8,False); lathe(k,c,[(r*.70,W0+16.4),(r*.62,W0+17.2),(.07,W0+28.6)],8,VERD,'copper',t8,False); beam(k,[c[0],W0+28.3,c[1]],[c[0],W0+31.2,c[1]],.14,TAN); v=D*.7; beam(k,[(c-v)[0],W0+30.2,(c-v)[1]],[(c+v)[0],W0+30.2,(c+v)[1]],.14,TAN)
spire(4.6,8.8,True); spire(22.1,8.6,True)
p=Pen(home(at(13.3,0)),at(8.6,-1.0),D,O); w=9.6; m=w/2; G=Polygon([(0,Y-1),(w,Y-1),(w,Y+23),(m,Y+32),(0,Y+23)]); flat(p,G,0,WHITE,'stucco'); slab(p,Polygon([(0,Y+22.6),(m,Y+31.6),(w,Y+22.6),(w,Y+23.4),(m,Y+32.6),(0,Y+23.4)]),-.5,.35,TAN,'trim')
c=shapely.geometry.Point(m,Y+20.6); slab(p,c.buffer(3.05).difference(c.buffer(2.55)),0,.28,TAN,'trim'); glass(p,c.buffer(2.55),.04,0,.6,(0,0),DK,0)      # The rose window
for i in range(12): a=i*np.pi/6; q=shapely.geometry.Point(m+1.72*np.cos(a),Y+20.6+1.72*np.sin(a)); slab(p,q.buffer(.52).difference(q.buffer(.38)),.05,.2,WHITE,'stucco'); slab(p,shapely.LineString([(m+.45*np.cos(a),Y+20.6+.45*np.sin(a)),(m+1.25*np.cos(a),Y+20.6+1.25*np.sin(a))]).buffer(.07),.05,.2,WHITE,'stucco')
slab(p,c.buffer(.5).difference(c.buffer(.3)),.05,.22,WHITE,'stucco'); light(p,m,Y+26.6,.9,.6,mull=0)
for i in range(6): x=m-3.6+1.44*i; light(p,x,Y+13.4,.8,1.5,mull=0,frame=.14,own=.15*i); gablet(p,x,Y+15.9,1.35,1.3,0,.12,WHITE,.16)
p.run(0,w,[(0,Y+12.5),(.25,Y+12.6),(.25,Y+12.9),(0,Y+13.05)],TAN); portal(p,m,3.1,4.6,1.5)
FP=Polygon([(112.6,-151.9),(112.0,-153.9),(134.9,-160.9),(136.0,-157.4),(148.9,-161.3),(147.7,-165.3),(159.1,-168.8),(160.6,-171.4),(158.7,-177.4),(164.0,-179.1),(171.4,-179.3),(172.7,-175.1),(180.5,-177.5),(173.9,-198.5),(159.3,-193.9),(157.4,-191.5),(152.7,-190.3),(141.2,-186.8),(140.1,-190.6),(127.5,-186.8),(128.8,-182.5),(105.1,-175.3),(104.6,-177.2),(96.5,-174.7),(104.4,-149.4)])
for a,b in around(FP,.8):
    p,w=pen(a,b)
    if p.o@O>.8 and w>6 and a[0]<106: continue
    flat(p,B4(0,Y-1.,w,Y+15.3),0,WHITE,'stucco'); p.run(0,w,[(0,Y+14.6),(.3,Y+14.8),(.3,Y+15.3),(-.2,Y+15.5)],TAN); n=int(w/5.2)
    for i in range(n): x=w*(i+.5)/n; light(p,x,Y+4.5,1.5,5.2,mull=1,own=(i*.37)%1); butt(p,min(x+w/n/2,w-.5),.9,Y-1,[(Y+8.5,1.1),(Y+13.6,.6)])
roof_on(FP,Y+15.2,Y+15.4,kit('roof',(140,-175)),SLATE,True)
def gabled(a,b,wide,low,eave,ridge,win=True):
    """A long part of a church with a steep roof, from a to b along its middle."""
    a,b=np.array(a,float),np.array(b,float); v=(b-a)/np.hypot(*(b-a)); o=np.array([v[1],-v[0]])
    for s in (1,-1):
        p,w=pen(*((a+o*wide/2,b+o*wide/2) if s>0 else (b-o*wide/2,a-o*wide/2))); flat(p,B4(0,low,w,eave),0,WHITE,'stucco'); p.run(0,w,[(0,eave-.6),(.3,eave-.4),(.3,eave),(-.1,eave+.1)],TAN)
        for i in range(int(w/5.) if win else 0): light(p,w*(i+.5)/int(w/5.),low+2.2,1.6,eave-low-5.2,mull=1,own=(i*.31)%1)
        R=[p.at(-.2,.4,eave-.1),p.at(w+.2,.4,eave-.1),p.at(w+.2,-wide/2,ridge),p.at(-.2,-wide/2,ridge)]; L=np.hypot(wide/2,ridge-eave); N=(p.o[0],.7,p.o[1]); put(p.k,R[:3],SLATE,'tile',[(0,0),(w,0),(w,L)],N); put(p.k,[R[0],R[2],R[3]],SLATE,'tile',[(0,0),(w,L),(0,L)],N)
    for e,z in ((a,-v),(b,v)): d=np.array([-z[1],z[0]]); q=Pen(home(e),e-d*wide/2,d,z); T=Polygon([(0,low),(wide,low),(wide,eave),(wide/2,ridge+.3),(0,eave)]); flat(q,T,.02,WHITE,'stucco'); slab(q,Polygon([(-.3,eave-.3),(wide/2,ridge),(wide+.3,eave-.3),(wide+.3,eave+.4),(wide/2,ridge+.8),(-.3,eave+.4)]),-.4,.25,TAN,'trim'); light(q,wide/2,low+2.5,3.,eave-low-3.6,mull=2,own=.7)
C0=at(13.3,-1.); gabled(C0,C0-O*66,10.5,Y+15,Y+23.,Y+31.); X0=C0-O*38; gabled(X0-D*17,X0+D*17,9.5,Y+14.5,Y+22.,Y+29.5)
# ---- The Independent Presbyterian Church: grey granite, a porch on four columns, a white tower in steps
GR=(.44,.435,.41); WT=(.70,.695,.67)
A1,B1=np.array([-72.3,187.3]),np.array([-66.6,205.9]); D1=(B1-A1)/np.hypot(*(B1-A1)); O1=np.array([D1[1],-D1[0]]); Y1=float(land(-66,196))-.1; ff=Y1+1.0; EV=ff+12.2; p,w=pen(A1,B1); m=w/2
def ent(p,w,y,ends=True):      # What lies on the columns: a frieze with rosettes, blocks, and a deep cornice
    p.box(0,w,y,y+1.9,-.6,0,WT,'trim','lrd'); p.run(0,w,[(0,y+1.8),(.25,y+1.9),(.25,y+2.15),(.95,y+2.35),(1.05,y+2.8),(0,y+2.95)],WT); n=int(w/.95); [p.fine.box(w*(i+.5)/n-.2,w*(i+.5)/n+.2,y+1.98,y+2.25,.0,.75,WT,'trim','lrd') for i in range(n)]; [slab(p.fine,ring(w*(i+.5)/n,y+1.15,.12,.27,8,0,2*np.pi),0,.07,(.55,.55,.53),'trim') for i in range(0,n,2)]
for x in (1.0,m-3.3,m+3.3,w-1.0): column(p,x,-1.0,ff,EV-.1,.78,GR,14,'stone')
for x in (1.0,w-1.0): column(p,x,-5.2,ff,EV-.1,.70,GR,12,'stone')
ent(p,w,EV); T=Polygon([(-.9,EV+2.9),(w+.9,EV+2.9),(m,EV+8.0)]); flat(p,T.buffer(-.5,join_style=2),-.1,WT,'trim'); slab(p,T.difference(T.buffer(-.75,join_style=2)),-.1,.95,WT,'trim')
for i in range(9): a=np.pi*(i+.5)/9; slab(p,shapely.LineString([(m+.7*np.cos(a),EV+3.7+.7*np.sin(a)),(m+(2.2+3.2*abs(np.cos(a)))*np.cos(a),EV+3.7+1.9*np.sin(a))]).buffer(.09),-.1,.06,WT,'trim')
for i in range(6): p.box(-.6,w+.6,Y1-.4+.24*i,Y1-.16+.24*i,-1.,2.4-.36*i,(.47,.46,.43),'stone','lru')
p.up(0,w,-7.5,.6,ff,(.42,.41,.39),'stone'); p.down(0,w,-7.5,-.4,EV-.02,WT,'trim',.6)
q=Pen(p.k,p.a-p.o*7.2,p.d,p.o); g=B4(m-1.4,ff,m+1.4,ff+5.2); ws=[hole(m+s*6.7,ff+1.,2.5,6.2,True) for s in (-1,1)]; flat(q,B4(0,Y1-1,w,EV+3),0,GR,'courses'); q.box(m-4.6,m+4.6,ff,EV,0,1.3,GR,'courses','lr'); r=Pen(p.k,q.a+q.o*1.3,q.d,q.o); flat(r,g,.05,(.05,.028,.018),'door'); [r.box(m+s*1.85-.25,m+s*1.85+.25,ff,ff+5.6,0,.4,WT,'trim','lr') for s in (-1,1)]; r.box(m-2.6,m+2.6,ff+5.6,ff+6.7,0,.65,WT,'trim','lrud'); slab(r,B4(m-1.9,ff+7.2,m+1.9,ff+8.5),0,.08,WT,'trim')
for h_ in ws: glass(q,h_,.04,1,.4,(0,0),WT,.1); slab(q,h_.buffer(.3,join_style=2).difference(h_),0,.14,WT,'trim')
FP2=Polygon([A1-O1*7.2,B1-O1*7.2,(-120.2,224.4),(-125.5,207.1)]); FP2=FP2 if FP2.is_valid else FP2.convex_hull
for a,b in around(FP2):
    q,wq=pen(a,b)
    if q.o@O1>.8: continue
    flat(q,B4(0,Y1-1.,wq,EV+2.9),0,GR,'courses'); ent(q,wq,EV); n=max(1,int(wq/5.4))
    for i in range(n): h_=hole(wq*(i+.5)/n,ff+1.,2.4,6.2,True); glass(q,h_,.04,1,(i*.37)%1,(0,0),WT,.1); slab(q,h_.buffer(.3,join_style=2).difference(h_),0,.14,WT,'trim')
ax0=(A1+B1)/2+O1*.6; ax1=ax0-O1*61.; wd=w+1.6
for s in (1,-1):
    a,b=(ax0+D1*s*wd/2,ax1+D1*s*wd/2); n_=D1*s; R=[(a[0],EV+2.85,a[1]),(b[0],EV+2.85,b[1]),(ax1[0],EV+8.1,ax1[1]),(ax0[0],EV+8.1,ax0[1])]; k=home((a+b)/2); L=np.hypot(wd/2,5.2); put(k,R[:3],(.13,.20,.18),'tile',[(0,0),(61,0),(61,L)],(n_[0],1.5,n_[1])); put(k,[R[0],R[2],R[3]],(.13,.20,.18),'tile',[(0,0),(61,L),(0,L)],(n_[0],1.5,n_[1]))
c=(A1+B1)/2-O1*8.5; k=home(c); y=EV+4.; t4=np.arctan2(D1[1],D1[0])+np.pi/4
def tier(hw,h0,h1,win=None):
    for o,d in ((O1,D1),(-O1,-D1),(D1,-O1),(-D1,O1)):
        r=Pen(k,c+o*hw-d*hw,d,o); flat(r,B4(0,h0,2*hw,h1),0,WT,'boards'); r.run(0,2*hw,[(0,h1-.6),(.2,h1-.5),(.55,h1-.15),(.55,h1+.1),(-.1,h1+.15)],WT); [r.box(x-.3,x+.3,h0,h1-.6,0,.18,WT,'trim','lr') for x in (.4,2*hw-.4)]
        if win=='arch': g=hole(hw,h0+1.3,1.7,h1-h0-4.2,True); slab(r,g.buffer(.25,join_style=2).difference(g),0,.14,WT,'trim'); flat(r,g,.03,(.05,.06,.055),'boards')
        if win=='clock': clock(r,hw,(h0+h1)/2-.2,1.35,.05,WT)
    lid_=[(c+D1*i*hw+O1*j*hw) for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))]; [put(k,[(v[0],h1,v[1]) for v in (lid_[0],lid_[a],lid_[a+1])],WT,'trim',[(0,0),(1,0),(1,1)],(0,1,0)) for a in (1,2)]
tier(4.1,y,y+8.8); tier(3.4,y+8.8,y+13.4,'clock'); tier(2.9,y+13.4,y+20.6,'arch')
t8=t4-np.pi/8; lathe(k,c,[(2.7,y+20.6),(2.7,y+27.),(3.1,y+27.3),(3.1,y+27.7),(2.2,y+27.9),(2.2,y+31.6),(2.55,y+31.9),(2.55,y+32.3),(1.75,y+32.5),(.10,y+44.)],8,WT,'trim',t8,False)
for i in range(8): an=t8+np.pi/8+i*np.pi/4; o=np.array([np.cos(an),np.sin(an)]); d=np.array([-o[1],o[0]]); r=Pen(k,c+o*2.7*np.cos(np.pi/8)-d,d,o); flat(r,hole(1.,y+21.6,1.0,3.4,True),.04,(.05,.06,.055),'boards')
beam(k,[c[0],y+44,c[1]],[c[0],y+46.4,c[1]],.10,(.6,.48,.18)); blob(k,(c[0],y+44.5,c[1]),(.35,.35,.35),(.6,.48,.18))
# ---- The squares: a fountain, two monuments, brick paths
def clear_of(c,r): return drive.distance(shapely.geometry.Point(c))>r+.8
def fountain(c):
    y=float(land(*c)); k=home(c); lathe(k,c,[(4.3,y-.1),(4.3,y+.55)],28,(.26,.10,.07),'brick'); lathe(k,c,[(4.45,y+.55),(4.45,y+.68),(3.85,y+.68),(3.85,y+.35)],28,(.36,.33,.29),'stone'); lathe(k,c,[(3.86,y+.42),(.01,y+.43)],28,(.10,.16,.16),'glass')
    lathe(k,c,[(.75,y+.3),(.6,y+.8),(.26,y+1.2),(.22,y+1.9),(.55,y+2.05),(1.45,y+2.3),(1.55,y+2.42),(.3,y+2.3),(.2,y+2.6),(.17,y+3.1),(.5,y+3.2),(.95,y+3.4),(1.0,y+3.5),(.2,y+3.4),(.13,y+3.7),(.12,y+4.1),(.5,y+4.3),(.52,y+4.36),(.1,y+4.3),(.08,y+4.7),(.16,y+4.9),(.02,y+5.2)],14,GREEN,'iron')
def limb(k,a,b,r0,r1,col,n=7):
    """A round part of a figure from a to b, r0 thick at a and r1 at b, with a rounded end."""
    a,b=np.array(a,float),np.array(b,float); d=b-a; L=np.linalg.norm(d); d/=L; e=np.cross(d,[0,1,0] if abs(d[1])<.8 else [1,0,0]); e/=np.linalg.norm(e); f=np.cross(d,e); P=[(a-d*r0*.6,r0*.5),(a,r0),(b,r1),(b+d*r1*.6,r1*.5)]; V=[[c+(e*np.cos(t)+f*np.sin(t))*r for t in np.linspace(0,2*np.pi,n+1)] for c,r in P]
    for (p0,_),(p1,_),A_,B_ in zip(P[:-1],P[1:],V[:-1],V[1:]):
        for i in range(n):
            put(k,[A_[i],A_[i+1],B_[i+1]],col,'iron',[(0,0),(1,0),(1,1)],np.array([A_[i]-p0,A_[i+1]-p0,B_[i+1]-p1])); put(k,[A_[i],B_[i+1],B_[i]],col,'iron',[(0,0),(1,1),(0,1)],np.array([A_[i]-p0,B_[i+1]-p1,B_[i]-p1]))
def person_(k,c,y,h,d,col,flag):
    """A bronze figure, h metres high, that looks along d. flag: a soldier who strides over a rock with one arm at his hip and holds a flag up; else a general in a long coat and a three-cornered hat, one hand on his sword."""
    d=np.array(d,float); d/=np.hypot(*d); o=np.array([-d[1],d[0]]); P=lambda f,u,s:(c[0]+d[0]*f*h+o[0]*s*h,y+u*h,c[1]+d[1]*f*h+o[1]*s*h); B=lambda q,r: blob(k,q,tuple(v*h for v in r),col,d,8,5); Z=lambda a,b,r0,r1: limb(k,P(*a),P(*b),r0*h,r1*h,col)
    up=.05 if flag else 0.; hip=(.02,.50+up*.4,0)
    if flag: feet=((.17,.09,.10),(-.17,.02,-.09)); knee=((.17,.33,.09),(-.06,.27,-.075)); B(P(.15,.02,.08),(.14,.055,.10))
    else: feet=((.09,.02,.07),(-.05,.02,-.06)); knee=((.055,.27,.06),(.0,.27,-.055))
    for (f0,u0,s0),(f1,u1,s1),s in zip(feet,knee,(1,-1)): Z((f1,u1,s1),(hip[0],hip[1],s*.052),.046,.068); Z((f0,u0+.03,s0),(f1,u1,s1),.030,.050); B(P(f0+.045,u0+.005,s0+.008*s),(.075,.026,.032))
    ch=(.02,.725+up*.3,0); B(P(hip[0],hip[1]+.03,0),(.075,.075,.092)); Z((hip[0],hip[1]+.03,0),ch,.082,.098); B(P(*ch),(.078,.085,.118)); [B(P(ch[0],ch[1]+.045,s*.105),(.05,.048,.05)) for s in (1,-1)]; Z((ch[0],ch[1]+.07,0),(ch[0]+.012,ch[1]+.135,0),.036,.032); hd=(ch[0]+.025,ch[1]+.185,0); B(P(*hd),(.052,.066,.045)); B(P(hd[0]+.05,hd[1]-.01,0),(.014,.014,.010))
    if flag:
        B(P(hd[0]-.018,hd[1]+.02,0),(.052,.055,.05)); e_=(-.02,.60+up*.3,.245); Z((ch[0],ch[1]+.045,.11),e_,.046,.036); Z(e_,(.075,.57+up*.3,.10),.034,.028); e_=(.06,ch[1]+.10,-.23); Z((ch[0],ch[1]+.045,-.11),e_,.046,.038); hn=(.10,ch[1]+.27,-.17); Z(e_,hn,.036,.028); B(P(*hn),(.03,.035,.03))
        lo,hi=(np.array(P(.22,ch[1]+.10,-.31)),np.array(P(-.22,ch[1]+.72,.18))); beam(k,lo,hi,.022*h,col,'iron',5); w=hi-lo; N=6; X=[]      # The flag hangs in folds from the upper part of its pole
        for i in range(N+1): t=i/N; a_=lo+w*(.38+.60*t); wave=.030*h*np.sin(i*2.4); X.append([a_+np.array([o[0]*wave*m_+d[0]*.03*h*m_,-(.10+.34*(1-t)**.8)*h*m_,o[1]*wave*m_+d[1]*.03*h*m_]) for m_ in (0,.5,1)])
        for i in range(N):
            for m_ in (0,1):
                q=[X[i][m_],X[i+1][m_],X[i+1][m_+1],X[i][m_+1]]; n_=np.cross(q[1]-q[0],q[3]-q[0]); [(put(k,[q[0],q[1],q[2]],col,'iron',[(0,0),(1,0),(1,1)],n_*s),put(k,[q[0],q[2],q[3]],col,'iron',[(0,0),(1,1),(0,1)],n_*s)) for s in (1,-1)]
    else:
        for i in range(8):      # The skirts of the coat, open in front
            t0,t1=[.55+(2*np.pi-1.1)*(i+j)/8 for j in (0,1)]; R_=lambda t,r,u: np.array(P(np.cos(t)*r*.85-.01,u,np.sin(t)*r)); q=[R_(t0,.135,.27),R_(t1,.135,.27),R_(t1,.088,.60),R_(t0,.088,.60)]; n_=np.array([d[0]*np.cos((t0+t1)/2)+o[0]*np.sin((t0+t1)/2),.2,d[1]*np.cos((t0+t1)/2)+o[1]*np.sin((t0+t1)/2)]); [(put(k,[q[0],q[1],q[2]],col,'iron',[(0,0),(1,0),(1,1)],n_*s),put(k,[q[0],q[2],q[3]],col,'iron',[(0,0),(1,1),(0,1)],n_*s)) for s in (1,-1)]
        for i in range(3): t0,t1=[2*np.pi*(i+j)/3 for j in (0,1)]; a_,b_=[(hd[0]+.105*np.cos(t),hd[1]+.05,.105*np.sin(t)) for t in (t0,t1)]; Z(a_,b_,.020,.020)
        B(P(hd[0],hd[1]+.06,0),(.055,.045,.052)); Z((ch[0],ch[1]+.045,.11),(-.01,.60,.18),.044,.036); Z((-.01,.60,.18),(.09,.54,.17),.034,.027); beam(k,P(.13,.62,.16),P(-.02,.05,.24),.016*h,col,'iron',4); Z((ch[0],ch[1]+.045,-.11),(-.01,.60,-.19),.044,.036); Z((-.01,.60,-.19),(.11,.62,-.22),.034,.027)
def monument(c,d,size,flag):
    y=float(land(*c)); k=home(c); t=np.arctan2(d[1],d[0])+np.pi/4; S=(.40,.385,.35); r2=2**.5
    for i in range(3): lathe(k,c,[(size*(1.55-.27*i)*r2,y-.2 if not i else y+.32*i),(size*(1.55-.27*i)*r2,y+.32*(i+1)),(.1,y+.32*(i+1))],4,S,'stone',t,False)
    a=size*.68*r2; lathe(k,c,[(a*1.12,y+.96),(a*1.12,y+1.5),(a*.95,y+1.65),(a*.88,y+3.9),(a*1.12,y+4.05),(a*1.16,y+4.35),(a*.8,y+4.5),(.1,y+4.5)],4,S,'stone',t,False); person_(k,c,y+4.5,3.9 if flag else 3.3,d,BRONZE,flag)
    o=np.array([-d[1],d[0]],float); q=Pen(k,np.array(c)+np.array(d)*a/r2*.93-np.array([d[1]*-1,d[0]])*.0-o*.7,o,np.array(d,float)); q.box(0,1.4,y+2.1,y+3.3,-.1,.07,BRONZE,'iron','lrud')
def paths(c,square,r=6.2,wide=2.6):
    """Brick paths from the corners and the middles of the sides of a square to a round place in its middle, just above the grass."""
    q=Polygon(square); e=np.array(q.exterior.coords)[:-1]; O_=shapely.geometry.Point(c); L=[shapely.LineString([c,v]).buffer(wide/2,cap_style=2) for v in [*e,*((e+np.roll(e,-1,0))/2)]]; z=shapely.unary_union([O_.buffer(r,32),*L]).intersection(q.buffer(-.3)).difference(drive.buffer(1.5)).difference(O_.buffer(2.5)); lay(kit,land,z,6.,.045,(.27,.135,.10),'brick')
G_=W['grass']; paths((-76.,98.),G_[0]); paths((55.,-214.),G_[1],7.5); paths((-151.5,-148.),G_[2])
SOUTH=(.296,-.955); NORTH=(-.296,.955)
for c,f in (((55.,-214.),fountain),((-76.,98.),lambda c:monument(c,SOUTH,1.7,False)),((-151.5,-148.),lambda c:monument(c,SOUTH,1.5,True))): print('square',c,'clear',clear_of(c,4.5)); f(c) if clear_of(c,4.5) else None
# ---- Brick pavements, beds of ferns and azaleas on dark mulch, and palms
RG=np.random.default_rng(12); pt_=shapely.geometry.Point; LAWN=shapely.unary_union([Polygon(q) for q in W['grass']]); STR=shapely.unary_union([shapely.LineString(q['p']).buffer({'service':2.6,'secondary':5.5}.get(q['kind'],4.4)) for q in json.load(open(IN+'/streets.json')) if len(q['p'])>1 and q['kind'] not in ('footway','path','steps','cycleway')]); BL_=shapely.unary_union([ALL[j] for j in TREE.query(drive.buffer(40))]); MULCH=(.085,.052,.034); BRICK=(.205,.125,.095)
walk=drive.buffer(11.5).difference(drive.buffer(4.55)).difference(STR).difference(BL_).difference(LAWN.buffer(.05)); walk=shapely.unary_union([walk,B4(-75,175,-40,212).union(B4(62,-195,106,-138)).difference(drive.buffer(4.55)).difference(STR).difference(BL_).difference(LAWN.buffer(.05))]); walk=shapely.unary_union([g for g in getattr(walk,'geoms',[walk]) if g.area>9]).simplify(.08); lay(kit,land,walk,16.,.05,BRICK,'brick'); print('brick',round(walk.area))
clear=lambda p,r=.5: drive.distance(pt_(p))>2.1+r and near_pit(p)>4 and BL_.distance(pt_(p))>.3
def strip(line,wide,step,bloom,keep=None):      # A bed along a line: mulch, and plants close together
    n=0; ln=shapely.LineString(line) if not hasattr(line,'length') else line; z=ln.buffer(wide/2,cap_style=2).difference(drive.buffer(2.2)).difference(BL_).difference(STR); z=z.difference(keep) if keep is not None else z
    if z.is_empty: return
    lay(kit,land,z,10.,.07,MULCH,'stucco')
    for s in np.arange(step/2,ln.length,step):
        q=np.array(ln.interpolate(s).coords[0])+RG.uniform(-.28,.28,2)*wide
        if z.contains(pt_(q)) and clear(q): bed(q,RG.uniform(1.0,1.5),int(RG.random()<bloom),RG,2); n+=1
for q in W['grass'][:4]:      # The edge of each square, with a way in at its corners and in the middle of its sides
    e=np.array(q,float); mid=e.mean(0)
    for a,b in zip(e,np.roll(e,-1,0)):
        n_=mid-(a+b)/2; n_/=np.hypot(*n_); L=np.hypot(*(b-a)); d=(b-a)/L; gaps=shapely.unary_union([pt_(v).buffer(4.5) for v in (a,b,(a+b)/2)])
        for f0,f1 in ((.09,.44),(.56,.91)): strip([a+d*L*f0+n_*2.2,a+d*L*f1+n_*2.2],2.2,.95,.22,gaps)
for c,r,n in (((-76.,98.),6.6,30),((-151.5,-148.),6.4,28)):      # Azaleas around the monuments
    z=pt_(c).buffer(r+1.1).difference(pt_(c).buffer(r-1.1)).difference(shapely.unary_union([shapely.LineString([c,v]).buffer(1.9) for g in W['grass'][:3] if Polygon(g).contains(pt_(c)) for e in [np.array(g,float)] for v in [*e,*((e+np.roll(e,-1,0))/2)]])); lay(kit,land,z,6.,.075,MULCH,'stucco')
    for i in range(n): t=2*np.pi*i/n; q=np.array(c)+np.array([np.cos(t),np.sin(t)])*(r+RG.uniform(-.5,.5)); bed(q,RG.uniform(1.0,1.4),int(RG.random()<.75),RG) if z.contains(pt_(q)) else None
u1=lambda u,z: A1+D1*u+O1*z
for f,us,z in ((at,((-5,9.4),(17.2,31)),2.),(u1,((-8,4.4),(15,28)),2.4)):      # Along the steps of the churches
    for a,b in us: strip([f(a,z),f(b,z)],1.5,.9,.4)
for q in W['grass'][6:]:      # And round the lawns beside them
    e=Polygon(q).buffer(-.8).exterior; strip(e,1.1,1.5,.25)
def sabal(c,h): palm(kit('palm',c),home(c),np.array(c,float),float(land(*c)),h,RG,2.7,20,.42)
for c in (at(1.,8.),at(8.,8.),at(18.8,8.),at(26.,8.),at(33.,3.),u1(1.8,9.),u1(17.7,9.),u1(-6.,7.),u1(26.,7.)): print('palm',[round(float(v)) for v in c],clear(c,1.)); sabal(c,RG.uniform(6.5,9.5)) if clear(c,1.) else None
n_=0
for H_ in houses:      # Ferns along the foot of the houses
    if H_['near']>16 or any(v in (H_['name'] or '') for v in ('Cathedral','Independent')): continue
    for a,b in around(H_['p'],.5):
        L=np.hypot(*(b-a)); d=(b-a)/L; o=np.array([d[1],-d[0]])
        if L<5 or drive.distance(pt_((a+b)/2+o*2))>drive.distance(pt_((a+b)/2)) : continue
        for s in np.arange(.8,L-.6,1.15):
            q=a+d*s+o*.55
            if RG.random()<.62 and clear(q,.3): bed(q,RG.uniform(.8,1.15),int(RG.random()<.16),RG,2); n_+=1
print('ferns by houses',n_)
