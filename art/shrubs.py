# shrubs.py: undergrowth for the foot of the trees: four bushes side by side, from CC0 scans, 2 m by 1.7 m each. Run in art/.
import bpy,math,mathutils
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; bpy.ops.import_scene.gltf(filepath='src/shrub_02/shrub_02.gltf'); src=[o for o in sc.objects if o.type=='MESH']; src.sort(key=lambda o:o.name)
import random; random.seed(3)
for i in range(4):
    for k in range(4):
        o=src[(i+k)%4].copy(); sc.collection.objects.link(o); o.parent=None; o.location=(i*2+1+(k-1.5)*.30,(k%2)*.4,0); o.rotation_euler=(0,0,random.random()*6.3); z=[.9,.72,.8,.62][k]; o.scale=(z*.75,z*.75,z*(1 if k!=1 else 1.1))
for o in src: o.hide_render=True
sc.render.engine='CYCLES'; sc.cycles.samples=40; sc.cycles.use_denoising=False; sc.cycles.max_bounces=6; sc.cycles.transparent_max_bounces=24; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'
sc.render.resolution_x=2048; sc.render.resolution_y=436; sc.render.threads_mode='FIXED'; sc.render.threads=2
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
l=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); l.data.energy=1.6; l.data.angle=.5; l.rotation_euler=(.35,0,.5); sc.collection.objects.link(l)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.type='ORTHO'; cam.data.ortho_scale=8; cam.location=(4,-20,.85); cam.rotation_euler=(math.pi/2,0,0); sc.collection.objects.link(cam); sc.camera=cam
sc.render.filepath='/root/kart/art/out/shrubs.png'; bpy.ops.render.render(write_still=True)
