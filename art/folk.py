# folk.py: people beside the track, from the CC0 MakeHuman base mesh, dressed and posed here. Ten of them in one picture, 1 m by 2 m each. Run in art/.
import bpy,json,math,sys,numpy as np
from mathutils import Vector,Matrix,noise
MH='mh/'; V=[];faces=[];grp=None; R=np.random.default_rng(3)
for l in open(MH+'base.obj'):
    if l.startswith('v '): V.append([float(q) for q in l.split()[1:4]])
    elif l.startswith('g '): grp=l[2:].strip()
    elif l.startswith('f ') and grp=='body': faces.append([int(q.split('/')[0])-1 for q in l.split()[1:]])
V=np.array(V)*.1055; V=np.c_[-V[:,0],V[:,2],V[:,1]]
S=json.load(open(MH+'default.mhskel')); J={k:V[v].mean(0) for k,v in S['joints'].items()}; W=json.load(open(MH+'default_weights.mhw'))['weights']; bones=S['bones']
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
used=sorted({i for f in faces for i in f}); m={o:n for n,o in enumerate(used)}; B=V[used]; F=[[m[i] for i in f] for f in faces]; foot=B[:,2].min(); print('tall',np.ptp(B[:,2]))
names=list(W); best=np.zeros(len(B)); who=np.zeros(len(B),int)
for k,(b,ws) in enumerate(W.items()):
    for i,w in ws:
        if i in m and w>best[m[i]]: best[m[i]]=w; who[m[i]]=k
def region(b):
    if 'foot' in b or 'toe' in b: return 3
    if 'leg' in b or 'pelvis' in b or b=='root' or b=='spine05': return 2
    if any(q in b for q in ('spine','clavicle','shoulder','breast','upperarm')): return 1
    if 'lowerarm' in b: return 4
    if 'wrist' in b or 'finger' in b or 'metac' in b: return 5
    return 0      # head
REG=np.array([region(names[k]) for k in who]); hz=B[REG==0][:,2]; top=B[:,2].max(); eye=J[bones['eye.L']['head']] if 'eye.L' in bones else None
me=bpy.data.meshes.new('b'); me.from_pydata(B.tolist(),[],F); ob=bpy.data.objects.new('b',me); sc.collection.objects.link(ob)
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
bpy.ops.object.mode_set(mode='POSE'); md=ob.modifiers.new('a','ARMATURE'); md.object=rig; P=rig.pose.bones; upd=bpy.context.view_layer.update
def aim(n,d):
    upd(); b=P[n]; q=(b.tail-b.head).normalized().rotation_difference(Vector(d).normalized()); M=b.matrix.copy(); h=b.head.copy(); b.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@M; upd()
def mat(c,r=.9,noisy=.0):
    x=bpy.data.materials.new('m'); x.use_nodes=True; p=x.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value=(*c,1); p.inputs['Roughness'].default_value=r; return x
ARM=dict(down=((.2,.02,-1),(.05,.28,-1)),cross=((.18,.32,-1),(-1,.50,.15)),hip=((.8,-.35,-.8),(-.72,.40,-.62)),phone=((.12,.62,-.8),(-.22,.8,.72)),point=((.55,.8,.05),(.35,1,.12)),pocket=((.38,-.12,-1),(-.16,.34,-1)),up=((.75,.2,.55),(-.15,.1,.75)),hold=((.15,.25,-1),(-.25,1,-.05)),shade=((.75,.55,.25),(-.65,.10,.42)))
SK=[(.52,.33,.23),(.30,.17,.10),(.60,.40,.30),(.14,.075,.05)]
# left arm, right arm, turned by, skin, hair, shirt, trousers, shoes, sleeves (0 short, 1 long), shorts, cap, vest, size, width
PEOPLE=[('cross','cross',-18,0,(.05,.03,.02),(.10,.13,.20),(.10,.13,.22),(.5,.5,.5),0,0,(.35,.03,.03),None,1.03,1.06),
 ('hip','down',22,2,(.20,.11,.05),(.62,.62,.60),(.35,.30,.22),(.6,.6,.6),0,1,None,None,.95,.94),
 ('pocket','pocket',-35,1,(.01,.01,.01),(.36,.04,.035),(.05,.07,.13),(.05,.05,.05),1,0,None,None,1.02,1.0),
 ('phone','hold',12,2,(.28,.19,.10),(.12,.25,.32),(.06,.06,.07),(.55,.55,.55),0,0,None,None,.96,.95),
 ('down','point',30,0,(.09,.05,.03),(.55,.50,.12),(.28,.25,.19),(.10,.07,.05),0,1,(.04,.05,.08),None,1.0,1.10),
 ('hold','down',-10,0,(.03,.02,.02),(.85,.24,.02),(.03,.035,.05),(.03,.03,.03),0,0,(.85,.24,.02),(.85,.24,.02),1.02,1.05),
 ('cross','cross',28,3,(.01,.01,.01),(.70,.70,.68),(.12,.12,.13),(.6,.6,.6),1,0,(.7,.7,.7),None,1.0,1.02),
 ('up','up',0,2,(.12,.07,.03),(.08,.22,.12),(.09,.12,.20),(.4,.4,.4),0,0,None,None,.98,.98),
 ('shade','pocket',-25,1,(.02,.01,.01),(.30,.31,.33),(.32,.28,.21),(.12,.12,.12),0,1,None,None,1.0,1.0),
 ('hip','hip',8,0,(.25,.24,.23),(.03,.03,.035),(.17,.17,.18),(.03,.03,.03),1,0,(.03,.03,.035),(.72,.80,.06),1.04,1.10)]
for i,(la,ra,yaw,sk,hair,shirt,tr,shoe,long,shorts,cap,vest,size,wide) in enumerate(PEOPLE):
    for b in P: b.matrix_basis=Matrix()
    upd()
    for s,sd,a in ((-1,'L',la),(1,'R',ra)):
        u,l=ARM[a]; f=lambda d:(d[0]*s+R.normal(0,.03),d[1]+(.10*(s>0) if a=='cross' else 0),d[2]+(.06*s if a=='cross' else 0))
        U=f(u); aim('upperarm01.'+sd,U); aim('upperarm02.'+sd,U); K=f(l); aim('lowerarm01.'+sd,K); aim('lowerarm02.'+sd,K); aim('wrist.'+sd,K)
        q=(.10*s+R.normal(0,.03),R.normal(0,.05),-1); aim('upperleg01.'+sd,q); aim('upperleg02.'+sd,q); q=(.05*s,-.05,-1); aim('lowerleg01.'+sd,q); aim('lowerleg02.'+sd,q)
    e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); X=np.array([v.co[:] for v in e.data.vertices]); nn=np.array([v.normal[:] for v in e.data.vertices])
    rest=B; reg=REG.copy(); hem=J[bones['upperleg01.L']['head']][2]-.015; trunk=np.isin(REG,(1,2))&(np.abs(B[:,0])<.24); reg[trunk&(B[:,2]>hem)]=1; reg[trunk&(B[:,2]<=hem)&(REG==1)&(np.abs(B[:,0])<.18)]=2; knee=J[bones['lowerleg01.L']['head']][2]
    if not long: reg[(reg==4)]=5
    cloth=np.isin(reg,(1,4)); up=np.array([noise.noise(Vector(x*np.array([9,9,6]))+Vector((i*3,0,0))) for x in rest]); leg=reg==2
    bare=leg&(rest[:,2]<knee-.02)&bool(shorts); X+=nn*(cloth*(.013+.016*up)+(leg&~bare)*(.016+.018*up+.012*np.clip((knee+.1-rest[:,2])*2.5,0,1))+(reg==3)*.010)[:,None]
    wz=J[bones['spine04']['head']][2]; sag=np.exp(-((rest[:,2]-wz)/.13)**2)*(reg==1)*(np.abs(rest[:,0])<.24); X[:,0]+=np.sign(rest[:,0])*sag*np.clip(np.abs(rest[:,0])*9,0,1)*.010; X[:,1]+=nn[:,1]*sag*.012
    chest=J[bones['breast.L']['head']][2] if 'breast.L' in bones else 1.25; X+=nn*(((reg==1)|((reg==2)&~bare))*np.array([.010*noise.noise(Vector((x[0]*22+x[2]*9,x[1]*22,x[2]*20+i))) for x in rest]))[:,None]
    belly=np.exp(-((rest[:,2]-J[bones['spine04']['head']][2])/.16)**2)*(reg==1)*(rest[:,1]>0); X[:,1]+=belly*(wide-.96)*.5
    yv=rest[:,1]; hh=(top-foot); hairy=(reg==0)&((rest[:,2]>top-.075)|((yv<J[bones['head']['head']][1]+.035)&(rest[:,2]>top-.215)))
    X[hairy]+=nn[hairy]*(.012+(.016 if i in (1,3,7) else 0)); X[:,2]-=X[reg==3][:,2].min(); X*=size; X[:,0]*=wide
    kind=np.where(hairy,1,0); kind=np.where(np.isin(reg,(1,4)),2,kind); kind=np.where(leg&~bare,3,kind); kind=np.where(reg==3,4,kind)
    if cap: kind=np.where(hairy&(rest[:,2]>top-.10),5,kind)
    if vest: kind=np.where((reg==1)&~np.isin(who,[k for k,b in enumerate(names) if 'upperarm' in b]),6,kind)
    q=bpy.data.meshes.new('p'); q.from_pydata(X.tolist(),[],F); o=bpy.data.objects.new('p',q); sc.collection.objects.link(o); o.location=(i+.5,0,0); o.rotation_euler=(0,0,math.pi+math.radians(yaw))
    for c,r in ((SK[sk],.55),(hair,.7),(shirt,.92),(tr,.95),(shoe,.7),(cap or hair,.8),(vest or shirt,.7)): q.materials.append(mat(c,r))
    q.polygons.foreach_set('material_index',[int(np.bincount(kind[f]).argmax()) for f in F]); q.polygons.foreach_set('use_smooth',[True]*len(F)); sm=o.modifiers.new('s','SUBSURF'); sm.levels=sm.render_levels=1
    if cap:
        c=X[(kind==5)]; fr=c[:,1].max(); bpy.ops.object.mode_set(mode='OBJECT'); bpy.ops.mesh.primitive_cylinder_add(radius=.085,depth=.008,location=(0,0,0)); b=bpy.context.object; b.parent=o; b.location=(0,fr-.01,c[:,2].min()+.012); b.rotation_euler=(-.16,0,0); b.scale=(.95,1.1,1); b.data.materials.append(q.materials[5]); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='POSE')
ob.hide_render=True
sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.use_denoising=False; sc.cycles.max_bounces=4; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'
sc.render.resolution_x=2000; sc.render.resolution_y=400; sc.render.threads_mode='FIXED'; sc.render.threads=2
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.92,.96,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55
l=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); l.data.energy=1.7; l.data.angle=.35; l.rotation_euler=(.75,0,-.6); sc.collection.objects.link(l)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.type='ORTHO'; cam.data.ortho_scale=10; cam.location=(5,-20,.98); cam.rotation_euler=(math.pi/2,0,0); sc.collection.objects.link(cam); sc.camera=cam
sc.render.filepath='//out/folk.png' if bpy.data.filepath else '/root/kart/art/out/folk.png'; bpy.ops.render.render(write_still=True)
