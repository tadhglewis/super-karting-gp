# The driver, from the CC0 MakeHuman base mesh: sat in a kart, in a suit and gloves. python3 driver.py out.blend
import bpy,json,math,re,sys,numpy as np
from mathutils import Vector,Matrix,Quaternion
MH='/root/kart/art/mh/'
V=[];faces=[];grp=None
for l in open(MH+'base.obj'):
    if l.startswith('v '): V.append([float(q) for q in l.split()[1:4]])
    elif l.startswith('g '): grp=l[2:].strip()
    elif l.startswith('f ') and grp=='body': faces.append([int(q.split('/')[0])-1 for q in l.split()[1:]])
V=np.array(V)*.1; V=np.c_[-V[:,0],V[:,2],V[:,1]]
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
root=[n for n,b in bones.items() if not b.get('parent')][0]
# sit: hips low and at the back, the back leaning 24 degrees
hip=(P['upperleg01.L'].head+P['upperleg01.R'].head)/2
M=P[root].matrix.copy(); P[root].matrix=Matrix.Translation(Vector((0,-.205,.168))-hip)@M; upd()
hip=(P['upperleg01.L'].head+P['upperleg01.R'].head)/2
M=P[root].matrix.copy(); P[root].matrix=Matrix.Translation(hip)@Matrix.Rotation(math.radians(27),4,'X')@Matrix.Translation(-hip)@M; upd()
for n in ('spine04','spine03','spine02','spine01'): turn(n,'X',-3.5)
turn('neck01','X',-6); turn('neck02','X',-4)
for s,x in (('L',-1),('R',1)):
    two('upperleg01.'+s,'lowerleg01.'+s,(x*.205,.545,.135),(x*.75,.2,.95),'upperleg02.'+s,'lowerleg02.'+s)
    upd(); aim('foot.'+s,P['foot.'+s].head+Vector((x*.03,.62,.62)))
    turn('clavicle.'+s,'Z',-x*-9)
    two('upperarm01.'+s,'lowerarm01.'+s,(x*.185,.105,.548),(x*.62,-.10,.10),'upperarm02.'+s,'lowerarm02.'+s)
    aim('wrist.'+s,P['wrist.'+s].head+Vector((-x*.10,.62,.18)))
    upd(); fw=P['finger3-1.'+s]; wr=P['wrist.'+s]; ax=(fw.tail-wr.head).normalized()
    across=(P['finger2-1.'+s].head-P['finger5-1.'+s].head).normalized()     # little finger to first finger: should point up along the rim
    want=Vector((-x*0.10,-.30,.95)); want-=ax*want.dot(ax); a=across-ax*across.dot(ax); q=a.normalized().rotation_difference(want.normalized()); M=wr.matrix.copy(); h=wr.head.copy(); wr.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@M; upd()
    across=(P['finger2-1.'+s].head-P['finger5-1.'+s].head).normalized()
    for f in (2,3,4,5):
        for j,dg in ((1,58),(2,72),(3,46)): turn(f'finger{f}-{j}.{s}',across,dg*(1 if s=='L' else -1)*-1 if 0 else dg*(-1 if s=='L' else 1))
    for j,dg in ((2,28),(3,30)): turn(f'finger1-{j}.{s}',across,dg*(-1 if s=='L' else 1))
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
import bmesh; bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm,geom=[v for v in bm.verts if hw[v.index]>.75 or feet[v.index]>.55],context='VERTS'); 
keep=bm.verts.layers.int.new('old')
bm.to_mesh(me); bm.free()
bpy.ops.object.mode_set(mode='OBJECT')
for o in (ob,rig): bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active=out; out.select_set(True)
g=out.vertex_groups; idx={k.name:k.index for k in g}
def wt(v,p): return sum(q.weight for q in v.groups if g[q.group].name.startswith(p))
me.calc_loop_triangles(); nrm=[v.normal.copy() for v in me.vertices]; co=[v.co.copy() for v in me.vertices]
suit=[1-min(1,wt(v,'hand')*1.0) for v in me.vertices]
adj=[[] for _ in me.vertices]
for e in me.edges: a,b=e.vertices; adj[a].append(b); adj[b].append(a)
foot=[False for c in co]
import random; random.seed(3)
co=[c+n*(.013*s if not f else .009)+n*(.0045*(1-s)) for c,n,s,f in zip(co,nrm,suit,foot)]
for it in range(7):   # cloth is smoother than skin
    co=[c.lerp(sum((co[j] for j in a),Vector())/len(a),.55*(s if not f else .4)) if a else c for c,a,s,f in zip(co,adj,suit,foot)]
for it in range(26):   # boots have no toes
    co=[c.lerp(sum((co[j] for j in a),Vector())/len(a),.6) if f and a and c.z>.02 else c for c,a,f in zip(co,adj,foot)]
co=[c+n*(.007 if f else 0) for c,n,f in zip(co,nrm,foot)]
from mathutils import noise
co=[c+n*s*(.0045*noise.noise(c*17)+.0035*(1-abs(noise.noise(Vector((c.x*30,c.y*30,c.z*62))))*3))*(0 if f else 1) for c,n,s,f in zip(co,nrm,suit,foot)]   # folds
for v,c in zip(me.vertices,co): v.co=c
mats={k:bpy.data.materials.new(k) for k in('suit','glove','boot')}
for k in('suit','glove','boot'): me.materials.append(mats[k])
for p in me.polygons:
    h=sum(1-suit[i] for i in p.vertices)/len(p.vertices); f=sum(foot[i] for i in p.vertices)/len(p.vertices); p.material_index=1 if h>.5 else 2 if f>.5 else 0; p.use_smooth=True
# gauntlets of the gloves over the sleeve
for v in me.vertices:
    s=suit[v.index]
    if .02<s<.75: v.co+=v.normal*.006
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.01); bpy.ops.object.mode_set(mode='OBJECT')
print('tris',len(me.loop_triangles)); bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1])
