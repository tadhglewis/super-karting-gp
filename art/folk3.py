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
def face(v,n,joy):      # A face of their own, and something going on in it
    r=np.random.default_rng(70+n); g=lambda a,w: a in ALL and add(v,a,w)
    for a,b in (('nose/nose-scale-horiz','x'),('nose/nose-hump','x'),('nose/nose-scale-vert','x'),('nose/nose-point-width','x'),('chin/chin-width','x'),('chin/chin-prominent','x'),('chin/chin-height','x'),('head/head-scale-horiz','x'),('head/head-scale-vert','x'),('head/head-fat','x'),('mouth/mouth-scale-horiz','x'),('eyes/r-eye-scale','x'),('forehead/forehead-scale-vert','x')):
        w=r.uniform(-.75,.75); g(a+('-incr' if w>0 else '-decr'),abs(w))
    for q in 'lr': g(f'cheek/{q}-cheek-volume-'+('incr' if n%2 else 'decr'),.35)
    g('head/head-'+['oval','round','rectangular','diamond'][n%4],.5); e='expression/units/caucasian/'
    g(e+'mouth-corner-puller',.35+.65*joy); g(e+'eyebrows-left-up',.35*joy); g(e+'eyebrows-right-up',.35*joy); g(e+'eyebrows-left-inner-up',.25); g(e+'eyebrows-right-inner-up',.25)
    for q in('left','right'): g(e+f'eye-{q}-slit',.30+.25*joy)
    if joy>.85: g(e+'mouth-open',.55)
ALL={k[8:-6] for k in TG.keys() if k.endswith('.index')}
def add(v,n,w): v[TG['targets/'+n+'.index']]+=TG['targets/'+n+'.vector'].astype('f4')*1e-3*w
def asset(path):      # A garment follows three points of the body for each of its own
    n=path.rstrip('/').split('/')[-1]; z=np.load(glob.glob(f'{D}{path}/*.npz')[0]); idx=[];wt=[];off=[];sc={};kill=set();mode=None
    for l in open(glob.glob(f'{D}{path}/*.mhclo')[0]):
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
    y,x=np.mgrid[:n,:n]/n; leg=(y>.41)&(x<np.where(y<.6,.78,.724 if f else .738)); keep=q.copy(); recolour(q,trim if c else (.62,.62,.62),'orange'); recolour(q,c or (.72,.72,.72),'blue'); q[...,3]=1 if c else .72; q[leg]=keep[leg]; g=q[leg]; L=g[:,:3]@[.3,.6,.1]; g[:,:3]=(L[:,None]*(1-legs[3])+g[:,:3]*legs[3])*legs[:3]; q[leg]=np.clip(g,0,1)
    if c and c[1]>.8:
        for lo in(.215,.285): b=(y>lo)&(y<lo+.028)&(x<.70); q[b,:3]=np.where((q[b,2]<.5)[:,None],(.80,.81,.80),q[b,:3])      # A marshal's bright bands
    return q
PALM=-1; HAT=lambda n:('clothes/' if n[:6]=='fedora' else 'hair/')+n
ARM=dict(down=((.13,-.02,-1),(.03,.24,-1)),back=((.16,-.30,-1),(-.42,-.42,-.75)),drink=((.10,.10,-1),(-.30,.75,.42)),sip=((.22,.42,-1),(-.42,.55,.95)),cross=((.18,.32,-1),(-1,.50,.15)),hip=((.8,-.35,-.8),(-.72,.40,-.62)),phone=((.12,.62,-.8),(-.22,.8,.72)),film=((.25,.75,-.42),(-.35,.75,.62)),point=((.55,.8,.05),(.35,1,.12)),pocket=((.38,-.12,-1),(-.16,.34,-1)),up=((.70,.2,.62),(-.12,.1,.95)),wave=((.70,.2,.55),(.35,.1,.95)),clap=((.28,.45,-.8),(-.62,.85,.30)),clap2=((.36,.45,-.8),(-.34,.92,.30)),hold=((.15,.25,-1),(-.25,1,-.05)),shade=((.75,.55,.25),(-.65,.10,.42)))
SKIN=lambda n: f'skins/textures/{n}_diffuse.png'
# body (race-sex-age, weight -1..1, height m), pose A, pose B (it moves between them), skin, clothes, hair, shoes, dyes
J1=(1,1,1,1); K1=(.28,.29,.33,0); S1=(.95,.82,.62,0); G1=(.42,.44,.52,.4)      # Trousers: blue, black, sand, dark blue
def who(b,w,h,A,B,skin,suit,hair,shoe,joy=.4,tee=None,lean=1,dye=()): return dict(b=b,w=w,h=h,A=A,B=B,skin=skin,suit=suit,hair=hair,shoe=shoe,joy=joy,lean=lean,dye=list(dye),**({'tee':(tee[0],(.6,.6,.6),tee[1])} if tee else {}))
P_=[who('caucasian-male-old',.55,1.76,('cross','cross'),('cross','cross'),'middleage_lightskinned_male','male_casualsuit01','short04','shoes01',.3,lean=1),
 who('caucasian-female-young',-.1,1.67,('hip','down'),('hip','hold'),'young_lightskinned_female','female_casualsuit02','ponytail01','shoes05',.6,(None,J1),-1),
 who('african-male-young',.1,1.83,('pocket','down'),('pocket','pocket'),'young_darkskinned_male','male_casualsuit02','short01','shoes06',.5,(None,G1),1),
 who('asian-female-young',-.2,1.60,('hold','film'),('film','film'),'young_lightskinned_female','female_casualsuit01','bob01','shoes05',.3,(None,J1),-1),
 who('caucasian-male-young',.75,1.75,('down','point'),('hip','point'),'young_lightskinned_male2','male_casualsuit04','short02','shoes02',.7,(None,S1),1),
 who('caucasian-male-young',.2,1.80,('hold','down'),('hold','down'),'middleage_lightskinned_male2','male_worksuit01','short02','shoes03',.2,lean=-1,dye=[('blue',(.93,.30,.04))]),
 who('african-female-young',.2,1.66,('clap','clap'),('clap2','clap2'),'young_darkskinned_female','female_elegantsuit01','braid01','shoes03',.9,lean=1,dye=[('red',(.62,.60,.56))]),
 who('caucasian-female-young',.35,1.70,('up','up'),('wave','wave'),'young_lightskinned_female2','female_casualsuit01','long01','shoes06',1.,(None,K1),1),
 who('asian-male-young',0,1.72,('shade','pocket'),('shade','pocket'),'young_lightskinned_male','male_casualsuit06','short01','shoes05',.2,lean=-1),
 who('caucasian-male-old',.9,1.79,('hip','down'),('hip','hold'),'old_lightskinned_male','male_casualsuit04','short04','shoes03',.2,((.76,.88,.08),K1),1),
 who('caucasian-female-old',.4,1.62,('down','drink'),('down','sip'),'middleage_lightskinned_female','female_casualsuit01','bob02','shoes02',.5,(None,K1),1),
 who('caucasian-male-young',-.3,1.85,('clap','clap'),('clap2','clap2'),'young_lightskinned_male3','male_casualsuit05','short03','shoes01',.8,lean=-1),
 who('african-male-old',.8,1.77,('back','back'),('back','back'),'young_darkskinned_male','male_casualsuit04','short04','shoes02',.45,(None,S1),-1),
 who('african-female-old',.7,1.63,('hip','hip'),('hip','down'),'young_darkskinned_female','female_casualsuit01','afro01','shoes05',.6,(None,J1),1),
 who('caucasian-male-young',-.5,1.64,('up','down'),('wave','down'),'young_lightskinned_male','male_casualsuit02','short03','shoes06',1.,(None,G1),1),
 who('caucasian-male-old',.3,1.72,('drink','pocket'),('sip','pocket'),'old_lightskinned_male','male_casualsuit03','fedora01','shoes04',.35,lean=-1)]
atlas=np.zeros((2048,4096,4),'f4'); big=[(x*T,y*T) for y in range(3) for x in range(8)]; small=[(x*256,1536+y*256) for y in range(2) for x in range(16)]; used={}
def tile(key,make,size):
    if key not in used: at=(big if size==T else small).pop(0); atlas[at[1]:at[1]+size,at[0]:at[0]+size]=make(); used[key]=(at[0]/4096,at[1]/2048,size/4096,size/2048)
    return used[key]
def place(uv,t,e=.004): uv=np.clip(np.mod(uv,1.00001),e,1-e); return np.c_[t[0]+uv[:,0]*t[2],1-(t[1]+(1-uv[:,1])*t[3])]
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; upd=bpy.context.view_layer.update; out=[]; shown=[]
for n,p in enumerate(P_):
    race,sex,age=p['b'].split('-'); v=V0.copy(); target(v,p['b']); w=p['w']; k=f'universal-{sex}-{age}-averagemuscle-'
    target(v,k+'averageweight',1-abs(w)); target(v,k+('maxweight' if w>0 else 'minweight'),abs(w))
    face(v,n,p.get('joy',.4)); body=sorted({i for f in BF for i in f}); s=p['h']/np.ptp(v[body][:,1])
    parts=[]; suit=asset('clothes/'+p['suit']); shoe=asset('clothes/'+p['shoe']); hair=asset(HAT(p['hair'])); eye=asset('eyes/low-poly'); brow=asset('eyebrows/eyebrow%03d'%(1+n%3 if sex=='male' else 10)); kill=suit['kill']|shoe['kill']
    keep=[j for j,f in enumerate(BF) if not all(i in kill for i in f)]
    def dress(k=p):
        c=D+'clothes/'+k['suit']+'/'+k['suit']; q=pic(c+'_diffuse.png',ao=c+'_ao.png')
        if 'tee' in k: return tee(q,k['suit'],*k['tee'])
        for which,col in k['dye']: q=recolour(q,col,which)
        return q
    dif=lambda f: (glob.glob(D+f+'/*diffuse*.png') or [q for q in glob.glob(D+f+'/materials/*.png')+glob.glob(D+f+'/*.png') if '_ao' not in q and 'normal' not in q])[0]
    parts.append((v,WM,[BF[j] for j in keep],[BU[j] for j in keep],VT,tile(p['skin'],lambda: pic(glob.glob(D+'skins/textures/'+re.sub(r'(\d)$','',p['skin'])+'_diffuse'+(re.findall(r'\d$',p['skin'])+[''])[0]+'.png')[0]),T),.13))
    parts.append((*fit(suit,v),suit['F'],suit['U'],suit['uv'],tile(p['suit']+str(p.get('tee',n)),dress,T),min(1,900/len(suit['F'])/2)))
    sv,sw=fit(shoe,v); gone=[(sv[f][:,1].min()-sv[:,1].min())*s>(9 if p['suit'] in('female_casualsuit02','female_elegantsuit01') else .075) for f in shoe['F']]
    parts.append((sv,sw,[f for f,g in zip(shoe['F'],gone) if not g],[u for u,g in zip(shoe['U'],gone) if not g],shoe['uv'],tile(p['shoe'],lambda: pic(dif('clothes/'+p['shoe']),256),256),.07))
    parts.append((*fit(hair,v),hair['F'],hair['U'],hair['uv'],tile(p['hair'],lambda: pic(dif(HAT(p['hair'])),256,True),256),min(1,900/len(hair['F'])/2)))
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
    def turn(a,axis,w):
        upd(); b=P[a]; M=b.matrix.copy(); h=b.head.copy(); b.matrix=Matrix.Translation(h)@Matrix.Rotation(w,4,Vector(axis))@Matrix.Translation(-h)@M; upd()
    jit=R.normal(0,.03,(2,6)); nod=R.normal(0,.07,3); mats=[]; c_=p['lean']
    for pose in (p['A'],p['B']):
        for b in P: b.matrix_basis=Matrix()
        turn('root',(0,1,0),.055*c_); turn('spine04',(0,1,0),-.075*c_); turn('spine02',(1,0,0),-.05); turn('neck01',(1,0,0),.05); turn('neck02',(0,1,0),.05*c_+nod[0]); turn('head',(0,0,1),nod[1]*2)      # Weight on one leg, the hip out and the shoulders level again
        for sd in 'LR':
            for a in('clavicle.','shoulder01.'): b=P[a+sd]; d=(b.tail-b.head).normalized(); aim(a+sd,(d.x,d.y,d.z-.13))
        for sg,sd,a in ((-1,'L',pose[0]),(1,'R',pose[1])):
            z=jit[(sg+1)//2]; u,l=ARM[a]; f=lambda d,e:(d[0]*sg+e,d[1]+(.10*(sg>0) if a=='cross' else 0),d[2]+(.06*sg if a=='cross' else 0))
            U=f(u,z[0]); aim('upperarm01.'+sd,U); aim('upperarm02.'+sd,U); K=f(l,z[1]); aim('lowerarm01.'+sd,K); aim('lowerarm02.'+sd,K); aim('wrist.'+sd,K)
            if sg==c_: q=(-.045*sg,.0,-1); aim('upperleg01.'+sd,q); aim('upperleg02.'+sd,q); q=(-.045*sg,-.035,-1); aim('lowerleg01.'+sd,q); aim('lowerleg02.'+sd,q)
            else: q=(.17*sg+z[2],.17,-1); aim('upperleg01.'+sd,q); aim('upperleg02.'+sd,q); q=(.10*sg,-.10,-1); aim('lowerleg01.'+sd,q); aim('lowerleg02.'+sd,q)
            aim('foot.'+sd,(.16*sg,.80,-.42)); upd(); H=lambda a:P[a+'.'+sd].head
            along=(H('finger3-1')-P['wrist.'+sd].head).normalized(); across=(H('finger2-1')-H('finger5-1')).normalized(); palm=along.cross(across).normalized()*sg*PALM; open_=.45 if a in('clap','clap2','up','wave','shade','point') else 1.
            for fi in range(2,6):
                w=0
                for jn,add_ in ((1,.42),(2,.55),(3,.35)): w+=add_*open_*(1+.12*(fi-3)); aim(f'finger{fi}-{jn}.{sd}',along*math.cos(w)+palm*math.sin(w))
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
    vs,ns,us,wv=map(np.concatenate,(vs,ns,us,wv)); lo=vs[:,2].min(); vs[:,2]-=lo; out.append((vs,ns,us,wv,float(any(q in('clap','up') for q in p['A'])))); print('person',n,p['suit'],'tris',len(vs)//3,cnt,'tall',round(float(vs[:,2].max()),2))
    for o in objs: o.location=(n+.5,0,-lo); o.rotation_euler=(0,0,math.pi+math.radians((-18,20,-25,10,25,-10,22,0,-20,8,15,-15,18,-12,6,-22)[n])); shown.append(o)
Image.fromarray(np.uint8(np.clip(atlas,0,1)*255+.5)).save('out/crowd.png')
with open('out/crowd.bin','wb') as f:      # to Godot's axes: x right, y up, facing -z
    f.write(struct.pack('<i',len(out)))
    for vs,ns,us,wv,quick in out:
        g=lambda a:np.c_[a[:,0],a[:,2],-a[:,1]].astype('<f4'); f.write(struct.pack('<i',len(vs)))
        flat=np.c_[g(vs),g(ns),us[:,0],1-us[:,1],g(wv),np.full(len(vs),quick)].astype('<f4'); f.write(flat.reshape(-1,3,12)[:,::-1].tobytes())
img=bpy.data.images.load(bpy.path.abspath('//out/crowd.png') if bpy.data.filepath else __import__('os').path.abspath('out/crowd.png')); x=bpy.data.materials.new('m'); x.use_nodes=True; nt=x.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.8
t=nt.nodes.new('ShaderNodeTexImage'); t.image=img; nt.links.new(t.outputs[0],b.inputs[0]); gt=nt.nodes.new('ShaderNodeMath'); gt.operation='GREATER_THAN'; gt.inputs[1].default_value=.42; nt.links.new(t.outputs[1],gt.inputs[0]); nt.links.new(gt.outputs[0],b.inputs['Alpha'])
for o in shown: o.data.materials.clear(); o.data.materials.append(x)
sc.render.engine='CYCLES'; sc.cycles.samples=32; sc.cycles.use_denoising=False; sc.cycles.max_bounces=3; sc.cycles.transparent_max_bounces=12; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'
sc.render.resolution_x=3200; sc.render.resolution_y=400; sc.render.threads_mode='FIXED'; sc.render.threads=3
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.92,.96,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
l=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); l.data.energy=1.6; l.data.angle=.35; l.rotation_euler=(.75,0,-.6); sc.collection.objects.link(l)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.type='ORTHO'; cam.data.ortho_scale=16; cam.location=(8,-20,.98); cam.rotation_euler=(math.pi/2,0,0); sc.collection.objects.link(cam); sc.camera=cam
sc.render.filepath=__import__('os').path.abspath('out/folk.png'); bpy.ops.render.render(write_still=True)
m=atlas.copy(); m[:1536,:,:3]=(m[:1536,:,3:]<.9); m[1536:,:,:3]=0      # Which part of the picture is a shirt to be dyed
Image.fromarray(np.uint8(np.clip(m,0,1)*255)).save('/tmp/mask.png'); e=nt.nodes.new('ShaderNodeEmission'); t2=nt.nodes.new('ShaderNodeTexImage'); t2.image=bpy.data.images.load('/tmp/mask.png'); t2.image.colorspace_settings.name='Non-Color'; mx=nt.nodes.new('ShaderNodeMixShader'); tr_=nt.nodes.new('ShaderNodeBsdfTransparent'); nt.links.new(t2.outputs[0],e.inputs[0]); nt.links.new(gt.outputs[0],mx.inputs[0]); nt.links.new(tr_.outputs[0],mx.inputs[1]); nt.links.new(e.outputs[0],mx.inputs[2]); o_=nt.nodes['Material Output']; old=o_.inputs[0].links[0].from_socket; nt.links.new(mx.outputs[0],o_.inputs[0])
fp=sc.render.filepath; sc.cycles.samples=8; sc.render.filepath='/tmp/foldmask.png'; bpy.ops.render.render(write_still=True); a_=np.array(Image.open(fp)); b_=np.array(Image.open('/tmp/foldmask.png')); b_[...,3]=255; Image.fromarray(np.vstack([a_,b_])).save(fp); nt.links.new(old,o_.inputs[0]); sc.cycles.samples=32
if '--close' in sys.argv: cam.data.ortho_scale=4; cam.location=(2+4*int(sys.argv[-1]),-20,1.0); sc.render.resolution_x=1600; sc.render.resolution_y=800; sc.render.filepath='/tmp/close.png'; bpy.ops.render.render(write_still=True)
