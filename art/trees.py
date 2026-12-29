# trees.py model azimuths... : pictures of a CC0 tree under soft sky light, for far-away trees
import bpy,sys,math,mathutils
name=sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
bpy.ops.import_scene.gltf(filepath=f'src/{name}/{name}.gltf')
ob=[o for o in sc.objects if o.type=='MESH']; tops={}
for o in ob: print('PART',o.name,len(o.data.polygons),[round(v,2) for v in o.dimensions],[round(v,1) for v in o.matrix_world.translation])
if len(sys.argv)<3: sys.exit()
keep=sys.argv[2].split(',') if sys.argv[2]!='*' else None
for o in ob:
    if keep and not any(o.name==k or o.name.startswith(k) for k in keep): bpy.data.objects.remove(o)
ob=[o for o in sc.objects if o.type=='MESH']
mn=mathutils.Vector((1e9,)*3);mx=-mn
for o in ob:
    for c in o.bound_box:
        w=o.matrix_world@mathutils.Vector(c)
        for i in range(3): mn[i]=min(mn[i],w[i]);mx[i]=max(mx[i],w[i])
c=(mn+mx)/2; h=mx.z-mn.z; wd=max(mx.x-mn.x,mx.y-mn.y)*1.03; print('SIZE',wd,h)
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=False; sc.cycles.max_bounces=6; sc.cycles.transparent_max_bounces=24
sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'; s=max(wd,h)*1.03; RES=int(sys.argv[3]) if len(sys.argv)>3 else 512
sc.render.resolution_x=RES; sc.render.resolution_y=RES; sc.render.threads_mode='FIXED'; sc.render.threads=2
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.0
l=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); l.data.energy=1.6; l.data.angle=.5; sc.collection.objects.link(l)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.type='ORTHO'; cam.data.ortho_scale=s; sc.collection.objects.link(cam); sc.camera=cam
for i in range(2):
    a=i*2.2+float(sys.argv[4] if len(sys.argv)>4 else 0); cam.location=(c.x+math.sin(a)*60,c.y-math.cos(a)*60,mn.z+s/2); cam.rotation_euler=(math.pi/2,0,a); cam.data.clip_end=200; l.rotation_euler=(.35,0,a+.5)
    sc.render.filepath=f'/root/kart/art/out/{name}_{i}.png'; bpy.ops.render.render(write_still=True)
print('DONE',name,s)
