# clump.py: side pictures of strips of real mown grass (Poly Haven models), each 0.5 m wide and 0.14 m high, for the cards beside the track
import bpy,sys,math,random
random.seed(3); bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
src=[]
for n in ('grass_medium_01',):
    b=set(sc.objects); bpy.ops.import_scene.gltf(filepath=f'src/{n}/{n}.gltf'); q=[o for o in sc.objects if o not in b and o.type=='MESH']
    for o in q: print(n,o.name,[round(v,3) for v in o.dimensions]); src.append((n,o))
for n,o in src: o.location=(0,50,0)
def strip(z0,kinds,num,hmax,seed):
    random.seed(seed); S=[o for n,o in src if n in kinds]
    for i in range(num):
        o=random.choice(S); c=o.copy(); sc.collection.objects.link(c); k=random.uniform(.6,1)*hmax/max(o.dimensions.z,.01); c.scale=(k*1.1,k*1.1,k); c.rotation_mode='XYZ'; c.rotation_euler=(0,0,random.random()*6.28); c.location=(random.uniform(-.21,.21),random.uniform(-.06,.06),z0-.004)
strip(0,('grass_medium_01',),60,.075,1); strip(1,('grass_medium_01',),46,.115,2); strip(2,('grass_medium_01',),34,.085,5); strip(3,('grass_medium_01',),70,.05,4)
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=False; sc.cycles.transparent_max_bounces=16; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'; sc.render.threads_mode='FIXED'; sc.render.threads=2
sc.render.resolution_x=1024; sc.render.resolution_y=int(1024*.14/.5)//4*4
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.4
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.type='ORTHO'; cam.data.ortho_scale=.5; sc.collection.objects.link(cam); sc.camera=cam; cam.rotation_euler=(math.pi/2,0,0); cam.data.clip_start=.01; cam.data.clip_end=5
for i in range(4): cam.location=(0,-1.5,i+.07); sc.render.filepath=f'/root/kart/art/out/clump_{i}.png'; bpy.ops.render.render(write_still=True)
