# folk3.py: twelve people beside the track in 3D, from MakeHuman's CC0 body, clothes, hair, shoes and skins. Each is shaped, dressed, posed, thinned out and
# packed into one picture; the same people drawn flat (out/folk.png) stand in for them far away. Run in art/: blender -b -P folk3.py -- <makehuman/data>
import bpy,json,math,sys,struct,re,glob,numpy as np
from mathutils import Vector,Matrix
from PIL import Image,ImageFilter
D=sys.argv[sys.argv.index('--')+1].rstrip('/')+'/'; MH='mh/'; R=np.random.default_rng(3); T=512
V0=[];VT=[];BF=[];BU=[];grp=None
for l in open(MH+'base.obj'):
    if l.startswith('v '): V0.append([float(q) for q in l.split()[1:4]])
    elif l.startswith('vt '): VT.append([float(q) for q in l.split()[1:3]])
    elif l.startswith('g '): grp=l[2:].strip()
    elif l.startswith('f ') and grp=='body': a=[q.split('/') for q in l.split()[1:]]; BF.append([int(q[0])-1 for q in a]); BU.append([int(q[1])-1 for q in a])
V0=np.array(V0); VT=np.array(VT); TG=np.load(D+'targets.npz')
S=json.load(open(MH+'default.mhskel')); W=json.load(open(MH+'default_weights.mhw'))['weights']; bones=S['bones']; names=list(bones); bid={b:i for i,b in enumerate(names)}
WM=np.zeros((len(V0),len(names)),'f4')
for b,ws in W.items():
    for i,w in ws: WM[i,bid[b]]=w
def target(v,n,w=1.):
    n='targets/macrodetails/'+n; v[TG[n+'.index']]+=TG[n+'.vector'].astype('f4')*(1e-3 if TG[n+'.vector'].dtype.kind=='i' else 1.)*w
def asset(path):      # A garment follows three points of the body for each of its own
    n=path.rstrip('/').split('/')[-1]; z=np.load(f'{D}{path}/{n}.npz'); idx=[];wt=[];off=[];sc={};kill=set();mode=None
    for l in open(f'{D}{path}/{n}.mhclo'):
        q=l.split()
        if not q or q[0]=='#': continue
        if q[0] in('x_scale','y_scale','z_scale'): sc[q[0][0]]=(int(q[1]),int(q[2]),float(q[3])); continue
        if q[0]=='verts': mode='v'; continue
        if q[0]=='delete_verts': mode='d'; continue
        if not re.match(r'^-?[\d.]',q[0]): mode=None if mode!='v' else mode; continue
        if mode=='v':
            if len(q)==1: idx.append([int(q[0])]*3); wt.append([1,0,0]); off.append([0,0,0])
            else: idx.append([int(x) for x in q[:3]]); wt.append([float(x) for x in q[3:6]]); off.append([float(x) for x in q[6:9]] if len(q)>8 else [0,0,0])
        elif mode=='d':
            for a,b in re.findall(r'(\d+)(?:\s*-\s*(\d+))?',l): kill.update(range(int(a),int(b or a)+1))
    F=[[int(x) for x in f[:3 if f[3]==f[0] else 4]] for f in z['fvert']]; U=[[int(x) for x in u[:len(f)]] for u,f in zip(z['fuvs'],F)]
    return dict(i=np.array(idx),w=np.array(wt),o=np.array(off),sc=sc,kill=kill,F=F,U=U,uv=z['texco'])
def fit(a,v):
    s=np.array([abs(v[a['sc'][c][0]][k]-v[a['sc'][c][1]][k])/a['sc'][c][2] if c in a['sc'] else 1. for k,c in enumerate('xyz')])
    return (v[a['i']]*a['w'][...,None]).sum(1)+a['o']*s, (WM[a['i']]*a['w'][...,None]).sum(1)
def pic(p,size=T,alpha=False,ao=None):
    im=Image.open(p).convert('RGBA'); q=np.array(im.resize((size,size),Image.LANCZOS)).astype('f4')/255
    m=q[...,3:]; b=np.array(im.resize((size//16,size//16),Image.BOX)).astype('f4'); f=np.array(Image.fromarray(np.uint8(b)).resize((size,size))).astype('f4')/255
    av=(q[...,:3]*m).sum((0,1))/max(m.sum(),1e-3); q[...,:3]=np.where(m>.25,q[...,:3],av)
    if ao:
        try: q[...,:3]*=(.35+.65*np.array(Image.open(ao).convert('L').resize((size,size),Image.LANCZOS)).astype('f4')/255)[...,None]
        except FileNotFoundError: pass
    if not alpha: q[...,3]=1
    return q
def recolour(q,c,which='blue'):      # Dye the cloth of one colour: keep its folds, change its colour
    r,g,b=q[...,0],q[...,1],q[...,2]; L=q[...,:3]@[.3,.6,.1]
    m=dict(blue=np.clip((b-r)*9-.6,0,1)*np.clip((b-g)*12-.2,0,1),light=np.clip((L-.45)*8,0,1)*np.clip(1-np.abs(r-b)*8,0,1),orange=np.clip((r-b)*6-.4,0,1),red=np.clip((r-g)*14-.3,0,1)*np.clip((.42-L)*9,0,1),all=np.ones_like(r))[which][...,None]
    ref=max(float((L*m[...,0]).sum()/max(m.sum(),1)),.02); sh=np.clip(L/ref,0,2.2)[...,None]; q[...,:3]=q[...,:3]*(1-m)+np.clip(np.array(c)*sh,0,1)*m; return q
def tee(q,suit,c,trim,legs):      # Shirt, stripes and trousers each their own colour, and a plain chest
    f=suit.startswith('female'); n=len(q); at=lambda a,b,w,h: (slice(int(b*n),int(b*n)+int(h*n)),slice(int(a*n),int(a*n)+int(w*n)))
    a,b,w,h,x=(.70,.14,.175,.18,.15) if f else (.49,.095,.135,.145,.09); q[at(a,b,w,h)]=q[at(x,b,w,h)]
    y,x=np.mgrid[:n,:n]/n; leg=(y>.41)&(x<np.where(y<.6,.78,.70 if f else .738)); keep=q.copy(); recolour(q,trim,'orange'); recolour(q,c,'blue'); q[leg]=keep[leg]; g=q[leg]; L=g[:,:3]@[.3,.6,.1]; g[:,:3]=(L[:,None]*(1-legs[3])+g[:,:3]*legs[3])*legs[:3]; q[leg]=np.clip(g,0,1)
    if c[1]>.8:
        for lo in(.215,.285): b=(y>lo)&(y<lo+.028)&(x<.70); q[b,:3]=np.where((q[b,2]<.5)[:,None],(.80,.81,.80),q[b,:3])      # A marshal's bright bands
    return q
CURL=.45
ARM=dict(down=((.2,.02,-1),(.05,.28,-1)),cross=((.18,.32,-1),(-1,.50,.15)),hip=((.8,-.35,-.8),(-.72,.40,-.62)),phone=((.12,.62,-.8),(-.22,.8,.72)),film=((.25,.75,-.42),(-.35,.75,.62)),point=((.55,.8,.05),(.35,1,.12)),pocket=((.38,-.12,-1),(-.16,.34,-1)),up=((.70,.2,.62),(-.12,.1,.95)),wave=((.70,.2,.55),(.35,.1,.95)),clap=((.28,.45,-.8),(-.62,.85,.30)),clap2=((.36,.45,-.8),(-.34,.92,.30)),hold=((.15,.25,-1),(-.25,1,-.05)),shade=((.75,.55,.25),(-.65,.10,.42)))
SKIN=lambda n: f'skins/textures/{n}_diffuse.png'
# body (race-sex-age, weight -1..1, height m), pose A, pose B (it moves between them), skin, clothes, hair, shoes, dyes
P_=[dict(b='caucasian-male-old',w=.55,h=1.76,A=('cross','cross'),B=('cross','cross'),skin='middleage_lightskinned_male',suit='male_casualsuit01',hair='short04',shoe='shoes01',dye=[]),
 dict(b='caucasian-female-young',w=-.1,h=1.67,A=('hip','down'),B=('hip','hold'),skin='young_lightskinned_female',suit='female_casualsuit02',hair='ponytail01',shoe='shoes05',dye=[],tee=((0.74, 0.7, 0.63),(0.62, 0.2, 0.16),(1.1, 1.08, 1.05, 0.6))),
 dict(b='african-male-young',w=.1,h=1.82,A=('pocket','pocket'),B=('pocket','pocket'),skin='young_darkskinned_male',suit='male_casualsuit02',hair='short01',shoe='shoes06',dye=[],tee=((0.4, 0.05, 0.045),(0.7, 0.68, 0.64),(0.42, 0.44, 0.52, 0.4))),
 dict(b='asian-female-young',w=-.2,h=1.62,A=('phone','film'),B=('film','film'),skin='young_lightskinned_female',suit='female_casualsuit01',hair='bob01',shoe='shoes05',dye=[],tee=((0.1, 0.27, 0.3),(0.1, 0.24, 0.27),(0.85, 0.85, 0.9, 1))),
 dict(b='caucasian-male-young',w=.75,h=1.78,A=('down','point'),B=('down','film'),skin='young_lightskinned_male2',suit='male_casualsuit04',hair='short02',shoe='shoes02',dye=[],tee=((0.7, 0.56, 0.16),(0.12, 0.12, 0.14),(0.95, 0.82, 0.62, 0))),
 dict(b='caucasian-male-young',w=.2,h=1.80,A=('hold','down'),B=('hold','hold'),skin='middleage_lightskinned_male2',suit='male_worksuit01',hair='short02',shoe='shoes03',dye=[('blue',(.93,.30,.04))]),
 dict(b='african-female-young',w=.2,h=1.69,A=('clap','clap'),B=('clap2','clap2'),skin='young_darkskinned_female',suit='female_elegantsuit01',hair='braid01',shoe='shoes03',dye=[('red',(.62,.60,.56))]),
 dict(b='caucasian-female-young',w=.35,h=1.70,A=('up','up'),B=('wave','wave'),skin='young_lightskinned_female2',suit='female_casualsuit01',hair='long01',shoe='shoes06',dye=[],tee=((0.8, 0.78, 0.74),(0.05, 0.15, 0.36),(1, 1, 1, 1))),
 dict(b='asian-male-young',w=0,h=1.74,A=('shade','pocket'),B=('shade','pocket'),skin='young_lightskinned_male',suit='male_casualsuit06',hair='short01',shoe='shoes05',dye=[]),
 dict(b='caucasian-male-old',w=.9,h=1.79,A=('hip','hip'),B=('hip','down'),skin='old_lightskinned_male',suit='male_casualsuit04',hair='short04',shoe='shoes03',dye=[],tee=((0.76, 0.88, 0.08),(0.62, 0.63, 0.62),(0.28, 0.29, 0.33, 0))),
 dict(b='caucasian-female-old',w=.4,h=1.64,A=('cross','cross'),B=('cross','cross'),skin='middleage_lightskinned_female',suit='female_casualsuit01',hair='bob02',shoe='shoes02',dye=[],tee=((0.56, 0.36, 0.38),(0.5, 0.31, 0.33),(0.75, 0.72, 0.68, 0))),
 dict(b='caucasian-male-young',w=-.3,h=1.83,A=('clap','clap'),B=('clap2','clap2'),skin='young_lightskinned_male3',suit='male_casualsuit05',hair='short03',shoe='shoes01',dye=[])]
atlas=np.zeros((2048,4096,4),'f4'); big=[(x*T,y*T) for y in range(3) for x in range(8)]; small=[(x*256,1536+y*256) for y in range(2) for x in range(16)]; used={}
def tile(key,make,size):
    if key not in used: at=(big if size==T else small).pop(0); atlas[at[1]:at[1]+size,at[0]:at[0]+size]=make(); used[key]=(at[0]/4096,at[1]/2048,size/4096,size/2048)
    return used[key]
def place(uv,t,e=.004): uv=np.clip(np.mod(uv,1.00001),e,1-e); return np.c_[t[0]+uv[:,0]*t[2],1-(t[1]+(1-uv[:,1])*t[3])]
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; upd=bpy.context.view_layer.update; out=[]; shown=[]
for n,p in enumerate(P_):
    race,sex,age=p['b'].split('-'); v=V0.copy(); target(v,p['b']); w=p['w']; k=f'universal-{sex}-{age}-averagemuscle-'
    target(v,k+'averageweight',1-abs(w)); target(v,k+('maxweight' if w>0 else 'minweight'),abs(w))
    body=sorted({i for f in BF for i in f}); s=p['h']/np.ptp(v[body][:,1])
    parts=[]; suit=asset('clothes/'+p['suit']); shoe=asset('clothes/'+p['shoe']); hair=asset('hair/'+p['hair']); eye=asset('eyes/low-poly'); brow=asset('eyebrows/eyebrow%03d'%(1+n%3 if sex=='male' else 10)); kill=suit['kill']|shoe['kill']
    keep=[j for j,f in enumerate(BF) if not all(i in kill for i in f)]
    def dress(k=p):
        c=D+'clothes/'+k['suit']+'/'+k['suit']; q=pic(c+'_diffuse.png',ao=c+'_ao.png')
        if 'tee' in k: return tee(q,k['suit'],*k['tee'])
        for which,col in k['dye']: q=recolour(q,col,which)
        return q
    dif=lambda f: glob.glob(D+f+'/*diffuse*.png')[0]
    parts.append((v,WM,[BF[j] for j in keep],[BU[j] for j in keep],VT,tile(p['skin'],lambda: pic(glob.glob(D+'skins/textures/'+re.sub(r'(\d)$','',p['skin'])+'_diffuse'+(re.findall(r'\d$',p['skin'])+[''])[0]+'.png')[0]),T),.13))
    parts.append((*fit(suit,v),suit['F'],suit['U'],suit['uv'],tile(p['suit']+str(n),dress,T),min(1,900/len(suit['F'])/2)))
    sv,sw=fit(shoe,v); gone=[(sv[f][:,1].min()-sv[:,1].min())*s>(9 if p['suit'] in('female_casualsuit02','female_elegantsuit01') else .075) for f in shoe['F']]
    parts.append((sv,sw,[f for f,g in zip(shoe['F'],gone) if not g],[u for u,g in zip(shoe['U'],gone) if not g],shoe['uv'],tile(p['shoe'],lambda: pic(dif('clothes/'+p['shoe']),256),256),.07))
    parts.append((*fit(hair,v),hair['F'],hair['U'],hair['uv'],tile(p['hair'],lambda: pic(dif('hair/'+p['hair']),256,True),256),min(1,900/len(hair['F'])/2)))
    parts.append((*fit(eye,v),eye['F'],eye['U'],eye['uv'],tile('eye',lambda: pic(D+'eyes/materials/brown_eye.png',256),256),.4))
    parts.append((*fit(brow,v),brow['F'],brow['U'],brow['uv'],tile('brow%d'%(n%3 if sex=='male' else 9),lambda: pic(glob.glob(D+'eyebrows/eyebrow%03d/*.png'%(1+n%3 if sex=='male' else 10))[0],256,True),256),.35))
    J={a:v[b].mean(0) for a,b in S['joints'].items()}; tr=lambda x:np.c_[-x[:,0],x[:,2],x[:,1]]*s
    ar=bpy.data.armatures.new('rig'); rig=bpy.data.objects.new('rig',ar); sc.collection.objects.link(rig); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
    for a,b in bones.items():
        e=ar.edit_bones.new(a); e.head=tr(J[b['head']][None])[0]; e.tail=tr(J[b['tail']][None])[0]
        if (e.tail-e.head).length<1e-4: e.tail=e.head+Vector((0,0,.01))
    for a,b in bones.items():
        if b.get('parent'): ar.edit_bones[a].parent=ar.edit_bones[b['parent']]
    bpy.ops.object.mode_set(mode='POSE'); P=rig.pose.bones; rest={a:P[a].bone.matrix_local.copy() for a in names}
    def aim(a,d):
        upd(); b=P[a]; q=(b.tail-b.head).normalized().rotation_difference(Vector(d).normalized()); M=b.matrix.copy(); h=b.head.copy(); b.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@M; upd()
    jit=R.normal(0,.03,(2,6)); mats=[]
    for pose in (p['A'],p['B']):
        for b in P: b.matrix_basis=Matrix()
        upd()
        for sg,sd,a in ((-1,'L',pose[0]),(1,'R',pose[1])):
            z=jit[(sg+1)//2]; u,l=ARM[a]; f=lambda d,e:(d[0]*sg+e,d[1]+(.10*(sg>0) if a=='cross' else 0),d[2]+(.06*sg if a=='cross' else 0))
            U=f(u,z[0]); aim('upperarm01.'+sd,U); aim('upperarm02.'+sd,U); K=f(l,z[1]); aim('lowerarm01.'+sd,K); aim('lowerarm02.'+sd,K); aim('wrist.'+sd,K)
            q=(.02*sg+z[2]*.8,z[3],-1); aim('upperleg01.'+sd,q); aim('upperleg02.'+sd,q); q=(-.01*sg+z[2]*.5,-.05,-1); aim('lowerleg01.'+sd,q); aim('lowerleg02.'+sd,q)
            for fi in range(2,6):      # Fingers half closed, never spread flat
                for jn in (1,2,3):
                    b=P.get(f'finger{fi}-{jn}.{sd}')
                    if b: b.rotation_mode='XYZ'; b.rotation_euler=(CURL*(.5 if pose[(sg+1)//2] in('up','wave','clap','clap2','shade') else 1),0,0)
        upd(); mats.append(np.array([np.array(P[a].matrix@rest[a].inverted()) for a in names]))
    bpy.ops.object.mode_set(mode='OBJECT'); objs=[]
    for vv,ww,F,U,uv,t,ratio in parts:
        ids=sorted({i for f in F for i in f}); m={o:j for j,o in enumerate(ids)}; x=tr(vv[ids]); wt=ww[ids]; wt=wt/np.maximum(wt.sum(1,keepdims=True),1e-6); h=np.c_[x,np.ones(len(x))]
        A,Bp=[np.einsum('ij,jkl,il->ik',wt,M,h)[:,:3] for M in mats]
        me=bpy.data.meshes.new('p'); me.from_pydata(A.tolist(),[],[[m[i] for i in f] for f in F]); l=me.uv_layers.new(name='uv'); l.data.foreach_set('uv',place(uv[[j for u in U for j in u]],t).ravel())
        at=me.attributes.new('wave','FLOAT_VECTOR','POINT'); at.data.foreach_set('vector',(Bp-A).ravel()); me.polygons.foreach_set('use_smooth',[True]*len(F)); o=bpy.data.objects.new('p',me); sc.collection.objects.link(o)
        d=o.modifiers.new('d','DECIMATE'); d.ratio=ratio; d.use_collapse_triangulate=True
        if ratio==.13:      # Faces keep more than what is hidden or small
            g=o.vertex_groups.new(name='less'); hd=wt[:,bid['head']]
            for j,zv in enumerate(hd): g.add([j],float(1-.6*zv),'REPLACE')
            d.vertex_group='less'; d.vertex_group_factor=1.
        objs.append(o)
    upd(); vs=[];ns=[];us=[];wv=[]; dg=bpy.context.evaluated_depsgraph_get(); cnt=[]
    for o in objs:
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.calc_loop_triangles(); L=np.array([t_.loops[:] for t_ in me.loop_triangles]).ravel(); cnt.append(len(L)//3)
        co=np.array([q.co[:] for q in me.vertices]); vi=np.array([q.vertex_index for q in me.loops]); uv=np.array([q.uv[:] for q in me.uv_layers[0].data]); nn=np.array([q.vector[:] for q in me.corner_normals]); wa=np.array([q.vector[:] for q in me.attributes['wave'].data])
        vs.append(co[vi][L]); ns.append(nn[L]); us.append(uv[L]); wv.append(wa[vi][L]); o.modifiers.clear(); q=o.data; o.data=me
    vs,ns,us,wv=map(np.concatenate,(vs,ns,us,wv)); lo=vs[:,2].min(); vs[:,2]-=lo; out.append((vs,ns,us,wv)); print('person',n,p['suit'],'tris',len(vs)//3,cnt,'tall',round(float(vs[:,2].max()),2))
    for o in objs: o.location=(n+.5,0,-lo); o.rotation_euler=(0,0,math.pi+math.radians((-18,20,-25,10,25,-10,22,0,-20,8,15,-15)[n])); shown.append(o)
Image.fromarray(np.uint8(np.clip(atlas,0,1)*255+.5)).save('out/crowd.png')
with open('out/crowd.bin','wb') as f:      # to Godot's axes: x right, y up, facing -z
    f.write(struct.pack('<i',len(out)))
    for vs,ns,us,wv in out:
        g=lambda a:np.c_[a[:,0],a[:,2],-a[:,1]].astype('<f4'); f.write(struct.pack('<i',len(vs)))
        flat=np.c_[g(vs),g(ns),us[:,0],1-us[:,1],g(wv)].astype('<f4'); f.write(flat.reshape(-1,3,11)[:,::-1].tobytes())
img=bpy.data.images.load(bpy.path.abspath('//out/crowd.png') if bpy.data.filepath else __import__('os').path.abspath('out/crowd.png')); x=bpy.data.materials.new('m'); x.use_nodes=True; nt=x.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.8
t=nt.nodes.new('ShaderNodeTexImage'); t.image=img; nt.links.new(t.outputs[0],b.inputs[0]); nt.links.new(t.outputs[1],b.inputs['Alpha'])
for o in shown: o.data.materials.clear(); o.data.materials.append(x)
sc.render.engine='CYCLES'; sc.cycles.samples=32; sc.cycles.use_denoising=False; sc.cycles.max_bounces=3; sc.cycles.transparent_max_bounces=12; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'
sc.render.resolution_x=2400; sc.render.resolution_y=400; sc.render.threads_mode='FIXED'; sc.render.threads=3
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.92,.96,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
l=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); l.data.energy=1.6; l.data.angle=.35; l.rotation_euler=(.75,0,-.6); sc.collection.objects.link(l)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.type='ORTHO'; cam.data.ortho_scale=12; cam.location=(6,-20,.98); cam.rotation_euler=(math.pi/2,0,0); sc.collection.objects.link(cam); sc.camera=cam
sc.render.filepath=__import__('os').path.abspath('out/folk.png'); bpy.ops.render.render(write_still=True)
if '--close' in sys.argv: cam.data.ortho_scale=4; cam.location=(6 if 'b' in sys.argv else 2,-20,1.0); sc.render.resolution_x=1600; sc.render.resolution_y=800; sc.render.filepath='/tmp/close.png'; bpy.ops.render.render(write_still=True)
