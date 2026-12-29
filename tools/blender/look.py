# look.py file.blend out.png [cam x,y,z] [target x,y,z] [lens]
import bpy,sys; from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); sc=bpy.context.scene
c=Vector(map(float,(sys.argv[3] if len(sys.argv)>3 else '1.6,1.5,1.3').split(','))); t=Vector(map(float,(sys.argv[4] if len(sys.argv)>4 else '0,0,.35').split(',')))
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); cam.location=c; cam.rotation_euler=(t-c).to_track_quat('-Z','Y').to_euler(); cam.data.lens=float(sys.argv[5]) if len(sys.argv)>5 else 50; cam.data.clip_start=.17 if abs(c.x)<.01 else .01; sc.camera=cam
l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=3; l.rotation_euler=(.6,.4,0); sc.collection.objects.link(l)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.6,.75,1)
sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.use_denoising=False; sc.render.resolution_x=900; sc.render.resolution_y=700; sc.view_settings.view_transform='AgX'; sc.render.filepath=sys.argv[2]; bpy.ops.render.render(write_still=True)
