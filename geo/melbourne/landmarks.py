"""What the outlines on the map cannot tell: the station with its domes and its clock tower, and the spires of the cathedral. Measured in the city's scan (metres east, north, and above the river). tools/city.py runs this with its own names in reach."""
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
def house(a,b,deep,y,eave,bay,attic=0.,ends=True):
    """A length of the station: shops under an awning, then red walls between yellow piers, a cornice and a parapet."""
    w=np.hypot(*(b-a)); d=(b-a)/w; o=np.array([d[1],-d[0]]); m=(a+b)/2; g=y+6.6; h=eave-y; lk=dict(wall='painted',paint='none',floors=4,ground='shop',arched=False)
    block(a,b,deep,y,h,'facade',BRICK,code(lk),.37); boxed(m+o*.10,y,d,w+.2,.9,.3,SAND); boxed(m+o*.16,g-.9,d,w+.3,1.1,.42,SAND); boxed(m+o*.30,eave-1.5,d,w+.6,1.0,.8,SAND); boxed(m+o*.10,eave-.5,d,w+.3,1.5,.4,PALE); n=max(int(round(w/bay)),1)
    for i in range(n+1): p=a+d*np.clip(w*i/n,.45,w-.45); boxed(p+o*.14,y,d,.95,h-1.4,.42,SAND); boxed(p+o*.10,eave+.9,d,1.1,.7,.6,PALE)
    c=m+o*2.0; boxed(c,g-1.6,d,w-.5,.28,3.6,(.16,.17,.17),'steel')
    if ends:
        for e_,f in ((a,-1),(b,1)): boxed(e_-o*deep/2+d*f*.12,eave-1.5,o,deep,2.4,.5,SAND)
# --- Flinders Street Station. ----
e_=np.array([1,.375]); e_/=np.hypot(*e_); u_=np.array([-e_[1],e_[0]]); P0=np.array([-478.,190.]); at=lambda s,d_:P0+e_*s+u_*d_; Y=float(land(-505,166))
# the long wing, seen from the street: from the clock tower's end to the corner. Front to the north, so left is east
for s0,s1 in ((-140,-55),(-222,-140),(-243,-222),(-287,-243)): house(at(s1,-33.5),at(s0,-33.5),14.5,-1. if s0<-140 else Y-1.,25.3 if s0!=-243 else 27.2,5.9)
for s in (-73.5,-188.): block(at(s+4.2,-36),at(s-4.2,-36),9,25,4.2,'facade',BRICK,code(dict(wall='painted',paint='none',floors=1,ground='plain')),.3); boxed(at(s,-36)+u_*.1,28.9,e_,9.,.6,.5,SAND)
for s in (-120,-140,-210,-252,-282): c=at(s,-37.2); boxed(c,25.2,e_,4.6,1.7,4.6,SAND); dome(kit('roof',c),c,2.3,26.9,2.7,12,COPPER,steps=4); ringed(kit('roof',c),c,[(.22,29.5),(.03,31.6)],6,COPPER)
c=at(-232.5,-37.8); T_=9.; block(c+e_*T_/2+u_*T_/2,c-e_*T_/2+u_*T_/2,T_,-1.,45.,'facade',BRICK,code(dict(wall='painted',paint='none',floors=9,ground='plain')),.31)
for i in (-1,1):
    for j in (-1,1): p=c+e_*i*(T_/2-.55)+u_*j*(T_/2-.55); boxed(p,-1.,e_,1.5,46.6,1.5,SAND); dome(kit('roof',p),p,.85,45.6,1.7,8,COPPER,steps=3)
for y,w in ((26.,.7),(35.5,.7),(43.6,1.2)): boxed(c,y,e_,T_+w,1.0,T_+w,SAND)
for o in (u_,-u_,e_,-e_):      # The clock
    m=c+o*(T_/2+.14); d=np.array([-o[1],o[0]]); k=kit('concrete',m); s=kit('steel',m)
    for r_,z,col,kk in ((2.35,.0,SAND,k),(2.0,.06,(.86,.85,.78),k)):
        for i in range(16): t,v=np.pi*i/8,np.pi*(i+1)/8; f=lambda a,q=r_,z=z:[*(m+o*z+d*np.cos(a)*q)[:1],39.7+np.sin(a)*q,(m+o*z+d*np.cos(a)*q)[1]]; C0=m+o*z; kk.quad([[C0[0],39.7,C0[1]],f(t),f(v),[C0[0],39.7,C0[1]]],col=col)
    boxed(m+o*.12,39.7,d,.16,1.6,.05,DARK,'steel'); boxed(m+o*.12+d*.5,39.6,d,1.1,.18,.05,DARK,'steel')
ringed(kit('concrete',c),c,[(3.9,44.),(3.7,49.)],8,SAND,np.pi/8,False); dome(kit('roof',c),c,3.9,49.,4.,16,COPPER); ringed(kit('roof',c),c,[(.7,52.8),(.6,54.4),(.05,57.4)],8,COPPER)
# the corner under the big dome, its door cut across the corner between two small domes
F=[(-486.3,139.5),(-489.5,148.5),(-493.2,152.6),(-508.4,161.2),(-514.,160.6),(-521.4,157.6),(-513.6,130.)]; F=np.array(F); kf=kit('facade',F[0]); cd=code(dict(wall='painted',paint='none',floors=4,ground='shop')); EV=26.
F=F if Polygon(F).exterior.is_ccw else F[::-1]
for a,b in zip(F,np.roll(F,-1,0)):
    w=np.hypot(*(b-a)); d=(b-a)/w; o=np.array([d[1],-d[0]]); m=(a+b)/2; door=w>16 and o[1]>.6; wall_face(kf,a,b,Y-1.5,EV-Y+1.5,WALL_ if door else BRICK,.36,code(dict(wall='painted',paint='none',floors=4,ground='plain')) if door else cd)
    for y,h,dp,cl in ((EV-1.7,1.1,1.3,SAND),(EV-.6,1.7,.5,PALE),(Y+6.1,.9,.6,SAND),(Y-.2,1.1,.4,SAND)): boxed(m+o*.1,y,d,w+dp*.8,h,dp,cl)
    n=max(int(round(w/4.6)),1)
    for i in range(n+1):
        if door and 0<i<n: continue
        p=a+d*w*i/n; boxed(p+o*.12,Y-.3,d,1.25,EV-Y-1.2,.6,SAND)
    if door:      # The arch: a sunburst of glass over the steps, a row of clocks under it
        pane(m+o*.10,o,Y+.1,6.6,11.4); boxed(m+o*.35,Y+6.3,d,13.6,1.5,1.3,SAND); boxed(m+o*2.1,Y+5.7,d,13.4,.3,3.4,(.16,.17,.17),'steel'); y=Y+8.3; r_=5.7; pane(m+o*.12,o,y,.6,2*r_,arch=True,n=16)
        for i in range(16):
            t,v=np.pi*i/16,np.pi*(i+1)/16; A_,B_=[m+o*.5+d*np.cos(z)*(r_+.55) for z in (t,v)]; a_,b_=[m+o*.5+d*np.cos(z)*(r_-.25) for z in (t,v)]; k=kit('concrete',m); s=lambda z,q:y+.6+np.sin(z)*q
            k.quad([[a_[0],s(t,r_-.25),a_[1]],[A_[0],s(t,r_+.55),A_[1]],[B_[0],s(v,r_+.55),B_[1]],[b_[0],s(v,r_-.25),b_[1]]],col=PALE); A2,B2=A_-o*.6,B_-o*.6; k.quad([[A_[0],s(t,r_+.55),A_[1]],[A2[0],s(t,r_+.55),A2[1]],[B2[0],s(v,r_+.55),B2[1]],[B_[0],s(v,r_+.55),B_[1]]],col=SAND)
        for i in range(1,8): t=np.pi*i/8; g=np.array([np.cos(t),np.sin(t)]); q=np.array([-g[1],g[0]])*.07; k=kit('concrete',m); f=lambda v,o=o:[(m+o*.2+d*v[0])[0],y+.6+v[1],(m+o*.2+d*v[0])[1]]; k.quad([f(g*1.6-q),f(g*r_-q),f(g*r_+q),f(g*1.6+q)],col=PALE)
        for i in range(-4,5):
            z=m+o*1.05+d*i*1.35; k=kit('concrete',m)
            for j in range(10): t,v=np.pi*j/5,np.pi*(j+1)/5; f=lambda a:[(z+d*np.cos(a)*.48)[0],Y+7.05+np.sin(a)*.48,(z+d*np.cos(a)*.48)[1]]; k.quad([[z[0],Y+7.05,z[1]],f(t),f(v),[z[0],Y+7.05,z[1]]],col=(.86,.85,.78))
        for i in range(5): boxed(m+o*(1.0+.38*(4-i)),Y-.1,d,12.5+.7*(4-i),.17*(i+1),.42+0*i,(.40,.39,.37))
roof_on(Polygon(F),EV+.1,EV+.4,kit('roof',F[0]),LEAD,True)
c=np.array([-504.,150.2]); con_,rf=kit('concrete',c),kit('roof',c); a8=np.pi/8
ringed(con_,c,[(8.6,EV-.2),(8.6,30.2)],8,SAND,a8,False); ringed(con_,c,[(9.1,30.2),(9.1,31.)],8,PALE,a8,False); ringed(con_,c,[(9.1,31.),(7.6,31.2)],8,PALE,a8,False); dome(rf,c,8.15,31.,9.3,24,COPPER,steps=9)
for i in range(8):
    t=i*np.pi/4; o=np.array([np.cos(t),np.sin(t)]); pane(c+o*(8.6*np.cos(a8)+.05),o,EV+1.,1.4,2.2,arch=True,n=8); t+=a8; k=rf      # Ribs up the dome
    for s in range(7): q=[np.linspace(0,1.35,8)[s+i_] for i_ in (0,1)]; g=np.array([np.cos(t),np.sin(t)]); z=np.array([-g[1],g[0]])*.22; X=[c+g*8.24*np.cos(v) for v in q]; H2=[31.+9.4*np.sin(v) for v in q]; k.quad([[*(X[0]+z)[:1],H2[0],(X[0]+z)[1]],[(X[0]-z)[0],H2[0],(X[0]-z)[1]],[(X[1]-z)[0],H2[1],(X[1]-z)[1]],[(X[1]+z)[0],H2[1],(X[1]+z)[1]]],col=tuple(np.array(COPPER)*1.18))
ringed(con_,c,[(1.7,39.9),(1.5,42.4)],8,PALE,0,False); dome(rf,c,1.75,42.3,1.5,12,COPPER,steps=4); ringed(rf,c,[(.12,43.6),(.03,46.)],6,COPPER)
for c in np.array([(-518.2,155.2),(-491.9,143.2)]): boxed(c,EV,e_,6.4,2.1,6.4,SAND); boxed(c,28.,e_,6.9,.5,6.9,PALE); dome(kit('roof',c),c,3.2,28.5,4.2,16,COPPER,steps=6); ringed(kit('roof',c),c,[(.3,32.5),(.04,35.)],6,COPPER)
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
