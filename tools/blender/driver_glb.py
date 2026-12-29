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
drv.modifiers.clear(); drv.modifiers.new('a','ARMATURE').object=rig; drv.parent=rig
for a in list(drv.data.attributes):
    if a.name=='tp': drv.data.attributes.remove(a)
for m in bpy.data.materials: m.use_nodes=False
bpy.ops.export_scene.gltf(filepath=sys.argv[2],export_format='GLB',export_yup=True,export_animations=False,export_tangents=True,export_materials='EXPORT',export_image_format='NONE'); print([o.name for o in sc.objects],KN)
