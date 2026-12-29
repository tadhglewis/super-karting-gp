"""The buildings everybody knows, built by hand: heights and places from the city's scan, shapes from looking at photos. tools/city.py runs this with its own names in reach; the shapes come from tools/stone.py. Metres east, north, and above the river."""
LAP=(C,LF,L,RR,H,N)      # The lap, before short names below take these
from stone import *
import shapely
from shapely import box as B4
FONT=HERE+'/../godot/fonts/BarlowCondensed-Bold.ttf'
def home(p): k=kit('home',p); k.fine=near_kit('home',p); return k
def pen(a,b): a,b=np.array(a,float),np.array(b,float); w=float(np.hypot(*(b-a))); d=(b-a)/w; return Pen(home((a+b)/2),a,d,np.array([d[1],-d[0]])),w      # a is on the left for who stands in front of it
def ball(p,x,z,y,r,col,n=12): q=p.at(x,z,0); lathe(p.k,(q[0],q[2]),[(r*.55,y),(r*.9,y+r*.35),(r,y+r),(r*.87,y+r*1.5),(r*.5,y+r*1.87),(.02,y+r*2)],n,col,'trim')
CREAM=(.76,.575,.375); PALE=(.82,.655,.455); BRICK=(.235,.062,.045); GRAN=(.30,.29,.275); COPPER=(.20,.255,.175); RIBS=(.30,.37,.27); IRON=(.030,.055,.043); GOLD=(.80,.62,.25); LEAD=(.23,.24,.25); DARKGREEN=(.035,.075,.055)
STY=dict(trim=PALE,sash=DARKGREEN,wall=CREAM)
# ---- Flinders Street Station
e_=np.array([1,.375]); e_/=np.hypot(*e_); u_=np.array([-e_[1],e_[0]]); P0=np.array([-478.,190.]); at=lambda s,d_:P0+e_*s+u_*d_; Y=float(land(-505,166)); TOP=17.
def crown(p,w,z=.0,posts=True,y=Y+TOP,dent=.62):
    """What runs along the top of every wall: a plain band, the cornice on its blocks, and a balustrade between piers."""
    p.box(0,w,y-2.9,y-1.6,0,z+.16,CREAM,'trim','lrd'); p.box(0,w,y-2.95,y-2.75,0,z+.30,PALE,'trim','lrud'); moulding(p,-.35,w+.35,y,1.7,.95+z,PALE,dent); p.up(-.3,w+.3,-1.2,.9+z,y+.02,CREAM,'trim')
    if posts:
        q=[.6,w-.6] if w<9 else [.6,w/2,w-.6]
        for x in q: p.box(x-.55,x+.55,y,y+1.55,-.75,.35,CREAM); p.box(x-.68,x+.68,y+1.38,y+1.6,-.88,.48,PALE)
        for a,b in zip(q[:-1],q[1:]): rail(p,a+.55,b-.55,y,1.25,PALE,-.2)
def lights(p,x,y,w,h,n,z,own):
    """A row of n windows with stone between them and a sill under all."""
    g=(w-.24*(n-1))/n; H=[hole(x-w/2+g/2+i*(g+.24),y,g,h) for i in range(n)]; slab(p,B4(x-w/2-.16,y-.22,x+w/2+.16,y+h+.34).difference(shapely.union_all(H)),0,z,PALE); [glass(p,q,.02,0,(own+.29*i)%1,(0,1),DARKGREEN,.07) for i,q in enumerate(H)]; p.box(x-w/2-.5,x+w/2+.5,y-.40,y-.18,0,z+.22,PALE); p.box(x-w/2-.5,x+w/2+.5,y+h+.30,y+h+.48,0,z+.16,PALE)
def tall(p,x,r,own,y=Y,z=.42,spring=11.2,low=2.9):
    """The tall window of the station: a row of three below, a round head above, in one stone frame."""
    fr=hole(x,y+6.35,2*r,spring-6.35,True,14); slab(p,shapely.union_all([hole(x,y+6.15,2*r+.6,spring-6.15,False),ring(x,y+spring,0,r+.3,16)]).difference(fr),0,z,CREAM); arch(p,x,y+spring,r+.06,r+.42,z-.02,z+.10,PALE,11); flat(p,fr,.0,CREAM,'trim',.8); g=(2*r-.7)/3
    for i in range(3):
        c=x+(i-1)*(g+.25); q=hole(c,y+6.8,g-.12,2.5); glass(p,q,.03,0,(own+i*.3)%1,(0,1),DARKGREEN,.08); u=hole(c,y+10.3,g-.12,1.5+(r*.62 if i==1 else r*.18),True,8); glass(p,u,.03,0,(own+i*.3+.15)%1,(0,1),DARKGREEN,.08)
        if i<2: [column(p,c+g/2+.125,.18,y+y0,y+y1,.10,PALE,6) for y0,y1 in ((6.6,9.5),(10.2,12.0))]
    p.box(x-r,x+r,y+9.45,y+10.2,0,.26,PALE); p.box(x-r-.2,x+r+.2,y+6.2,y+6.62,0,z+.2,PALE)
def side(a,b,own):
    """A wall beside the entrance: a door with a round head, the tall window between brick, piers at both ends."""
    p,w=pen(a,b); pi=min(1.35,w*.15); r=(w-2*pi)*.235; m=w/2; dr=min(r*.92,1.7); door=hole(m,Y,2*dr,2.35,True)
    wall(p,B4(0,Y-1.5,w,Y+5.6),[door],0,CREAM,'courses',1.1,fill=False); flat(p,door,-1.1,(.016,.016,.015),'door'); g=B4(m-dr,Y+2.5,m+dr,Y+3.2); slab(p,g.intersection(door),-1.0,-.6,GOLD); [clock(p,m+(i-1.5)*dr*.47,Y+2.85,.26,-.58,IRON) for i in range(4)]; glass(p,ring(m,Y+2.35,0,dr*.98,12).difference(B4(-99,-99,99,Y+3.25)),-.9,0,own,(3,0),DARKGREEN); arch(p,m,Y+2.35,dr,dr+.7,0,.14,CREAM,11)
    p.box(0,w,Y+5.5,Y+5.75,0,.55,PALE); p.box(0,w,Y+5.75,Y+6.05,0,.38,PALE); flat(p,B4(pi,Y+6.0,w-pi,Y+14.2),0,BRICK,'brick',.85); tall(p,m,r,own)
    for x0 in (0,w-pi): p.box(x0,x0+pi,Y-1.5,Y+1.5,0,.52,GRAN,'courses'); p.box(x0,x0+pi,Y+1.5,Y+14.1,0,.40,CREAM,'courses'); p.box(x0-.08,x0+pi+.08,Y+12.9,Y+13.9,0,.58,PALE); p.box(x0+.35,x0+pi-.35,Y+13.05,Y+13.7,.5,.72,CREAM)
    crown(p,w)
F=[(-486.3,139.5),(-489.5,148.5),(-493.2,152.6),(-508.4,161.2),(-514.,160.6),(-521.4,157.6)]
for i,(a,b) in enumerate(((F[0],F[1]),(F[1],F[2]),(F[3],F[4]),(F[4],F[5]))): side(a,b,.21+.17*i)
# the entrance, cut across the corner
p,w=pen(F[2],F[3]); m=w/2; Z=1.1; p=Pen(p.k,p.a+p.o*Z,p.d,p.o); R_=5.35; S_=3.0
door=hole(m,Y-.2,2*R_,S_+.2,True,24); col_=B4(m-5.3,Y+11.0,m+5.3,Y+14.4); wall(p,B4(0,Y-1.5,w,Y+17),[door,col_],0,CREAM,'courses',1.6,fill=False)
for x,f in ((0,p.left),(w,p.right)): f(x,-Z-1.,0,Y-1.5,Y+17,CREAM,'courses')
flat(p,B4(m-R_,Y-.2,m+R_,Y+3.2),-1.6,(.014,.014,.013),'door'); lun=ring(m,Y+S_,0,R_,24).intersection(B4(-99,Y+5.05,99,Y+99)); glass(p,lun,-1.0,0,.44,(9,1),DARKGREEN,.10); [flat(p,B4(m-R_+R_*.2*i-.09,Y+5.0,m-R_+R_*.2*i+.09,Y+99).intersection(lun),-.93,DARKGREEN,'iron') for i in (2,4,6,8)]
p.box(m-R_*.93,m+R_*.93,Y+4.25,Y+5.1,-1.1,-.72,DARKGREEN,'iron'); words(p,'FLINDERS STREET STATION',m,Y+4.45,.46,-.70,GOLD,FONT,.10); p.box(m-R_*.98,m+R_*.98,Y+3.3,Y+4.25,-1.1,-.80,(.62,.50,.20),'trim'); [clock(p,m+(i-4)*1.03,Y+3.78,.36,-.79,IRON,(.86,.85,.80),((i*5+2)%12,(i*17)%60),16) for i in range(9)]
for x in (m-3.3,m,m+3.3): column(p,x,-1.15,Y-.2,Y+3.3,.11,DARKGREEN,8,'iron')
arch(p,m,Y+S_,R_,R_+1.05,0,.24,CREAM,21,True,n=42); arch(p,m,Y+S_,R_+1.05,R_+1.30,0,.36,PALE,0,False,n=28)
for sx in (-1,1):      # The wreaths over the arch, the piers at both ends with their granite feet, and the round turrets on top
    c=m+sx*5.6; [slab(p,shapely.affinity.translate(shapely.geometry.Point(0,0).buffer(r),c+dx,Y+8.9+dy),0,z,PALE) for r,dx,dy,z in ((.75,0,0,.16),(.48,0,0,.34),(.34,.8,.15,.20),(.34,-.8,.15,.20),(.26,0,.85,.22),(.24,1.25,.4,.14),(.24,-1.25,.4,.14))]
    x0,x1=(0,2.35) if sx<0 else (w-2.35,w); p.box(x0,x1,Y-1.5,Y+1.7,0,.50,GRAN,'courses'); p.box(x0,x1,Y+1.7,Y+14.2,0,.34,CREAM,'courses'); p.box(x0-.1,x1+.1,Y+12.7,Y+14.1,0,.50,PALE); p.box(x0+.5,x1-.5,Y+12.95,Y+13.85,.5,.74,CREAM); xm=(x0+x1)/2
    p.box(xm-1.15,xm+1.15,Y+17,Y+17.9,-1.9,.45,CREAM); q=p.at(xm,-.72,0); lathe(p.k,(q[0],q[2]),[(1.02,Y+17.9),(1.02,Y+19.4),(1.2,Y+19.5),(1.2,Y+19.75),(1.0,Y+19.85),(1.0,Y+20.1),(.94,Y+20.5),(.70,Y+20.95),(.35,Y+21.2),(.02,Y+21.28)],16,CREAM,'trim'); slab(p,shapely.geometry.Point(xm,Y+18.7).buffer(.42),.28,.42,PALE)
p.box(m-5.7,m+5.7,Y+10.55,Y+11.0,0,.42,PALE); p.box(m-5.6,m+5.6,Y+14.4,Y+14.75,0,.40,PALE); flat(p,col_,-1.6,CREAM,'trim',.6); [ (slab(p,B4(x-.98,Y+11.35,x+.98,Y+14.1).difference(q),-1.6,-1.35,PALE),glass(p,q,-1.5,0,(x*.37)%1,(1,1),DARKGREEN,.08)) for x in [m+(i-1.5)*2.6 for i in range(4)] for q in [hole(x,Y+11.6,1.5,2.3)]]
[column(p,m+(i-2)*2.6,-.42,Y+11.0,Y+14.4,.40,(.21,.185,.145),12,'stone') for i in range(5)]
crown(p,w,.1,False); T0=[(-.95,Y+17.02),(w+.95,Y+17.02),(m,Y+21.0)]; tri=Polygon(T0); flat(p,tri,.0,CREAM,'trim')
for i0,i1,z,c in ((0,.34,1.15,PALE),(.34,.62,.88,CREAM),(.62,.95,.42,PALE)): slab(p,(tri.buffer(-i0,join_style=2) if i0 else tri).difference(tri.buffer(-i1,join_style=2)).intersection(B4(-9,Y+17.05+(.0 if i0==0 else i1*.2),99,Y+99)),0,z,c)
sl=np.arctan2(3.98,m+.95); d2=np.array([np.cos(sl),np.sin(sl)]); n2=np.array([d2[1],-d2[0]])
for i in range(13):
    for sx in (1,-1): c=np.array([-.95,Y+17.02])+d2*(2.0+i*.62)+n2*.78; q=np.array([c+d2*u*.16+n2*v*.15 for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]); q=q if sx>0 else np.c_[w-q[:,0],q[:,1]]; slab(p.fine,Polygon(q),.4,.80,PALE)
slab(p,shapely.geometry.Point(m,Y+18.75).buffer(1.42),0,.30,PALE); clock(p,m,Y+18.75,1.0,.30,CREAM,hands=(7,4)); [slab(p,shapely.affinity.rotate(shapely.affinity.scale(shapely.geometry.Point(m+sx*2.5,Y+18.0).buffer(.5),1.8,.6),-sx*14),0,.22,PALE) for sx in (-1,1)]
a_,b_=p.at(0,-3.,0),p.at(w,-3.,0)
for f in ((p.at(-.95,1.1,Y+17.05),p.at(m,1.1,Y+21.02),p.at(m,-5,Y+21.02),p.at(-.95,-5,Y+17.05)),(p.at(m,1.1,Y+21.02),p.at(w+.95,1.1,Y+17.05),p.at(w+.95,-5,Y+17.05),p.at(m,-5,Y+21.02))): put(p.k,f[:3],LEAD,'roof',[(0,0)]*3,(0,1,0)); put(p.k,[f[0],f[2],f[3]],LEAD,'roof',[(0,0)]*3,(0,1,0))
for i in range(6): p.box(m-6.2-.35*i,m+6.2+.35*i,Y-1.,Y+.95-.17*i-.2,-1.5+.0*i,.5+.38*i,(.33,.32,.30),'stone','lru')      # The steps
# behind them: the flat roof, the drum, the great dome and the two small ones
G_=F+[(-513.6,130.)]; k=home((-504,150)); g_=Polygon(G_)
for t in shapely.constrained_delaunay_triangles(g_).geoms: put(k,[(x,Y+TOP+.05,n) for x,n in list(t.exterior.coords)[:3]],LEAD,'roof',[(x,n) for x,n in list(t.exterior.coords)[:3]],(0,1,0))
for a,b in ((F[5],G_[6]),(G_[6],F[0])): q,w_=pen(a,b); flat(q,B4(0,Y-6,w_,Y+TOP),0,BRICK,'brick'); crown(q,w_,0,False,dent=0); [lights(q,x,Y+z,1.6,2.4,1,.15,.3) for x in np.arange(3,w_-2,3.6) for z in (6.8,10.6)]
def copper(c,r,y,h,n,ribs,ring=True,steps=9,sq=.0):
    prof=[(max(r*np.cos(t)**(1-sq*.4),.03),y+h*np.sin(t)) for t in np.linspace(0,np.pi/2*.985,steps+1)]; lathe(k,c,prof,n,COPPER,'copper')
    for i in range(ribs):
        t=2*np.pi*i/ribs; u=np.array([np.cos(t),np.sin(t)]); v=np.array([-u[1],u[0]]); b=.045*r**.5
        for (r0,y0_),(r1,y1_) in zip(prof[:-2],prof[1:-1]):
            f0,f1=max(r0/r,.3),max(r1/r,.3); o=.09*r**.35; q=lambda rr,yy,s,g:[(c+u*(rr+g)+v*s)[0],yy+g*.6,(c+u*(rr+g)+v*s)[1]]
            for A_,B_,n_ in (((-b*f0,o),(b*f0,o),(u[0],.4,u[1])),((-b*f0*1.5,0),(-b*f0,o),(-v[0]+u[0]*.4,.2,-v[1]+u[1]*.4)),((b*f0,o),(b*f0*1.5,0),(v[0]+u[0]*.4,.2,v[1]+u[1]*.4))):
                s=f1/f0; X=[q(r0,y0_,*A_),q(r0,y0_,*B_),q(r1,y1_,B_[0]*s,B_[1]),q(r1,y1_,A_[0]*s,A_[1])]; put(k,X[:3],RIBS,'copper',[(0,0)]*3,n_); put(k,[X[0],X[2],X[3]],RIBS,'copper',[(0,0)]*3,n_)
def spike(c,y,h,r,col=IRON): lathe(k,c,[(r,y),(r*1.5,y+h*.10),(r*.6,y+h*.2),(r*1.1,y+h*.30),(r*.35,y+h*.42),(r*.6,y+h*.5),(r*.2,y+h*.6),(.03,y+h)],8,col,'copper')
c=np.array([-504.,150.2]); a8=np.pi/8+np.arctan2(p.o[1],p.o[0]); lathe(k,c,[(8.9,Y+17),(8.9,Y+20.9)],8,CREAM,'trim',a8,False); lathe(k,c,[(8.9,Y+20.6),(9.35,Y+20.9),(9.35,Y+21.3),(8.6,Y+21.5)],8,PALE,'trim',a8,False)
for i in range(8): t=a8+i*np.pi/4; q=c+np.array([np.cos(t),np.sin(t)])*8.7; lathe(k,q,[(.62,Y+17),(.62,Y+20.8),(.8,Y+21.0),(.8,Y+21.6),(.5,Y+21.9),(.02,Y+22.3)],8,PALE,'trim')
lathe(k,c,[(8.35,Y+21.4),(8.35,Y+21.7),(8.55,Y+21.75),(8.55,Y+22.0),(8.3,Y+22.05),(8.3,Y+22.75),(8.55,Y+22.8),(8.55,Y+23.0),(8.0,Y+23.05)],48,IRON,'copper')
for i in range(72): t=2*np.pi*i/72; u=np.array([np.cos(t),np.sin(t)]); v=np.array([-u[1],u[0]]); f=home(c).fine; q=c+u*8.42; f.quad([[(q+v*.10)[0],Y+22.05,(q+v*.10)[1]],[(q-v*.10)[0],Y+22.05,(q-v*.10)[1]],[(q-v*.10)[0],Y+22.75,(q-v*.10)[1]],[(q+v*.10)[0],Y+22.75,(q+v*.10)[1]]],col=(*RIBS,)); f.w=getattr(f,'w',[]); f.w+=[(0,1)]*4; f.c[-4:]=[(*RIBS,(KIND['copper']+.5)/16)]*4
copper(c,8.0,Y+23.,8.3,48,32)
for j in range(4):      # The round windows in the dome
    t=np.arctan2(p.o[1],p.o[0])+j*np.pi/2; o=np.array([np.cos(t),np.sin(t)]); d=np.array([-o[1],o[0]]); q=Pen(home(c),c-d*2+o*7.1,d,o); g=shapely.geometry.Point(2,Y+25.7); slab(q,g.buffer(1.25),-1.6,.55,IRON,'copper'); slab(q,g.buffer(1.05).difference(g.buffer(.74)),.5,.72,RIBS,'copper'); flat(q,g.buffer(.74),.60,(.02,.02,.02),'door'); slab(q,B4(.7,Y+24.1,3.3,Y+24.5),-1.,.8,RIBS,'copper')
lathe(k,c,[(2.3,Y+31.0),(2.3,Y+31.5),(1.8,Y+31.6),(1.55,Y+31.8),(1.55,Y+33.6),(1.95,Y+33.8),(1.95,Y+34.1),(1.5,Y+34.5),(.95,Y+35.1),(.55,Y+35.9),(.75,Y+36.1),(.45,Y+36.6),(.2,Y+37.6),(.28,Y+37.9),(.06,Y+38.3),(.05,Y+43.5)],16,IRON,'copper'); [lathe(k,c+np.array([np.cos(t),np.sin(t)])*1.6,[(.16,Y+31.8),(.16,Y+33.7)],6,RIBS,'copper') for t in np.arange(8)*np.pi/4]
for c2 in np.array([(-518.0,154.6),(-491.7,143.0)]):
    q=Pen(home(c2),c2-e_*3.7-u_*3.7,e_,-u_); lathe(k,c2,[(4.7,Y+17),(4.7,Y+18.9),(5.0,Y+19.0),(5.0,Y+19.3),(4.4,Y+19.4)],4,CREAM,'trim',np.arctan2(e_[1],e_[0])+np.pi/4,False); lathe(k,c2,[(3.45,Y+19.3),(3.45,Y+19.9),(3.6,Y+20.0),(3.3,Y+20.1)],20,IRON,'copper'); copper(c2,3.3,Y+20.1,3.3,20,16,steps=6,sq=.4); lathe(k,c2,[(.75,Y+23.2),(.75,Y+23.8),(.95,Y+23.9),(.3,Y+24.5)],10,IRON,'copper'); spike(c2,Y+24.4,2.6,.2)
# the long wing down Flinders Street: shops under a verandah, two floors of windows in brick between piers, and a gable with a round head now and then
def wing(s0,s1,gables=(),near=True,eave=16.3):
    a,b=at(s1,-33.5),at(s0,-33.5); p,w=pen(a,b); y=Y; n=max(1,round(w/6.1)); bw=w/n
    if not near: p.k=home(p.a+p.d*w/2); p.fine=Pen(near_kit('home',a),p.a,p.d,p.o)
    p.box(0,w,y+4.9,y+5.9,0,.34,CREAM,'trim','ud'); p.box(0,w,y+5.8,y+6.1,0,.6,PALE,'trim','ud'); flat(p,B4(0,y+6,w,y+eave-2.2),0,BRICK,'brick'); flat(p,B4(0,-1.,w,y+5),-.5,(.02,.021,.022),'door')
    for i in range(n+1): x=np.clip(i*bw,.5,w-.5); p.box(x-.5,x+.5,-1.,y+6.1,-.5,.42,CREAM,'courses'); p.box(x-.42,x+.42,y+6.1,y+eave-3.0,-.2,.24,BRICK,'brick'); p.box(x-.5,x+.5,y+10.1,y+10.6,0,.32,PALE); p.box(x-.62,x+.62,y+eave-3.0,y+eave-2.2,0,.6,PALE); p.box(x-.5,x+.5,y+eave,y+eave+1.4,-.6,.3,CREAM); p.box(x-.6,x+.6,y+eave+1.25,y+eave+1.45,-.7,.4,PALE)
    for i in range(n):
        m=(i+.5)*bw; o=(i*.317+s0*.01)%1; glass(p,B4(m-bw/2+.7,y+.5,m+bw/2-.7,y+4.4),-.4,6,o,(2,0),DARKGREEN,.10)
        if any(abs(m-g)<4.5 for g in gables): continue
        lights(p,m,y+6.9,bw-2.0,2.4,3,.22,o); H=[hole(m+(j-1)*(bw-1.7)/3,y+10.6,(bw-2.0)/3-.34,1.8,True,8) for j in range(3)]; None
        for j,q in enumerate(H): glass(p,q,.04,0,(o+.2+j*.31)%1,(0,1),DARKGREEN,.08); arch(p,m+(j-1)*(bw-1.7)/3,y+12.4,((bw-2.0)/3-.34)/2,((bw-2.0)/3-.34)/2+.24,0,.20,PALE,0,True,n=8)
        p.box(m-bw/2+.6,m+bw/2-.6,y+10.05,y+10.35,0,.32,PALE)
    p.box(0,w,y+eave-2.3,y+eave-1.4,0,.16,CREAM,'trim','d'); moulding(p,-.2,w+.2,y+eave,1.4,.8,PALE,.8 if near else 0); rail(p,0,w,y+eave,1.15,PALE,-.2,.45) if near else p.box(0,w,y+eave,y+eave+1.1,-.3,-.05,PALE)
    for g in gables:
        r=3.4; p.box(g-4.4,g+4.4,y+6,y+eave,0,.55,CREAM,'courses'); tall(Pen(p.k,p.a+p.o*.56,p.d,p.o),g,2.2,.4,y,.3,11.3); moulding(Pen(p.k,p.a+p.o*.5,p.d,p.o),g-4.7,g+4.7,y+eave,1.4,.9,PALE,.7); q=Pen(p.k,p.a+p.o*.5,p.d,p.o); G2=ring(g,y+eave,0,3.6,18); slab(q,G2,-1.6,.1,CREAM); slab(q,ring(g,y+eave,3.0,3.7,18),0,.75,PALE); slab(q,shapely.geometry.Point(g,y+eave+1.4).buffer(1.0),0,.4,PALE)
        for sx in (-1,1): q.box(g+sx*4.1-.5,g+sx*4.1+.5,y+eave,y+eave+2.2,-.8,.4,CREAM); ball(q,g+sx*4.1,-.2,y+eave+2.2,.5,PALE,10)
    z=3.0; p.box(.0,w,y+4.55,y+4.95,.3,z,(.10,.11,.10),'iron','lrud'); p.box(.0,w,y+4.45,y+5.05,z-.02,z+.1,CREAM); [column(p,x,z-.3,y-.4,y+4.5,.09,DARKGREEN,6,'iron') for x in np.arange(2,w-1,bw)] if near else None
    P=[at(s1,-33.5),at(s0,-33.5),at(s0,-48),at(s1,-48)]; flat_=[(x,y+eave-.2,nn) for x,nn in P]; put(p.k,flat_[:3],LEAD,'roof',P[:3],(0,1,0)); put(p.k,[flat_[0],*flat_[2:]],LEAD,'roof',[P[0],*P[2:]],(0,1,0))
    for a2,b2 in ((P[1],P[2]),(P[2],P[3]),(P[3],P[0])): q,w2=pen(a2,b2); flat(q,B4(0,-1,w2,y+eave),0,BRICK,'brick')
wing(-97,-54.6,(30.,)); wing(-140,-97,(6.,)); wing(-222,-140,(20,62),False); wing(-243,-222,(),False,18.); wing(-287,-243,(12,32),False)
for s in (-116,-137,-205,-247,-280): c2=at(s,-38.); k=home(c2); lathe(k,c2,[(4.2,Y+16),(4.2,Y+18.4),(4.5,Y+18.5),(4.5,Y+18.8),(3.,Y+18.9)],4,CREAM,'trim',np.arctan2(e_[1],e_[0])+np.pi/4,False); copper(c2,2.9,Y+18.9,3.0,14,10,steps=5,sq=.4); spike(c2,Y+21.8,3.0,.3)
# the clock tower at the far end
c=at(-232.5,-38.); T_=8.6; h=T_/2; k=home(c)
for o in (-u_,u_,e_,-e_):
    d=np.array([-o[1],o[0]]); q=Pen(k,c+o*h-d*h,d,o); q.box(0,T_,Y+16,Y+20,0,.2,CREAM,'courses','u'); flat(q,B4(0,Y+18,T_,Y+37),0,CREAM,'trim')
    for x0 in (0,T_-1.7): q.box(x0,x0+1.7,Y+20,Y+34.5,0,.3,CREAM,'courses')
    H=hole(h,Y+22.,2.4,4.2,True,10); glass(q,H,.05,0,.3,(1,3),DARKGREEN,.1); arch(q,h,Y+26.2,1.2,1.75,0,.3,PALE,0,n=10); q.box(1.7,T_-1.7,Y+21.2,Y+21.6,0,.45,PALE); q.box(1.5,T_-1.5,Y+27.7,Y+28.2,0,.4,PALE); clock(q,h,Y+31.2,2.0,.12,PALE,hands=(7,4),n=24); moulding(q,-.3,T_+.3,Y+35.9,1.5,.95,PALE,.8); q.up(-.3,T_+.3,-h,.9,Y+35.92,LEAD,'roof'); [ (q.box(x-.6,x+.6,Y+35.9,Y+37.3,-.8,.4,CREAM),ball(q,x,-.2,Y+37.3,.4,PALE,8)) for x in (.7,T_-.7)]
lathe(k,c,[(3.7,Y+35.9),(3.7,Y+40.2),(4.1,Y+40.4),(4.1,Y+41.),(3.4,Y+41.1)],8,CREAM,'trim',np.pi/8+np.arctan2(e_[1],e_[0]),False)
for i in range(8): t=np.arctan2(e_[1],e_[0])+i*np.pi/4; o=np.array([np.cos(t),np.sin(t)]); d=np.array([-o[1],o[0]]); q=Pen(k,c+o*3.7*np.cos(np.pi/8)-d*1.,d,o); glass(q,hole(1.,Y+37,.95,2.,True,8),.05,0,.2,(0,0),DARKGREEN,.08)
copper(c,3.5,Y+41.,3.2,24,16,steps=6); lathe(k,c,[(.9,Y+44.1),(.9,Y+45.6),(1.2,Y+45.8),(.4,Y+46.5)],10,IRON,'copper'); spike(c,Y+46.4,3.4,.3)
CANOPY=Polygon([(-449.46,68.33),(-509.6,48.02),(-516.65,67.6),(-507.42,70.66),(-527.26,123.27),(-486.07,138.55),(-489.19,147.24),(-479.44,150.64)]).difference(Polygon(F+[(-513.6,130.)]).buffer(.1)).buffer(0)
CANOPY=max(getattr(CANOPY,'geoms',[CANOPY]),key=lambda g:g.area)
# the roof over the tram side: deep boards along its edge, lamps under it, green columns, and the halls dark behind them
Q=CANOPY; ed=np.array(Q.exterior.coords)[:-1]; ed=ed if Q.exterior.is_ccw else ed[::-1]; EV=Y+5.7; kc=home(ed.mean(0)); inner=Q.buffer(-6.5,join_style=2)
for t in shapely.constrained_delaunay_triangles(Q).geoms: put(kc,[(x,EV+.02,n) for x,n in list(t.exterior.coords)[:3]],(.055,.05,.045),'boards',[(x,n) for x,n in list(t.exterior.coords)[:3]],(0,-1,0),.75)
roof_on(Q,EV+.85,EV+3.0,kit('roof',ed.mean(0)),(.30,.31,.32))
for a,b in zip(ed,np.roll(ed,-1,0)):
    q,w2=pen(a,b)
    if w2<.3: continue
    q.box(-.05,w2+.05,EV,EV+.75,-.3,.05,(.50,.43,.31),'boards'); q.box(-.1,w2+.1,EV+.72,EV+.92,-.3,.22,(.62,.54,.40)); road=min(float(edge_gap(*z)) for z in (a,(a+b)/2,b))<22
    if road and w2>5:
        for x in np.arange(3,w2-1,7.): z=q.at(x,-1.3,0); column(q,x,-1.3,float(land(z[0],z[2]))-.1,EV,.16,DARKGREEN,10,'iron'); [q.fine.quad([q.at(x+s*.1,-1.3,EV-1.),q.at(x+s*1.1,-1.3,EV-.05),q.at(x+s*1.1,-1.3,EV),q.at(x+s*.1,-1.3,EV-.75)],DARKGREEN,'iron') for s in (1,-1)]
        for x in np.arange(2,w2-1,3.5): z=q.at(x,-3.2,0); lathe(q.fine.k,(z[0],z[2]),[(.02,EV-.22),(.30,EV-.18),(.26,EV)],8,(2.2,1.7,1.0),'awning')
i_=np.array(max(getattr(inner,'geoms',[inner]),key=lambda g:g.area).exterior.coords)[:-1]; i_=i_ if Polygon(i_).exterior.is_ccw else i_[::-1]
for a,b in zip(i_,np.roll(i_,-1,0)):
    q,w2=pen(a,b); lo=float(min(land(*a),land(*b)))-1.; flat(q,B4(0,lo,w2,EV),0,(.16,.14,.11),'trim',.5)
    for x in np.arange(2.5,w2-2,5.): glass(q,B4(x-2,lo+1.3,x+2,EV-1.5),.04,6,(x*.13)%1,(2,0),(.03,.03,.03),.09,.6)

# ---- Princes Bridge: three flat arches of iron from 1888 on piers of dark stone, red between the arches and the road, green railings, and a lamp over every pier
b=W['bridges'][0]; bp,bq=np.array(b['line'],float); bw=float(np.hypot(*(bq-bp))); bd=(bq-bp)/bw; bo=np.array([-bd[1],bd[0]]); hf=b['half']; pier=4.2; n=3; span=(bw-pier*(n-1))/n; GREY=(.40,.45,.46); PALEG=(.56,.60,.59); RED=(.27,.035,.03); DARKS=(.115,.092,.066); GRANITE=(.150,.122,.090); GREEN=(.055,.082,.066); SAND_=(.58,.50,.39)
Yd=lambda x:float(land(*(bp+bd*np.clip(x,0,bw))))+.12
def side_of(sd): return pen(bp-bo*hf,bq-bo*hf)[0] if sd<0 else pen(bq+bo*hf,bp+bo*hf)[0]
def lamp(c,y,h=4.2): globes(home(c),kit('lampglass',c),c,y,h,(.05,.10,.075))
for sd in (-1,1):
    big=side_of(sd); T_=lambda x,sd=sd:Yd(x if sd<0 else bw-x)
    for i in range(n):
        s0=i*(span+pier); s1=s0+span; m=(s0+s1)/2; low,crown_=4.1,T_(m)-1.75; ar=lambda x,m=m,low=low,c=crown_:low+(c-low)*np.sqrt(np.clip(1-((x-m)/(span/2))**2,0,1))**1.0*.62+(c-low)*.38*(1-((x-m)/(span/2))**2); xs=m-np.cos(np.linspace(0,np.pi,29))*span/2; c0=bp+bd*(m if sd<0 else bw-m)-(bo*hf if sd<0 else -bo*hf); kk=home(c0); p=Pen(kk,big.a,big.d,big.o)
        up=lambda x:T_(x)-.95; face_=Polygon([(x,ar(x)) for x in xs]+[(x,up(x)) for x in np.linspace(s1,s0,7)]); flat(p,face_,-.25,GREY,'iron',.8)
        ring_=Polygon([(x,ar(x)) for x in xs]+[(x,ar(x)+.62) for x in xs[::-1]]).intersection(B4(s0,0,s1,99)); slab(p,ring_,-.25,.12,PALEG,'iron'); slab(p,Polygon([(x,ar(x)+.44) for x in xs]+[(x,ar(x)+.62) for x in xs[::-1]]).intersection(B4(s0,0,s1,99)),.1,.26,PALEG,'iron')
        for a,b_ in ((s0+.35,m-4.2),(m+4.2,s1-.35)):      # The red fields with a white medal in the wide end
            z=Polygon([(x,ar(x)+.95) for x in np.linspace(a,b_,14)]+[(x,up(x)-.28) for x in np.linspace(b_,a,4)]).buffer(0); z=z.buffer(-.12).buffer(.12) if not z.is_empty else z
            if z.is_empty: continue
            flat(p,z,-.16,RED,'iron'); slab(p,z.difference(z.buffer(-.12)),-.25,-.02,PALEG,'iron'); e=1 if a<m else -1; cx=(a if e>0 else b_)+e*1.35; cy=up(cx)-1.42; g=shapely.geometry.Point(cx,cy); slab(p,g.buffer(.98),-.2,-.02,PALEG,'iron'); slab(p,g.buffer(.98).difference(g.buffer(.76)),-.1,.12,PALEG,'iron'); slab(p.fine,shapely.union_all([g.buffer(.30),*[shapely.affinity.rotate(B4(cx+.28,cy-.09,cx+.66,cy+.09),t*45,(cx,cy)) for t in range(8)]]),-.02,.07,GREY,'iron')
            [slab(p.fine,B4(x-.05,ar(x)+.6,x+.05,up(x)-.3),-.16,-.08,RED,'iron') for x in np.arange(cx+e*1.6,b_ if e>0 else a,e*.8) if up(x)-ar(x)>1.4]
        for x0,x1 in zip(np.linspace(s0-pier/2,s1+pier/2,9)[:-1],np.linspace(s0-pier/2,s1+pier/2,9)[1:]):      # The cornice on its brackets, and the railing
            y=(T_(x0)+T_(x1))/2; p.box(x0,x1,y-.98,y-.62,-.3,.18,PALEG,'iron','d'); p.box(x0,x1,y-.30,y+.02,-.4,.72,PALEG,'iron','ud'); [p.fine.box(x-.09,x+.09,y-.62,y-.28,0,.55,PALEG,'iron','lrd') for x in np.arange(x0+.3,x1,.8)]
            P_=[bp+bd*(x if sd<0 else bw-x)+bo*sd*(hf-.05) for x in (x0,x1)]
            if LineString(P_).distance(drive)<.6: continue
            nn=max(1,round((x1-x0)/2.6)); pw=(x1-x0)/nn
            for j in range(nn):
                xa=x0+j*pw; p.box(xa-.17,xa+.17,y,y+1.26,-.22,.22,GREEN,'iron'); p.left(xa-.17,-.22,.22,y,y+1.26,GREEN,'iron'); q=Pen(p.k,p.a+p.d*bw,-p.d,-p.o); q.face(bw-xa-.17,bw-xa+.17,y,y+1.26,.22,GREEN,'iron'); q.box(bw-xa-pw+.17,bw-xa-.17,y,y+.26,-.09,.09,GREEN,'iron','u'); q.box(bw-xa-pw+.17,bw-xa-.17,y+.98,y+1.18,-.15,.15,GREEN,'iron','ud'); p.face(xa+.17,xa+pw-.17,y,y+.26,.09,GREEN,'iron'); p.face(xa+.17,xa+pw-.17,y+.98,y+1.18,.15,GREEN,'iron')
                g=shapely.union_all([hole(xa+.17+(pw-.34)*(t+.5)/9,y+.34,.155,.48,True,4) for t in range(9)]); g=B4(xa+.17,y+.26,xa+pw-.17,y+.98).difference(g); flat(p,g,.03,GREEN,'iron',.9); flat(q,shapely.transform(g,lambda v:np.c_[bw-v[:,0],v[:,1]]),.03,GREEN,'iron',.9)
        us=np.linspace(0,1,17)      # Under the arch: the ribs, and the dark between them
        if sd<0:
            for x0,x1 in zip(xs[:-1],xs[1:]): f=lambda x,z,y:p.at(x,-z,y); p.quad([f(x0,.2,ar(x0)+.55),f(x0,2*hf-.2,ar(x0)+.55),f(x1,2*hf-.2,ar(x1)+.55),f(x1,.2,ar(x1)+.55)],(.10,.115,.12),'iron',shade=(.45,)*4)
            for z in np.arange(3.,2*hf-1,3.4):
                slab(p.fine if z>4 else p,ring_,-z-.16,-z+.16,GREY,'iron',.5); r=Pen(p.k,p.a+p.d*bw,-p.d,-p.o); flat(r,shapely.transform(ring_,lambda v:np.c_[bw-v[:,0],v[:,1]]),z-2*0+.16,GREY,'iron',.5)
    for i in range(n-1):      # The piers: a round nose in the water, a column up to the road, and its lamp
        x=(i+1)*span+(i+.5)*pier; c=np.array(big.at(x,.35,0))[[0,2]]; t=np.arctan2(big.o[1],big.o[0]); kk=home(c); y=T_(x)
        lathe(kk,c+big.o*.5,[(2.75,-2.),(2.6,3.4),(2.8,3.5),(2.8,3.9),(2.2,4.3)],18,DARKS,'courses',t-np.pi/2,arc=(0,np.pi)); lathe(kk,c+big.o*.35,[(1.62,4.1),(1.62,4.5),(1.42,4.7),(1.42,y-2.0),(1.6,y-1.8),(1.6,y-1.4),(1.42,y-1.3),(1.42,y-.7),(1.95,y-.3),(1.95,y+.05)],20,GRANITE,'stone'); lathe(kk,c+big.o*.35,[(1.5,y),(1.5,y+1.25),(1.72,y+1.32),(1.72,y+1.55),(1.0,y+1.75),(.5,y+1.8)],16,GRANITE,'stone'); lamp(c+big.o*.35,y+1.75,4.4)
        if sd<0:
            for j in (-1,1): q=Pen(kk,big.a,big.d,big.o); (q.left if j<0 else q.right)(x+j*pier/2,-2*hf-.3,.3,-2.,y-.9,DARKS,'courses',.7)
    for x,e in ((0,-1),(bw,1)):      # The ends: a wall of the same dark stone, and four piers of pale stone on the road
        a,b_=(x-9,x) if e<0 else (x,x+9); p=side_of(sd); p=Pen(home(np.array(p.at(x,0,0))[[0,2]]),p.a,p.d,p.o); flat(p,B4(a,-2,b_,T_(x)-.3),.0,DARKS,'courses',.9); p.box(a,b_,T_(x)-.35,T_(x)+.05,-.4,.4,GRANITE)
        for j,xx in enumerate((x+e*1.2,x+e*7.4)):
            c=np.array(p.at(xx,-.35,0))[[0,2]]
            if shapely.geometry.Point(c).distance(drive)<1.7: continue
            y=T_(x); p.box(xx-1.05,xx+1.05,y-.4,y+1.55,-1.4,.7,SAND_,'courses'); r=Pen(p.k,p.a+p.d*bw,-p.d,-p.o); r.face(bw-xx-1.05,bw-xx+1.05,y-.4,y+1.55,1.4,SAND_,'courses'); r.box(bw-xx-1.22,bw-xx+1.22,y+1.5,y+1.82,-.85,1.55,PALE); p.box(xx-1.22,xx+1.22,y+1.5,y+1.82,-1.55,.85,PALE); lamp(c,y+1.8,3.6)
        a,b_=(x-6.3,x-2.25) if e<0 else (x+2.25,x+6.3); Q_=[np.array(p.at(v,-.35,0))[[0,2]] for v in (a,b_)]
        if LineString(Q_).distance(drive)>.7: y=T_(x); p.box(a,b_,y-.1,y+1.3,-.6,-.1,SAND_); r=Pen(p.k,p.a+p.d*bw,-p.d,-p.o); r.face(bw-b_,bw-a,y-.1,y+1.3,.6,SAND_,'trim')
# ---- The river's banks: a wall of dark blocks along the water, with a kerb of paler stone
for g in WATER['river']:
    r=Polygon(g[0],g[1:]).simplify(.5).intersection(B4(-620,-620,620,200))
    for h in getattr(r,'geoms',[r]):
        e=np.array(h.exterior.segmentize(8.).coords); e=e if h.exterior.is_ccw else e[::-1]
        for a,b_ in zip(e[1:],e[:-1]):
            if max(abs(a[0]),abs(b_[0]))>615 or min(a[1],b_[1])<-615 or np.hypot(*(b_-a))<.3: continue
            q,w_=pen(a,b_); mid=(a+b_)/2-q.o*2.2; mid=mid if not h.contains(shapely.geometry.Point(mid)) else (a+b_)/2+q.o*2.2; y=float(np.clip(below(*mid)+.12,.55,3.4)); 
            if h.contains(shapely.geometry.Point((a+b_)/2-q.o*.5)): continue
            if mid[1]>0 and mid[0]<-300 and w_>1:      # On the station side a high wall with vaults in it, and a terrace on top
                q=Pen(q.k,q.a+q.o*5.,q.d,q.o); back=[(a+b_)/2-q.o*z for z in (4,7,10,13)]; y=float(np.clip(max(below(*v) for v in back[:3]),3.4,8.6))+.15; H=[hole(x,1.0,3.2,min(y-4.6,1.9),True,8) for x in ([w_/2] if 4.6<w_<9 else [w_*.27,w_*.73] if w_>=9 else [])] if y>5.6 else []
                flat(q,B4(-.9,-2.,w_+.9,y).difference(shapely.union_all(H)) if H else B4(-.9,-2.,w_+.9,y),.0,(.15,.14,.125),'courses',.85); q.box(-.9,w_+.9,y-.35,y+.95,-.4,.16,(.21,.195,.17),'stone'); q.up(-.9,w_+.9,-17.,-.4,y,(.27,.265,.25),'stone')
                for h_ in H: rim(q,h_.exterior.coords[:-1],-1.2,0,(.17,.155,.13)); glass(q,h_,-1.1,6,.4,(2,1),DARKGREEN,.09); x=h_.centroid.x; arch(q,x,1.0+min(y-4.6,1.9),1.6,2.05,0,.10,(.24,.22,.19),9,n=9,kind='stone')
                continue
            flat(q,B4(-.02,-2.,w_+.02,y),.0,(.15,.14,.125),'courses',.85); q.box(-.02,w_+.02,y-.05,y+.28,-.75,.14,(.36,.34,.30),'stone')

# ---- St Paul's Cathedral: brown sandstone, two spires over the front on Flinders Street and a tall one behind
SS=(.158,.139,.116); ST=(.272,.242,.198); SR=(.190,.112,.080); SLATE=(.13,.14,.15); DK=(.018,.018,.020); cd_=np.array([.943,.334]); cq=np.array([-cd_[1],cd_[0]]); cy_=float(land(-452,216))-1
def lights_(p,x,y,w,h,z=0,frame=.35,mull=0,own=.3,back=-.45):
    o=lancet(x,y,w,h); slab(p,lancet(x,y-.25,w+2*frame,h+.25).difference(o),z-.05,z+.14,ST,'stone'); flat(p,o,z+.03,DK,'door') if back is None else glass(p,o,z+.03,0,own,(0,0),DK,0)
    for i in range(mull): q=x-w/2+w*(i+1)/(mull+1); slab(p.fine if mull>2 else p,B4(q-.11,y,q+.11,y+h+w).intersection(o),z,z+.11,ST,'stone')
    if mull: slab(p.fine,B4(x-w/2,y+h*.52,x+w/2,y+h*.52+.2).intersection(o),z,z+.10,ST,'stone'); c=shapely.geometry.Point(x,y+h+w*.30); slab(p,c.buffer(w*.24).difference(c.buffer(w*.24-.16)),z,z+.13,ST,'stone')
def pinnacle(k,c,y,r,h,col=ST): lathe(k,c,[(r,y),(r,y+h*.28),(r*1.25,y+h*.30),(r*1.25,y+h*.34),(r*.85,y+h*.36),(.03,y+h)],4,col,'stone',np.arctan2(cd_[1],cd_[0])+np.pi/4,False)
def buttress(p,x,w,y,steps):
    """Stone that props a wall, thinner with every step up: (height, how far out)."""
    y0_=y
    for (h,z),nx in zip(steps,[*steps[1:],(0,.05)]): p.box(x-w/2,x+w/2,y0_,h,0,z,SS,'stone','lr'); p.quad([p.at(x-w/2-.06,z+.06,h-.05),p.at(x+w/2+.06,z+.06,h-.05),p.at(x+w/2+.06,nx[1],h+(z-nx[1])*1.3+.25),p.at(x-w/2-.06,nx[1],h+(z-nx[1])*1.3+.25)],ST,'stone'); y0_=h
def steeple(c,w,wall,tip,lv):
    c=np.array(c,float); k=home(c); H2=wall-cy_
    for o in (-cq,cq,cd_,-cd_):
        d=np.array([-o[1],o[0]]); p=Pen(k,c+o*w/2-d*w/2,d,o); flat(p,B4(0,cy_,w,wall),0,SS,'stone')
        for x in (.75,w-.75): buttress(p,x,1.5,cy_,[(cy_+H2*.34,1.25),(cy_+H2*.68,.85),(cy_+H2*.97,.45)])
        for f in lv: p.box(-.1,w+.1,cy_+H2*f-.25,cy_+H2*f+.15,0,.32,ST,'stone')
        u=(w-3.2); [lights_(p,w/2+j*u*.25,cy_+H2*lv[1]+1.2,u*.30,H2*(lv[2]-lv[1])-u*.30-2.4,own=.2) for j in (-1,1)]; [lights_(p,w/2+j*u*.25,cy_+H2*lv[2]+1.2,u*.36,H2*(.93-lv[2])-u*.36-1.2,frame=.3,mull=1,back=None) for j in (-1,1)]; lights_(p,w/2,cy_+H2*lv[0]+1.,u*.42,H2*(lv[1]-lv[0])-u*.42-2.2,mull=1)
        p.box(-.3,w+.3,wall-.5,wall,0,.5,ST,'stone','lrud'); [p.fine.box(x-.35,x+.35,wall,wall+.9,.05,.4,SS,'stone') for x in np.arange(.8,w-.3,1.15)]; p.box(-.2,w+.2,wall,wall+.35,.0,.42,SS,'stone')
        g=Polygon([(w/2-1.1,wall+.3),(w/2+1.1,wall+.3),(w/2+1.1,wall+3.4),(w/2,wall+5.6),(w/2-1.1,wall+3.4)]); q=Pen(k,p.a-o*w*.10,d,o); slab(q,g,-w*.3,0,SS,'stone'); lights_(q,w/2,wall+.9,1.1,1.8,back=None,frame=.2)
    for i in (-1,1):
        for j in (-1,1): v=c+(cd_*i+cq*j)*(w/2-.55); pinnacle(k,v,wall-.2,.95 if w<10 else 1.5,(tip-wall)*.40,SR); [pinnacle(k,v+(cd_*i*a+cq*j*b_)*1.1,wall-H2*.16,.36,H2*.13) for a,b_ in ((1,0),(0,1))]
    t=np.arctan2(cd_[1],cd_[0])+np.pi/8; r=w*.5; pr=[(r,wall-.1)]; n_=5
    for i in range(1,n_+1): f=i/n_*.985; rr=r*(1-f); y=wall+(tip-wall)*f; pr+=[(rr+.02,y-.3),(rr+.14,y-.25),(rr+.14,y),(max(rr,.05),y+.05)] if i<n_ else [(.08,y)]
    lathe(k,c,pr,8,SR,'stone',t,False); y=tip
    beam(k,[c[0],y-.6,c[1]],[c[0],y+2.6,c[1]],.16,GOLD); beam(k,[(c-cd_*.8)[0],y+1.6,(c-cd_*.8)[1]],[(c+cd_*.8)[0],y+1.6,(c+cd_*.8)[1]],.16,GOLD)
steeple((-459.3,229.),8.2,cy_+37,69.,(.30,.46,.68)); steeple((-444.,234.6),8.2,cy_+37,69.,(.30,.46,.68)); steeple((-471.,280.6),12.5,55.,98.,(.40,.58,.72))
def hall_(a,b,wide,eave,ridge,low,bay,win):
    """A long house with a steep slate roof from a to b along its middle, windows with pointed heads between buttresses."""
    v=(b-a)/np.hypot(*(b-a)); o=np.array([v[1],-v[0]])
    for s in (1,-1):
        p,w=pen(*((a+o*wide/2,b+o*wide/2) if s>0 else (b-o*wide/2,a-o*wide/2))); full=Pen(p.k,p.a,p.d,p.o); flat(p,B4(0,cy_,w,eave),0,SS,'stone'); n=max(1,round(w/bay))
        for i in range(n):
            m=(i+.5)*w/n; q=Pen(home(np.array(p.at(m,0,0))[[0,2]]),p.a,p.d,p.o); lights_(q,m,low,win,eave-low-win-1.3,mull=1,own=(i*.31)%1); buttress(q,i*w/n+.5,.95,cy_,[(low+1.,1.3),(eave-1.6,.75)])
        p.box(-.2,w+.2,eave-.45,eave,0,.45,ST,'stone','ud'); p.box(0,w,low-1.0,low-.7,0,.25,ST,'stone','u'); R0=[p.at(-.2,.55,eave-.1),p.at(w+.2,.55,eave-.1),p.at(w+.2,-wide/2,ridge),p.at(-.2,-wide/2,ridge)]; L2=np.hypot(wide/2,ridge-eave); n3=(p.o[0],.7,p.o[1]); put(p.k,R0[:3],SLATE,'tile',[(0,0),(w,0),(w,L2)],n3); put(p.k,[R0[0],R0[2],R0[3]],SLATE,'tile',[(0,0),(w,L2),(0,L2)],n3)
    for e,z in ((a,-v),(b,v)): dd=np.array([-z[1],z[0]]); q=Pen(home(e),e-dd*wide/2,dd,z); T3=Polygon([(-.2,cy_),(wide+.2,cy_),(wide+.2,eave),(wide/2,ridge+.5),(-.2,eave)]); flat(q,T3,.02,SS,'stone'); slab(q,Polygon([(-.5,eave-.2),(wide/2,ridge+.1),(wide+.5,eave-.2),(wide+.5,eave+.35),(wide/2,ridge+.8),(-.5,eave+.35)]),-.4,.25,ST,'stone')
A0=np.array([-450.8,229.])-cq*.0; hall_(A0-cq*2.5,A0+cq*72,12.5,cy_+20,cy_+30.5,cy_+13.5,5.6,1.9); hall_(A0+cq*3,A0+cq*68,25.,cy_+9.2,cy_+14.6,cy_+3.2,5.6,1.7); hall_(np.array([-471.,280.6])-cd_*8,np.array([-471.,280.6])+cd_*30,12.,cy_+20,cy_+30.5,cy_+7.,5.6,2.2)
p=Pen(home(A0),A0-cq*2.6-cd_*6.2,cd_,-cq)      # The front between the towers: three doors, and the great window
lights_(p,6.2,cy_+11.8,5.4,6.2,mull=4,frame=.55,own=.4); lights_(p,6.2,cy_+26.,1.2,1.4,back=None)
for x,w in ((6.2,2.9),(2.9,1.5),(9.5,1.5)): slab(p,Polygon([(x-w*.75,cy_),(x+w*.75,cy_),(x+w*.75,cy_+5.0),(x,cy_+5.4+w*1.35),(x-w*.75,cy_+5.0)]).difference(lancet(x,cy_-.1,w,4.0)),0,.9,ST,'stone'); flat(p,lancet(x,cy_-.1,w,4.0),.04,(.10,.035,.022),'door')
p.box(-.0,12.4,cy_+10.4,cy_+10.8,0,.4,ST,'stone')
# ---- The office house next to the cathedral: brown stone from 1891 with pointed windows and a gable
from shapely import voronoi_polygons,MultiPoint
def around(p,least=.6): e=np.array(p.simplify(least).exterior.coords)[:-1]; e=e if Polygon(e).exterior.is_ccw else e[::-1]; return [(a,b) for a,b in zip(e,np.roll(e,-1,0)) if np.hypot(*(b-a))>.4]
def lid(p,y,col,k): [put(k,[(x,y,n) for x,n in list(t.exterior.coords)[:3]],col,'roof',[(x,n) for x,n in list(t.exterior.coords)[:3]],(0,1,0)) for t in shapely.constrained_delaunay_triangles(p).geoms]
TS=(.212,.182,.152); TT=(.290,.254,.212); SHUT=unary_union(ALL) if len(ALL) else Polygon()
def gothic(p,w,y,top):
    if w<60: return stone_front(p,w,y,top)
    part=lambda x: Pen(home(np.array(p.at(x,0,0))[[0,2]]),p.a+p.d*x,p.d,p.o)      # The long side. From the street end: a turret, a bay, the gable, a tower, and then plain bays
    stone_front(part(0),w-29,y,top,False); stone_front(part(w-9),9,y,top,False); q=part(w-19); flat(q,B4(0,y-3,10,top+.5),.45,TS,'stone'); fl=(top-y-5.2)/5
    for x in (0,10): q.box(x-.45,x+.45,y-3,top+2.2,0,.95,TS,'stone','lru'); pinnacle(q.k,np.array(q.at(x,.5,0))[[0,2]],top+2,.6,4.6,TT)
    g=Polygon([(-.2,top+.3),(10.2,top+.3),(10.2,top+1.),(5,top+10.2),(-.2,top+1.)]); slab(q,g,-1.4,.5,TS,'stone'); slab(q,g.difference(g.buffer(-.42,join_style=2)),.45,.8,TT,'stone'); pinnacle(q.k,np.array(q.at(5,.2,0))[[0,2]],top+9.6,.32,2.6,TT)
    c=shapely.geometry.Point(5,top+2.9); slab(q,c.buffer(1.95).difference(c.buffer(1.4)),.45,.85,TT,'stone'); flat(q,c.buffer(1.4),.52,DK,'door'); [slab(q,shapely.geometry.Point(5+.85*np.cos(t),top+2.9+.85*np.sin(t)).buffer(.46,quad_segs=3).difference(shapely.geometry.Point(5+.85*np.cos(t),top+2.9+.85*np.sin(t)).buffer(.33,quad_segs=3)),.5,.68,TT,'stone') for t in np.arange(6)*np.pi/3]
    for f in range(5):
        yy=y+5.2+f*fl
        for x in (2.4,5,7.6):
            hd=lancet(x,yy+.7,1.25,fl-2.1); slab(q,lancet(x,yy+.5,1.75,fl-1.95).difference(hd),.45,.70,TT,'stone'); glass(q,hd,.48,0,(x*.13+f*.21)%1,(0,1),DK,.06)
        if f in (1,3): q.box(.5,9.5,yy-.25,yy+.15,.45,.85,TT,'stone','lrud'); [slab(q.fine,lancet(x,yy-1.0,.55,.35).difference(lancet(x,yy-1.0,.30,.35)),.45,.62,TT,'stone') for x in np.arange(1.1,9.3,.8)]
        elif f: q.box(.5,9.5,yy-.1,yy+.1,.45,.66,TT,'stone','ud')
    [glass(q,B4(x-.75,y+.9,x+.75,y+3.9),.48,0,(x*.17)%1,(1,1),DK,.07) for x in (1.8,5,8.2)]
    ta=p.a+p.d*(w-24)-p.o*4.3; T4=10.
    for o in (p.o,-p.o,p.d,-p.d):      # The tower: a square house above the roofs with pairs of windows, a parapet and a low roof
        d=np.array([-o[1],o[0]]); r=Pen(home(ta),ta+o*T4/2-d*T4/2,d,o); flat(r,B4(0,y-3 if o is p.o else top-2,T4,top+8.5),0,TS,'stone')
        for x in (0,T4): r.box(x-.5,x+.5,y-3 if o is p.o else top-2,top+9.6,-.2,.42,TS,'stone','lru')
        for yy in (top+.2,top+5.0): r.box(0,T4,yy,yy+.35,0,.34,TT,'stone','ud')
        for x in (2.6,4.2,5.8,7.4): hd=lancet(x,top+1.5,.95,1.9); slab(r,lancet(x,top+1.3,1.4,1.95).difference(hd),0,.18,TT,'stone'); glass(r,hd,.03,0,(x*.3)%1,(0,1),DK,.05)
        r.box(-.4,T4+.4,top+8.2,top+9.0,0,.5,TT,'stone','lrud'); [r.box(x-.42,x+.42,top+9.,top+9.8,-.3,.35,TS,'stone','lru') for x in np.arange(1.,T4,1.6)]; [slab(r.fine,lancet(x,top+6.1,.6,.9),0,.16,TT,'stone') for x in np.arange(1.2,T4-.8,.95)]
        if o is p.o:
            for f in range(5): [(slab(r,hole(x,y+6+f*fl,1.5,fl-1.7).difference(hole(x,y+6.2+f*fl,1.05,fl-2.1)),0,.16,TT,'stone'),glass(r,hole(x,y+6.2+f*fl,1.05,fl-2.1),.03,0,(x*.2+f*.3)%1,(0,1),DK,.05)) for x in (2.9,5.,7.1)]; r.box(0,T4,y+4.9+f*fl,y+5.2+f*fl,0,.2,TT,'stone','ud')
            [glass(r,B4(x-.7,y+.9,x+.7,y+3.9),.03,0,(x*.17)%1,(1,1),DK,.07) for x in (2.6,7.4)]
    lathe(home(ta),ta,[(T4*.68,top+9.),(.2,top+14.)],4,SLATE,'tile',np.arctan2(p.d[1],p.d[0])+np.pi/4,False)
    v=p.a+p.d*(w-.2)+p.o*.2; lathe(home(v),v,[(.4,y+7.5),(1.25,y+9.6),(1.25,top+1.6),(1.5,top+1.7),(1.5,top+2.3),(1.15,top+2.4),(.05,top+8.2)],8,TS,'stone',.3,False)
    wd=16.6; e0,e1=p.a-p.o*.8,p.a+p.d*w-p.o*.8; m0,m1=p.a-p.o*wd/2,p.a+p.d*w-p.o*wd/2; f0,f1=p.a-p.o*(wd-.8),p.a+p.d*w-p.o*(wd-.8); rk_=home((m0+m1)/2)      # The slate roof
    for (a,b,c_,d_),n_ in (((e0,e1,m1,m0),p.o),((f0,f1,m1,m0),-p.o)): Q=[(a[0],top+.5,a[1]),(b[0],top+.5,b[1]),(c_[0],top+6.4,c_[1]),(d_[0],top+6.4,d_[1])]; put(rk_,Q[:3],SLATE,'tile',[(0,0),(w,0),(w,9.5)],(n_[0],1.,n_[1])); put(rk_,[Q[0],Q[2],Q[3]],SLATE,'tile',[(0,0),(w,9.5),(0,9.5)],(n_[0],1.,n_[1]))
    for a,b,c_,n_ in ((e0,f0,m0,-p.d),(e1,f1,m1,p.d)): put(rk_,[(a[0],top+.4,a[1]),(b[0],top+.4,b[1]),(c_[0],top+6.4,c_[1])],TS,'stone',[(0,0),(15,0),(7.5,6)],(n_[0],0.,n_[1]))
def stone_front(p,w,y,top,gable=True):
    n=max(2,round(w/3.7)); bw=w/n; fl=(top-y-5.2)/5; flat(p,B4(0,y-3,w,top),0,TS,'stone'); mid=n//2 if n>4 and gable else -9
    for i in range(n):
        m=(i+.5)*bw; big=abs(i-mid)<=0; o=lancet(m,y-.2,bw*.60,2.5,k=.8) if big or gable and i%2==0 else B4(m-bw*.27,y+.8,m+bw*.27,y+3.9); slab(p,o.buffer(.28,join_style=2).difference(o),0,.22,TT,'stone'); glass(p,o,.04,0,(i*.37)%1,(1,1),DK,.08)
        for f in range(5):
            yy=y+5.2+f*fl; ww=bw*.25
            for j in ((-1,1) if not big else (-1,0,1)): x=m+j*bw*(.19 if not big else .28); h=hole(x,yy+.9,ww,fl-1.7) if f in(0,3) and not big else lancet(x,yy+.9,ww*.95,fl-1.95); slab(p,(hole(x,yy+.75,ww+.3,fl-1.40) if f in(0,3) and not big else lancet(x,yy+.75,ww+.3,fl-1.8)).difference(h),0,.15,TT,'stone'); glass(p,h,.03,0,(i*.31+f*.17+j*.1)%1,(0,1),DK,.05)
        p.box(i*bw-.28,i*bw+.28,y-1,top+.6,0,.38,TS,'stone','lru')
    p.box(w-.28,w+.05,y-1,top+.6,0,.38,TS,'stone','lru')
    for f in range(6): p.box(0,w,y+4.75+f*fl,y+5.05+f*fl,0,.30 if f in(0,5) else .18,TT,'stone','ud')
    p.box(0,w,top-.2,top+1.0,-.35,.32,TS,'stone','lrud'); [p.fine.box(x-.4,x+.4,top+1,top+1.7,-.3,.25,TT,'stone') for x in np.arange(.8,w-.4,1.5)]
    if mid>0: m=(mid+.5)*bw; g=Polygon([(m-bw*.95,top-.4),(m+bw*.95,top-.4),(m+bw*.95,top+1),(m,top+6.6),(m-bw*.95,top+1)]); slab(p,g,-1.2,.55,TS,'stone'); slab(p,g.difference(g.buffer(-.35,join_style=2)),.5,.75,TT,'stone'); c=shapely.geometry.Point(m,top+2.2); slab(p,c.buffer(1.35).difference(c.buffer(.95)),.5,.8,TT,'stone'); flat(p,c.buffer(.95),.58,DK,'door'); [pinnacle(p.k,np.array(p.at(m+s*bw*.95,.2,0))[[0,2]],top,.5,5.5,TT) for s in (-1,1)]
def solid(i,top,fn,col,least=.6,down=3.):
    q=Polygon(B[i]['p']).buffer(0); c=q.centroid; y=float(land(c.x,c.y)); k=home((c.x,c.y)); lid(q,top-.1,(.24,.235,.225),k)
    for a,b_ in around(q,least):
        p,w=pen(a,b_); m=(a+b_)/2+p.o*.6; d_=float(edge_gap(*m)); yy=float(min(land(*(a+p.o)),land(*(b_+p.o)))); seen_=d_<75 and not SHUT.contains(shapely.geometry.Point(m)); fn(p,w,yy,top) if seen_ else flat(p,B4(0,yy-down,w,top),0,col,'stucco' if fn is not gothic else 'stone')
solid(51,41.5,gothic,TS,1.2)
# ---- Fed Square: walls of small triangles in sandstone, zinc and green glass that make great splinters, over a dark ground floor
SANDP=(.345,.275,.228); ZINC=(.165,.178,.188); ZIN2=(.092,.100,.108); GLS=(.050,.085,.078)
def splinters(p,w,y,top):
    r_=np.random.default_rng(int(abs(p.a[0]*13+p.a[1]*7+w*11))); y0_=y+4.4; hh=top-y0_; n=max(4,int(w*hh/9)); X=np.c_[r_.uniform(-3,w+3,n),r_.uniform(-3,hh+3,n)]; t=r_.uniform(.35,.75); M_=np.array([[1,.55*t],[-.35*t,.62]]); V=voronoi_polygons(MultiPoint(X@M_)); inv=np.linalg.inv(M_); full=B4(0,0,w,hh); G={}
    seeds=np.c_[r_.uniform(0,w,max(4,n//4)),r_.uniform(0,hh,max(4,n//4))]; kind=r_.choice([0,0,0,1,2,2],len(seeds)); kind[r_.random(len(seeds))<.07]=3
    for g in V.geoms: z=shapely.transform(g,lambda v:v@inv).intersection(full); c=z.centroid; (G.setdefault(int(kind[np.argmin(np.hypot(seeds[:,0]-c.x,(seeds[:,1]-c.y)*1.4))]),[]).append(z) if z.area>.01 else None)
    for t_,L2 in G.items():
        for z in getattr(u:=unary_union(L2).simplify(.25),'geoms',[u]):
            zz=shapely.affinity.translate(z,0,y0_).intersection(B4(0,y0_,w,top))
            if t_==3: flat(p,zz,-.25,GLS,'zinc',1,.3); rim(p,zz.exterior.coords[:-1],-.25,.0,ZIN2,'iron',True) if zz.geom_type=='Polygon' and len(zz.exterior.coords)>3 else None; glass(p,zz,-.2,6,.3,(int(w/6),4),(.10,.12,.12),.10) if zz.geom_type=='Polygon' else None
            else: slab(p,zz,-.25,(.10,.0,.16)[t_] if t_<3 else 0,(ZINC,SANDP,ZIN2)[t_],'shards') if zz.geom_type=='Polygon' else flat(p,zz,0,(ZINC,SANDP,ZIN2)[t_],'shards')
    flat(p,B4(0,y-3,w,y0_),-1.6,(.03,.032,.034),'door'); p.quad([p.at(0,-1.6,y0_),p.at(w,-1.6,y0_),p.at(w,.1,y0_),p.at(0,.1,y0_)],(.07,.075,.08),'iron',shade=(.5,)*4); p.box(-.05,w+.05,top-.05,top+.35,-.4,.2,ZIN2,'iron')
    for x in np.arange(1.2,w-3,4.2): glass(p,B4(x,y-.2,x+3.8,y+3.8),-1.5,6,(x*.11)%1,(2,0),(.03,.035,.035),.08)
def sheets(p,w,y,top):
    r_=np.random.default_rng(int(abs(p.a[0]*3+w*7))); flat(p,B4(0,y-3,w,top),0,(.150,.164,.166),'zinc'); p.box(-.03,w+.03,top-.05,top+.25,-.3,.08,ZIN2,'iron')
    for i in range(int(w*(top-y)/42)): x,yy=r_.uniform(.8,max(w-2.8,.9)),r_.uniform(y+2.5,top-3); a=r_.uniform(-14,14); g=shapely.affinity.rotate(B4(x,yy,x+r_.uniform(1.4,3.2),yy+(r_.uniform(.25,.4) if r_.random()<.65 else r_.uniform(1.4,2.6))),a+(90 if r_.random()<.25 else 0)).intersection(B4(.2,y,w-.2,top-.3)); (slab(p,g.buffer(.08,join_style=2).difference(g),0,.07,ZIN2,'iron'),glass(p,g,.03,0,r_.random(),(0,0),DK,0)) if g.geom_type=='Polygon' and g.area>.2 else None
for i in (67,65,191,71,72): solid(i,float(land(*Polygon(B[i]['p']).centroid.coords[0]))+min(B[i]['ridge'],21) if i!=191 else 30.5,splinters,ZINC,1.0)
for i,h in ((68,30.5),(66,19.),(76,24.),(73,28.)): solid(i,h,sheets,ZINC,1.0)
# ---- The Forum: a picture palace from 1929 like a Moorish castle, sandy stone, a lit roof over the pavement, a tower with a copper dome on the corner
FS=(.455,.375,.285); FT=(.545,.46,.355); q_=Polygon(B[62]['p']).buffer(0); fy=float(land(-282,276)); FE=around(q_,1.); ft=fy+21.; k=home((-306,300)); lid(q_,ft-1.2,(.26,.25,.23),k)
def turret(k,c,y,r,h): lathe(k,c,[(r*.3,y-r*2.2),(r,y-r*.4),(r,y+h*.55),(r*1.25,y+h*.58),(r*1.25,y+h*.64),(r*.95,y+h*.66),(r*.8,y+h*.80),(r*.35,y+h*.93),(.03,y+h)],10,FT,'trim')
for a,b_ in FE:
    p,w=pen(a,b_); m_=(a+b_)/2; street=p.o[1]<-.6 or p.o[0]>.8; yy=min(float(land(*(a+p.o*2))),float(land(*(b_+p.o*2))))
    if not street: flat(p,B4(0,yy-3,w,ft),0,FS,'stucco'); continue
    flat(p,B4(0,yy-3,w,ft-1.5),0,FS,'stucco'); n=max(2,round(w/8.2)); bw=w/n
    for i in range(n):
        m=(i+.5)*bw; glass(p,B4(m-bw/2+.7,yy+.1,m+bw/2-.7,yy+4.),.05,6,(i*.37)%1,(3,0),(.10,.07,.04),.10); H=[hole(m+j*1.25,fy+9.2,.85,2.1,True,8) for j in (-1,0,1)]; slab(p,hole(m,fy+8.9,4.1,2.6,True,3).intersection(B4(m-2.05,fy+8.9,m+2.05,fy+12.6)).difference(shapely.union_all(H)),0,.22,FT); [glass(p,h,.05,0,(i*.3+j*.2)%1,(0,1),DARKGREEN,.06) for j,h in enumerate(H)]; [column(p,m+j*1.25,.32,fy+9.2,fy+11.4,.11,FT,8) for j in (-1.5,-.5,.5,1.5)]
        p.box(m-2.3,m+2.3,fy+8.4,fy+8.7,0,1.0,FT,'trim','lrud'); p.box(m-2.3,m+2.3,fy+8.7,fy+9.5,.85,1.0,FT,'trim','lru'); [p.box(m+x-.18,m+x+.18,fy+7.5,fy+8.4,0,.75,FT,'trim','lrd') for x in (-1.8,-.6,.6,1.8)]
        for x in (-2.9,2.9): slab(p,hole(m+x,fy+13.6,1.1,2.2,True,6).difference(hole(m+x,fy+13.9,.6,1.7,True,6)),0,.14,FT); flat(p,hole(m+x,fy+13.9,.6,1.7,True,6),.03,DK,'door')
        [slab(p.fine,hole(i*bw+(j+.5)*bw/8,ft-4.1,bw/8*.62,1.4,True,5),0,.16,FT) for j in range(8)]
        p.box(i*bw-.55,i*bw+.55,fy+5.6,ft-1.6,0,.30,FT,'stucco','lr'); turret(k,np.array(p.at(max(i*bw,.6),.35,0))[[0,2]],ft-1.6,.62,4.4)
    turret(k,np.array(p.at(w-.6,.35,0))[[0,2]],ft-1.6,.62,4.4); p.box(0,w,ft-2.4,ft-1.5,0,.40,FT,'trim','lrud'); [p.box(x-.55,x+.55,ft-1.5,ft-.35,-.3,.25,FS,'stucco','lru') for x in np.arange(.9,w-.5,1.9)]; p.box(0,w,ft-1.6,ft-1.0,-.35,.2,FS,'stucco','lru')
    room=max(min(float(edge_gap(*m_+0*p.o))-1.2,3.4),1.); p.box(.2,w-.2,yy+4.4,yy+5.0,0,room,(.30,.245,.18),'trim','lru'); p.box(.2,w-.2,yy+4.95,yy+5.12,0,room+.1,FT,'trim','lrud'); [p.box(x,x+.3,yy+5.1,yy+5.55,room-.2,room+.05,FT,'trim','lru') for x in np.arange(.5,w-.6,1.3)]; p.down(.2,w-.2,0,room,yy+4.4,(.16,.10,.06),'trim',.9); p.box(.2,w-.2,yy+4.35,yy+4.5,room,room+.06,(1.,.80,.45),'iron')
    for x in np.arange(1.2,w-1,2.1): [p.fine.down(x-.45,x+.45,z,z+.7,yy+4.37,(1.,.82,.5),'iron',1.) for z in np.arange(.4,room-.6,1.3)]
c=np.array([-281.6,281.6]); d=np.array([.937,.349]); T3=8.0; k=home(c)
for o in (d,-d,np.array([-d[1],d[0]]),np.array([d[1],-d[0]])):
    t=np.array([-o[1],o[0]]); q=Pen(k,c+o*T3/2-t*T3/2,t,o); flat(q,B4(0,ft-3,T3,fy+30),0,FS,'stucco'); [q.box(x-.5,x+.5,ft-3,fy+30.4,0,.25,FT,'stucco','lr') for x in (.5,T3-.5)]; q.box(-.1,T3+.1,fy+25.2,fy+25.7,0,.7,FT,'trim','lrud'); [q.box(x-.14,x+.14,fy+24.4,fy+25.2,0,.55,FT,'trim','lrd') for x in np.arange(.5,T3,1.0)]
    H=[hole(T3/2+j*1.5,fy+26.,1.0,2.0,True,8) for j in (-1,0,1)]; slab(q,B4(1,fy+25.7,T3-1,fy+29.4).difference(shapely.union_all(H)),0,.2,FT); [flat(q,h,.04,DK,'door') for h in H]; q.box(-.2,T3+.2,fy+29.8,fy+30.5,0,.5,FT,'trim','lrud'); lights_(q,T3/2,ft+.2,1.4,1.6,back=None)
    v=c+(o+t)*T3/2*.94; turret(k,v,fy+30.3,.75,5.0); slab(q,hole(T3/2,fy+30.4,3.4,1.9,True,12),-1.2,.12,FT); clock(q,T3/2,fy+32.3,1.15,.12,FT,(.72,.70,.62)); [q.box(x-.13,x+.13,fy+13,fy+24.4,0,.22,FT,'trim','lr') for x in (1.3,T3-1.3)]; [slab(q.fine,hole(x,fy+22.2,.5,1.2,True,5),0,.14,FT) for x in np.arange(1.9,T3-1.6,.8)]; lights_(q,T3/2,fy+16.5,1.6,2.6,back=None)
lathe(k,c,[(3.5,fy+30.4),(3.5,fy+33.9),(3.75,fy+34.0),(3.75,fy+34.4),(3.35,fy+34.5)],8,FT,'trim',.4,False); lathe(k,c,[(3.45*np.cos(a)+.12*np.sin(2*a),fy+34.5+4.2*np.sin(a)) for a in np.linspace(0,1.52,10)],24,(.13,.27,.235),'copper'); [put(k,[[c[0]+3.6*np.cos(t-.03),fy+34.5,c[1]+3.6*np.sin(t-.03)],[c[0]+3.6*np.cos(t+.03),fy+34.5,c[1]+3.6*np.sin(t+.03)],[c[0]+2.6*np.cos(t),fy+37.4,c[1]+2.6*np.sin(t)]],(.40,.36,.25),'trim',[(0,0)]*3,(np.cos(t),.4,np.sin(t))) for t in np.arange(12)*np.pi/6]; spike(c,fy+38.5,3.2,.3)
# ---- Hamer Hall: a round house of sandy concrete, its walls in bands with dark slots between them
Hc=np.array([-430.,-105.]); hr=31.; hy=float(land(-400,-85)); CON_=(.35,.32,.27); SLOT=(.035,.033,.030); k=home(Hc)
for r0,y0_,y1_,c_ in ((hr-3,-8,3.4,SLOT),(hr+4.2,3.4,4.9,CON_),(hr,4.9,8.6,CON_),(hr-2.6,8.6,10.4,SLOT),(hr,10.4,13.2,CON_),(hr-2.6,13.2,14.6,SLOT),(hr+.5,14.6,17.4,CON_)):
    lathe(k,Hc,[(max(r0-3.5,.1),hy+y0_),(r0,hy+y0_),(r0,hy+y1_),(max(r0-3.5,.1),hy+y1_)],56,c_,'stucco' if c_ is CON_ else 'door')
lathe(k,Hc,[(hr,hy+17.3),(.1,hy+17.6)],40,(.33,.31,.28),'roof'); lathe(k,Hc,[(16,hy+17.3),(16,hy+20.5),(.1,hy+20.7)],32,CON_,'stucco')
for i in range(28):
    t=2*np.pi*i/28; o=np.array([np.cos(t),np.sin(t)]); d=np.array([-o[1],o[0]]); q=Pen(k,Hc+o*(hr-2.7)-d*.55,d,o)
    for a,b_ in ((8.6,10.4),(13.2,14.6)): q.box(0,1.1,hy+a,hy+b_,0,2.5,CON_,'stucco','lr')
    if i%2: column(q,.55,.6,hy-8,hy+3.4,.42,CON_,8,'stucco')
    q=Pen(k,Hc+o*(hr-2.95)-d*2.6,d,o); glass(q,B4(0,hy-1,5.2,hy+3.2),0,6,(i*.17)%1,(2,0),(.05,.05,.05),.1)
# ---- The Arts Centre: a mast of white steel that spreads out into a skirt over the theatres
Mc=np.array([-391.,-252.]); my=float(land(-365,-215)); ax_=np.array([.24,.971]); ax_/=np.hypot(*ax_); bx_=np.array([ax_[1],-ax_[0]]); WHITE=(.86,.87,.86); k=home(Mc); half=lambda h:1.1+23.5*np.exp(-(h-7)/8.5)+3.6*np.exp(-(h-7)/42.); S=lambda u,v,h:[*(Mc+bx_*u*half(h)+ax_*v*half(h)*1.25)[:1],my+h,(Mc+bx_*u*half(h)+ax_*v*half(h)*1.25)[1]]
lv=[7,9.2,12,15.5,20,25.5,32,39,46,53,60,67,74,81,88,95,102,109,116]; cn=[(-1,-1),(1,-1),(1,1),(-1,1)]
for h0,h1 in zip(lv[:-1],lv[1:]):
    for j in range(4):
        a,b_=cn[j],cn[(j+1)%4]; th=.34 if h0<50 else .24; beam(k,S(*a,h0),S(*a,h1),th*1.5,WHITE); m_=4 if h0<20 else 2 if h0<32 else 1; f=lambda t,h:S(a[0]+(b_[0]-a[0])*t,a[1]+(b_[1]-a[1])*t,h)
        for i in range(m_): beam(k,f(i/m_,h0),f((i+1)/m_,h1),th*.75,WHITE); beam(k,f((i+1)/m_,h0),f(i/m_,h1),th*.75,WHITE); beam(k,f(i/m_,h1),f((i+1)/m_,h1),th*.6,WHITE)
lathe(k,Mc,[(.8,my+116),(.55,my+140),(.3,my+141),(.12,my+162)],6,WHITE,'iron'); [beam(k,[Mc[0]+np.cos(t)*1.8,my+116,Mc[1]+np.sin(t)*1.8],[Mc[0]+np.cos(t)*.5,my+140,Mc[1]+np.sin(t)*.5],.2,WHITE) for t in np.arange(4)*np.pi/2]
for j in range(4):      # The gold net under the skirt, and its folded edge
    a,b_=cn[j],cn[(j+1)%4]; f=lambda t,h,z=.93:[Mc[0]+(S(a[0]+(b_[0]-a[0])*t,a[1]+(b_[1]-a[1])*t,h)[0]-Mc[0])*z,my+h,Mc[1]+(S(a[0]+(b_[0]-a[0])*t,a[1]+(b_[1]-a[1])*t,h)[2]-Mc[1])*z]; n_=np.array([*(bx_*(a[0]+b_[0])+ax_*(a[1]+b_[1]))])/2
    for h0,h1 in zip((7,9.2,12,15.5),(9.2,12,15.5,20)): p0,p1,p2,p3=f(0,h0),f(1,h0),f(1,h1),f(0,h1); put(k,[p0,p1,p2],(.36,.25,.115),'tile',[(0,0),(9,0),(9,4)],(n_[0],.8,n_[1])); put(k,[p0,p2,p3],(.36,.25,.115),'tile',[(0,0),(9,4),(0,4)],(n_[0],.8,n_[1]))
    for i in range(4): beam(k,f(i/4,7,1),f((i+.5)/4,3.6 if i in(0,3) else 5.2,1.06),.3,WHITE); beam(k,f((i+1)/4,7,1),f((i+.5)/4,3.6 if i in(0,3) else 5.2,1.06),.3,WHITE)
E_=np.array(Polygon(B[105]['p']).simplify(1.2).exterior.coords)[:-1]; E_=E_ if Polygon(E_).exterior.is_ccw else E_[::-1]
for a,b_ in zip(E_,np.roll(E_,-1,0)):
    q,w_=pen(a,b_); flat(q,B4(0,my-4,w_,my+3.6),-1.8,SLOT,'door'); q.box(-.3,w_+.3,my+3.4,my+6.3,-2.,.5,(.34,.305,.245),'stucco','ud'); [column(q,x,-.6,my-4,my+3.4,.35,(.34,.305,.245),8,'stucco') for x in np.arange(2,w_-1,6.5)]
for t in shapely.constrained_delaunay_triangles(Polygon(E_)).geoms: put(k,[(x,my+6.2,n) for x,n in list(t.exterior.coords)[:3]],(.33,.31,.28),'roof',[(x,n) for x,n in list(t.exterior.coords)[:3]],(0,1,0))
# ---- Palms in the gardens at both ends of the bridge
r_=np.random.default_rng(12); PALMS=[(-367,-47),(-361,-55),(-355,-49),(-350,-60),(-356,-66),(-345,-54),(-362,-70),(-348,-74),(-340,-66),(-366,-82),(-352,-86),(-338,-82),(-330,-72),(-445,60),(-456,44),(-452,33),(-322,-80),(-300,-86),(-281,-84)]
for c in PALMS:
    g=shapely.geometry.Point(c)
    if drive.distance(g)<3.2 or any(Polygon(q[0]).contains(g) for q in WATER['river']) or any(ALL[j].distance(g)<1 for j in TREE.query(g.buffer(2))) or near_pit(c)<4: print('no palm',c); continue
    palm(kit('palm',c),home(c),np.array(c,float),float(land(*c)),max(4.5,Yd(bw)+r_.uniform(3.,7.)-float(land(*c))),r_,5.6)
# ---- Trams: the old green and cream ones, with doors in the middle
def tram(c,d,y0=None):
    c=np.array(c,float); d=np.array(d,float)/np.hypot(*d); o=np.array([d[1],-d[0]]); L_=14.2; w=1.33; y=float(land(*c)) if y0 is None else y0; k=home(c); G1,C1,DK=(.035,.13,.075),(.70,.60,.36),(.02,.022,.022)
    for s in (1,-1):
        q=Pen(k,c-d*s*L_/2+o*s*w,d*s,o*s); door=(5.3,8.9); cut=[B4(x+.09,y+1.62,x+1.05-.09,y+2.45) for x in (.35,1.55,2.75,3.95,9.3,10.5,11.7,12.9)]+[B4(door[0]+.15+i*.85,y+.62,door[0]+.85+i*.85,y+2.45) for i in range(4)]
        flat(q,B4(0,y+.42,L_,y+1.55),0,G1,'iron'); flat(q,B4(0,y+1.55,L_,y+2.62).difference(shapely.union_all(cut)).difference(B4(door[0],y+.4,door[1],y+1.56)),0,C1,'iron'); flat(q,B4(door[0],y+.42,door[1],y+2.5).difference(shapely.union_all(cut)),.015,G1,'iron'); [glass(q,h,-.05,0,.3+.07*i,(0,0),DK,0) for i,h in enumerate(cut)]
        q.box(0,L_,y+1.5,y+1.58,0,.03,GOLD,'iron','u'); q.box(0,L_,y+2.6,y+2.74,-.05,.05,G1,'iron'); flat(q,B4(.6,y+.12,L_-.6,y+.42),-.12,DK,'iron'); [ (slab(q,shapely.geometry.Point(x,y+.36).buffer(.34,quad_segs=4),-.3,-.1,(.06,.055,.05),'iron')) for x in (2.2,3.8,10.4,12.)]
        e=Pen(k,c+d*s*L_/2-(np.array([-(o*s)[1],(o*s)[0]])*0)+o*s*w,-o*s,d*s); W2=2*w; flat(e,B4(0,y+.42,W2,y+1.55),0,G1,'iron'); wn=[B4(.12+i*.83,y+1.62,.12+i*.83+.76,y+2.4) for i in range(3)]; flat(e,B4(0,y+1.55,W2,y+2.74).difference(shapely.union_all(wn)),0,C1,'iron'); [glass(e,h,-.04,0,.2,(0,0),DK,0) for h in wn]; e.box(.6,W2-.6,y+2.46,y+2.70,0,.05,DK,'iron'); slab(e,shapely.geometry.Point(w,y+1.15).buffer(.15),0,.08,(1.,.93,.7),'iron'); e.box(.1,W2-.1,y+.35,y+.55,0,.14,DK,'iron')
        for (z0,h0),(z1,h1) in zip(((0,2.74),(-.35,2.95),(-.8,3.05),(-.82,3.2)),((-.35,2.95),(-.8,3.05),(-.82,3.2),(-1.33,3.26))): q.quad([q.at(-.05,z0,y+h0),q.at(L_+.05,z0,y+h0),q.at(L_+.05,z1,y+h1),q.at(-.05,z1,y+h1)],(.30,.31,.29),'iron')
        put(k,[e.at(0,0,y+2.74),e.at(W2,0,y+2.74),e.at(W2-.5,0,y+3.02)],C1,'iron',[(0,0)]*3,(*(d*s)[:1],0,(d*s)[1])); put(k,[e.at(0,0,y+2.74),e.at(W2-.5,0,y+3.02),e.at(.5,0,y+3.02)],C1,'iron',[(0,0)]*3,(*(d*s)[:1],0,(d*s)[1]))
    beam(k,[c[0],y+3.2,c[1]],[(c-d*4.6)[0],y+5.7,(c-d*4.6)[1]],.07,DK)
tram((-512.,186.),(-e_[0],-e_[1])); tram((-333.,-168.),(.42,-.907))
# ---- Poles with the tram wires, and coloured flags on some of them
C,LF,L,RR,H,N=LAP
sm=lambda m:int(m/LEN*N)%N
def poles(m0,m1,step,flags=()):
    last_=None
    for j,m in enumerate(np.arange(m0,m1,step)):
        i=sm(m); E2=[]
        for sd in (1,-1):
            half=(L if sd>0 else RR)[i]; c=C[i]+LF[i]*sd*(half+1.75); y=walk_(c); k=home(c); lathe(k,c,[(.17,y),(.15,y+3),(.10,y+9.2),(.02,y+9.4)],7,(.15,.155,.155),'iron'); E2.append((c,y))
            if j%2==0: a=c-LF[i]*sd*2.6; beam(k,[c[0],y+8.5,c[1]],[a[0],y+9.3,a[1]],.09,(.15,.155,.155)); q=Pen(k,a-H[i]*.15,H[i],np.array([H[i][1],-H[i][0]])); q.box(0,.3,y+9.22,y+9.34,-.35,.35,(.45,.46,.46),'iron','lrud')
            if flags and j%2: q=Pen(k,c+LF[i]*sd*.12,LF[i]*sd,-H[i]); col=flags[(j+(sd>0))%len(flags)]; flat(q,B4(.1,y+4.6,1.0,y+7.4),0,col,'awning'); q=Pen(k,c+LF[i]*sd*1.12,-LF[i]*sd,H[i]); flat(q,B4(.0,y+4.6,.9,y+7.4),0,col,'awning'); beam(k,[c[0],y+7.45,c[1]],[(c+LF[i]*sd*1.05)[0],y+7.45,(c+LF[i]*sd*1.05)[1]],.05,(.15,.155,.155))
        k=home(C[i]); (c0,y0_),(c1,y1_)=E2; mid=[C[i][0],(y0_+y1_)/2+6.9,C[i][1]]; beam(k,[c0[0],y0_+7.9,c0[1]],mid,.035,(.03,.03,.03)); beam(k,mid,[c1[0],y1_+7.9,c1[1]],.035,(.03,.03,.03)); now=[[(C[i]+LF[i]*s*1.72)[0],(y0_+y1_)/2+6.75,(C[i]+LF[i]*s*1.72)[1]] for s in (1,-1)]
        if last_: [beam(k,a,b_,.03,(.03,.03,.03)) for a,b_ in zip(last_,now)]
        last_=now
walk_=lambda c:float(land(*c))
poles(118,392,27.)
poles(440,900,33.,((.62,.05,.22),(.05,.10,.35),(.70,.42,.05),(.06,.30,.30)))
# ---- The skyline: the towers that everybody sees from the bridge, with their real tops
def block(c,ax,w,l,y0,y1,front,col,seed=.3,cut=0.,roof_=(.20,.21,.22)):
    """A tower or a part of one: its middle, the way its first side runs, how long both sides are, from which height up to which. cut: corners cut off."""
    d=np.array(ax,float); d/=np.hypot(*d); o=np.array([-d[1],d[0]]); a,b=w/2,l/2; P=[(-a,-b),(a,-b),(a,b),(-a,b)] if not cut else [(-a+cut,-b),(a-cut,-b),(a,-b+cut),(a,b-cut),(a-cut,b),(-a+cut,b),(-a,b-cut),(-a,-b+cut)]; P=[np.array(c,float)+d*x+o*y for x,y in P]
    for p,q in zip(P,P[1:]+P[:1]): wall_face(kit('tower',c),p,q,y0,y1-y0,hexed(col),seed,high_code(dict(front=front)))
    roof_on(Polygon(P),y1,y1+.3,kit('roof',c),roof_,True)
def mast(c,y0,y1,w,rods=()):
    """A lattice of four posts with rungs, and thin rods on top of it."""
    s=kit('steel',c); g=(.42,.43,.44)
    for x,y in ((-1,-1),(1,-1),(1,1),(-1,1)): s.box([c[0]+x*w/2,y0,c[1]+y*w/2],(1,0),.5,y1-y0,.5,g)
    for h in np.arange(y0+3,y1,5.5): s.box([c[0],h,c[1]],(1,0),w+.5,.7,w+.5,g,True)
    for dx,top in rods: s.box([c[0]+dx,y1,c[1]],(1,0),.7,top-y1,.7,(.75,.75,.74))
G1=(.936,.351); U1=(-.351,.936); off=lambda c,x,y:(c[0]+G1[0]*x+U1[0]*y,c[1]+G1[1]*x+U1[1]*y); gl_=lambda *c:float(land(*c))-1
c1=(-197,473); y1=gl_(*c1); block(c1,G1,42,42,y1,193,'bands','#74838f',.2,3.); [block(off(c1,x,y),G1,w,l,y1,h,'glass','#3a6a9a',.6) for x,y,w,l,h in ((-9,-21,11,2.6,180),(12,-21,9,2.6,189),(21,-9,2.6,11,180),(21,10,2.6,10,189),(-21,0,2.6,14,180),(0,21,14,2.6,180))]; block(c1,G1,27,27,193,200,'bands','#a5a9ab',.2); block(c1,G1,14,14,200,204,'bands','#8b9299',.2); mast(c1,204,236,6.,((-2.2,264),(2.2,259)))
for c2,h2,t2 in (((-72,545),186,0),((-4,572),182,38)):      # Two brown towers with one square between them
    a2=np.radians(20.5+t2); g2=(np.cos(a2),np.sin(a2)); block(c2,g2,38,38,gl_(*c2),h2-7,'windows','#7d6c5c',.33,5.); block(c2,g2,37.4,37.4,h2-7,h2,'plain','#675848',.33,5.); block(c2,g2,16,16,h2,h2+4,'bands','#4a443d',.2)
c3=(-9,418); y3=float(land(-9,400))+20; block(off(c3,0,0),G1,16,36,y3,163,'glass','#4c86ba',.55); block(off(c3,-14.5,1),G1,13,33,y3,150,'glass','#3f76aa',.6); block(off(c3,14,-1),G1,12,31,y3,137,'glass','#3a6d9f',.65); block(off(c3,0,0),G1,15,34,163,166,'bands','#2f3d49',.2)
c4=(-300,590); y4=gl_(-300,555); block(c4,G1,42,42,y4,150,'glass','#4b7088',.6,5.); [block(off(c4,x,y),G1,12,12,y4,162,'windows','#a39f98',.3) for x in (-15,15) for y in (-15,15)]; block(c4,G1,32,32,150,186,'glass','#4b7088',.6,4.); block(c4,G1,22,22,186,205,'windows','#a39f98',.3,3.); block(c4,G1,11,11,205,218,'glass','#4b7088',.6); mast(c4,218,228,3.,((0,266),))
c5=(-732,-265); y5=1.; g5=(np.cos(3.1),np.sin(3.1)); block(c5,g5,52,36,y5,232,'glass','#3f719c',.6,6.); block(c5,g5,44,31,232,262,'glass','#3f719c',.6,5.); block(c5,g5,44.6,31.6,262,288,'glass','#c09438',.4,5.,(.5,.38,.15)); block(c5,g5,20,33,288,297,'glass','#c09438',.4)
# ---- Flinders Street and Swanston Street outside the barriers: tram tracks in pale concrete, yellow lines, kerbs
def strip(at_,s0,s1,d0,d1,col,up=.05,kind='stucco',step=4.,gap=0.):
    n=max(1,int((s1-s0)/step)); k=kit('home',at_((s0+s1)/2,0))
    for i in range(n):
        a,b=s0+(s1-s0)*i/n,s0+(s1-s0)*(i+1-gap)/n; P=[at_(a,d0),at_(b,d0),at_(b,d1),at_(a,d1)]; Q=[(p[0],float(land(*p))+up,p[1]) for p in P]; uv=[(a,d0),(b,d0),(b,d1),(a,d1)]; put(k,Q[:3],col,kind,uv[:3],(0,1,0)); put(k,[Q[0],Q[2],Q[3]],col,kind,[uv[0],uv[2],uv[3]],(0,1,0))
u6=np.array([-.355,.935]); u6/=np.hypot(*u6); v6=np.array([-u6[1],u6[0]]); at6=lambda s,d_:np.array([-479.,212.])+u6*s+v6*d_
for at_,s0,s1 in ((at,-74.,-9.),(at6,2.,100.)):
    for q in (-3.1,-1.03,1.03): strip(at_,s0,s1,q,q+2.07,(.30,.29,.27))
    for q in (-1.55,1.55):
        for g in (-.72,.72): strip(at_,s0,s1,q+g-.05,q+g+.05,(.05,.05,.055),.075,'iron')
    for q in (-3.45,3.33): strip(at_,s0,s1,q,q+.12,(.62,.40,.06),.075,'awning')
    for q in (-7.2,7.1): strip(at_,s0,s1,q,q+.12,(.62,.62,.60),.075,'awning',6.,.6)
    for q in (-11.,10.7): strip(at_,s0,s1,q,q+.3,(.40,.39,.37),.16)
# ---- Opposite the station: the row that runs down the north side of Flinders Street
def tall(s0,s1,d1,h,front,col,seed=.3,d0=16.,foot='#4a443c'):
    c=at((s0+s1)/2,(d0+d1)/2); y=gl_(*c); block(c,e_,s1-s0,d1-d0,y,y+h,front,col,seed,4.); k=home(at((s0+s1)/2,d0)); p=Pen(k,at(s0,d0),e_,-u_)
    flat(p,B4(0,y,s1-s0,y+5.),.06,hexed(foot),'stucco'); n=max(1,round((s1-s0)/4.5)); w=(s1-s0)/n
    for i in range(n): glass(p,B4(i*w+.35,y+1.4,(i+1)*w-.35,y+3.9),.09,0,(i*.37+seed)%1,(1,1),DK,.08)
    p.box(.2,s1-s0-.2,y+4.3,y+4.7,0,2.6,(.10,.105,.11),'stucco','lrud'); p.box(-.05,s1-s0+.05,y+h-.5,y+h+.7,-.3,.35,tuple(v*.92 for v in hexed(col)),'stucco','lrud')
CR=hexed('#dccb9c'); cu=at(-76,37); yu=gl_(*cu); hu=yu+42      # The cream flats behind the corner pub: blank slabs with windows in the slots between them
block(cu,e_,30,42,yu,hu,'windows','#bfb088',.35,4.); pu=Pen(home(at(-61,37)),at(-61,16),u_,e_)
for a,b in ((0,11.5),(16.5,27.),(32.,42.)): pu.box(a,b,yu,hu+1.2,-.2,5.5,CR,'stucco','lru')
for a,b in ((-30.,-17.),(-11.,5.5)): q=Pen(home(at(-70,16)),at(-61+a,16),e_,-u_); q.box(0,b-a,yu,hu+1.2,-.2,.7,CR,'stucco','lru')
PIP=hexed('#d6c6a0')      # Next to them an ornate house of red brick and cream, and then the rest of the row
tall(-105.,-92.5,34,17.5,'windows','#8a4a36',.2); q=Pen(home(at(-99,16)),at(-105,16),e_,-u_); yv=gl_(*at(-99,16))
for x in (0.,4.1,8.4,12.5): q.box(x-.35,x+.35,yv+5,yv+18.6,0,.5,PIP,'stucco','lru')
for y in (5.,9.2,13.4,17.2): q.box(0,12.5,yv+y,yv+y+.45,0,.6,PIP,'stucco','ud')
for x in (2.1,6.25,10.4): slab(q,Polygon([(x-1.9,yv+18.2),(x+1.9,yv+18.2),(x+1.2,yv+19.6),(x,yv+(22.6 if x==6.25 else 20.6)),(x-1.2,yv+19.6)]),-.4,.4,PIP,'stucco')
for i,(a,b,d1,h,f,c) in enumerate(((-119,-105,44,39,'windows','#8f4434'),(-131,-119,40,19,'windows','#c8a45c'),(-147,-131,48,26,'piers','#a99c86'),(-160,-147,42,16,'windows','#b98a72'),(-178,-160,50,33,'windows','#c9c2b0'),(-196,-178,46,52,'glass','#8fb0ac'),(-214,-196,44,24,'windows','#8d7f6a'),(-236,-214,50,37,'piers','#b7a98a'),(-262,-236,46,29,'bands','#cbc6ba'),(-284,-262,44,45,'windows','#6d625a'),(-312,-284,52,34,'windows','#b9ab8c'),(-345,-312,50,58,'glass','#5f7f94'),(-380,-345,50,30,'windows','#94705c'),(-420,-380,50,41,'bands','#a9a294'))): tall(a,b,d1,h,f,c,(i*.23)%.9+.05)
for s0,d0_,w,h,f,c in ((-560,-6,40,62,'glass','#7f9cab'),(-600,30,36,88,'windows','#a7a093'),(-545,36,34,44,'piers','#b9ab8c'),(-590,-46,44,74,'glass','#5d7d90'),(-530,-70,40,36,'windows','#9a8f80')): c_=at(s0,d0_); block(c_,e_,30,w,gl_(*c_)-2,h,f,c,.4)      # What closes the street far away
# The square at the corner: cobbles in the colours of the sandstone, in slanted fields
cob=np.random.default_rng(5); FR_=Polygon([at(9,-13.5),at(62,-13.5),at(62,-40),at(24,-44),at(12,-30)]); TON=((.36,.275,.215),(.32,.235,.185),(.39,.315,.25),(.285,.215,.175),(.35,.28,.235))
fld=[g for g in voronoi_polygons(MultiPoint([tuple(at(s,d)) for s,d in zip(cob.uniform(5,66,900),cob.uniform(-48,-10,900))])).geoms]
ROAD_=LineString(np.vstack([C,C[:1]])).buffer(9.)
for g in fld:
    g=g.buffer(-.03,join_style=2).intersection(FR_).difference(ROAD_)
    for g in getattr(g,'geoms',[g]):
        if g.area<.3: continue
        col=TON[int(cob.integers(5))]; c=g.centroid; k=kit('home',np.array([c.x,c.y]))
        for t in shapely.constrained_delaunay_triangles(g.segmentize(4.)).geoms:
            T=np.array(t.exterior.coords)[:3]; put(k,[(x,float(land(x,n))+.045,n) for x,n in T],col,'stucco',[tuple(v) for v in T],(0,1,0))
HIDE+=[dict(p=Polygon(CLEAR_[i]).buffer(0),h=h) for i,h in ((2,11.),(12,14.),(-1,13.)) for CLEAR_ in [W['clear']]]
