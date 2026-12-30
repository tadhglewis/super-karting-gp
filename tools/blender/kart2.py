# The kart, all our own: a CIK style 125 after photos of real ones. python3 kart2.py driver.blend out.blend out.glb
# X right, Y forward, Z up, metres. The origin is on the ground under the middle of mass, as in kart_sim.gd: axles at y=.593 and y=-.447.
import bpy,bmesh,math,sys,json
from mathutils import Vector,Matrix
import os
bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); sc=bpy.context.scene; pi=math.pi; YF,YR=.593,-.447
ss0=None
COL={'paint':(.8,.05,.04),'trim':(.02,.02,.022),'frame':(.55,.56,.58),'steel':(.62,.63,.65),'dark':(.05,.05,.055),'rubber':(.02,.02,.02),'rim':(.36,.36,.365),'seat':(.33,.34,.36),'red':(.6,.04,.03),'tank':(.75,.74,.68),'plate':(.9,.75,.05),'grip':(.03,.03,.03),'screen':(.02,.05,.03),'helmet':(.9,.9,.9),'visor':(.02,.02,.03),'chain':(.25,.2,.12),'alu':(.75,.76,.78),'radiator':(.12,.12,.13),'suit':(.05,.08,.3),'glove':(.05,.05,.05),'boot':(.04,.04,.045),'number':(.9,.9,.9),'cast':(.42,.42,.43),'pipe':(.30,.26,.22),'hose':(.55,.42,.12),'suede2':(.05,.05,.05),'thread':(.80,.79,.75),'plate7':(.62,.63,.64),'dash':(.022,.023,.025),'glass8':(.01,.012,.012),'btn':(.09,.09,.095),'number_w':(.85,.85,.85),'belt':(.45,.62,.05),'lead':(.24,.245,.26),'orange':(.85,.22,.02),'rag':(.026,.025,.024),'cord':(.17,.15,.11),'glassy':(.75,.42,.10)}
def mat(n):
    m=bpy.data.materials.get(n) or bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes.get('Principled BSDF')
    if b: b.inputs['Base Color'].default_value=(*COL.get(n,(.5,.5,.5)),1); b.inputs['Roughness'].default_value=.35; b.inputs['Metallic'].default_value=1. if n in('frame','steel','alu','rim','chain','cast','pipe') else 0.
    return m
for m in list(bpy.data.materials): mat(m.name)
def add(name,v,f,m,smooth=True,uv=None):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(q) for q in v],[],f); me.materials.append(mat(m)); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth=smooth
    return o
def mod(o,*ms):
    bpy.context.view_layer.objects.active=o
    for k,kw in ms:
        m=o.modifiers.new(k,k); [setattr(m,a,b) for a,b in kw.items()]
    me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data=me; return o
bev=lambda w,s=2:('BEVEL',dict(width=w,segments=s,limit_method='ANGLE',angle_limit=.6,harden_normals=False))
sub=lambda n:('SUBSURF',dict(levels=n,render_levels=n))
def sharp(o,a=.7):
    bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.shade_smooth_by_angle(angle=a); mod(o); return o
def box(n,c,s,m,b=.004,rot=None):
    v=[Vector((x*s[0]/2,y*s[1]/2,z*s[2]/2)) for x in(-1,1) for y in(-1,1) for z in(-1,1)]
    if rot: R=Matrix.Rotation(rot[0],3,'X')@Matrix.Rotation(rot[1],3,'Y')@Matrix.Rotation(rot[2],3,'Z'); v=[R@q for q in v]
    o=add(n,[q+Vector(c) for q in v],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],m); return sharp(mod(o,bev(b,3)) if b else o,.5)
def curve(P,k=6,closed=False):   # smooth path through points
    P=[Vector(p) for p in P]; out=[]; n=len(P)
    for i in range(n if closed else n-1):
        a,b,c,d=(P[(i-1)%n] if closed or i else P[0]*2-P[1]),P[i],P[(i+1)%n],(P[(i+2)%n] if closed or i<n-2 else P[-1]*2-P[-2])
        for j in range(k): t=j/k; out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return out+([] if closed else [P[-1]])
def tube(n,P,r,m,seg=10,smooth=6,closed=False,caps=True):
    P=curve(P,smooth,closed) if smooth else [Vector(p) for p in P]; N=len(P); v=[];f=[]; r=r if callable(r) else (lambda t,q=r:q)
    up=Vector((0,0,1)); T=(P[1]-P[0]).normalized(); s=T.cross(up) if abs(T.dot(up))<.95 else T.cross(Vector((1,0,0))); s.normalize()
    for i,p in enumerate(P):
        T=((P[(i+1)%N] if closed or i<N-1 else p)-(P[i-1] if closed or i else p)).normalized(); s=(s-T*s.dot(T)).normalized(); u=T.cross(s)
        for j in range(seg): a=2*pi*j/seg; v.append(p+(s*math.cos(a)+u*math.sin(a))*r(i/(N-1)))
    for i in range(N if closed else N-1):
        for j in range(seg): a,b=i*seg+j,i*seg+(j+1)%seg; c,d=((i+1)%N)*seg+(j+1)%seg,((i+1)%N)*seg+j; f.append((a,b,c,d))
    if caps and not closed: f+=[tuple(range(seg)),tuple(range((N-1)*seg,N*seg))]
    return sharp(add(n,v,f,m),.8)
def lathe(n,prof,c,axis,m,seg=32,sm=.6,cap=True):    # prof: (along the axis, radius)
    v=[];f=[];k=len(prof); ax={'X':(Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))),'Y':(Vector((0,1,0)),Vector((1,0,0)),Vector((0,0,1))),'Z':(Vector((0,0,1)),Vector((1,0,0)),Vector((0,1,0)))}[axis] if isinstance(axis,str) else axis
    for i in range(seg):
        a=2*pi*i/seg
        for h,r in prof: v.append(Vector(c)+ax[0]*h+(ax[1]*math.cos(a)+ax[2]*math.sin(a))*r)
    for i in range(seg):
        for j in range(k-1): a=i*k+j; b=((i+1)%seg)*k+j; f.append((a,b,b+1,a+1))
    if cap and prof[0][1]>0: f.append(tuple(i*k for i in range(seg)))
    if cap and prof[-1][1]>0: f.append(tuple(i*k+k-1 for i in range(seg)))
    return sharp(add(n,v,f,m),sm)
def loft(n,secs,m,close=True,caps=True,s=2,thick=0):
    k=len(secs[0]); v=[p for q in secs for p in q]; f=[]
    for i in range(len(secs)-1):
        for j in range(k if close else k-1): a,b=i*k+j,i*k+(j+1)%k; f.append((a,b,b+k,a+k))
    if caps and close: f+=[tuple(range(k)),tuple(range((len(secs)-1)*k,len(secs)*k))]
    ms=[('SOLIDIFY',dict(thickness=thick,offset=0))] if thick else []
    return mod(add(n,v,f,m),*ms,*([sub(s)] if s else []))
def join(n,obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.join(); o=bpy.context.view_layer.objects.active; o.name=n; o.data.name=n; return o
def origin(o,p):
    p=Vector(p); o.data.transform(Matrix.Translation(-p)); o.location=p; return o
bolt=lambda p,ax='Z',r=.006,h=.006:lathe('b',[(0,r),(h*.7,r),(h,r*.8)],p,ax,'steel',6,.3)
X0=Vector((.95,-.23,0)).normalized()
B=[]   # everything that never moves on its own
# ---- frame: 30 mm tubes, painted
for s in(-1,1):
    B.append(tube('rail',[(s*.31,-.62,.075),(s*.315,-.45,.075),(s*.30,-.2,.06),(s*.27,.15,.06),(s*.20,.38,.06),(s*.17,.62,.062),(s*.15,.76,.075)],.015,'frame'))
    B.append(tube('yoke',[(s*.18,.50,.062),(s*.30,.57,.075),(s*.352,YF,.105)],.014,'frame'))
    B+= [box('cback',(s*.362,YF,.125),(.008,.044,.104),'frame',.003)]+[box('cplate',(s*.384,YF,z),(.050,.044,.008),'frame',.003) for z in(.077,.173)]
    B+= [lathe('pill',[(-.0055,.0165),(.0055,.0165),(.0075,.0135)],(s*.395,YF,z),(Vector((0,0,1 if z>.1 else -1)),Vector((1,0,0)),Vector((0,1,0))),'alu',20) for z in(.0725,.1775)]+[lathe('kingbolt',[(0,.0088),(.008,.0088),(.0095,.0070)],(s*.395,YF,.184),'Z','steel',6,.3),lathe('kingnut',[(-.0105,.0062),(-.009,.0088),(0,.0088)],(s*.395,YF,.067),'Z','steel',6,.3)]
    B+= [lathe('pillmark',[(0,.0022),(.0004,.0002)],(s*.395-s*.012,YF,.1851),'Z','red',8)]
    B+= [lathe('bearing',[(-.013,.0262),(-.013,.0300),(-.010,.0305),(-.010,.0385),(-.016,.0395),(-.016,.048),(.016,.048),(.016,.0395),(.010,.0385),(.010,.0305),(.013,.0300),(.013,.0262)],(s*.315,YR,.1395),'X','alu',32),lathe('seal',[(-.0104,.0300),(-.0112,.0305),(-.0112,.0385),(.0112,.0385),(.0112,.0305),(.0104,.0300)],(s*.315,YR,.1395),'X','trim',28)]
    B+= [box('hanger',(s*.315,YR,.096),(.008,.118,.052),'frame',.003)]+[box('lug',(s*.315,YR+math.cos(a)*.052,.1395+math.sin(a)*.052),(.022,.024,.024),'alu',.005,(a,0,0)) for a in(.15,pi-.15,-pi/2)]+[lathe('lugbolt',[(-.018,.0055),(-.013,.0055),(-.013,.0035),(.013,.0035),(.013,.0055),(.020,.0055)],(s*.315,YR+math.cos(a)*.056,.1395+math.sin(a)*.056),'X','steel',6,.3) for a in(.15,pi-.15,-pi/2)]
    B.append(tube('podbar',[(s*.27,.20,.07),(s*.44,.19,.075),(s*.52,.14,.08),(s*.52,-.04,.08),(s*.44,-.09,.075),(s*.29,-.10,.065)],.009,'steel',8))
    B.append(tube('rearbar',[(s*.26,-.58,.08),(s*.26,-.655,.13)],.010,'steel',8))
B+= [tube('cross1',[(-.17,.62,.062),(.17,.62,.062)],.014,'frame',smooth=0),tube('cross2',[(-.27,.13,.06),(.27,.13,.06)],.014,'frame',smooth=0),tube('cross3',[(-.31,-.35,.066),(.31,-.35,.066)],.015,'frame',smooth=0),tube('cross4',[(-.31,-.60,.075),(.31,-.60,.075)],.014,'frame',smooth=0),tube('nosebar',[(-.15,.76,.075),(-.13,.80,.08),(.13,.80,.08),(.15,.76,.075)],.010,'steel')]
fl=add('floor',[(-.25,.14,.045),(.25,.14,.045),(.19,.40,.045),(.165,.74,.045),(-.165,.74,.045),(-.19,.40,.045)],[(0,1,2,3,4,5)],'alu'); B.append(sharp(mod(fl,('SOLIDIFY',dict(thickness=.003)),bev(.002)),.5))
# pedals: each turns about a pin at its foot, held back by a spring
def pedal(s,c):
    P=[tube('ped',[(s*.115,.665,.062),(s*.118,.672,.12),(s*.135,.665,.185),(s*.142,.655,.212)],.0062,c,10,5),tube('pedbar',[(s*.098,.652,.216),(s*.188,.652,.221)],.0072,c,10,0),lathe('pedeye',[(-.016,.0105),(.016,.0105)],(s*.115,.665,.062),'X',c,14),box('pedtab',(s*.117,.671,.125),(.004,.022,.030),c,.001)]
    P+= [lathe('grip',[(-.003,.0084),(.003,.0084)],(s*(.107+.012*k),.652,.2164+.0006*k),'X','trim',10) for k in range(7)]
    return origin(join('pedal_'+('l' if s<0 else 'r'),P),(s*.115,.665,.062))
pedals=[pedal(-1,'red'),pedal(1,'alu')]
def coil(n,a,b,r,turns,w=.0012,m='steel'):      # a spring between two points
    a,b=Vector(a),Vector(b); D=b-a; u=D.cross(Vector((1,0,0)) if abs(D.normalized().x)<.8 else Vector((0,0,1))).normalized(); w_=D.normalized().cross(u); k=turns*6
    return tube(n,[a]+[a+D*(.08+.84*i/k)+(u*math.cos(i*pi/3)+w_*math.sin(i*pi/3))*r for i in range(k+1)]+[b],w,m,4,0)
for s in(-1,1): B+= [box('pedlug',(s*(.115+o),.665,.060),(.004,.030,.034),'frame',.002) for o in(-.020,.020)]+[lathe('pedpin',[(-.027,.0075),(-.022,.0075),(-.022,.004),(.022,.004),(.022,.0072),(.028,.0072)],(s*.115,.665,.062),'X','steel',6,.3),coil('pedspring',(s*.117,.678,.110),(s*.100,.735,.085),.0055,9),tube('pedstop',[(s*.150,.70,.052),(s*.150,.705,.105)],.004,'steel',6,0),lathe('pednut',[(-.004,.0075),(.004,.0075)],(s*.150,.703,.088),'Z','steel',6,.3)]
B+= [tube('brakerod',[(-.120,.672,.128),(-.185,.42,.118),(-.232,.178,.118)],.0032,'steel',8,3),tube('brakewire',[(-.124,.672,.120),(-.17,.42,.098),(-.225,.180,.108)],.0012,'steel',4,4)]+[lathe('clevis',[(-.02,.0058),(.012,.0058),(.016,.0036)],q,(Vector((-.23,-.95,.1)).normalized(),X0,Vector((0,.1,.95)).normalized()),'steel',6,.3) for q in((-.128,.645,.127),(-.229,.192,.118))]; B.append(tube('cable',[(.13,.66,.12),(.22,.35,.09),(.27,.02,.12),(.33,-.05,.30)],.003,'trim',6,5))
# ---- steering column, wheel
tilt=math.atan2(.38,.42); W=Vector((0,.120,.515)); ax=Vector((0,.60,-.72)).normalized(); foot=Vector((0,.60,.085))
B.append(tube('column',[foot.lerp(W+ax*.02,i/18) for i in range(19)],.010,'steel',14,0)); B.append(tube('support',[(-.12,.36,.062),(-.05,.37,.25),(0,.375,.345),(.05,.37,.25),(.12,.36,.062)],.008,'frame',8))
CA=(foot-W-ax*.02).normalized(); CD=Vector((0,CA.z,-CA.y)).normalized(); P0=foot-CA*.050; ARM=.041      # CA down along the column, CD square to it: down and back
CF=(CA,Vector((1,0,0)),CD); cb=W+(foot-W)*.52
B+= [lathe('football',[(-.012,.006),(-.008,.0115),(0,.0135),(.008,.0115),(.012,.006)],foot,'X','steel',16),lathe('footbolt',[(-.026,.0062),(-.021,.0062),(-.021,.004),(.021,.004),(.021,.0062),(.027,.0062)],foot,'X','steel',6,.3)]+[box('footlug',(s*.017,.60,.071),(.005,.026,.040),'frame',.002) for s in(-1,1)]
B+= [lathe('colbush',[(-.016,.0115),(-.016,.0165),(.016,.0165),(.016,.0115)],cb,CF,'trim',20),lathe('colclamp',[(-.010,.0165),(-.010,.0205),(.010,.0205),(.010,.0165)],cb,CF,'alu',20),lathe('colstop',[(-.006,.0105),(-.006,.0185),(.006,.0185),(.006,.0105)],cb-CA*.026,CF,'steel',18)]+[lathe('colbolt',[(-.016,.0045),(.016,.0045)],cb+Vector((s*.024,0,0)),CF,'steel',6,.3) for s in(-1,1)]
pv=[P0+Vector((x,0,0))+CD*d+CA*h for h in(-.003,.003) for x,d in((-.012,.008),(.012,.008),(.026,.034),(.026,.050),(.018,.056),(-.018,.056),(-.026,.050),(-.026,.034))]
pit=[lathe('pitcol',[(-.012,.0105),(-.012,.0165),(.012,.0165),(.012,.0105)],P0,CF,'steel',20),sharp(mod(add('pitplate',pv,[tuple(range(8)),tuple(range(8,16))]+[(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)],'plate7'),bev(.001,1)),.5)]+[lathe('pitbolt',[(-.012,.0055),(-.007,.0055),(-.007,.0035),(.014,.0035),(.014,.0058),(.020,.0058)],P0+Vector((s*.014,0,0))+CD*ARM,CF,'steel',6,.3) for s in(-1,1)]
pitman=origin(join('pitman',pit),P0)
X=Vector((1,0,0)); U=ax.cross(X).normalized(); U=U if U.z>0 else -U; pt=lambda a,r,h=0:W+X*(math.cos(a)*r)+U*(math.sin(a)*r)+ax*h
# The steering wheel, after close-ups of real ones: a suede grip round a lobed rim, sewn on the inside, a laser-cut plate with four slotted arms, a hub with bolts, and a lap timer between the upper arms
P3=lambda x,u,h=0:W+X*x+U*u+ax*h
def lobes(a):     # flat at the bottom, a little flat at the top, round where the hands are
    a=(a+pi)%(2*pi)-pi; a=a if abs(a)<=pi/2 else math.copysign(pi-abs(a),a); T=[(-pi/2,.139),(-1.32,.143),(-1.08,.157),(-.85,.166),(-.5,.1665),(0,.165),(.5,.164),(.85,.160),(1.2,.1545),(pi/2,.152)]
    k=max(q for q in range(len(T)-1) if T[q][0]<=a+1e-9); t=(a-T[k][0])/(T[k+1][0]-T[k][0]); t=t*t*(3-2*t); return T[k][1]+(T[k+1][1]-T[k][1])*t
S=[]; N=144; SG=20; v=[];f=[];uvs=[]; ring=[pt(2*pi*i/N,lobes(2*pi*i/N)) for i in range(N)]
top=lambda a:abs(((a-pi/2+pi)%(2*pi))-pi)<.62
def fat(a): q=min(abs(((a+pi)%(2*pi))-pi),abs((a%(2*pi))-pi)); return .0142+.0016*ss0(.62,.40,q)-(.0010 if min(abs(abs(((a-pi/2+pi)%(2*pi))-pi)-.62),9)<.012 else 0)
ss0=lambda a,b,x:(lambda t:t*t*(3-2*t))(max(0,min(1,(x-a)/(b-a))))
for i in range(N):
    a=2*pi*i/N; T=(ring[(i+1)%N]-ring[i-1]).normalized(); o=T.cross(ax); o=o if o.dot(ring[i]-W)>0 else -o; r=fat(a); g=ss0(.62,.40,min(abs(((a+pi)%(2*pi))-pi),abs((a%(2*pi))-pi)))
    for j in range(SG): b=2*pi*j/SG; w=1+.10*g*max(0,-math.cos(b)); v.append(ring[i]+o*math.cos(b)*r*w+ax*math.sin(b)*r*1.04)
for part in('grip','suede2'):
    F=[]; 
    for i in range(N):
        if top(2*pi*(i+.5)/N)!=(part=='suede2'): continue
        for j in range(SG): F.append((i*SG+j,i*SG+(j+1)%SG,((i+1)%N)*SG+(j+1)%SG,((i+1)%N)*SG+j))
    o=add('rim_'+part,v,F,part); uv=o.data.uv_layers.new(name='UVMap'); 
    for p in o.data.polygons:
        i0=min(q//SG for q in p.vertices); wrap=any(q//SG==N-1 for q in p.vertices) and i0==0; j0=min(q%SG for q in p.vertices); wj=any(q%SG==SG-1 for q in p.vertices) and j0==0
        for li in p.loop_indices: q=o.data.loops[li].vertex_index; i,j=q//SG,q%SG; uv.data[li].uv=((i+(N if wrap and i==0 else 0))/N,(j+(SG if wj and j==0 else 0))/SG)
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[q for q in bm.verts if not q.link_faces],context='VERTS'); bm.to_mesh(o.data); bm.free(); S.append(o)
th=[]; n=176      # stitches: a cross of thread over the seam on the inside, towards the driver
for i in range(n):
    a=2*pi*(i+.5)/n
    if min(abs(((a-q+pi)%(2*pi))-pi) for q in(.66,pi-.66,-.70,pi+.70))<.11: continue      # an arm goes in here
    T=(pt(a+.01,lobes(a+.01))-pt(a-.01,lobes(a-.01))).normalized(); o=T.cross(ax); c=pt(a,lobes(a)); o=o if o.dot(c-W)>0 else -o; r=fat(a)*1.02
    q=lambda b,t:c+(-o*math.cos(b)-ax*math.sin(b))*(r*1.03)+T*t
    for d0,d1 in((-.0022,.0022),(.0022,-.0022)) if i%1==0 else (): th.append(tube('t',[q(.36,d0),q(.60,d0*.0),q(.84,d1)],.00042,'thread',4,0,False,False))
S+=th
for sg in(-1,1):    # the seam where two colours meet, sewn round
    a=pi/2+sg*.62; c=pt(a,lobes(a)); T=(pt(a+.01,lobes(a+.01))-pt(a-.01,lobes(a-.01))).normalized(); o=T.cross(ax)
    for k in range(24): b=2*pi*k/24; S.append(tube('t',[c+(o*math.cos(b)+ax*math.sin(b))*fat(a+.05)*1.03+T*q for q in(-.0024,.0024)],.0004,'thread',4,0,False,False))
def cut(n,outer,holes,h,th,m):      # sheet metal cut by a laser, edges broken
    cu=bpy.data.curves.new(n,'CURVE'); cu.dimensions='2D'; cu.fill_mode='BOTH'; cu.extrude=th/2-.0004; cu.bevel_depth=.0004; cu.bevel_resolution=1
    for P in[outer]+holes:
        sp=cu.splines.new('POLY'); sp.points.add(len(P)-1); sp.use_cyclic_u=True
        for q,(x,y) in zip(sp.points,P): q.co=(x,y,0,1)
    o=bpy.data.objects.new(n,cu); sc.collection.objects.link(o); bpy.context.view_layer.update(); me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    for q in me.vertices: q.co=P3(q.co.x,q.co.y,h-q.co.z)
    me.materials.clear(); me.materials.append(mat(m)); o=bpy.data.objects.new(n,me); sc.collection.objects.link(o)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth=True
    return sharp(o,.4)
arms=[.66,pi-.66,pi+.70,2*pi-.70]; O=[]; H=[]
def rnd(P,r,k=5):
    out=[]; m=len(P)
    for i in range(m):
        a,b,c=Vector(P[i-1]),Vector(P[i]),Vector(P[(i+1)%m]); q=min(r,(a-b).length*.45,(c-b).length*.45); p0,p1=b+(a-b).normalized()*q,b+(c-b).normalized()*q
        for j in range(k): t=j/(k-1); w=p0*(1-t)**2+b*2*t*(1-t)+p1*t*t; out.append((w.x,w.y))
    return out
for i,a in enumerate(arms):
    d=Vector((math.cos(a),math.sin(a))); s_=Vector((-d.y,d.x)); R1=lobes(a)
    for r,w in((.050,-.0165),(.105,-.0165),(R1-.004,-.026),(R1-.004,.026),(.105,.0165),(.050,.0165)): O.append(tuple(d*r+s_*w))
    b=arms[(i+1)%4]+(2*pi if i==3 else 0); m=(a+b)/2; O.append((math.cos(m)*.036,math.sin(m)*.036))
    for w in(-.0072,.0072): H.append(rnd([tuple(d*r+s_*(w+e+(r-.06)*.10*(1 if w>0 else -1))) for r,e in((.062,-.0036),(.134,-.0042),(.134,.0042),(.062,.0036))],.0036))
    H.append([tuple(d*.045+s_*0+Vector((math.cos(q),math.sin(q)))*.0032) for q in[-2*pi*z/14 for z in range(14)]])
S.append(cut('plate',rnd(O,.010),H,.000,.0036,'plate7'))
for i,a in enumerate(arms):      # the leather runs a little way down each arm and ends in a sewn collar
    d=X*math.cos(a)+U*math.sin(a); s_=-X*math.sin(a)+U*math.cos(a); R1=lobes(a); sec=[]
    for r,w,h in((R1-.004,.0285,.0085),(R1-.014,.0265,.0066),(R1-.024,.0225,.0050),(R1-.032,.0205,.0042),(R1-.0325,.0190,.0030)): sec.append([W+d*r+s_*(w*math.copysign(abs(math.cos(q))**.6,math.cos(q)))+ax*(h*math.copysign(abs(math.sin(q))**.7,math.sin(q))) for q in[2*pi*z/20 for z in range(20)]])
    S.append(sharp(loft('collar',sec,'suede2' if i<2 else 'grip',True,False,1),1.2)); 
    for z in range(-6,7): S.append(tube('t',[W+d*(R1-.029+q)+s_*(z*.0030)-ax*.0052 for q in(-.0016,.0016)],.0004,'thread',4,0,False,False))
S.append(lathe('hub',[(.0018,.0),(.0018,.031),(.006,.033),(.014,.033),(.018,.024),(.045,.0165),(.050,.0165)],W,(ax,X,U),'trim',40)); S.append(lathe('hubring',[(-.0018,.020),(-.0034,.0215),(-.0034,.0275),(-.0018,.029)],W,(ax,X,U),'alu',40,.4,False)); S.append(lathe('hubnut',[(-.0018,.0095),(-.0095,.0095),(-.0110,.0080),(-.0110,.0050),(-.0060,.0048),(-.0060,.0)],W,(ax,X,U),'steel',6,.3))
def allen(p,r=.0048): return [lathe('al',[(-.0016,r),(-.0044,r),(-.0052,r*.86),(-.0052,r*.50),(-.0024,r*.48),(-.0024,0)],p,(ax,X,U),'steel',18,.5)]
for k in range(3): a=pi/2+2*pi*k/3; S+=allen(P3(math.cos(a)*.0245,math.sin(a)*.0245,-.0016))
for a in arms: S+=allen(P3(math.cos(a)*.045,math.sin(a)*.045),.0042)
# the lap timer: housing with a raised bezel, buttons, shift lights, a name, its bracket and wire
DU=.066; DH=-.0215; DP=lambda x,u,h=0:P3(x,DU+u,DH+h)
def slabr(n,w,h,r,zs,m,k=7):      # a rounded box from (depth, how much smaller) pairs
    sec=[]
    for z,e in zs: sec.append([DP(x,u,z) for x,u in rnd([(-w+e,-h+e),(w-e,-h+e),(w-e*1.0,h-e),(-w+e*1.0,h-e)],max(r-e*.6,.001),k)])
    return sharp(loft(n,sec,m,True,True,0),.6)
S+=[slabr('case',.0660,.0395,.0140,[(.0170,.0040),(.0150,.0005),(.0040,0),(.0010,.0006),(-.0010,.0026)],'dash'),slabr('bezel',.0520,.0300,.0050,[(-.0008,0),(-.0024,.0004),(-.0030,.0012)],'dash')]
S+=[slabr('glassrim',.0490,.0262,.0030,[(-.0029,0),(-.0031,.0004)],'glass8')]
for k in range(4): S.append(lathe('btn',[(-.0008,.0052),(-.0018,.0052),(-.0020,.0040),(-.0034,.0038),(-.0038,.0030),(-.0036,0)],DP(.0590,-.021+k*.0130),(ax,X,U),'btn' if k else 'red',18,.6))
for k in range(4): S.append(lathe('scr',[(-.0006,.0021),(-.0016,.0020),(-.0017,.0012),(-.0008,0)],DP((-1 if k%2 else 1)*.0600,(-1 if k<2 else 1)*.0335),(ax,X,U),'steel',10,.5))
def text(t,size,x,u,h,m):
    cu=bpy.data.curves.new('tx','FONT'); cu.body=t; cu.size=size; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.extrude=.0002; cu.resolution_u=2; cu.font=bpy.data.fonts.load('/root/kart/godot/fonts/BarlowCondensed-ExtraBoldItalic.ttf',check_existing=True)
    o=bpy.data.objects.new('tx',cu); sc.collection.objects.link(o); bpy.context.view_layer.update(); me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    for q in me.vertices: q.co=DP(x+q.co.x,u+q.co.y,h-q.co.z)
    me.materials.clear(); me.materials.append(mat(m)); o=bpy.data.objects.new('tx',me); sc.collection.objects.link(o); return o
S.append(text('LAPWISE 6',.0085,0,-.0345,-.0011,'number_w')); S.append(text('MENU',.0036,.0590,-.0285,-.0011,'number_w'))
S+=[tube('bracket',[DP(sx*.030,-.030,.017),DP(sx*.030,-.048,.0195)],.0045,'alu',8,0) for sx in(-1,1)]
S.append(tube('dashwire',[DP(-.02,-.036,.012),DP(-.03,-.052,.028),P3(-.022,.004,.034),P3(-.004,-.018,.060),P3(.004,.0,.11)],.0021,'trim',8,6))
# what lights up: the glass, and six lights over it
SR=[]; sq=[(-.0480,-.0252),(.0480,-.0252),(.0480,.0252),(-.0480,.0252)]
sr=add('screen',[DP(x,u,-.00318) for x,u in sq]+[DP(-.030+k*.012+math.cos(q)*.0024,.0345+math.sin(q)*.0024,-.0016) for k in range(6) for q in[2*pi*z/10 for z in range(10)]],[(0,1,2,3)]+[tuple(4+k*10+z for z in range(10)) for k in range(6)],'screen',False); uvl=sr.data.uv_layers.new(name='UVMap')
for p in sr.data.polygons:
    for li in p.loop_indices:
        q=sr.data.loops[li].vertex_index; uvl.data[li].uv=[(0,0),(1,0),(1,.875),(0,.875)][q] if q<4 else (((q-4)//10+.5)/6,.94)
steer=origin(join('steering_wheel',S),W)
# ---- seat, tank
sec=[]
for y,z,w,h in((.10,.085,.15,.03),(.02,.065,.165,.07),(-.10,.055,.175,.10),(-.22,.07,.182,.15),(-.315,.15,.190,.17),(-.385,.28,.195,.14),(-.435,.40,.185,.09),(-.460,.46,.14,.05)):
    lean=min(1,max(0,(-y-.12)/.25)); f=Vector((0,math.cos(lean*1.15),math.sin(lean*1.15)*.35+ (1-lean)));f=Vector((0,lean,1-lean*.75)).normalized()
    sec.append([Vector((w*math.sin(t)*1.0,y,z))+f*(h*(1-math.cos(t))**1.15*.9) for t in[-1.75,-1.45,-1.1,-.7,-.3,0,.3,.7,1.1,1.45,1.75]])
OLD=NEW=bpy.data.objects['driver']; LOW=os.path.expanduser('~/kart-driver-cache/driver_low.blend')
if os.path.exists(LOW):      # the driver of tools/driver.sh, as the game shows it
    with bpy.data.libraries.load(LOW) as (a_,b_): b_.meshes=[n for n in a_.meshes]; b_.objects=['driver']
    NEW=b_.objects[0]; NEW.name='driver_now'; bpy.context.collection.objects.link(NEW); NEW.parent=None; NEW.modifiers.clear(); bpy.context.view_layer.update(); print('driver for the seat',len(NEW.data.vertices))
def fitted(sec):      # a seat is laid up round its driver: every point lies just outside the suit, so nothing pokes through
    from mathutils.bvhtree import BVHTree
    o=NEW; dg=bpy.context.evaluated_depsgraph_get(); e=o.evaluated_get(dg); m=e.to_mesh(); V=[o.matrix_world@v.co for v in m.vertices]; far=lambda q: abs(q.x)>.205 or (abs(q.x)>.165 and q.z>.40)
    F=[tuple(f.vertices) for f in m.polygons if not any(far(V[i]) for i in f.vertices)]; T=BVHTree.FromPolygons(V,F); e.to_mesh_clear()
    A=[[r[k]+(r[min(k+1,len(r)-1)]-r[k])*.5*j for k in range(len(r)) for j in((0,1) if k<len(r)-1 else(0,))] for r in sec]; G=[]
    for i in range(len(A)-1): G+=[[A[i][k].lerp(A[i+1][k],j/3) for k in range(len(A[0]))] for j in range(3)]
    G.append(A[-1]); n,m_=len(G),len(G[0]); C=[]; R=[]; D=[]
    for r in G:
        mid=(r[0]+r[-1])/2; low=r[m_//2]; c=mid+(mid-low).normalized()*.03; C.append(c); D.append([(q-c).normalized() for q in r]); row=[]
        for q,d in zip(r,D[-1]):
            hit=T.ray_cast(c+d*.40,-d,.38); own=(q-c).length; h=.40-hit[3]+.016 if hit[0] else own; row.append(h if .04<h<own+.11 else own)
        R.append(row)
    need=[r[:] for r in R]
    for _ in range(6): R=[[max(need[i][k],(R[i][k]*2+R[max(i-1,0)][k]+R[min(i+1,n-1)][k]+R[i][max(k-1,0)]+R[i][min(k+1,m_-1)])/6) for k in range(m_)] for i in range(n)]
    for _ in range(2): R=[[(R[i][k]*2+R[max(i-1,0)][k]+R[min(i+1,n-1)][k]+R[i][max(k-1,0)]+R[i][min(k+1,m_-1)])/6+.001 for k in range(m_)] for i in range(n)]
    print('seat fitted, furthest',max(R[i][k]-(G[i][k]-C[i]).length for i in range(n) for k in range(m_))); return [[C[i]+D[i][k]*R[i][k] for k in range(m_)] for i in range(n)]
SH=fitted(sec); n_,m_=len(SH),len(SH[0]); shape=[[SH[i][k] for k in range(m_)] for i in range(n_)]
for k in range(m_):      # Round shoulders, not corners
    t=abs(2*k/(m_-1)-1); drop=(n_-1)*.30*max(0,(t-.45)/.55)**2.4
    for i in range(n_):
        f=i/(n_-1)*(n_-1-drop); j=min(int(f),n_-2); shape[i][k]=SH[j][k].lerp(SH[j+1][k],f-j)
B.append(loft('seat',shape,'seat',False,False,1,.006))
lip=[shape[i][0] for i in range(n_)]+[shape[-1][k] for k in range(1,m_-1)]+[shape[i][-1] for i in range(n_-1,-1,-1)]
B.append(tube('lip',lip,.0062,'seat',8))      # The rolled edge
tk=[]
for i in range(22):      # the tank: a blown bottle with grooves, narrower at the foot, a carrying hollow at the top
    z=i/21; zz=.062+.188*z; e=min(1,min(z,1-z)/.13); e=math.sqrt(max(0,1-(1-e)**2)); gr=.0035*(math.exp(-((z-.36)/.03)**2)+math.exp(-((z-.66)/.03)**2)); w=(.096+.012*z)*(.80+.20*e)-gr; dd=.100*(.80+.20*e)-gr; tk.append([(w*math.copysign(abs(math.cos(a))**.42,math.cos(a)),.315+dd*math.copysign(abs(math.sin(a))**.42,math.sin(a)),zz) for a in[2*pi*j/40 for j in range(40)]])
B.append(loft('tank',tk,'tank',True,True,0)); B.append(tube('tankstrap',[(-.111,.30,.10),(-.113,.30,.20),(-.095,.30,.254),(.095,.30,.254),(.113,.30,.20),(.111,.30,.10)],.0045,'trim',6,3)); B.append(lathe('cap',[(0,.028),(.018,.028),(.022,.022)],(.05,.33,.25),'Z','red',20))
# ---- axle, hubs, brake, sprocket (turn with the wheels)
A=[lathe('axle',[(-.545+1.09*i/44,.025) for i in range(45)],(0,YR,.1395),'X','steel',20)]
for s in(-1,1):
    A.append(lathe('hub',[(s*.44,.0255),(s*.44,.034),(s*.446,.036),(s*.53,.036),(s*.535,.055),(s*.55,.055)],(0,YR,.1395),'X','alu',32))
    A+= [lathe('collar',[(s*.337,.0255),(s*.337,.036),(s*.352,.036),(s*.352,.0255)],(0,YR,.1395),'X','alu',28),box('hubslot',(s*.485,YR+.036,.1395),(.075,.004,.0035),'dark',0)]+[lathe('hubbolt',[(-.012,.0052),(.012,.0052)],(s*x,YR+.031,.1395),'Z','steel',6,.3) for x in(.46,.485,.51)]
    A+= [lathe('grub',[(.034,.0035),(.0375,.0035),(.038,.002)],(s*.3445,YR,.1395),(Vector((0,math.cos(a),math.sin(a))),Vector((1,0,0)),Vector((0,-math.sin(a),math.cos(a)))),'steel',6,.3) for a in(.4,2.5,4.6)]
A.append(lathe('disc',[(-.2445,.050),(-.2445,.095),(-.2400,.0955),(-.2400,.093),(-.2365,.093),(-.2365,.0955),(-.2320,.095),(-.2320,.050),(-.2445,.050)],(0,YR,.1395),'X','steel',56,.5))
A.append(lathe('dischub',[(-.262,.0255),(-.262,.036),(-.243,.036),(-.241,.044),(-.235,.044),(-.235,.0255)],(0,YR,.1395),'X','alu',28))
for i in range(6):
    a=2*pi*i/6; m=(math.cos(a),math.sin(a)); A.append(box('discarm',(-.2382,YR+m[0]*.050,.1395+m[1]*.050),(.006,.026,.013),'alu',.002,(a,0,0))); A.append(lathe('discbolt',[(-.246,.005),(-.231,.005)],(0,YR+m[0]*.058,.1395+m[1]*.058),'X','steel',6,.3))
for i in range(30):      # drilled right through
    a=2*pi*i/30; r=(.068,.077,.086)[i%3]
    for x,d in((-.24462,-1),(-.23188,1)): A.append(lathe('drill',[(0,.0028),(d*.0001,.0001)],(x,YR+math.cos(a)*r,.1395+math.sin(a)*r),'X','dark',8))
A+= [lathe('sprhub',[(.232,.0255),(.232,.036),(.250,.036),(.250,.0255)],(0,YR,.1395),'X','alu',28)]+[lathe('sprbolt',[(.217,.0055),(.236,.0055)],(0,YR+math.cos(2*pi*i/6)*.045,.1395+math.sin(2*pi*i/6)*.045),'X','steel',6,.3) for i in range(6)]
A.append(lathe('pulley',[(-.152,.0255),(-.152,.034),(-.147,.031),(-.142,.034),(-.137,.031),(-.132,.034),(-.132,.0255)],(0,YR,.1395),'X','alu',28))
def gear(n,x,r,t,w,m,c):
    v=[];f=[];N=t*4
    for i in range(N):
        a=2*pi*i/N; q=r if i%4 in(0,1) else r-.006
        v+= [Vector(c)+Vector((x-w/2,math.cos(a)*q,math.sin(a)*q)),Vector(c)+Vector((x+w/2,math.cos(a)*q,math.sin(a)*q))]
    for i in range(N): a=2*i;b=2*((i+1)%N); f.append((a,b,b+1,a+1))
    f+=[tuple(range(0,2*N,2)),tuple(range(1,2*N,2))]; return add(n,v,f,m,False)
A.append(gear('sprocket',.225,.0985,78,.004,'alu',(0,YR,.1395)))
axle=origin(join('axle',A),(0,YR,.1395))
C0=Vector((-.2382,YR+.078,.176))      # the caliper: two halves with two pistons each, pads that hold the disc between them, a bridge and a bracket
for s in(-1,1):
    B+= [mod(box('calhalf',C0+Vector((s*.0235,0,0)),(.023,.052,.078),'red',0,(-.75,0,0)),bev(.007,3)),box('pad',C0+Vector((s*.0092,-.004,-.004)),(.0055,.040,.056),'trim',.001,(-.75,0,0)),box('padback',C0+Vector((s*.0125,-.002,-.002)),(.0022,.048,.060),'steel',.0005,(-.75,0,0))]
    for k in(-1,1): q=C0+Vector((s*.035,k*.0125,k*.0135)); B+= [lathe('piston',[(0,.0125),(s*.0025,.0125),(s*.0035,.0095)],q,'X','alu',18)]
B+= [lathe('calbolt',[(-.040,.0055),(-.034,.0055),(-.034,.0038),(.034,.0038),(.034,.0055),(.040,.0055)],C0+Vector((0,.0215*k+.010,.0255*k+.012)),'X','steel',6,.3) for k in(-1,1)]+[lathe('bleed',[(0,.0035),(.007,.0035),(.007,.0022),(.013,.0022)],C0+Vector((-.024,.004,.046)),'Z','steel',6,.3),box('calplate',(-.272,YR+.080,.130),(.005,.050,.110),'alu',.002)]
WP=Vector((-.142,-.552,.118)); d_=Vector((0,YR,.1395))-WP; dl=d_.length; e1=d_.normalized(); e2=Vector((0,-e1.z,e1.y))
B+= [lathe('pumpbody',[(.012,.012),(.014,.027),(.040,.027),(.044,.020),(.046,.008)],WP,'X','cast',24),lathe('pumppulley',[(-.011,.010),(-.011,.022),(-.005,.019),(0,.022),(.005,.019),(.011,.022),(.011,.010)],WP,'X','alu',24),lathe('pumpnut',[(-.018,.006),(-.011,.006)],WP,'X','steel',6,.3),box('pumparm',WP+Vector((.028,-.034,-.018)),(.016,.050,.012),'alu',.003)]+[bolt(WP+Vector((.040,math.cos(a)*.022,math.sin(a)*.022)),'X',.0035,.006) for a in(.5,2.1,3.6,5.2)]+[tube('pumpspout',[WP+Vector((.046,0,0)),WP+Vector((.062,0,0))],.008,'alu',12,0),tube('pumpspout',[WP+Vector((.030,0,.022)),WP+Vector((.030,.004,.044))],.008,'alu',12,0)]
for x in(-.005,.005):
    r0,r1=.0205,.0325; sn_=(r1-r0)/dl; a0=math.acos(-sn_); loop=[WP+(e1*math.cos(t)+e2*math.sin(t))*r0+Vector((x,0,0)) for t in[a0+(2*pi-2*a0)*k/9 for k in range(10)]]+[WP+d_+(e1*math.cos(t)+e2*math.sin(t))*r1+Vector((x,0,0)) for t in[-a0+2*a0*k/13 for k in range(14)]]
    B.append(tube('pumpbelt',loop,.0021,'belt',6,0,True))
# ---- engine on the right: crankcase, cylinder, head, airbox, carburettor, exhaust; radiator on the left
E=Vector((.335,-.13,.13)); cy=(Vector((0,.35,.94)).normalized(),X,Vector((0,.94,-.35)).normalized())
def slab(n,h0,h1,w,d,m,b=.004): return mod(add(n,[E+cy[0]*h+cy[1]*a*w+cy[2]*q*d for h in(h0,h1) for a,q in((-1,-1),(1,-1),(1,1),(-1,1))],[(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m),bev(b,2))
B+= [mod(box('crank',E,(.12,.165,.125),'cast',0),bev(.022,3)),mod(box('case',E+Vector((-.045,-.03,-.01)),(.05,.20,.115),'cast',0),bev(.03,3)),lathe('clutch',[(-.07,.060),(-.105,.060),(-.112,.050),(-.114,.02)],E+Vector((0,-.01,0)),'X','alu',28),lathe('ignition',[(.055,.060),(.088,.060),(.098,.048),(.100,.016)],E,'X','trim',28)]
B+= [slab('barrel',.05,.092,.046,.052,'cast',.012),lathe('jug',[(.088,.050),(.096,.054),(.165,.054),(.170,.060),(.180,.060),(.180,.052)],E,cy,'cast',28),slab('flange',.092,.100,.050,.056,'alu',.006),lathe('head',[(.180,.060),(.196,.060),(.200,.056),(.212,.050),(.222,.030),(.224,.014)],E,cy,'alu',28),
    lathe('plug',[(.222,.010),(.236,.010),(.238,.0125),(.246,.0125),(.248,.0075),(.262,.0075)],E,cy,'steel',10),mod(add('plugcap',[E+cy[0]*h+cy[1]*a*.011+cy[2]*q*.013 for h in(.250,.290) for a,q in((-1,-1),(1,-1),(1,1),(-1,1))],[(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],'red'),bev(.004,2)),
    lathe('neck',[(0,.015),(.022,.015),(.022,.018),(.028,.018)],E+cy[0]*.205+cy[1]*-.035,(Vector((-.8,.3,.5)).normalized(),Vector((.5,0,.8)).normalized(),Vector((0,1,0))),'alu',14)]
for a in(-1,1): B.append(mod(box('exflange',E+cy[0]*.125+Vector((0,-.058,0)),(.062,.012,.050),'steel',0),bev(.004)) if a<0 else tube('ribs',[E+cy[0]*.06+cy[1]*.047+cy[2]*-.03,E+cy[0]*.09+cy[1]*.052+cy[2]*-.03],.004,'cast',6,0))
for i in range(6): a=2*pi*i/6+.3; B.append(lathe('nut',[(.196,.0075),(.206,.0075),(.209,.004),(.216,.004)],E+cy[1]*math.cos(a)*.046+cy[2]*math.sin(a)*.046,cy,'steel',6,.3))
for i in range(6): a=2*pi*i/6; B.append(bolt(E+Vector((.092,math.cos(a)*.052,math.sin(a)*.052)),'X',.005)); 
B.append(tube('plugwire',[E+cy[0]*.305,E+Vector((.03,.14,.33)),E+Vector((.07,.10,.12)),E+Vector((.08,.02,.03))],.0045,'trim',6))
B+= [box('reed',E+Vector((-.01,.10,.045)),(.07,.05,.06),'alu',.006),lathe('carb',[(0,.020),(.012,.030),(.05,.030),(.054,.024),(.070,.024),(.074,.036),(.085,.036)],E+Vector((-.01,.115,.065)),'Y','alu',20),lathe('bowl',[(-.045,.012),(-.040,.022),(.0,.024)],E+Vector((-.01,.147,.05)),'Z','cast',16),lathe('slide',[(0,.021),(.045,.021),(.052,.014),(.07,.006)],E+Vector((-.01,.147,.09)),'Z','cast',16),mod(box('airbox',E+Vector((-.01,.285,.100)),(.130,.20,.066),'trim',0),bev(.016,3)),mod(box('airlid',E+Vector((-.01,.285,.152)),(.122,.19,.040),'dark',0),bev(.014,3)),mod(box('airlip',E+Vector((-.01,.285,.133)),(.142,.212,.007),'trim',0),bev(.002)),box('airsticker',E+Vector((-.01,.29,.1722)),(.07,.10,.0012),'alu',0),*[box('airrib%d'%i,E+Vector((-.01,.215+.035*i,.100)),(.136,.006,.050),'trim',.002) for i in range(5)],*[box('airclip%d'%i,E+Vector((.062,y,.132)),(.008,.018,.034),'steel',.002) for i,y in enumerate((.225,.345))]]
for x in(-.045,.025): B+= [lathe('inlet',[(0,.024),(.09,.024),(.092,.018),(.05,.016)],E+Vector((x,.36,.14)),'Y','trim',16)]
B.append(tube('throttle',[E+Vector((-.01,.147,.16)),E+Vector((-.02,.18,.24)),E+Vector((-.07,.30,.10)),(.22,.40,.09),(.13,.63,.11)],.0032,'trim',6,6)); B.append(tube('fuel',[(.04,.23,.13),(.12,.16,.11),(.24,.10,.13),E+Vector((-.03,.15,.06))],.0042,'hose',6,5))
pipe=lambda t:.021+.036*max(0,min(1,(t-.12)/.42))-.036*max(0,min(1,(t-.62)/.2))-.006*max(0,(t-.85)/.15)
B+= [box('exflange2',E+cy[0]*.110+Vector((0,-.064,0)),(.060,.006,.044),'steel',.002),tube('manifold',[E+cy[0]*.110+Vector((0,-.045,0)),E+cy[0]*.110+Vector((0,-.072,-.001)),E+Vector((0,-.052,.1005)),E+Vector((.002,-.075,.106))],.0195,'steel',18,5)]+[lathe('exnut',[(0,.0055),(.007,.0055)],E+cy[0]*.110+Vector((a*.024,-.067,0)),(Vector((0,-1,0)),Vector((1,0,0)),Vector((0,0,1))),'steel',6,.3) for a in(-1,1)]
B.append(tube('exhaust',[E+Vector((0,-.05,.10)),E+Vector((.01,-.14,.12)),E+Vector((.035,-.23,.10)),E+Vector((.03,-.36,.12)),E+Vector((-.08,-.455,.14)),E+Vector((-.22,-.475,.14)),E+Vector((-.33,-.47,.13))],pipe,'pipe',18,8)); B.append(lathe('silencer',[(0,.012),(.01,.038),(.17,.038),(.18,.012),(.20,.012)],E+Vector((-.33,-.47,.13)),(Vector((-1,0,0)),Vector((0,1,0)),Vector((0,0,1))),'pipe',24))
rad=[mod(box('rad',(-.36,-.10,.33),(.045,.21,.38),'radiator',0),bev(.004,1))]
for z in(.125,.535): rad.append(mod(box('radt',(-.36,-.10,z),(.055,.225,.035),'alu',0),bev(.01,3)))
for y in(-.212,.012): rad.append(box('rads',(-.36,y,.33),(.05,.008,.40),'alu',.001))
for i in range(30): rad.append(box('fin',(-.36,-.10,.15+i*.0124),(.049,.215,.0025),'alu',0))
B+=rad; B+= [tube('hose1',[(-.34,.0,.535),(-.20,.06,.42),(.1,.06,.12),(.28,.0,.2),E+cy[0]*.20+Vector((-.03,0,0))],.011,'trim',10),tube('hose2',[(-.35,-.02,.12),(-.2,.08,.09),(.15,.08,.08),(.3,-.02,.1)],.011,'trim',10)]
for a in(0,2.1,4.2):   # springs that hold the exhaust
    p0,p1=E+Vector((math.cos(a)*.028,-.075,.105+math.sin(a)*.028)),E+Vector((math.cos(a)*.028,-.150,.120+math.sin(a)*.028)); D=p1-p0; u=D.cross(X).normalized(); w=D.normalized().cross(u); B.append(tube('spring',[p0+D*(i/40)+(u*math.cos(i*1.57)+w*math.sin(i*1.57))*.005 for i in range(41)],.0014,'steel',4,0))
B+= [lathe('strap',[(-.012,.040),(.012,.040)],E+Vector((-.42,-.47,.13)),'X','steel',20),box('mount',(.0,-.60,.17),(.10,.03,.05),'steel',.004)]
for x in(-.16,-.05,.05,.16):
    for y in(.18,.70): B.append(bolt((x,y,.047),'Z',.007,.005))
from mathutils.bvhtree import BVHTree
SEAT=[o for o in B if o.name.startswith('seat') and not o.name.startswith('seatstay')][0]; ST=BVHTree.FromPolygons([v.co.copy() for v in SEAT.data.vertices],[tuple(p.vertices) for p in SEAT.data.polygons])
def onseat(p,d): h=ST.ray_cast(Vector(p),Vector(d).normalized(),.6); return (h[0],h[1] if h[1].dot(Vector(d))<0 else -h[1]) if h[0] else (Vector(p),-Vector(d).normalized())
def frame_(n): a=n.cross(Vector((0,0,1))).normalized(); return (n,a,n.cross(a))
def seatbolt(p,d,big=.017):
    q,n=onseat(p,d); return [lathe('seatwasher',[(0,big),(.0025,big),(.0045,big*.75),(.0045,.009)],q,frame_(n),'trim',20),lathe('seatbolt',[(.004,.0125),(.0055,.0125),(.0055,.0075),(.0125,.0075),(.014,.0055)],q,frame_(n),'steel',6,.3)]
for sx in(-1,1):
    B+=seatbolt((sx*.5,-.33,.30),(-sx,0,0)); B+=seatbolt((sx*.5,-.02,.125),(-sx,0,0))
    a,na=onseat((sx*.5,-.33,.30),(-sx,0,0)); B+= [tube('stay',[(sx*.312,-.40,.085),(sx*.300,-.385,.20),a+na*.016],.0075,'steel',10,5),tube('stay',[(sx*.305,-.20,.07),(sx*.285,-.24,.18),a+na*.016+Vector((0,.022,-.012))],.0075,'steel',10,5),box('stayend',a+na*.0165,(.005,.060,.034),'steel',.002)]
for x,z in((-.10,.33),(-.02,.33),(-.10,.265),(-.02,.265)):      # lead: every driver is brought up to the same weight
    q,n=onseat((x,-.75,z),(0,1,0)); F_=frame_(n); o=mod(box('lead',(0,0,0),(.066,.012,.052),'lead',0),bev(.003,2)); o.data.transform(Matrix.Translation(q+n*.008)@Matrix((-F_[1],F_[0],F_[2])).transposed().to_4x4()); B+= [o,lathe('leadbolt',[(.013,.012),(.0145,.012),(.0145,.0065),(.021,.0065)],q,F_,'steel',6,.3)]
q,n=onseat((.10,-.75,.30),(0,1,0)); F_=frame_(n)      # the transponder that times the laps, in its holder
for nm,sz,h,m in(('tphold',(.056,.010,.092),.006,'trim'),('transponder',(.046,.022,.074),.020,'orange'),('tplabel',(.034,.0012,.030),.0318,'alu')): o=mod(box(nm,(0,0,0),sz,m,0),bev(min(sz)*.3,2)); o.data.transform(Matrix.Translation(q+n*h)@Matrix((-F_[1],F_[0],F_[2])).transposed().to_4x4()); B.append(o)
# engine mount: a sloping plate on two clamps round the frame tubes
B+= [mod(box('mountplate',E+Vector((-.020,-.005,-.070)),(.110,.150,.012),'alu',0),bev(.003))]+[mod(box('mountclamp',(.292+.0*k,-.13+.055*k,.052),(.052,.022,.034),'alu',0),bev(.005)) for k in(-1,1)]+[lathe('mountbolt',[(0,.0065),(.010,.0065)],(.292+a*.019,-.13+.055*k,.036),(Vector((0,0,-1)),Vector((1,0,0)),Vector((0,1,0))),'steel',6,.3) for k in(-1,1) for a in(-1,1)]
# fuel: filter in the line, pump that works off the engine's own pressure, the pipe that runs back to the tank
B+= [lathe('filter',[(-.030,.0035),(-.022,.0035),(-.020,.0125),(.016,.0125),(.018,.0035),(.026,.0035)],(.135,.155,.112),(Vector((.88,-.47,0)),Vector((.47,.88,0)),Vector((0,0,1))),'glassy',18),lathe('fuelpump',[(-.012,.021),(.012,.021),(.012,.0215),(.014,.0215),(.014,.018),(.017,.010)],E+Vector((-.075,.215,.02)),'X','alu',22),lathe('fuelpump2',[(-.0125,.0235),(-.0085,.0235)],E+Vector((-.075,.215,.02)),'X','trim',22),tube('pulse',[E+Vector((-.075,.205,.0)),E+Vector((-.05,.14,-.03)),E+Vector((-.03,.08,.0))],.0036,'trim',6,5),tube('return',[E+Vector((-.03,.15,.06)),(.20,.13,.17),(.10,.20,.24),(.035,.27,.262)],.0036,'hose',6,5)]
# overflow bottle for the water, beside the radiator
B+= [lathe('bottle',[(0,.020),(.004,.026),(.085,.026),(.098,.014),(.104,.014)],(-.315,-.255,.36),'Z','tank',20),lathe('bottlecap',[(.104,.0165),(.120,.0165)],(-.315,-.255,.36),'Z','trim',16),tube('overflow',[(-.352,-.18,.560),(-.335,-.215,.565),(-.315,-.252,.52),(-.315,-.255,.478)],.0036,'hose',6,5),tube('bottleband',[(-.315+.0268*math.cos(2*pi*i/16),-.255+.0268*math.sin(2*pi*i/16),.40) for i in range(16)],.0022,'trim',5,0,True)]
# a blind in front of the radiator to keep the water warm, rolled up at the top
B+= [lathe('blindroll',[(-.105,.011),(.105,.011)],(-.330,-.10,.500),'Y','trim',16),box('blind',(-.334,-.10,.455),(.0012,.200,.085),'trim',0),lathe('blindbar',[(-.106,.0035),(.106,.0035)],(-.333,-.10,.412),'Y','alu',10)]
# hoses to and from the pump
B+= [tube('pumphose1',[WP+Vector((.062,0,0)),(-.02,-.545,.115),(.02,-.40,.060),(-.10,-.20,.052),(-.28,-.10,.075),(-.345,-.06,.112)],.0105,'trim',12,6),tube('pumphose2',[WP+Vector((.030,.004,.044)),(-.10,-.52,.200),(.03,-.53,.150),(.16,-.42,.058),(.23,-.25,.060),E+Vector((-.05,-.05,-.02))],.0105,'trim',12,6)]
B+= [lathe('worm',[(-.005,.0125),(.005,.0125)],p,(Vector(d).normalized(),*frame_(Vector(d).normalized())[1:]),'steel',14) for p,d in((WP+Vector((.056,0,0)),(1,0,.01)),((-.335,-.066,.107),(-.6,.3,.4)))]
# what holds the bodywork: clamps on the front bumper, brackets and springs at the back
B+= [mod(box('noseclamp',(s*.225,.892,.128),(.048,.034,.036),'trim',0),bev(.006)) for s in(-1,1)]+[lathe('noselatch',[(-.018,.006),(.018,.006)],(s*.225,.905,.150),'X','red',8) for s in(-1,1)]
B+= [box('bumpbracket',(s*.26,-.660,.135),(.034,.012,.060),'steel',.002) for s in(-1,1)]+[lathe('bumpbolt',[(-.020,.006),(-.008,.006)],(s*.26,-.655,.135+.015*k),'Y','steel',6,.3) for s in(-1,1) for k in(-1,1)]
B+= [lathe('podwasher',[(-.006,.013),(.006,.013)],(s*.52,y,.08),'Y','trim',14) for s in(-1,1) for y in(.125,-.025)]
# cable ties, and the two bolts and clamp on the end of the throttle cable
B+= [lathe('ziptie',[(-.0018,r),(.0018,r)],p,a,'trim',10) for p,a,r in(((.22,.35,.09),'Y',.0062),((.300,.03,.110),'Y',.0062),((-.20,.30,.115),'Y',.0060),((.10,.30,.070),'Y',.0082))]+[lathe('cableend',[(-.006,.0055),(.006,.0055)],(.119,.673,.122),'X','steel',10)]
B+= [tube('hoop',[(-.285,.878,.122),(-.26,.89,.123),(-.2,.905,.125),(.2,.905,.125),(.26,.89,.123),(.285,.878,.122)],.009,'steel',8),tube('hoopl',[(-.15,.74,.08),(-.16,.84,.085),(-.16,.89,.12)],.009,'steel',8),tube('hoopr',[(.15,.74,.08),(.16,.84,.085),(.16,.89,.12)],.009,'steel',8),tube('nstay',[(-.036,.377,.305),(-.05,.565,.492)],.006,'steel',8,0),tube('nstay',[(.036,.377,.305),(.05,.565,.492)],.006,'steel',8,0)]
for q in((s*.31,-.35,.066) for s in(-1,1)): B.append(lathe('weld',[(-.010,.0168),(-.005,.0185),(0,.0170),(.005,.0185),(.010,.0168)],q,'Y','frame',14,1.2))
# chain and guard
def chain(x,c0,r0,c1,r1):      # 219 chain: round both sprockets, plates in pairs, rollers between. The shape key is the same chain two links on, so it can run without end
    c0,c1=Vector(c0),Vector(c1); d=c1-c0; L=d.length; e1=d.normalized(); e2=Vector((0,-e1.z,e1.y)); a0=math.acos((r0-r1)/L); st=math.sqrt(L*L-(r0-r1)**2); parts=[(2*pi-2*a0)*r0,st,2*a0*r1,st]; T=sum(parts); n=round(T/.007774/2)*2; pi_=T/n; print('chain links',n,'pitch',pi_)
    def at(u):
        u%=T
        if u<parts[0]: t=a0+u/r0; return c0+(e1*math.cos(t)+e2*math.sin(t))*r0
        u-=parts[0]
        A0=c0+(e1*math.cos(-a0)+e2*math.sin(-a0))*r0; A1=c1+(e1*math.cos(-a0)+e2*math.sin(-a0))*r1; B1=c1+(e1*math.cos(a0)+e2*math.sin(a0))*r1; B0=c0+(e1*math.cos(a0)+e2*math.sin(a0))*r0
        if u<parts[1]: return A0.lerp(A1,u/parts[1])
        u-=parts[1]
        if u<parts[2]: t=-a0+u/r1; return c1+(e1*math.cos(t)+e2*math.sin(t))*r1
        return B1.lerp(B0,(u-parts[2])/parts[3])
    def link(k,v,f):
        a,b=at(k*pi_),at((k+1)*pi_); w=(b-a).normalized(); h=Vector((0,-w.z,w.y)); m=(a+b)/2; out=k%2; Q=((-.0068,0),(-.0052,.0031),(-.0012,.0021),(.0012,.0021),(.0052,.0031),(.0068,0),(.0052,-.0031),(.0012,-.0021),(-.0012,-.0021),(-.0052,-.0031))
        for s in(-1,1):
            x0=s*(.0031+.0011*out); x1=x0+s*.0010; k0=len(v); v+= [m+w*p+h*q+Vector((x+xx,0,0)) for xx in(x0,x1) for p,q in Q]; N=len(Q); f+= [tuple(range(k0,k0+N)),tuple(range(k0+N,k0+2*N))]+[(k0+i,k0+(i+1)%N,k0+N+(i+1)%N,k0+N+i) for i in range(N)]
        k0=len(v); r=.0024; v+= [a+(w*math.cos(t)+h*math.sin(t))*r+Vector((x+xx,0,0)) for xx in(-.0050,.0050) for t in[2*pi*i/6 for i in range(6)]]; f+= [(k0+i,k0+(i+1)%6,k0+6+(i+1)%6,k0+6+i) for i in range(6)]
    V=[];F=[];V2=[];F2=[]
    for k in range(n): link(k,V,F); link(k+2,V2,F2)
    o=add('chain',V,F,'chain',False); o['next']=1; return o,V2
chain_o,chain_next=chain(0,(.225,YR,.1395),.0965,(.225,-.13,.13),.0138)
B.append(gear('pinion',.225,.0150,11,.004,'steel',(0,-.13,.13)))
B.append(loft('guard',[[Vector((x,y,z)) for y,z in((-.57,.18),(-.50,.245),(-.42,.262),(-.28,.225),(-.09,.20))] for x in(.205,.215,.245,.255)],'trim',False,False,2,.003))
B+= [mod(box('battery',(-.205,.055,.115),(.075,.135,.095),'trim',0),bev(.008)),box('strap1',(-.205,.055,.116),(.079,.020,.099),'red',.003),lathe('pole',[(0,.006),(.012,.006)],(-.19,.10,.163),'Z','steel',8),lathe('pole',[(0,.006),(.012,.006)],(-.22,.02,.163),'Z','steel',8)]     # battery and its leads
B+= [tube('lead1',[(-.19,.10,.17),(-.15,.13,.19),(-.10,.12,.09),(.05,.10,.075),(.22,.03,.09),(.28,-.02,.10)],.0042,'red',6,5),tube('lead2',[(-.22,.02,.17),(-.18,-.02,.18),(-.14,.10,.08),(.08,.115,.07),(.24,.05,.085),(.30,-.04,.07)],.0042,'trim',6,5)]
B+= [lathe('starter',[(-.02,.012),(-.02,.026),(.075,.026),(.082,.020),(.082,.008)],E+Vector((-.085,.055,-.035)),'Y','steel',18),mod(box('coil',E+Vector((-.03,.175,-.03)),(.05,.045,.04),'trim',0),bev(.005))]
B+= [tube('loom%d'%k,[(.31,-.02,.09),(.25+.01*k,.10,.075),(.14,.16,.07+.006*k),(.10,.30,.07),(.045,.42,.17+.01*k),(.016,.36,.283+.004*k),(.013-.004*k,.25,.374),(.010-.005*k,.16,.462)],.0028,c,5,6) for k,c in enumerate(('trim','hose','red','trim'))]     # wires up to the display
B+= [tube('nasbar%d'%s,[(s*.035,.60,.085),(s*.05,.66,.30),(s*.055,.60,.44),(s*.05,.53,.52)],.006,'steel',8,5) for s in(-1,1)]+[tube('nasbar',[(-.055,.60,.44),(.055,.60,.44)],.005,'steel',8,0)]
B+= [tube('stab',[(-.30,.02,.05),(.30,.02,.05)],.012,'steel',12,0)]+[box('clamp%d'%s,(s*.285,.02,.052),(.03,.034,.034),'alu',.004) for s in(-1,1)]
B+= [tube('traylip',[(-.25,.14,.049),(-.19,.40,.049),(-.165,.74,.052),(.165,.74,.052),(.19,.40,.049),(.25,.14,.049)],.0045,'alu',6,0)]+[lathe('heel',[(0,.012),(.018,.012)],(s*.20,.545,.05),'Z','steel',10) for s in(-1,1)]
B+= [lathe('clip%d'%i,[(-.005,.0135),(.005,.0135)],p,'X' if i%2 else 'Y','steel',12) for i,p in enumerate(((-.34,.0,.535),(-.20,.06,.42),(.28,.0,.2)))]
B+= [tube('brakehose',[(-.24,.06,.13),(-.27,-.15,.10),(-.29,-.36,.12),(-.262,YR+.082,.215)],.0035,'steel',6,5),mod(box('pump',(-.235,.13,.115),(.045,.085,.05),'alu',0),bev(.008)),lathe('reservoir',[(0,.016),(.03,.016),(.03,.018),(.038,.018)],(-.235,.135,.14),'Z','trim',14)]
B+= [tube('radstay%d'%k,[(-.31,.05-.2*k,.075),(-.345,.04-.2*k,.12)],.007,'steel',8,0) for k in(0,1)]+[lathe('radcap',[(0,.014),(.012,.014),(.014,.010)],(-.36,-.18,.555),'Z','red',14)]
body=join('chassis',B)
# ---- bodywork: thin plastic with creases, not balloons. Each panel knows its place on the sticker sheet (tools/stickers.py)
def round_path(P,R,k=3):   # corners rounded by a radius; every section gets the same number of points
    P=[Vector(p) for p in P]; out=[P[0]]
    for i in range(1,len(P)-1):
        a,b,c=P[i-1],P[i],P[i+1]; r=min(R[i],(a-b).length*.45,(c-b).length*.45); p,q=b+(a-b).normalized()*r,b+(c-b).normalized()*r
        for j in range(k): t=j/(k-1); out.append(p*(1-t)**2+b*2*t*(1-t)+q*t*t)
    return out+[P[-1]]
def panel(name,secs,uvs,m='paint',thick=0,cap=True,ang=.6):
    k=len(secs[0]); n=len(secs); v=[p for q in secs for p in q]; f=[(i*k+j,i*k+j+1,(i+1)*k+j+1,(i+1)*k+j) for i in range(n-1) for j in range(k-1)]
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(q) for q in v],[],f+([tuple(range(k))[::-1],tuple(range((n-1)*k,n*k))] if cap else [])); me.materials.append(mat(m)); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    uv=me.uv_layers.new(name='UVMap'); fl=[p for q in uvs for p in q]
    for p in me.polygons:
        p.use_smooth=True
        for li in p.loop_indices: uv.data[li].uv=(fl[me.loops[li].vertex_index][0]/2048,1-fl[me.loops[li].vertex_index][1]/2048)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    if thick: mod(o,('SOLIDIFY',dict(thickness=thick,offset=-1)))
    return sharp(o,ang)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(max(0,min(1,(x-a)/(b-a))))
def arc(q): d=[0]; [d.append(d[-1]+(q[i]-q[i-1]).length) for i in range(1,len(q))]; return d
def fairing():
    S=[];UV=[]; N=57
    for i in range(N):
        x=-.55+1.10*i/(N-1); t=abs(x)/.55; yf=1.005-.040*t-.060*t*t-.072*ss(.82,1,t); wing=1.25*ss(.20,.36,t); yr=max(yf-.255,.748)+.03*(1-min(1,wing))
        zt=.196+.062*wing-.030*ss(.66,1,t); zl=.040+.020*ss(.70,1,t); zc=.118+.012*wing-.006*ss(.8,1,t)      # top at the back, bottom of the lip, crease
        mid=yf-.115+.02*wing; zm=zc+(zt-zc)*(.46-.16*wing)          # hollow in the wings, full in the middle
        mid=max(mid,yr+.02)
        P=[(yr+.03,zt-.045),(yr-.012,zt-.030),(yr-.002,zt),(mid,zm),(yf-.022,zc+.006),(yf,zc-.022),(yf-.012,zl),(yf-.075,zl-.008),(yf-.14,zl+.012)]
        en=ss(.955,1,t); ca,cb=sum(a for a,b in P)/len(P),sum(b for a,b in P)/len(P); P=[(ca+(a-ca)*(1-.45*en),cb+(b-cb)*(1-.62*en)) for a,b in P]
        q=round_path([(x,a,b) for a,b in P],[0,.006,.006,.035,.007,.007,.008,.01,0],4); S.append(q); d=arc(q); a0,a1=d[6],d[24]   # from the rolled edge to under the lip
        UV.append([(1024-x*1830,max(-6,min(646,8+(u-a0)/(a1-a0)*624))) for u in d])
    o=panel('fairing',S,UV); return o
fairing=origin(fairing(),(0,.80,.10))
def nassau():
    C=curve([(0,.338,.706),(0,.372,.690),(0,.475,.592),(0,.590,.468),(0,.705,.360),(0,.815,.275),(0,.900,.222),(0,.958,.192)],5); W=[(0,.070),(.015,.108),(.04,.134),(.10,.150),(.24,.152),(.38,.143),(.52,.124),(.68,.108),(.86,.108),(1,.126)]; d=arc(C); L=d[-1]; S=[];UV=[]
    for i,c in enumerate(C):
        t=d[i]/L; j=max(k for k in range(len(W)-1) if W[k][0]<=t+1e-9); w=W[j][1]+(W[j+1][1]-W[j][1])*ss(W[j][0],W[j+1][0],t); T=(C[min(i+1,len(C)-1)]-C[max(i-1,0)]).normalized(); n=T.cross(Vector((-1,0,0))).normalized(); n=n if n.z>0 else -n; e=.044+.010*t
        r=.016*ss(.36,.62,t); P=[(-w,-e),(-w+.006,-.020),(-w*.80,-.004),(-w*.46,.008+r),(0,.014+r),(w*.46,.008+r),(w*.80,-.004),(w-.006,-.020),(w,-e)]; q=round_path([Vector((a,0,0))+c+n*b for a,b in P],[0,.014,.030,.020,.2,.020,.030,.014,0],4); S.append(q)
        UV.append([(max(4,min(556,280-(p.x)*1700)),1124+t*916) for p in q])
    return panel('nassau',S,UV,thick=.004,cap=False)
def backribs(o):     # moulded ribs, a flange and the bolts that hold the panel
    P=[o]; bpy.context.view_layer.update()
    C=curve([(0,.338,.706),(0,.372,.690),(0,.475,.592),(0,.590,.468),(0,.705,.360),(0,.815,.275)],5); 
    for x in(-.052,.052): P.append(loft('rib',[[C[i]+Vector((x+a,-b*.72,-b*.70)) for a,b in((-.0022,.004),(.0022,.004),(.0018,.020),(-.0018,.020))] for i in range(3,24)],'trim',True,True,0))
    for i in(5,9,13,17): 
        P.append(loft('rib',[[C[i]+Vector((x,(-b-.010*(x/.10)**2*1.2)*.72+a*.7,(-b-.018*(x/.10)**2*1.2)*.70-a*.72)) for a,b in((-.002,.004),(.002,.004),(.0016,.016),(-.0016,.016))] for x in[-.098+.196*k/10 for k in range(11)]],'trim',True,True,0))
    for x in(-.052,.052):
        for i in(8,15): P.append(lathe('pb',[(.004,.011),(.024,.011),(.026,.007),(.034,.007)],C[i]+Vector((x,0,0)),(Vector((0,-.72,-.70)).normalized(),Vector((1,0,0)),Vector((0,.70,-.72)).normalized()),'steel',14,.4))
    return join('nassau',P)
nas=backribs(nassau())
def pod(s):
    S=[];UV=[]; y0,y1=-.292,.402; TT=[0,.003,.009,.018,.032,.05]+[.07+.86*i/23 for i in range(24)]+[.95,.968,.982,.991,.997,1]; N=len(TT)
    for i in range(N):
        t=TT[i]; y=y0+(y1-y0)*t; end=ss(0,.05,t)*ss(1,.90,t); front=ss(.66,1,t); o=.652-.030*t-.075*front**2-.022*(1-ss(0,.07,t)); top=.262-.036*t-.034*front-.022*(1-ss(0,.09,t)); lo=.046+.030*front**2+.02*(1-ss(0,.06,t)); inn=.455+.012*t
        zc=top-.030; bel=lo+.040; step=.010*ss(.02,.10,t)*ss(1,.86,t); P=[(inn,top-.045),(inn+.004,top-.006),(o-.040,top+.002),(o-.004-step,zc),(o-step*.4,zc-.055),(o,bel),(o-.030,lo),(inn+.05,lo-.004),(inn+.01,lo+.02)]
        en=max(0,1-t/.05,1-(1-t)/.05); en=1-math.sqrt(max(0,1-en*en)); ca,cb=sum(a for a,b in P)/len(P),sum(b for a,b in P)/len(P); P=[(ca+(a-ca)*(1-.42*en),cb+(b-cb)*(1-.30*en)) for a,b in P]      # Blown plastic closes in a curve
        q=round_path([(s*a,y,b) for a,b in P],[0,.006,.010,.007,.006,.008,.010,.01,0],3); S.append(q); d=arc(q); a0,a1=d[6],d[17]; X=(y-y0)/(y1-y0)*1000+12; X=X if s>0 else 1024-X
        UV.append([((1024 if s>0 else 0)+X,max(655,min(1105,664+(u-a0)/(a1-a0)*432))) for u in d])
    return panel('pod_'+('l' if s<0 else 'r'),S,UV)
pods=[pod(-1),pod(1)]
S=[];UV=[]
XX=[-1,-.997,-.99,-.98,-.965,-.945,-.92]+[-.89+1.78*i/72 for i in range(73)]+[.92,.945,.965,.98,.99,.997,1]
for i in range(len(XX)):   # the rear bumper: tall behind the wheels, slim in the middle
    x=.69*XX[i]; t=abs(x)/.69; tall=ss(.40,.68,t); y=-.668+.030*ss(.85,1,t)**2; e=max(0,1-(1-t)/.07); e=1-.45*(1-math.sqrt(max(0,1-e*e))); zc=.158; lo,hi=(.048+.030*tall),(.046+.050*tall)
    P=[(.045,-lo*.6),(.030,-lo),(-.030,-lo),(-.046,-lo*.45),(-.034-.014*tall,-.008),(-.034-.014*tall,.012),(-.048,hi*.45),(-.034,hi),(.02,hi),(.040,hi*.6)]
    q=round_path([(x,y+a*e,zc+b*e) for a,b in P],[0,.012,.014,.012,.006,.006,.012,.014,.012,0],3); S.append(q); UV.append([(1600+p.x*300,1500-p.z*300) for p in q])
rear=origin(panel('rear_bumper',S,UV,'trim'),(0,-.70,.155))
def plate(n,on,c,right,up,w,h,m='number',R=None):   # a sticker, laid on what is under it. R: x,y,w,h on the sticker sheet
    c,right,up=Vector(c),Vector(right).normalized(),Vector(up).normalized(); k=11; v=[c+right*(i/(k-1)-.5)*w+up*(j/(k-1)-.5)*h for j in range(k) for i in range(k)]
    o=add(n,v,[(j*k+i,j*k+i+1,(j+1)*k+i+1,(j+1)*k+i) for j in range(k-1) for i in range(k-1)],m); out=right.cross(up); uv=o.data.uv_layers.new(name='UVMap')
    if o.data.polygons[0].normal.dot(out)<0: o.data.flip_normals()
    for p in o.data.polygons:
        for li in p.loop_indices:
            q=o.data.loops[li].vertex_index; a,b=q%k/(k-1),q//k/(k-1); uv.data[li].uv=(a,b) if not R else ((R[0]+a*R[2])/2048,1-(R[1]+(1-b)*R[3])/2048)
    bpy.context.view_layer.update(); inv=on.matrix_world.inverted()
    for q in o.data.vertices:
        ok,p,nn,_=on.ray_cast(inv@(q.co+out*.2),-out)
        if ok: q.co=on.matrix_world@p+out*.0025
    return o
plate('number_rear',rear,(0,-.72,.160),(1,0,0),(0,0,1),.20,.085)
bpy.context.view_layer.update()
body=join('chassis',[body,plate('st1',body,(-.06,.42,.155),(0,1,0),(0,0,1),.10,.06,'paint',(600,1120,700,300)) if 0 else plate('st1',body,(0,.215,.165),(1,0,0),(0,0,1),.15,.075,'paint',(600,1120,700,300)),plate('st2',body,(0,.56,.05),(1,0,0),(0,1,0),.26,.24,'paint',(600,1440,700,600))])
# ---- wheels, on their own origins
def wheel(n,R,w,rr,off):
    half=[(.40,rr+.002),(.455,rr+.006),(.485,rr+(R-rr)*.22),(.50,rr+(R-rr)*.45),(.497,rr+(R-rr)*.64),(.482,R-.0135),(.455,R-.0065),(.415,R-.0025),(.34,R-.0006),(.17,R+.0002)]; t=[(-x*w,r) for x,r in half]+[(0,R+.0004)]+[(x*w,r) for x,r in half[::-1]]
    tyre=lathe(n+'t',t,(0,0,0),'X','rubber',48,1.4); uv=tyre.data.uv_layers.new(name='UVMap'); k=len(t)
    for p in tyre.data.polygons:
        a=[tyre.data.vertices[tyre.data.loops[l].vertex_index].co for l in p.loop_indices]; th=[math.atan2(q.z,q.y)/(2*pi) for q in a]
        if max(th)-min(th)>.5: th=[q+1 if q<0 else q for q in th]
        for l,q,h in zip(p.loop_indices,a,th): uv.data[l].uv=(h,.5+q.x/w*.98 if math.hypot(q.y,q.z)>R-.01 else .5+math.copysign(.5+(R-math.hypot(q.y,q.z))/.12*.5,q.x))
    e=w*.46; rim=[(-e,rr-.004),(-e,rr+.010),(-e+.006,rr+.010),(-e+.010,rr-.002),(-e*.55,rr-.012),(off,rr-.014),(off,.03),(off+.008,.03),(off+.008,rr-.018),(e*.6,rr-.012),(e-.010,rr-.002),(e-.006,rr+.010),(e,rr+.010),(e,rr-.004),(e*.6,rr-.018),(off+.004,rr-.02)]
    P=[tyre,lathe(n+'r',rim+rim[:1],(0,0,0),'X','rim',40,.6,False),lathe(n+'web',[(off-.004,.026),(off-.004,rr-.014),(off,rr-.013),(off,.026)],(0,0,0),'X','rim',40,.6,False),lathe('hubin',[(-e*.80,.0128),(-e*.80,.0215),(-e*.55,.0225),(-e*.5,.0200),(off-.010,.0215),(off-.004,.040),(off-.002,.040)],(0,0,0),'X','alu',24,.6,False),lathe('hubseal',[(-e*.81,.0130),(-e*.81,.0190),(-e*.79,.0190)],(0,0,0),'X','trim',20,.6,False),lathe('hubc',[(off-.02,.028),(off+.02,.034),(off+.03,.03),(off+.035,.012)],(0,0,0),'X','alu',24)]
    for i in range(3): a=2*pi*i/3+.5; P.append(bolt((e-.004,math.cos(a)*(rr+.003),math.sin(a)*(rr+.003)),'X',.004,.006))
    P.append(tube('valve',[(e*.55,0,rr-.016),(e*.95,0,rr-.022)],.0035,'steel',6,0))
    for i in range(6):
        a=2*pi*i/6; m=(math.cos(a),math.sin(a)); P.append(box('spoke',(off+.014,m[0]*.042,m[1]*.042),(.018,.032,.011),'rim',.004,(math.atan2(m[1],m[0]),0,0))); b2=a+pi/6; P.append(lathe('hole',[(off+.0085,.0105),(off+.0092,.0105),(off+.0092,.0002)],(0,math.cos(b2)*.044,math.sin(b2)*.044),'X','dark',12))
    for i in range(3): a=2*pi*i/3; P.append(lathe('nut',[(off+.006,.0085),(off+.030,.0085),(off+.033,.005)],(0,math.cos(a)*.026,math.sin(a)*.026),'X','steel',6,.3))
    P.append(tube('lip',[(e-.001,math.cos(2*pi*i/36)*(rr+.004),math.sin(2*pi*i/36)*(rr+.004)) for i in range(36)],.0032,'alu',5,0,True))
    return join(n,P)
wf=wheel('wheel_front',.127,.130,.066,.022); wr=wheel('wheel_rear',.1395,.192,.066,.046)
# A tyre that has blown: sidewalls torn off in a ragged line, what is left of the tread lying on the rim, strips that hang on at one end, and threads of the carcass
def burst(n,R,w,rr,off,seed):
    import random; rnd=random.Random(seed); ph=[rnd.random()*7 for _ in range(9)]; whole=wheel(n+'w',R,w,rr,off); me=whole.data; keep=[]
    bm=bmesh.new(); bm.from_mesh(me); idx=[i for i,m in enumerate(me.materials) if m and m.name.startswith('rubber')][0]; bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index==idx],context='FACES'); bm.to_mesh(me); bm.free(); P=[whole]
    rag=lambda a,k=0:.5+.22*math.sin(3*a+ph[k])+.16*math.sin(7*a+ph[k+1])+.10*math.sin(17*a+ph[k+2])+.10*math.sin(41*a+ph[k+3])
    dirv=lambda a:(math.cos(a),math.sin(a)); N=132
    def sheet(name,rows,m,back,th=.0032):      # a sheet with a black outside and a fabric inside; None leaves a hole
        v=[];f=[];g=[]; K=len(rows[0]); at={}
        for i,r in enumerate(rows):
            for j,q in enumerate(r):
                if q is not None: at[i,j]=len(v); v.append(q)
        for i in range(len(rows)-1):
            for j in range(K-1):
                c=[at.get(t) for t in((i,j),(i+1,j),(i+1,j+1),(i,j+1))]
                if None not in c: f.append(c)
        if not f: return
        o=add(name,v,f,m); o.data.materials.append(mat(back)); o=mod(o,('SOLIDIFY',dict(thickness=th,offset=-1,material_offset=1,material_offset_rim=1))); P.append(o)
    for s in(-1,1):      # sidewalls: 6 mm above the rim edge, up to where they tore
        rows=[]
        for i in range(N+1):
            a=2*pi*i/N; top=rr+.012+(R*.93-rr)*(.30+.62*rag(a,0 if s<0 else 4)); row=[]
            for j in range(7): t=j/6; r=rr+.004+(top-rr-.004)*t; x=s*w*(.47+.045*math.sin(t*2.4)+.02*t*math.sin(9*a+ph[8])); row.append(Vector((x,r*math.cos(a),r*math.sin(a))))
            rows.append(row)
        sheet('side',rows,'rag','cord')
    for a0,a1 in((.2,2.5),(3.0,4.3)):      # tread that came down on the rim, in folds
        M=int((a1-a0)*30); rows=[]
        for i in range(M+1):
            a=a0+(a1-a0)*i/M; e0=-w*.5*(.35+.62*rag(a*1.7,1)); e1=w*.5*(.35+.62*rag(a*1.3+2,3)); r0=rr+.012+(R-rr)*(.30+.22*math.sin(5*a+ph[2])+.12*math.sin(11*a+ph[5])); end=min(1,min(i,M-i)/5.)
            rows.append([Vector((x,(r0+.006*math.sin(x*70+a*9))*math.cos(a),(r0+.006*math.sin(x*70+a*9))*math.sin(a))) for x in[e0*end+(e1-e0)*end*j/10+(1-end)*.01*math.sin(j) for j in range(11)]])
        sheet('tread',rows,'rag','cord',.0055)
    for k,(a,x0,wd,ln,curl) in enumerate(((2.55,.00,.36,.15,5.5),(3.0,-.22,.24,.11,-8.),(4.35,.16,.32,.17,4.),(5.1,-.12,.20,.09,9.),(5.75,.26,.18,.12,-6.),(.12,.05,.26,.10,7.))):      # strips, held at one end
        y,z=dirv(a); out=Vector((0,y,z)); go=Vector((0,-z,y)); q=out*(rr+.016+(R-rr)*.35)+X*(x0*w); d=(go*.8+out*.6).normalized(); rows=[]; M=16; th=0
        for i in range(M+1):
            t=i/M; hw=wd*w*.5*(1-.55*t**1.5)*(1+.22*math.sin(t*19+k)+.10*math.sin(t*47+k*2)); nn=X.cross(d).normalized(); tw=.5*t*math.sin(k*2.1); side=(X*math.cos(tw)+nn*math.sin(tw))
            rows.append([q+side*(hw*(2*j/5-1))+nn*(.004*math.sin(j*1.7+t*8)) for j in range(6)]); step=ln/M; th=curl*step*(.4+t); d=(d*math.cos(th)+nn*math.sin(th)).normalized(); q=q+d*step
        sheet('strip',rows,'rag','cord',.0055)
    for k in range(64):      # threads
        a=rnd.uniform(0,2*pi); s=rnd.choice((-1,1)); y,z=dirv(a); out=Vector((0,y,z)); go=Vector((0,-z,y)); r=rr+.012+(R*.93-rr)*(.30+.62*rag(a,0 if s<0 else 4)); p0=Vector((s*w*.48,0,0))+out*(r-.006); ln=rnd.uniform(.012,.045); b=go*rnd.uniform(-1,1)+out*rnd.uniform(.2,1)+X*rnd.uniform(-.8,.8)*1; b.normalize(); c=b+Vector((rnd.uniform(-.7,.7),rnd.uniform(-.7,.7),rnd.uniform(-.7,.7)))
        P.append(tube('thread',[p0,p0+b*ln*.5,p0+b*ln*.5+c.normalized()*ln*.5],.00055,'cord',3,3,caps=False))
    return join(n,P)
bf=burst('burst_front',.127,.130,.066,.022,4); br=burst('burst_rear',.1395,.192,.066,.046,9)
# stub axles turn with the front wheels
def stub(s):
    c=Vector((s*.395,YF,.127)); O=(Vector((s,0,0)),Vector((0,1,0)),Vector((0,0,1)))
    P=[lathe('upright',[(-.036,.011),(-.036,.0145),(.036,.0145),(.036,.011)],c,'Z','steel',20),lathe('spindle',[(.008,.0165),(.020,.0165),(.024,.0130),(.128,.0125),(.128,.0085),(.142,.0085)],c,O,'steel',20)]
    P+= [lathe('spacer',[(a,.0132),(a,.0175),(a+.0045,.0175),(a+.0045,.0132)],c,O,m,20) for a,m in((.026,'alu'),(.031,'red'),(.036,'alu'),(.041,'red'))]+[lathe('hubnut',[(.128,.0125),(.139,.0125),(.141,.0100)],c,O,'steel',6,.3)]
    e=Vector((s*.375,YF-.105,.100)); a=[Vector((s*.392,YF-.010,.102)),e]
    v=[q+o+Vector((0,0,h)) for h in(-.0035,.0035) for q,o in((a[0],Vector((-.013,0,0))),(a[0],Vector((.013,0,0))),(e,Vector((.0115,0,0))),(e,Vector((.007,-.011,0))),(e,Vector((-.007,-.011,0))),(e,Vector((-.0115,0,0))))]
    P+= [sharp(mod(add('arm',v,[tuple(range(6)),tuple(range(6,12))]+[(i,(i+1)%6,(i+1)%6+6,i+6) for i in range(6)],'steel'),bev(.0012,1)),.5),lathe('armbolt',[(-.012,.0058),(-.006,.0058),(-.006,.0038),(.016,.0038),(.016,.0058),(.022,.0058)],e,'Z','steel',6,.3)]
    return origin(join('stub_'+('l' if s<0 else 'r'),P),c)
def tie(s):      # track rod: a six-sided tube with a left and a right thread, lock nuts, and a ball joint at each end
    a=P0+Vector((s*.014,0,0))+CD*ARM+CA*.010; b=Vector((s*.375,YF-.105,.111)); d=(b-a); L=d.length; d.normalize(); u=Vector((0,0,1)); u=(u-d*u.dot(d)).normalized(); w=d.cross(u); O=(d,u,w); P=[lathe('tierod',[(.050,.0040),(.054,.0068),(L-.054,.0068),(L-.050,.0040)],a,O,'red',6,.3),lathe('tiethread',[(.012,.0036),(L-.012,.0036)],a,O,'steel',10)]
    P+= [lathe('tielock',[(q-.0025,.0066),(q+.0025,.0066)],a,O,'steel',6,.3) for q in(.044,L-.044)]
    for q,k in((a,1),(b,-1)): P+= [lathe('ballring',[(-.0045,.0060),(-.0045,.0098),(.0045,.0098),(.0045,.0060)],q,'Z','steel',18),lathe('ball',[(-.0062,.0038),(-.003,.0064),(.003,.0064),(.0062,.0038)],q,'Z','alu',14),lathe('neck',[(k*.0085,.0062),(k*.026,.0052),(k*.040,.0052)],q,O,'steel',12)]
    return origin(join('tie_'+('l' if s<0 else 'r'),P),a)
stubs=[stub(-1),stub(1)]; ties=[tie(-1),tie(1)]
# ---- helmet: full face, our own shape
I=json.load(open('/root/kart/art/driver.json')); eye=Vector(I['eye']); C=Vector((0,eye.y-.085,eye.z+.022)); v=[];f=[];nu,nv=48,34
def shell(u,w,o=0):
    a=2*pi*u; b=-pi/2+pi*w; cb,sb=math.cos(b),math.sin(b); fr=math.sin(a)  # fr 1 at the front
    rx,ry,rz=.128+o,(.150 if fr>0 else .152)+o,(.138 if sb>0 else .165)+o; p=Vector((math.cos(a)*cb*rx,fr*cb*ry,sb*rz))
    if fr>0 and sb<0: p.y+=.026*fr**2*min(1,-sb*1.8)*cb**.4      # chin
    if fr<0 and sb<0: p.y+=.045*(-fr)*(-sb)**1.5
    return C+p
for j in range(nv+1):
    for i in range(nu): v.append(shell(i/nu,.10+.90*j/nv))
f=[(j*nu+i,j*nu+(i+1)%nu,(j+1)*nu+(i+1)%nu,(j+1)*nu+i) for j in range(nv) for i in range(nu)]
isv=lambda q:math.sin(2*pi*(q%nu+.5)/nu)>.22 and -.035<(v[q].z-C.z)<.052
H=add('shell',v,f,'helmet'); H.data.materials.append(mat('visor')); H.data.materials.append(mat('trim'))
for p in H.data.polygons:
    c=p.center-C; fr=c.y/max(math.hypot(c.x,c.y),1e-4)
    if fr>.12 and -.040<c.z<.050: p.material_index=1
    if c.z<-.128: p.material_index=2
H=mod(H,('SOLIDIFY',dict(thickness=.004,offset=-1)))
hp=[H,tube('seal',[shell(i/nu,.10,.004) for i in range(nu)],.009,'trim',8,1,True)]
hp.append(loft('spoiler',[[C+Vector((x,y,z)) for y,z in((-.06,.133-.35*x*x*8),(-.13,.108-x*x*4),(-.182,.082-x*x*3),(-.185,.076-x*x*3),(-.13,.092-x*x*4),(-.06,.120-.35*x*x*8))] for x in(-.075,-.06,-.03,0,.03,.06,.075)],'helmet',True,True,1))
for s in(-1,1): hp.append(lathe('pivot',[(0,.022),(.006,.022),(.009,.016)],C+Vector((s*.124,.012,.006)),(Vector((s,0,0)),Vector((0,1,0)),Vector((0,0,1))),'trim',20))
for x in(-.03,.03): hp.append(mod(box('vent',C+Vector((x,.175,-.085)),(.035,.012,.012),'trim',0),bev(.004)))
helmet=origin(join('helmet',hp),I['head'])
drv=OLD; bo=[]
for x in(-1,1):
    an=Vector((x*.205,.545,.135)); d=Vector((x*.03,.70,.71)).normalized(); sn=Vector((0,.71,-.70)); sd=d.cross(sn); out=[]
    for t,w,h,o in((-.062,.020,.05,.078),(-.050,.033,.085,.082),(-.02,.038,.115,.083),(.02,.038,.105,.083),(.06,.040,.082,.083),(.10,.045,.066,.083),(.145,.047,.056,.082),(.18,.040,.046,.078),(.197,.024,.030,.070)):
        out.append([an+d*t+sn*(o-h/2)+sd*(w*math.copysign(abs(math.cos(a))**.8,math.cos(a)))+sn*(h/2*math.copysign(abs(math.sin(a))**.75,math.sin(a))) for a in[2*pi*i/14 for i in range(14)]])
    bo.append(loft('boot',out,'boot',True,True,1)); kn=Vector(json.load(open('/root/kart/art/driver.json'))['kneeR' if x>0 else 'kneeL']); u=(kn-an).normalized()
    bo.append(tube('shaft',[an-u*.005+sn*.012,an+u*.05,an+u*.10,an+u*.135],lambda t:.046+.008*t,'boot',16,3))
boots=join('boots',bo); brace=sharp(tube('brace',[(math.cos(2*pi*i/20)*.115,-.335+math.sin(2*pi*i/20)*.105,.655+.018*math.sin(2*pi*i/20)) for i in range(20)],.030,'trim',10,2,True))
# ---- soft shadow in the corners, baked into vertex colours
ALL=[o for o in sc.objects if o.type=='MESH']
for o,y in((bf,5),(br,6)): o.location=(0,y,1)
place=[(wf,(-.5,YF,.127)),(wr,(-.5925,YR,.1395))]; copies=[]
for o,p in place:
    o.location=p; c=o.copy(); sc.collection.objects.link(c); c.location=(-p[0],p[1],p[2]); copies.append(c)
g=add('ground',[(-3,-3,0),(3,-3,0),(3,3,0),(-3,3,0)],[(0,1,2,3)],'dark',False)
sc.render.engine='CYCLES'; sc.cycles.samples=128; w=bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=.35
for o in ALL:
    me=o.data; a=me.color_attributes.get('Col') or me.color_attributes.new('Col','BYTE_COLOR','CORNER'); me.color_attributes.active_color=a
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
for c in copies+[g]: bpy.data.objects.remove(c)
for o in(wf,wr,bf,br): o.location=(0,0,0)
chain_o.shape_key_add(name='Basis'); key=chain_o.shape_key_add(name='next')
for i,q in enumerate(chain_next): key.data[i].co=q
ALL=[o for o in ALL if o is not NEW and o.name!='driver_now']
if NEW.name=='driver_now': bpy.data.objects.remove(NEW)
tri=0
for o in ALL: o.data.calc_loop_triangles(); tri+=len(o.data.loop_triangles); print(o.name,len(o.data.loop_triangles))
print('TOTAL',tri)
ar=bpy.data.armatures.new('rig'); rig=bpy.data.objects.new('rig',ar); sc.collection.objects.link(rig); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
def bone(n,a,b,p=None):
    e=ar.edit_bones.new(n); e.head=a; e.tail=b; e.roll=0
    if p: e.parent=ar.edit_bones[p]
bone('body',(0,-.2,.15),(0,-.3,.4)); bone('head',I['head'],I['headtop'],'body')
for q in 'LR': bone('upperarm_'+q,I['shoulder'+q],I['elbow'+q],'body'); bone('forearm_'+q,I['elbow'+q],I['hand'+q],'upperarm_'+q); bone('hand_'+q,I['hand'+q],Vector(I['hand'+q])+Vector((0,.1,.02)),'forearm_'+q)
bpy.ops.object.mode_set(mode='OBJECT'); drv.modifiers.new('a','ARMATURE').object=rig; drv.parent=rig
json.dump({'wheel':[*W],'axis':[*ax],**I},open('/root/kart/art/kart.json','w'))
bpy.ops.wm.save_as_mainfile(filepath=sys.argv[2])

bpy.ops.export_scene.gltf(filepath=sys.argv[3],export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_apply=False,export_animations=False,export_tangents=False,export_materials='EXPORT')
