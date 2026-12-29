# The driver, from the CC0 MakeHuman base mesh: sat in a kart, in a suit made of simulated cloth. python3 driver2.py out.blend, then driver_bake.py
import bpy,json,math,re,sys,numpy as np
from mathutils import Vector,Matrix,Quaternion
MH='/root/kart/art/mh/'
V=[];faces=[];grp=None
for l in open(MH+'base.obj'):
    if l.startswith('v '): V.append([float(q) for q in l.split()[1:4]])
    elif l.startswith('g '): grp=l[2:].strip()
    elif l.startswith('f ') and grp=='body': faces.append([int(q.split('/')[0])-1 for q in l.split()[1:]])
V=np.array(V)*.1055; V=np.c_[-V[:,0],V[:,2],V[:,1]]
S=json.load(open(MH+'default.mhskel')); J={k:V[v].mean(0) for k,v in S['joints'].items()}; W=json.load(open(MH+'default_weights.mhw'))['weights']
bones=S['bones']
def make():
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    used=sorted({i for f in faces for i in f}); m={o:n for n,o in enumerate(used)}
    me=bpy.data.meshes.new('driver'); me.from_pydata([V[i] for i in used],[],[[m[i] for i in f] for f in faces]); ob=bpy.data.objects.new('driver',me); sc.collection.objects.link(ob)
    for b,ws in W.items():
        g=ob.vertex_groups.new(name=b)
        for i,w in ws:
            if i in m: g.add([m[i]],w,'REPLACE')
    ar=bpy.data.armatures.new('rig'); rig=bpy.data.objects.new('rig',ar); sc.collection.objects.link(rig); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
    for n,b in bones.items():
        e=ar.edit_bones.new(n); e.head=J[b['head']]; e.tail=J[b['tail']]
        if (e.tail-e.head).length<1e-4: e.tail=e.head+Vector((0,0,.01))
    for n,b in bones.items():
        if b.get('parent'): ar.edit_bones[n].parent=ar.edit_bones[b['parent']]
    bpy.ops.object.mode_set(mode='POSE'); md=ob.modifiers.new('a','ARMATURE'); md.object=rig
    return sc,ob,rig
sc,ob,rig=make(); P=rig.pose.bones; upd=bpy.context.view_layer.update
if len(sys.argv)<2: print([ (n,b.get('parent')) for n,b in bones.items() if not re.search('toe|finger|metac|eye|jaw|tongue|oris|levator|ling|temporalis|risorius|special|orbic',n)]); sys.exit()
def turn(n,axis,deg):   # turn a bone about an axis of the world through its head
    upd(); b=P[n]; M=b.matrix.copy(); h=M.to_translation(); R=Matrix.Translation(h)@Matrix.Rotation(math.radians(deg),4,axis)@Matrix.Translation(-h); b.matrix=R@M; upd()
def aim(n,target):      # point a bone at a place
    upd(); b=P[n]; d=(b.tail-b.head).normalized(); t=(Vector(target)-b.head).normalized(); q=d.rotation_difference(t); M=b.matrix.copy(); h=b.head.copy(); b.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@M; upd()
def two(a,b,target,pole,a2=None,b2=None):  # two-bone reach with a pole. a2,b2: helper bones in the chain
    upd(); A=P[a].head.copy(); T=Vector(target); l1=(P[b].head-A).length; end=P[b2 or b].tail; l2=(end-P[b].head).length
    d=T-A; L=min(d.length,(l1+l2)*.999); d.normalize(); x=(l1*l1-l2*l2+L*L)/(2*L); h=math.sqrt(max(l1*l1-x*x,0)); p=Vector(pole)-A; p-=d*p.dot(d); p.normalize(); E=A+d*x+p*h
    aim(a,A+(E-A)*1.0) if not a2 else None
    if a2:
        upd(); cur=(P[b].head-A).normalized(); q=cur.rotation_difference((E-A).normalized()); M=P[a].matrix.copy(); P[a].matrix=Matrix.Translation(A)@q.to_matrix().to_4x4()@Matrix.Translation(-A)@M; upd()
    upd(); e=P[b].head.copy(); cur=(P[b2 or b].tail-e).normalized(); q=cur.rotation_difference((A+d*L-e).normalized()); M=P[b].matrix.copy(); P[b].matrix=Matrix.Translation(e)@q.to_matrix().to_4x4()@Matrix.Translation(-e)@M; upd()
    return E
WH=(0,.120,.515)   # the middle of the steering wheel, as in kart2.py
import os
GRIP=math.radians(6); SLANT=34; PALM=.0275
root=[n for n,b in bones.items() if not b.get('parent')][0]
# sit: hips low and at the back, the back leaning 24 degrees
hip=(P['upperleg01.L'].head+P['upperleg01.R'].head)/2
M=P[root].matrix.copy(); P[root].matrix=Matrix.Translation(Vector((0,-.180,.166))-hip)@M; upd()
hip=(P['upperleg01.L'].head+P['upperleg01.R'].head)/2
M=P[root].matrix.copy(); P[root].matrix=Matrix.Translation(hip)@Matrix.Rotation(math.radians(34),4,'X')@Matrix.Translation(-hip)@M; upd()
for n in ('spine04','spine03','spine02','spine01'): turn(n,'X',-3.5)
turn('neck01','X',-10); turn('neck02','X',-8)
for s,x in (('L',-1),('R',1)):
    two('upperleg01.'+s,'lowerleg01.'+s,(x*.205,.545,.135),(x*.75,.2,.95),'upperleg02.'+s,'lowerleg02.'+s)
    upd(); aim('foot.'+s,P['foot.'+s].head+Vector((x*.03,.62,.62)))
    turn('clavicle.'+s,'Z',-x*-9)
    two('upperarm01.'+s,'lowerarm01.'+s,(x*.20,.03,.47),(x*.60,-.10,-.2),'upperarm02.'+s,'lowerarm02.'+s)
    # The hand holds the rim as a fist does: the palm on its outside, the knuckles over the far side, the four fingers round it and back
    # towards the driver, the thumb along the near side. The rim crosses the palm at a slant, because a kart's wheel lies flat.
    axw=Vector((0,.60,-.72)).normalized(); Ur=axw.cross(Vector((1,0,0))).normalized(); Ur=Ur if Ur.z>0 else -Ur
    ang=GRIP if x>0 else math.pi-GRIP; o=(Vector((1,0,0))*math.cos(ang)+Ur*math.sin(ang)).normalized(); rimc=Vector(WH)+o*.165; n=-axw; t=(Vector((1,0,0))*-math.sin(ang)+Ur*math.cos(ang))*x; t.normalize()
    SL=math.radians(SLANT); F=(-n*math.cos(SL)+t*math.sin(SL)).normalized(); A=(t*math.cos(SL)+n*math.sin(SL)).normalized(); Pn=-o
    for it in range(4):
        upd(); wr=P['wrist.'+s]; k2,k5,k3=(P[f'finger{q}-1.{s}'].head.copy() for q in (2,5,3)); f0=(k3-wr.head).normalized(); a0=k2-k5; a0-=f0*a0.dot(f0); a0.normalize(); tip=P['finger3-3.'+s].tail-k3
        p0=f0.cross(a0).normalized(); p0=p0 if p0.dot(tip-f0*tip.dot(f0))>0 else -p0
        B0=Matrix((f0,a0,p0)).transposed(); B1=Matrix((F,A,Pn)).transposed(); assert B0.determinant()*B1.determinant()>0
        R=(B1@B0.inverted()).to_4x4(); h=wr.head.copy(); wr.matrix=Matrix.Translation(h)@R@Matrix.Translation(-h)@wr.matrix.copy(); upd()
        k3=P['finger3-1.'+s].head.copy(); to=rimc+o*PALM-n*.010-t*.004
        two('upperarm01.'+s,'lowerarm01.'+s,wr.head+(to-k3),(x*.66,-.10,-.1),'upperarm02.'+s,'lowerarm02.'+s)
    upd(); wr=P['wrist.'+s]
    # fingers: each joint lies on a circle round the rim, a finger's thickness off it
    for f in (2,3,4,5):
        R=.0145+(.0125 if f<5 else .0115)
        for j in (1,2,3):
            b=P[f'finger{f}-{j}.{s}']; upd(); q=b.head-rimc; tau=q.dot(t); u=q.dot(o); v=q.dot(-n); L=(b.tail-b.head).length; d=math.hypot(u,v); c=(d*d+R*R-L*L)/(2*d*R); th=math.atan2(v,u)
            if c<-1 or c>1: th2=th+math.acos(max(-1,min(1,R/d)))   # too far: aim along the tangent
            else: th2=th+math.acos(c)
            aim(b.name,rimc+t*(tau*.96)+o*R*math.cos(th2)-n*R*math.sin(th2))
    for j,q in ((1,o*.017+n*.034+t*.024),(2,-o*.004+n*.029+t*.040),(3,-o*.022+n*.017+t*.050)): aim(f'finger1-{j}.{s}',rimc+q)
    upd(); print('grip',s,[round((P[f'finger{f}-{j}.{s}'].tail-rimc-t*(P[f'finger{f}-{j}.{s}'].tail-rimc).dot(t)).length*1000) for f in (1,2,3,4,5) for j in (1,2,3)],'elbow',round(math.degrees((P['upperarm01.'+s].head-P['lowerarm01.'+s].head).angle(wr.head-P['lowerarm01.'+s].head))),'wrist',round(math.degrees((wr.head-P['lowerarm01.'+s].head).angle(F))))
upd()
info={k:[round(float(q),4) for q in v] for k,v in {'eye':(P['eye.L'].head+P['eye.R'].head)/2 if 'eye.L' in P else P['head'].head,'head':P['head'].head,'headtop':P['head'].tail,**{f'{n}{s}':P[b+s].head for n,b in (('shoulder','upperarm01.'),('elbow','lowerarm01.'),('hand','wrist.'),('knee','lowerleg01.'),('ankle','foot.')) for s in 'LR'}}.items()}
info['fingers']={s:[[[round(float(c),5) for c in q] for q in [P[f'finger{f}-1.{s}'].head,P[f'finger{f}-2.{s}'].head,P[f'finger{f}-3.{s}'].head,P[f'finger{f}-3.{s}'].tail]] for f in (1,2,3,4,5)] for s in 'LR'}
print(len(info)); json.dump(info,open('/root/kart/art/driver.json','w'))
if os.environ.get('LOOK'):   # only a quick picture of the grip
    bpy.ops.mesh.primitive_torus_add(major_radius=.165,minor_radius=.0145,major_segments=96,minor_segments=20,location=WH,rotation=(0,0,0)); T=bpy.context.object; T.rotation_mode='QUATERNION'; T.rotation_quaternion=Vector((0,0,1)).rotation_difference(Vector((0,-.60,.72))); mt=bpy.data.materials.new('r'); mt.diffuse_color=(.05,.05,.06,1); mt.use_nodes=True; mt.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.05,.2,.6,1); T.data.materials.append(mt)
    sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.use_denoising=False; sc.render.resolution_x=sc.render.resolution_y=480; w=bpy.data.worlds.new('w'); w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.6,.65,.7,1); sc.world=w; l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=3; l.rotation_euler=(.5,.4,0); sc.collection.objects.link(l)
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c
    for k,(a,b,f) in enumerate([((0,-.26,.88),(0,.12,.5),45),((-.45,.55,.75),(-.12,.12,.5),25),((-1.8,-.2,.9),(0,.0,.45),32),((.5,-.15,.8),(.165,.12,.515),30)]):
        c.location=a; c.rotation_euler=(Vector(b)-Vector(a)).to_track_quat('-Z','Y').to_euler(); c.data.angle=math.radians(f); c.data.clip_start=.02; sc.render.filepath=f'/tmp/h/g{k}.png'; bpy.ops.render.render(write_still=True)
    sys.exit()
# keep the posed shape, drop the head (a helmet goes there), and give it a suit
dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); names=[g.name for g in ob.vertex_groups]
part={}   # which of the game's bones each of the many bones belongs to
def game(n):
    s=n[-1] if n[-2:] in('.L','.R') else ''
    if re.match(r'(wrist|finger|metacarpal)',n): return 'hand_'+s
    if n.startswith('lowerarm'): return 'forearm_'+s
    if n.startswith('upperarm'): return 'upperarm_'+s
    c=n
    while c:
        if c in('neck03','head'): return 'head'
        c=bones[c].get('parent') if c in bones else None
    return 'body'
ob.name='old'; out=bpy.data.objects.new('driver',me); sc.collection.objects.link(out)
gw=[{} for _ in me.vertices]; hw=np.zeros(len(me.vertices)); hands=np.zeros(len(me.vertices)); feet=np.zeros(len(me.vertices))
for i,v in enumerate(ob.data.vertices):
    for g in v.groups:
        n=names[g.group]; k=game(n); gw[i][k]=gw[i].get(k,0)+g.weight; hw[i]+=g.weight*(k=='head'); hands[i]+=g.weight*k.startswith('hand'); feet[i]+=g.weight*bool(re.match(r'(foot|toe)',n))
out.vertex_groups.clear()
for k in ['body','head']+[a+b for a in('upperarm_','forearm_','hand_') for b in 'LR']: out.vertex_groups.new(name=k)
for i,d in enumerate(gw):
    t=sum(d.values()) or 1
    for k,w in d.items(): out.vertex_groups[k].add([i],w/t,'REPLACE')
used=sorted({i for f in faces for i in f}); at=me.attributes.new('tp','FLOAT_VECTOR','POINT')
for q,i in zip(at.data,used): q.vector=V[i]
fa=me.attributes.new('fin','FLOAT','POINT')
for q,v in zip(fa.data,ob.data.vertices): q.value=min(1,sum(g.weight for g in v.groups if re.match(r'finger[2-5]-[123]|finger1-[23]',names[g.group])))
import bmesh; bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm,geom=[v for v in bm.verts if (hw[v.index]>.97 and V[used[v.index]][2]>.66*1.055) or feet[v.index]>.45],context='VERTS'); 
bm.to_mesh(me); bm.free()
bpy.ops.object.mode_set(mode='OBJECT')
for o in (ob,rig): bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active=out; out.select_set(True)
g=out.vertex_groups; idx={k.name:k.index for k in g}
def wt(v,p): return sum(q.weight for q in v.groups if g[q.group].name.startswith(p))

import time; T0=time.time()
mesh=me; n0=len(me.vertices); hand=np.array([min(1,wt(v,'hand')) for v in me.vertices]); nr=[v.normal.copy() for v in me.vertices]
# the body under the cloth, to lie on
body=out.copy(); body.data=me.copy(); body.name='under'; sc.collection.objects.link(body); body.modifiers.new('c','COLLISION'); body.collision.thickness_outer=.004; body.collision.cloth_friction=25
# the seat and the ground keep it from falling through
adj=[[] for _ in me.vertices]
for e in me.edges: a,b=e.vertices; adj[a].append(b); adj[b].append(a)
co=[v.co.copy() for v in me.vertices]
for it in range(10):       # muscles and other small shapes do not show through a suit
    co=[c0.lerp(sum((co[j] for j in a),Vector())/len(a),.6*(1-hand[i])) if len(a)>2 else c0 for i,(c0,a) in enumerate(zip(co,adj))]
tp=[Vector(q.vector) for q in me.attributes['tp'].data]
fing=[q.value for q in me.attributes['fin'].data]
def loose(i):
    z=tp[i].z; ax=abs(tp[i].x)
    y=tp[i].y
    if ax>.2*1.055 and z>.25: k=min(1,max(0,(ax-.22)/.40)); return .031*(1-k)+.013*k     # arms: shoulder to wrist
    if z>.10: return .036 if ax<.2 else .034                                              # chest and shoulders
    return .013 if z<-.05 else .018
for i,v in enumerate(me.vertices): v.co=co[i]+nr[i]*(loose(i)*(1-hand[i])+(.0055-.0075*fing[i])*hand[i]+.004*(.05<hand[i]<.8))
# split: gloves stay as they are, cloth moves
cl=out.copy(); cl.data=me.copy(); cl.name='cloth'; sc.collection.objects.link(cl); bpy.context.view_layer.objects.active=cl
sb=cl.modifiers.new('s','SUBSURF'); sb.levels=1; bpy.ops.object.select_all(action='DESELECT'); cl.select_set(True); bpy.ops.object.modifier_apply(modifier='s')
hi=cl.data; pin=cl.vertex_groups.new(name='pin'); th=[q.vector.copy() for q in hi.attributes['tp'].data]; W=[]
for v in hi.vertices:
    h=min(1,sum(q.weight for q in v.groups if q.group<len(g) and cl.vertex_groups[q.group].name.startswith('hand'))); z=th[v.index].z; w=1. if h>.35 or z>.585*1.055 or z<-.735*1.055 else .0
    if z>.55*1.055 and w<1: w=.5
    pin.add([v.index],w,'REPLACE')
hi.vertices.foreach_get
import os
if os.environ.get('NOSIM'): bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1]); sys.exit()
m=cl.modifiers.new('cloth','CLOTH'); q=m.settings; q.quality=5; q.mass=.35; q.tension_stiffness=22; q.compression_stiffness=12; q.shear_stiffness=6; q.bending_stiffness=.7; q.tension_damping=8; q.compression_damping=8; q.vertex_group_mass='pin'; q.shrink_min=-.13; q.air_damping=2; q.pin_stiffness=6
m.collision_settings.distance_min=.003; m.collision_settings.collision_quality=3; m.collision_settings.use_self_collision=False
sc.gravity=(0,0,-6); sc.frame_start=1; sc.frame_end=28; m.point_cache.frame_end=28
for fr in range(1,29): sc.frame_set(fr); bpy.context.view_layer.update()
hm=bpy.data.meshes.new_from_object(cl.evaluated_get(bpy.context.evaluated_depsgraph_get())); print('cloth',len(hm.vertices),round(time.time()-T0),'s')
co=np.zeros(len(hm.vertices)*3); hm.vertices.foreach_get('co',co); np.save(sys.argv[1].rsplit('/',1)[0]+'/cloth.npy',co)
bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1]); print('low',n0,'done',round(time.time()-T0))
