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
GRIP=math.radians(8)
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
    # the hand: the palm faces the rim, the knuckles lie along the line of the arm, and the fingers close round the rim
    axw=Vector((0,.60,-.72)).normalized(); Ur=axw.cross(Vector((1,0,0))).normalized(); Ur=Ur if Ur.z>0 else -Ur
    ang=GRIP if x>0 else math.pi-GRIP; rimc=Vector(WH)+Vector((1,0,0))*math.cos(ang)*.165+Ur*math.sin(ang)*.165; t=(Vector((1,0,0))*-math.sin(ang)+Ur*math.cos(ang))*x; t.normalize(); n=-axw; o=(rimc-Vector(WH)).normalized()
    F=(-n*.93+o*-.10); F-=t*F.dot(t); F.normalize(); Pn=t.cross(F).normalized(); Pn=Pn if Pn.dot(o)<0 else -Pn; F=(F*.85+t*.53).normalized(); t2=(t-F*t.dot(F)).normalized()     # the wrist is bent down, as it is with a flat wheel. F: from the wrist to the knuckles, Pn: where the palm looks
    def rigid(bone,frm,to,pivot,place):
        A=Matrix((frm[0],frm[1],frm[2])).transposed(); B=Matrix((to[0],to[1],to[2])).transposed(); R=(B@A.inverted()).to_4x4(); M=bone.matrix.copy(); bone.matrix=Matrix.Translation(place)@R@Matrix.Translation(-pivot)@M; upd()
    for it in range(3):
        upd(); wr=P['wrist.'+s]; k2,k5,k3=P['finger2-1.'+s].head.copy(),P['finger5-1.'+s].head.copy(),P['finger3-1.'+s].head.copy()
        f0=(k3-wr.head).normalized(); a0=(k2-k5); a0-=f0*a0.dot(f0); a0.normalize(); p0=f0.cross(a0).normalized()
        thumb=P['finger1-3.'+s].tail-wr.head; tips=P['finger3-3.'+s].tail-P['finger3-1.'+s].head
        if p0.dot(tips)<0 and it==0: p0=-p0
        elif it>0: p0=p0 if p0.dot(Pn)>0 else -p0
        knuckle=rimc-Pn*.026-F*.006+t*.0
        two('upperarm01.'+s,'lowerarm01.'+s,knuckle-F*(k3-wr.head).length,(x*.62,-.10,-.2),'upperarm02.'+s,'lowerarm02.'+s); upd(); wr=P['wrist.'+s]
        k2,k5,k3=P['finger2-1.'+s].head.copy(),P['finger5-1.'+s].head.copy(),P['finger3-1.'+s].head.copy(); f0=(k3-wr.head).normalized(); a0=(k2-k5); a0-=f0*a0.dot(f0); a0.normalize(); q0=f0.cross(a0).normalized(); q0=q0 if q0.dot(p0)>0 or it==0 else -q0
        hd=1 if q0.dot(Pn)>0 else 1
        if it==0:
            # which side of the hand is the palm: the fingers of the base mesh curl towards it
            q0=q0 if q0.dot((P['finger3-3.'+s].tail-k3)-f0*(P['finger3-3.'+s].tail-k3).dot(f0))>0 else -q0
        rigid(wr,(f0,a0,q0),(F,t2 if (f0.cross(a0)).dot(q0)*(F.cross(t2)).dot(Pn)>0 else -t2,Pn),wr.head.copy(),wr.head.copy())
    if x<0: print('hand',s,'index up' if (P['finger2-1.'+s].head-P['finger5-1.'+s].head).dot(t)>0 else 'index DOWN',(P['finger3-1.'+s].head-rimc).length)
    # curl each joint until its bone lies on the rim
    def gap(b): m=b.tail; d=m-rimc; d=d-t*d.dot(t); return d.length
    for f in (2,3,4,5):
        for j in (1,2,3):
            nm=f'finger{f}-{j}.{s}'; best=None; M0=P[nm].matrix.copy(); h=P[nm].head.copy()
            for dg in range(0,100,4):
                R=Matrix.Translation(h)@Matrix.Rotation(math.radians(dg)*(1 if F.cross(Pn).dot(t)>0 else -1),4,t)@Matrix.Translation(-h); P[nm].matrix=R@M0; upd(); g=abs(gap(P[nm])-.0245)
                if best is None or g<best[0]-1e-5: best=(g,dg)
                if j<3 and gap(P[nm])<.0235: break
            R=Matrix.Translation(h)@Matrix.Rotation(math.radians(best[1] if j<3 else max(best[1],58))*(1 if F.cross(Pn).dot(t)>0 else -1),4,t)@Matrix.Translation(-h); P[nm].matrix=R@M0; upd()
    aim('finger1-1.'+s,P['finger1-1.'+s].head-Pn*-.012+F*.022+t*.012); aim('finger1-2.'+s,rimc+n*.028+t*.030+Pn*.012); aim('finger1-3.'+s,rimc+n*.016+t*.044+Pn*.034)     # the thumb hooks over the front of the rim
upd()
info={k:[round(float(q),4) for q in v] for k,v in {'eye':(P['eye.L'].head+P['eye.R'].head)/2 if 'eye.L' in P else P['head'].head,'head':P['head'].head,'headtop':P['head'].tail,**{f'{n}{s}':P[b+s].head for n,b in (('shoulder','upperarm01.'),('elbow','lowerarm01.'),('hand','wrist.'),('knee','lowerleg01.'),('ankle','foot.')) for s in 'LR'}}.items()}
print(info); json.dump(info,open('/root/kart/art/driver.json','w'))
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
def loose(i):
    z=tp[i].z; ax=abs(tp[i].x)
    y=tp[i].y
    if ax>.2*1.055 and z>.25: k=min(1,max(0,(ax-.22)/.40)); return .026*(1-k)+.011*k     # arms: shoulder to wrist
    if z>.10: return .026 if ax<.2 else .028                                              # chest and shoulders
    return .013 if z<-.05 else .018
for i,v in enumerate(me.vertices): v.co=co[i]+nr[i]*(loose(i)*(1-hand[i])+.0045*hand[i]+.004*(.05<hand[i]<.8))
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
