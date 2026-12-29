"""The buildings everybody knows, built by hand: heights and places from the city's scan, shapes from looking at photos. tools/city.py runs this with its own names in reach; the shapes come from tools/stone.py. Metres east, north, and above the river."""
SAND=(1.0,.70,.33); BRICK=(.42,.17,.105); COPPER=(.33,.40,.30); PALE=(1.0,.88,.68); WALL_=(.72,.51,.25); LEAD=(.30,.31,.31); STONE=(.62,.47,.31); SLATE=hexed('#5c6266'); DARK=(.030,.036,.042)
def ringed(k,c,prof,n,col,turn=0.,smooth=True):
    """A round or many-sided body from a list of (radius, height), from the bottom up."""
    a=np.arange(n+1)*2*np.pi/n+turn
    for (r0,y0_),(r1,y1_) in zip(prof[:-1],prof[1:]):
        L_=np.hypot(r1-r0,y1_-y0_); up=(r0-r1)/L_; out=(y1_-y0_)/L_
        for i in range(n):
            q=[[c[0]+r*np.cos(t),y,c[1]+r*np.sin(t)] for r,y,t in ((r0,y0_,a[i+1]),(r0,y0_,a[i]),(r1,y1_,a[i]),(r1,y1_,a[i+1]))]; j=k.k; nv=np.cross(np.subtract(q[1],q[0]),np.subtract(q[2] if r1>.01 else q[2],q[0])); m=(a[i]+a[i+1])/2
            if nv@np.array([np.cos(m)*out,up,np.sin(m)*out])>0: q=[q[1],q[0],q[3],q[2]]; t=(a[i],a[i+1],a[i+1],a[i])
            else: t=(a[i+1],a[i],a[i],a[i+1])
            k.quad(q,col=col)
            if smooth: k.n[j:j+4]=[np.array([np.cos(u)*out,up,np.sin(u)*out]) for u in t]
def dome(k,c,r,y,h,n,col,turn=0.,steps=6): ringed(k,c,[(max(r*np.cos(t),.02),y+h*np.sin(t)) for t in np.linspace(0,np.pi/2,steps+1)],n,col,turn)
def block(a,b,deep,y,h,mat,col,cd=(0,0),seed=.4,top=None):
    """Four walls, `deep` metres back from the line a to b (seen from the front: a on the left), and a flat roof."""
    d=(b-a)/np.hypot(*(b-a)); back=np.array([-d[1],d[0]])*deep; P=[a,b,b+back,a+back]; k=kit(mat,(a+b)/2)
    for i in range(4): wall_face(k,P[i],P[(i+1)%4],y,h,col,seed,cd)
    q=[P[0],P[1],P[2],P[3]]; kit('roof',(a+b)/2).quad([[p[0],y+h,p[1]] for p in q],col=top or LEAD)
def boxed(m,y,d,w,h,deep,col,mat='concrete'): kit(mat,m).box([m[0],y,m[1]],d,w,h,deep,col,True)
def pane(m,o,y,h,w,col=DARK,arch=False,n=10):
    """Dark glass standing just in front of a wall, square or with a round head."""
    d=np.array([-o[1],o[0]]); k=kit('steel',m); a,b=m-d*w/2,m+d*w/2; f=lambda p,y_:[p[0],y_,p[1]]; k.quad([f(a,y),f(b,y),f(b,y+h),f(a,y+h)],col=col)
    if arch:
        for i in range(n): t,u=np.pi*i/n,np.pi*(i+1)/n; p,q=m+d*np.cos(t)*w/2,m+d*np.cos(u)*w/2; k.quad([f(m,y+h),f(p,y+h+np.sin(t)*w/2),f(q,y+h+np.sin(u)*w/2),f(m,y+h)],col=col)
# --- St Paul's: two spires to the street, the tall one over the middle
def spire(c,d,w,y,wall,tip,col):
    o=np.array([-d[1],d[0]]); block(c-o*w/2-d*w/2,c-o*w/2+d*w/2,w,y,wall-y,'facade',SW,code(dict(wall='plaster',paint='none',floors=max(int((wall-y)/9),2),ground='plain',arched=True)),.30,SLATE); s=[d*i+o*j for i in (-1,1) for j in (-1,1)]
    for v in s: p=c+v*(w/2-.3); boxed(p,y,d,1.5,wall-y+1.2,1.5,tuple(np.array(col)*.92)); ringed(kit('concrete',p),p,[(.75,wall+1.2),(.03,wall+1.2+w*.62)],6,col,0,False)
    for q in (.38,.7,.985): boxed(c,y+(wall-y)*q,d,w+.7,.5,w+.7,tuple(np.array(col)*1.06))
    ringed(kit('concrete',c),c,[(w*.47,wall),(w*.33,wall+(tip-wall)*.33),(w*.30,wall+(tip-wall)*.34),(.10,tip)],8,col,np.arctan2(d[1],d[0])+np.pi/8,False); boxed(c,tip-.2,d,.14,2.6,.14,(.55,.47,.25),'steel'); boxed(c,tip+1.3,d,1.2,.14,.14,(.55,.47,.25),'steel')
d=np.array([.943,.334]); q=np.array([-d[1],d[0]]); y=float(land(-452,216))-1; G_=code(dict(wall='plaster',paint='none',floors=2,ground='plain',arched=True)); SW=(.44,.33,.21)
def nave(a,b,wide,eave,ridge,col=SW):
    """A long house with a steep roof from a to b, along its middle."""
    v=(b-a)/np.hypot(*(b-a)); o=np.array([v[1],-v[0]])*wide/2; P=[a+o,b+o,b-o,a-o]; k=kit('facade',(a+b)/2); r=kit('roof',(a+b)/2); co=kit('concrete',(a+b)/2)
    for i in range(4): wall_face(k,P[i],P[(i+1)%4],y,eave-y,col,.3,G_)
    e=o*1.05; r.quad([[*(a+e)[:1],eave,(a+e)[1]],[(b+e)[0],eave,(b+e)[1]],[b[0],ridge,b[1]],[a[0],ridge,a[1]]],col=SLATE); r.quad([[(b-e)[0],eave,(b-e)[1]],[(a-e)[0],eave,(a-e)[1]],[a[0],ridge,a[1]],[b[0],ridge,b[1]]],col=SLATE)
    for m,s,z in ((a,1,-v),(b,-1,v)): p,g=m+o*s,m-o*s; p,g=(g,p); co.quad([[p[0],eave,p[1]],[g[0],eave,g[1]],[m[0],ridge+.4,m[1]],[m[0],ridge+.4,m[1]]],col=STONE); pane(m+z*.12,z,y+11,4.,4.2,arch=True)
    n=int(np.hypot(*(b-a))//5.5)
    for i in range(n+1):
        for s in (1,-1): p=a+(b-a)*i/n+o*s*1.03; boxed(p,y,v,1.0,eave-y-1,1.5,STONE)
A0=np.array([-450.8,229.]); nave(A0-q*4,A0+q*72,12.5,25.,36.5); nave(A0-q*1,A0+q*68,25.,18.,19.5); nave(np.array([-471.,280.6])-d*8,np.array([-471.,280.6])+d*28,12.,25.,36.5)
spire(np.array([-459.3,229.]),d,8.2,y,46.,69.,STONE); spire(np.array([-444.,234.6]),d,8.2,y,46.,69.,STONE); spire(np.array([-471.,280.6]),d,12.5,y,55.,98.,STONE)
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
    g=(w-.24*(n-1))/n; H=[hole(x-w/2+g/2+i*(g+.24),y,g,h) for i in range(n)]; slab(p,B4(x-w/2-.34,y-.22,x+w/2+.34,y+h+.34).difference(shapely.union_all(H)),0,z,PALE); [glass(p,q,.02,0,(own+.29*i)%1,(0,1),DARKGREEN,.07) for i,q in enumerate(H)]; p.box(x-w/2-.5,x+w/2+.5,y-.40,y-.18,0,z+.22,PALE); p.box(x-w/2-.5,x+w/2+.5,y+h+.30,y+h+.48,0,z+.16,PALE)
def tall(p,x,r,own,y=Y,z=.42,spring=11.2,low=2.9):
    """The tall window of the station: a row of three below, a round head above, in one stone frame."""
    fr=hole(x,y+6.35,2*r,spring-6.35,True,14); slab(p,shapely.union_all([hole(x,y+6.15,2*r+1.0,spring-6.15,False),ring(x,y+spring,0,r+.5,16)]).difference(fr),0,z,CREAM); arch(p,x,y+spring,r+.06,r+.62,z-.02,z+.10,PALE,11); flat(p,fr,.0,CREAM,'trim',.8); g=(2*r-.7)/3
    for i in range(3):
        c=x+(i-1)*(g+.25); q=hole(c,y+6.8,g-.12,2.5); glass(p,q,.03,0,(own+i*.3)%1,(0,1),DARKGREEN,.08); u=hole(c,y+10.3,g-.12,1.5+(r*.62 if i==1 else r*.18),True,8); glass(p,u,.03,0,(own+i*.3+.15)%1,(0,1),DARKGREEN,.08)
        if i<2: [column(p,c+g/2+.125,.18,y+y0,y+y1,.10,PALE,6) for y0,y1 in ((6.6,9.5),(10.2,12.0))]
    p.box(x-r,x+r,y+9.45,y+10.2,0,.26,PALE); p.box(x-r-.2,x+r+.2,y+6.2,y+6.62,0,z+.2,PALE)
def side(a,b,own):
    """A wall beside the entrance: a door with a round head, the tall window between brick, piers at both ends."""
    p,w=pen(a,b); r=min((w-3.9)/2,1.8); m=w/2; dr=min(r*.92,1.7); door=hole(m,Y,2*dr,2.35,True); pi=1.45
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
    for i in range(n+1): x=np.clip(i*bw,.5,w-.5); p.box(x-.5,x+.5,-1.,y+eave-2.1,-.5,.42,CREAM,'courses'); p.box(x-.62,x+.62,y+eave-3.0,y+eave-2.2,0,.6,PALE); p.box(x-.5,x+.5,y+eave,y+eave+1.4,-.6,.3,CREAM); p.box(x-.6,x+.6,y+eave+1.25,y+eave+1.45,-.7,.4,PALE)
    for i in range(n):
        m=(i+.5)*bw; o=(i*.317+s0*.01)%1; glass(p,B4(m-bw/2+.7,y+.5,m+bw/2-.7,y+4.4),-.4,6,o,(2,0),DARKGREEN,.10)
        if any(abs(m-g)<4.5 for g in gables): continue
        lights(p,m,y+6.9,bw-2.0,2.4,3,.22,o); H=[hole(m+(j-1)*(bw-1.7)/3,y+10.6,(bw-2.0)/3-.34,1.8,True,8) for j in range(3)]; slab(p,B4(m-bw/2+.75,y+10.2,m+bw/2-.75,y+12.4).difference(shapely.union_all(H)),0,.10,PALE) if near else None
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
b=W['bridges'][0]; bp,bq=np.array(b['line'],float); bw=float(np.hypot(*(bq-bp))); bd=(bq-bp)/bw; bo=np.array([-bd[1],bd[0]]); hf=b['half']; pier=4.2; n=3; span=(bw-pier*(n-1))/n; GREY=(.40,.45,.46); PALEG=(.56,.60,.59); RED=(.27,.035,.03); DARKS=(.115,.092,.066); GRANITE=(.20,.155,.105); GREEN=(.055,.082,.066); SAND_=(.58,.50,.39)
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
            flat(q,B4(-.02,-2.,w_+.02,y),.0,(.15,.14,.125),'courses',.85); q.box(-.02,w_+.02,y-.05,y+.28,-.75,.14,(.36,.34,.30),'stone')

# ---- Hamer Hall: a round house of sandy concrete, its walls in bands with dark slots between them
Hc=np.array([-430.,-105.]); hr=31.; hy=float(land(-400,-85)); CON_=(.50,.425,.31); SLOT=(.035,.033,.030); k=home(Hc)
for r0,y0_,y1_,c_ in ((hr-3,-8,3.4,SLOT),(hr+4.2,3.4,4.9,CON_),(hr,4.9,8.6,CON_),(hr-2.6,8.6,10.4,SLOT),(hr,10.4,13.2,CON_),(hr-2.6,13.2,14.6,SLOT),(hr+.5,14.6,17.4,CON_)):
    lathe(k,Hc,[(max(r0-3.5,.1),hy+y0_),(r0,hy+y0_),(r0,hy+y1_),(max(r0-3.5,.1),hy+y1_)],56,c_,'plaster' if c_ is CON_ else 'door')
lathe(k,Hc,[(hr,hy+17.3),(.1,hy+17.6)],40,(.33,.31,.28),'roof'); lathe(k,Hc,[(16,hy+17.3),(16,hy+20.5),(.1,hy+20.7)],32,CON_,'plaster')
for i in range(28):
    t=2*np.pi*i/28; o=np.array([np.cos(t),np.sin(t)]); d=np.array([-o[1],o[0]]); q=Pen(k,Hc+o*(hr-2.7)-d*.55,d,o)
    for a,b_ in ((8.6,10.4),(13.2,14.6)): q.box(0,1.1,hy+a,hy+b_,0,2.5,CON_,'plaster','lr')
    if i%2: column(q,.55,.6,hy-8,hy+3.4,.42,CON_,8,'plaster')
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
    for h0,h1 in zip((7,9.2,12,15.5),(9.2,12,15.5,20)): p0,p1,p2,p3=f(0,h0),f(1,h0),f(1,h1),f(0,h1); put(k,[p0,p1,p2],(.36,.25,.115),'shingles',[(0,0),(9,0),(9,4)],(n_[0],.8,n_[1])); put(k,[p0,p2,p3],(.36,.25,.115),'shingles',[(0,0),(9,4),(0,4)],(n_[0],.8,n_[1]))
    for i in range(4): beam(k,f(i/4,7,1),f((i+.5)/4,3.6 if i in(0,3) else 5.2,1.06),.3,WHITE); beam(k,f((i+1)/4,7,1),f((i+.5)/4,3.6 if i in(0,3) else 5.2,1.06),.3,WHITE)
E_=np.array(Polygon(B[105]['p']).simplify(1.2).exterior.coords)[:-1]; E_=E_ if Polygon(E_).exterior.is_ccw else E_[::-1]
for a,b_ in zip(E_,np.roll(E_,-1,0)):
    q,w_=pen(a,b_); flat(q,B4(0,my-4,w_,my+3.6),-1.8,SLOT,'door'); q.box(-.3,w_+.3,my+3.4,my+6.3,-2.,.5,(.42,.37,.29),'plaster','ud'); [column(q,x,-.6,my-4,my+3.4,.35,(.42,.37,.29),8,'plaster') for x in np.arange(2,w_-1,6.5)]
for t in shapely.constrained_delaunay_triangles(Polygon(E_)).geoms: put(k,[(x,my+6.2,n) for x,n in list(t.exterior.coords)[:3]],(.33,.31,.28),'roof',[(x,n) for x,n in list(t.exterior.coords)[:3]],(0,1,0))
# ---- Palms in the gardens at both ends of the bridge
r_=np.random.default_rng(12); PALMS=[(-366,-58),(-359,-66),(-363,-76),(-352,-60),(-354,-76),(-346,-68),(-343,-82),(-350,-90),(-338,-60),(-331,-74),(-458,52),(-465,42),(-455,38),(-470,54),(-300,-86),(-281,-84),(-262,-80),(-205,-88),(-150,-92)]
for c in PALMS:
    g=shapely.geometry.Point(c)
    if drive.distance(g)<3.2 or any(Polygon(q[0]).contains(g) for q in WATER['river']) or any(ALL[j].distance(g)<1 for j in TREE.query(g.buffer(2))) or near_pit(c)<4: print('no palm',c); continue
    palm(kit('palm',c),home(c),np.array(c,float),float(land(*c)),r_.uniform(4.5,8.5),r_)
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
sm=lambda m:int(m/LEN*N)%N
def poles(m0,m1,step,flags=()):
    last_=None
    for j,m in enumerate(np.arange(m0,m1,step)):
        i=sm(m); E2=[]
        for sd in (1,-1):
            half=(L if sd>0 else RR)[i]; c=C[i]+LF[i]*sd*(half+1.75); y=walk_(c); k=home(c); lathe(k,c,[(.17,y),(.15,y+3),(.10,y+9.2),(.02,y+9.4)],7,(.36,.37,.37),'iron'); E2.append((c,y))
            if j%2==0: a=c-LF[i]*sd*2.6; beam(k,[c[0],y+8.5,c[1]],[a[0],y+9.3,a[1]],.09,(.36,.37,.37)); q=Pen(k,a-H[i]*.15,H[i],np.array([H[i][1],-H[i][0]])); q.box(0,.3,y+9.22,y+9.34,-.35,.35,(.45,.46,.46),'iron','lrud')
            if flags and j%2: q=Pen(k,c+LF[i]*sd*.12,LF[i]*sd,-H[i]); col=flags[(j+(sd>0))%len(flags)]; flat(q,B4(.1,y+4.6,1.0,y+7.4),0,col,'awning'); q=Pen(k,c+LF[i]*sd*1.12,-LF[i]*sd,H[i]); flat(q,B4(.0,y+4.6,.9,y+7.4),0,col,'awning'); beam(k,[c[0],y+7.45,c[1]],[(c+LF[i]*sd*1.05)[0],y+7.45,(c+LF[i]*sd*1.05)[1]],.05,(.36,.37,.37))
        k=home(C[i]); (c0,y0_),(c1,y1_)=E2; mid=[C[i][0],(y0_+y1_)/2+6.9,C[i][1]]; beam(k,[c0[0],y0_+7.9,c0[1]],mid,.035,(.03,.03,.03)); beam(k,mid,[c1[0],y1_+7.9,c1[1]],.035,(.03,.03,.03)); now=[[(C[i]+LF[i]*s*1.72)[0],(y0_+y1_)/2+6.75,(C[i]+LF[i]*s*1.72)[1]] for s in (1,-1)]
        if last_: [beam(k,a,b_,.03,(.03,.03,.03)) for a,b_ in zip(last_,now)]
        last_=now
walk_=lambda c:float(land(*c))
poles(118,392,27.)
poles(440,900,33.,((.62,.05,.22),(.05,.10,.35),(.70,.42,.05),(.06,.30,.30)))
