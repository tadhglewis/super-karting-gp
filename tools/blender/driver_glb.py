# Puts driver and helmet with the game's few bones in one file for Godot. python3 driver_glb.py folder out.glb
import bpy,sys,json; from mathutils import Vector
D=sys.argv[1]; bpy.ops.wm.open_mainfile(filepath=D+'/driver_low.blend'); sc=bpy.context.scene; I=json.load(open('/root/kart/art/driver.json'))
for o in list(sc.objects):
    if o.name!='driver': bpy.data.objects.remove(o)
drv=bpy.data.objects['driver']; KN=[m.name for m in drv.data.materials]
with bpy.data.libraries.load(D+'/helmet.blend') as (a,b): b.objects=['helmet']
h=bpy.data.objects['helmet']; sc.collection.objects.link(h)
ar=bpy.data.armatures.new('rig'); rig=bpy.data.objects.new('rig',ar); sc.collection.objects.link(rig); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
def bone(n,a,b,p=None):
    e=ar.edit_bones.new(n); e.head=a; e.tail=b; e.roll=0
    if p: e.parent=ar.edit_bones[p]
bone('body',(0,-.2,.15),(0,-.3,.4)); bone('head',I['head'],I['headtop'],'body')
for q in 'LR': bone('upperarm_'+q,I['shoulder'+q],I['elbow'+q],'body'); bone('forearm_'+q,I['elbow'+q],I['hand'+q],'upperarm_'+q); bone('hand_'+q,I['hand'+q],Vector(I['hand'+q])+Vector((0,.1,.02)),'forearm_'+q)
for q in 'LR':     # the turn of the hand is spread over the forearm, as two bones there do it in a real arm
    a,b=Vector(I['elbow'+q]),Vector(I['hand'+q])
    for i,f in((1,.38),(2,.72)): c=a.lerp(b,f); bone(f'twist{i}_'+q,c,c+(b-a)*.2,'forearm_'+q)
for q in 'LR':     # Three bones in every finger, 1 is the thumb: finger<which><joint>_<side>
    for f,js in enumerate(I['fingers'][q],1):
        for j in range(3): bone(f'finger{f}{j+1}_{q}',js[j],js[j+1],f'finger{f}{j}_{q}' if j else 'hand_'+q)
bpy.ops.object.mode_set(mode='OBJECT')
VG=drv.vertex_groups
for q in 'LR':
    a,b=Vector(I['elbow'+q]),Vector(I['hand'+q]); L=(b-a).length; d=(b-a)/L; ks=[('forearm_'+q,.28),('twist1_'+q,.50),('twist2_'+q,.74),('twist2_'+q,.90),('hand_'+q,1.05)]
    for n in('twist1_'+q,'twist2_'+q): VG.new(name=n)
    ids={VG[n].index for n in('forearm_'+q,'hand_'+q)}
    for v in drv.data.vertices:
        w=sum(g.weight for g in v.groups if g.group in ids)
        if w<1e-4: continue
        t=(v.co-a).dot(d)/L; o={}
        if t<=ks[0][1]: o={ks[0][0]:1}
        elif t>=ks[-1][1]: o={ks[-1][0]:1}
        else:
            for (n0,t0),(n1,t1) in zip(ks,ks[1:]):
                if t0<=t<t1: k=(t-t0)/(t1-t0); k=k*k*(3-2*k); o[n0]=1-k; o[n1]=o.get(n1,0)+k
        for i in ids: VG[i].remove([v.index])
        for n,k in o.items():
            if k>.001: VG[n].add([v.index],w*k,'REPLACE')
# The hands get the weights that the hands of the standing body had: every point still knows where it was there
import re,numpy as np; from mathutils.kdtree import KDTree
MH='/root/kart/art/mh/'; V=np.array([[float(q) for q in l.split()[1:4]] for l in open(MH+'base.obj') if l.startswith('v ')])*.1055; V=np.c_[-V[:,0],V[:,2],V[:,1]]; W=json.load(open(MH+'default_weights.mhw'))['weights']
of={}
for b,ws in W.items():
    m=re.match(r'finger([1-5])-([1-3])\.([LR])',b)
    if m:
        for i,w in ws: of.setdefault(i,{})[f'finger{m[1]}{m[2]}_{m[3]}']=w
kd=KDTree(len(V)); [kd.insert(Vector(c),i) for i,c in enumerate(V)]; kd.balance(); tp=[Vector(q.vector) for q in drv.data.attributes['tp'].data]; n_=0; ids={q:VG['hand_'+q].index for q in 'LR'}
for q in 'LR':
    for f in range(1,6):
        for j in range(1,4): VG.new(name=f'finger{f}{j}_{q}')
for v in drv.data.vertices:
    t=tp[v.index]
    if t.z>8: continue      # Cuffs, boots and collar
    near=kd.find_n(t,3); tot={}; k=0
    for c,i,d in near:
        w=1/(d+1e-5); k+=w
        for b,x in of.get(i,{}).items(): tot[b]=tot.get(b,0)+w*x
    tot={b:x/k for b,x in tot.items() if x/k>.02}
    if not tot: continue
    q=max(tot,key=tot.get)[-1]; have=next((g.weight for g in v.groups if g.group==ids[q]),0)
    if have<=0: continue
    s=min(1,sum(tot.values())); top=sorted(tot.items(),key=lambda x:-x[1])[:3]; z=sum(x for _,x in top)
    for b,x in top: VG[b].add([v.index],have*s*x/z,'REPLACE')
    left=have*(1-s)
    if left>.01: VG['hand_'+q].add([v.index],left,'REPLACE')
    else: VG['hand_'+q].remove([v.index])
    n_+=1
print('points with fingers',n_)
drv.modifiers.clear(); drv.modifiers.new('a','ARMATURE').object=rig; drv.parent=rig
for a in list(drv.data.attributes):
    if a.name=='tp': drv.data.attributes.remove(a)
for m in bpy.data.materials: m.use_nodes=False
bpy.ops.export_scene.gltf(filepath=sys.argv[2],export_format='GLB',export_yup=True,export_animations=False,export_tangents=True,export_materials='EXPORT',export_image_format='NONE'); print([o.name for o in sc.objects],KN)
