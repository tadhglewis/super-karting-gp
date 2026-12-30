"""The buildings of Chicago everybody knows, built by hand: places and heights from the map and the scan, shapes from looking at photos. tools/city.py runs this with its own names in reach; the shapes come from tools/stone.py. Metres east, north, and up."""
from stone import *
import shapely
from shapely import box as B4
def home(p): k=kit('home',p); k.fine=near_kit('home',p); return k
def pen(a,b): a,b=np.array(a,float),np.array(b,float); w=float(np.hypot(*(b-a))); d=(b-a)/w; return Pen(home((a+b)/2),a,d,np.array([d[1],-d[0]])),w      # a is on the left for who stands in front of it
LIME=(.445,.43,.395); PALE=(.56,.545,.51); SHADE=(.335,.32,.29); DARK=(.03,.032,.035); BRONZE=(.10,.17,.135); METAL=(.33,.37,.38)
Y=float(land(163,-5))-.1; TOP=Y+17.6
# ---- The Art Institute: long blank walls with an arcade, a gable over three arches, two lions
def arcade(p,w,n,windows=True):
    """One wing: windows between rough stones below, blind arches between pilasters above, names in the frieze, a deep cornice."""
    s=w/n; H=[hole(s*(i+.5),Y+8.2,s*.62,3.4,True) for i in range(n)]
    flat(p,B4(0,Y-1.5,w,Y+7.),0,SHADE,'stone'); flat(p,B4(0,Y+7.,w,TOP),-.45,SHADE,'stone'); slab(p,B4(0,Y+7.9,w,TOP-1.2).difference(shapely.union_all(H)),-.45,0,LIME,'stone')
    for y in np.arange(Y+.9,Y+6.6,1.15): p.box(0,w,y,y+.10,0,.05,PALE,'stone','ud')
    p.run(0,w,[(0,Y+6.6),(.22,Y+6.7),(.35,Y+7.),(.35,Y+7.35),(.12,Y+7.5),(.12,Y+7.9),(0,Y+7.95)],PALE)
    for i in range(n):
        x=s*(i+.5); r=s*.31; arch(p,x,Y+11.6,r,r+.42,0,.18,PALE)
        if windows: g=hole(x,Y+2.6,1.7,2.9); slab(p,B4(x-1.15,Y+2.2,x+1.15,Y+6.).difference(g),0,.16,PALE,'stone'); glass(p,g,.03,0,(i*.37)%1,(1,1),DARK)
        for x_ in (s*i,)+((w,) if i==n-1 else ()):
            a,b=max(x_-s*.13,0),min(x_+s*.13,w); p.box(a,b,Y+8.,Y+11.35,0,.24,LIME,'stone'); p.box(max(a-.1,0),min(b+.1,w),Y+11.35,Y+11.75,0,.38,PALE,'stone'); c=shapely.geometry.Point(x_,Y+13.2)
            if 0<i: slab(p,c.buffer(.42).difference(c.buffer(.2)),0,.16,PALE,'stone')
    crown(p,w)
def crown(p,w,ends=True):
    p.run(0,w,[(0,TOP-3.2),(.16,TOP-3.1),(.16,TOP-2.8),(0,TOP-2.7)],PALE); p.run(0,w,[(0,TOP-1.3),(.18,TOP-1.2),(.18,TOP-.95),(.5,TOP-.8),(.9,TOP-.45),(1.0,TOP-.3),(1.0,TOP),(.0,TOP+.1)],PALE); n=int(w/.8); [p.fine.box(w*(i+.5)/n-.18,w*(i+.5)/n+.18,TOP-.95,TOP-.62,.1,.55,PALE,'stone') for i in range(n)]
for a,b,n in (((164.8,44.9),(165.5,9.7),7),((165.7,-18.8),(166.3,-53.1),7)): p,w=pen(a,b); arcade(p,w,n)
for a,b,n in (((166.3,-53.1),(220.8,-52.),11),((219.3,45.8),(164.8,44.9),11)): p,w=pen(a,b); arcade(p,w,n)
for a,b in (((220.8,-52.),(220.4,-35.5)),((220.4,-35.5),(225.8,-35.5)),((225.8,-35.5),(224.6,30.2)),((224.6,30.2),(219.4,30.2)),((219.4,30.2),(219.3,45.8))): p,w=pen(a,b); flat(p,B4(0,Y-1.5,w,TOP),0,SHADE,'stone')
q_=Polygon([(219.3,45.8),(219.4,30.2),(224.6,30.2),(225.8,-35.5),(220.4,-35.5),(220.8,-52.),(166.3,-53.1),(165.6,9.7),(164.8,44.9)]); roof_on(q_,TOP-.1,TOP+.1,kit('roof',(192,0)),METAL,True)
def hip(x0,x1,n0,n1,y,h,col):      # The glass and metal roofs behind the cornice
    k=home(((x0+x1)/2,(n0+n1)/2)); r=min(x1-x0,n1-n0)/2; long_=n1-n0>x1-x0; m0,m1=((x0+x1)/2,n0+r) if long_ else (x0+r,(n0+n1)/2),((x0+x1)/2,n1-r) if long_ else (x1-r,(n0+n1)/2)
    V=lambda p,z: (p[0],z,p[1]); E=[((x0,n0),(x1,n0)),((x1,n0),(x1,n1)),((x1,n1),(x0,n1)),((x0,n1),(x0,n0))]
    for (a,b),n_ in zip(E,((0,-1),(1,0),(0,1),(-1,0))):
        T=sorted([m0,m1],key=lambda m:np.hypot(m[0]-b[0],m[1]-b[1])); two=(long_ and n_[0]!=0) or (not long_ and n_[1]!=0); N=(n_[0]*h,r,n_[1]*h); L_=np.hypot(b[0]-a[0],b[1]-a[1]); s_=np.hypot(r,h)
        if two: put(k,[V(a,y),V(b,y),V(T[0],y+h)],col,'trim',[(0,0),(L_,0),(L_-r,s_)],N); put(k,[V(a,y),V(T[0],y+h),V(T[1],y+h)],col,'trim',[(0,0),(L_-r,s_),(r,s_)],N)
        else: put(k,[V(a,y),V(b,y),V(T[0],y+h)],col,'trim',[(0,0),(L_,0),(L_/2,s_)],N)
hip(168,218,14,43,TOP,3.4,METAL); hip(168,218,-50,-22,TOP,3.4,METAL)
# The middle: it stands out four metres
p,w=pen((161.2,9.7),(161.4,-18.9)); m=w/2; big=[hole(m+x,Y+7.9,3.1,4.6,True) for x in (-4.6,0,4.6)]; doors=[hole(m+x,Y+1.4,2.5,2.9,True) for x in (-4.6,0,4.6)]
flat(p,B4(0,Y-1.5,w,TOP).difference(shapely.union_all(big+doors)),0,LIME,'stone')
for i,h in enumerate(big): rim(p,h.exterior.coords[:-1],-1.7,0,LIME,'stone'); glass(p,h,-1.7,0,.2+.3*i,(2,3),DARK,.09); arch(p,m+(-4.6,0,4.6)[i],Y+12.5,1.55,2.05,0,.22,PALE)
for i,h in enumerate(doors): rim(p,h.exterior.coords[:-1],-1.2,0,LIME,'stone'); glass(p,h,-1.2,0,.1+.3*i,(1,2),BRONZE,.12); arch(p,m+(-4.6,0,4.6)[i],Y+4.3,1.25,1.7,0,.16,PALE)
for x in (-6.9,-2.3,2.3,6.9): column(p,m+x,.35,Y+7.9,Y+12.4,.42,PALE,12,'stone'); p.box(m+x-.6,m+x+.6,Y+12.4,Y+12.9,-.1,.8,PALE,'stone')
for x in (m-10.8,m+10.8):
    g=hole(x,Y+1.9,1.9,3.,True); slab(p,g.buffer(.45,join_style=2).difference(g),0,.2,PALE,'stone'); glass(p,g,.03,0,.4,(1,2),DARK); slab(p,B4(x-1.7,Y+12.4,x+1.7,Y+14.2).difference(B4(x-1.45,Y+12.65,x+1.45,Y+13.95)),0,.16,PALE,'stone'); [p.fine.box(x-1.2+.62*j,x-1.2+.62*j+.4,Y+12.8,Y+13.8-.15*(j%2),0,.14,PALE,'stone') for j in range(4)]
for y in np.arange(Y+.9,Y+6.6,1.15): p.box(0,m-6.8,y,y+.1,0,.05,PALE,'stone','ud'); p.box(m+6.8,w,y,y+.1,0,.05,PALE,'stone','ud')
p.run(0,w,[(0,Y+6.6),(.22,Y+6.7),(.35,Y+7.),(.35,Y+7.35),(.12,Y+7.5),(.12,Y+7.9),(0,Y+7.95)],PALE); crown(p,w)
T=Polygon([(-.6,TOP),(w+.6,TOP),(m,TOP+7.4)]); flat(p,T.buffer(-.6,join_style=2),.1,SHADE,'stone'); slab(p,T.difference(T.buffer(-.75,join_style=2)),.05,1.,PALE,'stone'); flat(p,Polygon([(m-1.2,TOP+7.2),(m+1.2,TOP+7.2),(m,TOP+9.2)]),.9,PALE,'stone'); flat(p,Polygon([(m-1.2,TOP+7.2),(m,TOP+9.2),(m+1.2,TOP+7.2)]),.9,PALE,'stone')
k=home((172,-4)); L_=np.hypot(w/2+.6,7.4)
for x0,s_ in ((-.6,-1),(w+.6,1)):
    A_,B_,C_,D_=[np.array(p.at(*v)) for v in ((x0,1.,TOP),(x0,-26.,TOP),(m,-26.,TOP+7.4),(m,1.,TOP+7.4))]; nn=np.array([p.d[0]*s_*7.4,w/2,p.d[1]*s_*7.4]); put(k,[A_,B_,C_],METAL,'trim',[(0,0),(27,0),(27,L_)],nn); put(k,[A_,C_,D_],METAL,'trim',[(0,0),(27,L_),(0,L_)],nn)
for a,b in (((165.4,9.7),(161.2,9.7)),((161.4,-18.9),(165.7,-18.8))): r,wr=pen(a,b); flat(r,B4(0,Y-1.5,wr,TOP),0,LIME,'stone'); crown(r,wr)
for i in range(8): p.box(m-7.2,m+7.2,Y-.3+.2*i,Y-.1+.2*i,0,4.4-.5*i,PALE,'stone','lru')      # The steps
for x in (m-8.6,m+8.6): p.box(x-1.5,x+1.5,Y-.3,Y+2.,-.1,7.6,LIME,'stone','lru'); p.box(x-1.65,x+1.65,Y+2.,Y+2.25,-.1,7.75,PALE,'stone','lru')
for i,x in enumerate((-6.9,-2.3,2.3,6.9)):      # Flags on slanted poles, without any country's colours
    a_=p.at(m+x,.6,Y+7.6); b_=p.at(m+x,5.0,Y+12.3); beam(p.k,a_,b_,.12,(.62,.62,.60)); q0,q1=np.array(p.at(m+x,2.2,Y+9.3)),np.array(p.at(m+x,4.9,Y+12.2)); q2,q3=q1-[0,3.4,0],q0-[0,2.9,0]; col=((.55,.06,.05),(.60,.60,.57),(.08,.16,.34),(.30,.45,.60))[i]
    for sg in (1,-1): put(p.k,[q0+p_ for p_ in (0,)]+[q1,q2],col,'awning',[(0,1),(1,1),(1,0)],(0,0,sg)); put(p.k,[q0,q2,q3],col,'awning',[(0,1),(1,0),(0,0)],(0,0,sg))
def lion(x,z,y,turn):
    """A green bronze lion that stands and looks at the street, half again as large as life."""
    S_=1.45; at=lambda f,u,s: (lambda q:(q[0],q[1],q[2]))(p.at(x+s*S_,z+f*S_,y+u*S_)); k=p.k; o_=p.o; B_=lambda f,u,s,r: blob(k,at(f,u,s),tuple(v*S_ for v in r),BRONZE,o_)
    B_(-.1,1.45,0,(1.35,.52,.46)); B_(1.0,1.75,0,(.62,.78,.60)); B_(1.45,2.35,0,(.46,.46,.40)); B_(1.88,2.25,0,(.26,.22,.22)); B_(-1.1,1.45,0,(.5,.55,.48))
    for f,s in ((1.05,.3),(1.25,-.3),(-1.15,.3),(-1.35,-.3)): a_,b_=at(f,1.3,s),at(f+.05,.05,s); beam(k,a_,b_,.30*S_,BRONZE); B_(f+.18,.12,s,(.26,.13,.17))
    beam(k,at(-1.5,1.6,0),at(-1.95,.6,0),.10,BRONZE); B_(-1.98,.5,0,(.14,.2,.14))
lion(m-8.6,4.3,Y+2.25,1); lion(m+8.6,4.3,Y+2.25,-1)
# ---- A silver train that waits at the platform
def train(line,s0,cars,y=5.9+1.35,track=1.65):
    q=along(smooth(np.array(line,float)) if len(line)>3 else np.array(line,float),1.); hd=np.gradient(q,axis=0); hd/=np.linalg.norm(hd,axis=1)[:,None]; SIL=(.27,.28,.29); GLA=(.05,.06,.07)
    for c_ in range(cars):
        i=int(s0+c_*15.2+7.3); d=hd[i]; o=np.array([-d[1],d[0]]); c=q[i]+o*track; g=float(land(*q[i]))+y; L=14.6; W_=2.8; k=home(c)
        for sd in (1,-1):
            n_=o*sd; dd=np.array([-n_[1],n_[0]]); r=Pen(k,c+n_*W_/2-dd*L/2,dd,n_); flat(r,B4(0,g+.75,L,g+3.3),0,SIL,'trim'); [r.fine.box(.2,L-.2,g+u,g+u+.05,0,.03,(.17,.18,.19),'trim','ud') for u in (.95,1.12,1.29,1.46)]
            for x in (1.7,5.0,8.1,9.6,12.9): flat(r,B4(x-.75,g+1.8,x+.75,g+2.75),.02,GLA,'trim')
            for x in (3.3,11.3): flat(r,B4(x-.62,g+.85,x+.62,g+2.95),.015,(.21,.22,.23),'trim'); flat(r,B4(x-.48,g+1.75,x-.06,g+2.8),.03,GLA,'trim'); flat(r,B4(x+.06,g+1.75,x+.48,g+2.8),.03,GLA,'trim')
            e=d*sd; r=Pen(k,c+e*L/2-np.array([-e[1],e[0]])*W_/2,np.array([-e[1],e[0]]),e); flat(r,B4(0,g+.75,W_,g+3.3),0,(.34,.35,.36),'trim'); flat(r,B4(.25,g+1.75,.95,g+2.8),.02,GLA,'trim'); flat(r,B4(1.05,g+.9,1.75,g+2.85),.02,(.30,.31,.32),'trim'); flat(r,B4(1.85,g+1.75,2.55,g+2.8),.02,GLA,'trim'); flat(r,B4(.7,g+2.95,2.1,g+3.2),.03,(.03,.22,.09),'trim')
            for x in (-.62,.62): pass
        for a,b,z0,z1 in ((-1.4,-.95,3.3,3.55),(-.95,.95,3.55,3.66),(.95,1.4,3.55,3.3)):
            P=[c+o*a-d*L/2,c+o*a+d*L/2,c+o*b+d*L/2,c+o*b-d*L/2]; V=[(v[0],g+z,v[1]) for v,z in zip(P,(z0,z0,z1,z1))]; put(k,V[:3],(.42,.43,.435),'trim',[(0,0),(1,0),(1,1)],(0,1,0)); put(k,[V[0],V[2],V[3]],(.42,.43,.435),'trim',[(0,0),(1,1),(0,1)],(0,1,0))
        s_=kit('steel',c); s_.box([c[0],g+.05,c[1]],d,L*.8,.7,2.1,(.06,.06,.062),True)
train(W['rail'][0],398-60,4); train(W['rail'][0],398-178,4,track=-1.65)
# Pale paving before the Art Institute and along the park, with beds of box and flowers in stone kerbs
pv=B4(138,-134,163,122).union(B4(138,150,161,262)).difference(drive.buffer(4.4)).difference(shapely.unary_union([Polygon(g) for g in W['grass']])); pv=pv.difference(shapely.unary_union([ALL[j] for j in TREE.query(pv)])); lay(kit,land,pv,12.,.05,(.30,.292,.275),'stone')
for a_ in (139.,152.):      # Zebra crossings over the streets that end at the park
    for n0_,n1_ in ((125.,147.),(-154.,-137.)):
        z_=shapely.unary_union([B4(a_,n_,a_+3.4,n_+.6) for n_ in np.arange(n0_,n1_,1.25)]).difference(drive.buffer(4.4)); lay(kit,land,z_,12.,.05,(.50,.50,.48),'trim') if not z_.is_empty else None
for n_ in [*range(-126,-60,13),*range(66,120,13),*range(158,258,13)]:
    q_=B4(154.4,n_,158.4,n_+8.); k=home((156,n_+4)); y=float(land(156,n_+4))
    if not pv.contains(q_): continue
    p_=Pen(k,(154.4,n_+8.),(0,-1.),(-1.,0)); p_.box(0,8,y-.2,y+.55,-4.,0,(.42,.41,.385),'stone','lru'); r_=Pen(k,(158.4,n_),(0,1.),(1.,0)); r_.face(0,8,y-.2,y+.55,0,(.42,.41,.385),'stone')
    p_.box(.35,7.65,y+.5,y+1.25,-3.65,-.35,(.055,.095,.035),'tile','lru'); r_.face(.35,7.65,y+.5,y+1.25,-.35,(.055,.095,.035),'tile'); [blob(k,p_.at(.8+.8*i,-.75,y+1.2),(.34,.24,.34),((.50,.13,.04),(.50,.30,.05),(.42,.05,.12))[i%3],(1,0),6,3) for i in range(9)]
# ---- The skyline: the towers that end the streets, with their real tops
G=(1.,-.017); y0=float(land(0,390))-1; at_=lambda c,x,y:(c[0]+x,c[1]+y)
c1=(-38,1028); BL='#7fa3b8'; block(c1,G,62,44,y0,y0+62,'glass',BL,.6,6.); block(c1,G,54,40,y0+62,y0+110,'glass',BL,.6,9.); block(c1,G,46,37,y0+110,y0+200,'glass',BL,.6,10.); block(c1,G,40,34,y0+200,y0+341,'glass',BL,.6,11.); block(c1,G,24,20,y0+341,y0+357,'bands','#8d9ea8',.3,5.); mast(c1,y0+357,y0+362,2.4,((0,y0+423),))
c2=(-826,-96); DK_='#26282b'
for x in (-1,0,1):
    for y in (-1,0,1): h={(-1,1):205,(1,-1):205,(1,1):270,(-1,-1):270,(0,1):368,(0,-1):368,(1,0):368,(-1,0):442,(0,0):442}[(x,y)]; block(at_(c2,x*23,y*23),G,23,23,y0,y0+h,'bands',DK_,.2)
for x in (-24,0): beam(kit('home',c2),[c2[0]+x,y0+442,c2[1]],[c2[0]+x,y0+520,c2[1]],2.6,(.72,.72,.72))
c3=(272,645); GR='#8f959b'; block(c3,G,42,42,y0,y0+215,'piers',GR,.3,5.); block(c3,G,36,36,y0+215,y0+240,'piers',GR,.3,5.); k=home(c3)
for r0,r1,h0,h1 in ((18,12,240,258),(12,5.5,258,280),(5.5,.2,280,303)): lathe(k,c3,[(r0*1.3,y0+h0),(r1*1.3,y0+h1)],4,(.36,.40,.43),'trim',0.,False)
beam(k,[c3[0],y0+300,c3[1]],[c3[0],y0+327,c3[1]],.8,(.6,.6,.6))
c4=(150,585); WH=(.66,.66,.64); block(c4,G,40,40,y0,y0+128,'bands','#d6d5cf',.3); k=home(c4)      # The tower with a slanted diamond for a roof
a,b,c_,d_=[np.array([c4[0]+x*20.2,y0+128,c4[1]+y*20.2]) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]; up=np.array([0,50.,0]); e0,e1=a.copy(),c_.copy(); hi=d_+up
for V,N in (((a,b,hi),(0,.6,-1)),((b,c_,hi),(1,.6,-.2)),((a,d_,hi),(-1,0,0)),((d_,c_,hi),(0,0,1))): put(k,V,WH if N[1] else (.5,.5,.49),'trim',[(0,0),(40,0),(20,60)],N)
for f in np.linspace(.08,.9,12): v0,v1,v2=a+(hi-a)*f,b+(hi-b)*f,c_+(hi-c_)*f; beam(k,v0,v1,.55,(.30,.34,.37)); beam(k,v1,v2,.55,(.30,.34,.37))
# The top of the Metropolitan Tower: a pyramid in steps with a lantern of blue glass, seen from all along Michigan Avenue
c5=(109.5,-181.); k=home(c5); y5=float(land(118,-181)); T5=np.pi/4+np.arctan2(-.01873,1.)
for i in range(7): r_=7.6-.82*i; lathe(k,c5,[(r_,y5+125.5+1.55*i),(r_,y5+127.05+1.55*i),(max(r_-.82,.1),y5+127.05+1.55*i)],4,(.47,.46,.43),'stone',T5,False)
lathe(k,c5,[(1.7,y5+136.3),(1.9,y5+137.6),(1.5,y5+139.2),(.1,y5+140.4)],8,(.10,.26,.55),'trim')
