# Second half of the driver: takes the simulated cloth, adds gloves' cuffs, neck collar, boots and helmet, unwraps and bakes. python3 driver3.py in.blend cloth.npy outdir
import bpy,bmesh,math,sys,json,time,numpy as np
from mathutils import Vector,Matrix
T0=time.time(); bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); sc=bpy.context.scene; pi=math.pi; OUT=sys.argv[3]; I=json.load(open('/root/kart/art/driver.json'))
out=bpy.data.objects['driver']; me=out.data; cl=bpy.data.objects['cloth']; cl.modifiers.clear(); hm=cl.data
co=np.load(sys.argv[2]).reshape(-1,3); hm.vertices.foreach_set('co',co.ravel()); hm.update(); GN=[g.name for g in out.vertex_groups]
hand=np.array([min(1,sum(q.weight for q in v.groups if q.group<len(GN) and GN[q.group].startswith('hand'))) for v in hm.vertices])
adj=[[] for _ in hm.vertices]
for e in hm.edges: a,b=e.vertices; adj[a].append(b); adj[b].append(a)
C=[Vector(c) for c in co]
for it in range(1): C=[c.lerp(sum((C[j] for j in a),Vector())/len(a),.45) if len(a)>2 else c for c,a in zip(C,adj)]     # the threads of the sheet itself do not show
for sd in 'LR':     # the inside of a bent elbow folds into itself, and shows when the arm stretches: iron it
    e=Vector(I['elbow'+sd]); near=[(i,min(1,max(0,(.085-(c-e).length)/.03))) for i,c in enumerate(C) if (c-e).length<.085]
    for it in range(40):
        new=[(i,C[i].lerp(sum((C[j] for j in adj[i]),Vector())/len(adj[i]),.55*w)) for i,w in near]
        for i,c in new: C[i]=c
hm.vertices.foreach_set('co',np.array(C).ravel()); hm.update()
for v in me.vertices: v.co=C[v.index]
GROUPS=['body','head']+[a+b for a in('upperarm_','forearm_','hand_') for b in 'LR']
NM=['suit','glove','boot','brace','cuff','sole']
def mats(m):
    m.materials.clear()
    for k in NM: m.materials.append(bpy.data.materials.get(k) or bpy.data.materials.new(k))
def assign(o):
    m=o.data; mats(m); g=[x.name for x in o.vertex_groups]; h=[sum(q.weight for q in v.groups if g[q.group].startswith('hand')) for v in m.vertices]
    for p in m.polygons: p.material_index=1 if sum(h[i] for i in p.vertices)/len(p.vertices)>.5 else 0; p.use_smooth=True
assign(out); assign(cl)
def part(name,rings,mat,grp,closed=False,caps=True,sub=0):
    n=len(rings[0]); v=[q for r in rings for q in r]; N=len(rings); f=[(i*n+j,i*n+(j+1)%n,((i+1)%N)*n+(j+1)%n,((i+1)%N)*n+j) for i in range(N if closed else N-1) for j in range(n)]
    if caps and not closed: f+=[tuple(range(n)),tuple(range((N-1)*n,N*n))]
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(q) for q in v],[],f); o=bpy.data.objects.new(name,m); sc.collection.objects.link(o)
    bm=bmesh.new(); bm.from_mesh(m); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(m); bm.free(); mats(m)
    for p in m.polygons: p.use_smooth=True; p.material_index=NM.index(mat) if isinstance(mat,str) else mat(p)
    t=m.attributes.new('tp','FLOAT_VECTOR','POINT')
    for q,c in zip(t.data,m.vertices): q.vector=c.co+Vector((0,0,10))
    for k in GROUPS: o.vertex_groups.new(name=k)
    o.vertex_groups[grp].add(list(range(len(m.vertices))),1,'REPLACE'); return o
L=[]
# neck collar of foam: thick at the back and the sides, open at the front under the chin
hd=Vector(I['head']); rings=[]
for i in range(29):
    a=-pi/2+(i/28-.5)*2*pi*.93; b=.5+.5*math.cos(a+pi/2); c=Vector((math.cos(a)*.112,hd.y+.012+math.sin(a)*.108,hd.z-.108-.050*(1-b)+.002*b)); o=Vector((math.cos(a),math.sin(a),0)); en=min(1,min(i,28-i)/2.2+.35); w=(.021+.013*b)*en; h=(.026+.010*b)*en
    rings.append([c+o*w*math.copysign(abs(math.cos(q))**.7,math.cos(q))+Vector((0,0,1))*h*math.copysign(abs(math.sin(q))**.8,math.sin(q))+o*(-.010 if math.sin(q)>.5 else .006) for q in[2*pi*j/12 for j in range(12)]])
L.append(part('brace',rings,'brace','body'))
for s,x in(('L',-1),('R',1)):
    # gauntlet of the glove, over the sleeve, with its strap
    w=Vector(I['hand'+s]); e=Vector(I['elbow'+s]); d=(w-e).normalized(); near=[c for c,hh in zip(C,hand) if abs((c-w).dot(d)+.02)<.012 and (c-w).length<.09]; mid=sum(near,Vector())/len(near); up=d.cross(Vector((x,0,0))).normalized(); sd=d.cross(up)
    def rad(t):
        r=[]
        for j in range(20):
            a=2*pi*j/20; q=up*math.cos(a)+sd*math.sin(a); k=[(c-w-d*t).dot(q) for c in arm if abs((c-w).dot(d)-t)<.009 and ((c-w-d*(c-w).dot(d)).normalized()).dot(q)>.93]; r.append(max(k) if k else None)
        ok=[v for v in r if v]; return [v if v else sum(ok)/len(ok) for v in r]
    arm=[c for c in C if (c-w).length<.13 and c.x*x>0]; rings=[]
    for t,g in((-.078,.0005),(-.078,.0065),(-.070,.0075),(-.045,.0055),(-.030,.0050),(-.0295,.0085),(-.008,.0082),(-.0075,.0040),(-.001,.0015),(.004,-.004)):
        R=rad(t); R=[(R[(j-1)%20]+2*R[j]+R[(j+1)%20])/4 for j in range(20)]; rings.append([w+d*t+(up*math.cos(2*pi*j/20)+sd*math.sin(2*pi*j/20))*(R[j]+g) for j in range(20)])
    L.append(part('cuff',rings,'cuff','hand_'+s,caps=False))
    # boots: ankle high, thin sole, seen past the tank and over the pedals
    an=Vector(I['ankle'+s]); d=Vector((x*.03,.70,.71)).normalized(); sn=Vector((0,.71,-.70)); sd=d.cross(sn); rings=[]; n=16
    for t,w_,h,o in((-.064,.018,.045,.079),(-.056,.029,.075,.083),(-.040,.034,.100,.084),(-.015,.036,.118,.084),(.015,.036,.112,.083),(.04,.036,.092,.082),(.07,.039,.076,.081),(.10,.044,.064,.081),(.13,.047,.056,.081),(.16,.045,.049,.079),(.18,.039,.042,.077),(.194,.028,.033,.073),(.201,.014,.020,.069)):
        rings.append([an+d*t+sn*(o-h/2)+sd*(w_*math.copysign(abs(math.cos(a))**.8,math.cos(a)))+sn*(h/2*math.copysign(abs(math.sin(a))**(.45 if math.sin(a)>0 else .85),math.sin(a))) for a in[2*pi*i/n for i in range(n)]])
    L.append(part('boot',rings,lambda p:5 if (p.center-an).dot(sn)>.072 else 2,'body'))
    u=(Vector(I['knee'+s])-an).normalized(); f=u.cross(Vector((1,0,0))).normalized(); q2=u.cross(f)
    L.append(part('shaft',[[an+sn*.010*(1-t/.15)+u*t+(f*math.cos(2*pi*j/16)*(r*1.12)+q2*math.sin(2*pi*j/16)*r) for j in range(16)] for t,r in((-.02,.046),(.03,.045),(.07,.044),(.12,.048),(.15,.052),(.152,.049))],'boot','body',caps=False))
def spline(Q,k=7):
    Q=[Vector(q) for q in Q]; out=[]; n=len(Q)
    for i in range(n-1):
        a,b,c,d=(Q[i-1] if i else Q[0]*2-Q[1]),Q[i],Q[i+1],(Q[i+2] if i<n-2 else Q[-1]*2-Q[-2])
        for j in range(k): t=j/k; out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return out+[Q[-1]]
axw=Vector((0,.60,-.72)).normalized(); WH=Vector((0,.120,.515))
for s in 'LR':
    for fi,Q in enumerate(I['fingers'][s]):
        th=fi==0; Q=[Vector(q) for q in Q]; Q[0]=Q[0]+(Q[1]-Q[0])*(.45 if th else -.10); C_=spline(Q); d=[0]; [d.append(d[-1]+(C_[i]-C_[i-1]).length) for i in range(1,len(C_))]; Ln=d[-1]; w0=(.0128,.0112,.0116,.0110,.0098)[fi]
        mid=sum(Q,Vector())/4; rr=(mid-WH)-axw*(mid-WH).dot(axw); side=rr.cross(axw).normalized(); rings=[]; kn=[7,14]
        for i,c in enumerate(C_):
            T=(C_[min(i+1,len(C_)-1)]-C_[max(i-1,0)]).normalized(); sd=(side-T*side.dot(T)).normalized() if not th else T.cross(axw).normalized(); up=T.cross(sd)
            if up.dot(c-(WH+rr.normalized()*.165))<0: up=-up      # away from the rim: the back of the finger
            t=d[i]/Ln; w=w0*(1-.10*t); bump=sum(math.exp(-((i-k)/1.1)**2) for k in kn); tipf=max(0,(t-.90)/.10); w*=math.sqrt(max(0,1-(tipf*.86)**2)) if tipf else 1; h=w*.95
            ring=[]
            for j in range(16):
                a=2*pi*j/16; ca,sa=math.cos(a),math.sin(a); e=.72; x=w*math.copysign(abs(ca)**e,ca); y=h*math.copysign(abs(sa)**e,sa)
                if sa>.2: y*=1+.10*bump+.05*math.sin(min(1,(i%7)/6)*pi)
                if sa<-.2: y*=1-.16*bump
                if j in(0,8): x*=1.10
                ring.append(c+sd*x+up*y)
            rings.append(ring)
        L.append(part('finger',rings,'glove','hand_'+s))
# the high model for the bake
sb=cl.modifiers.new('s','SUBSURF'); sb.levels=sb.render_levels=1
highs=[cl]
for o in L:
    h=o.copy(); h.data=o.data.copy(); sc.collection.objects.link(h); s=h.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=2; highs.append(h)
    s=o.modifiers.new('s','SUBSURF'); s.levels=1
    m2=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear()
    if o.name.startswith(('brace','cuff')) and 0: o.data=m2
bpy.ops.object.select_all(action='DESELECT')
for o in[out]+L: o.select_set(True)
bpy.context.view_layer.objects.active=out; bpy.ops.object.join(); me=out.data; print('joined',len(me.vertices),[g.name for g in out.vertex_groups])
# unwrap on the standing body, so that folds do not matter
pose=np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co',pose); tp=np.zeros_like(pose); me.attributes['tp'].data.foreach_get('vector',tp); me.vertices.foreach_set('co',tp); me.update()
while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
me.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.2,island_margin=.002); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
me=out.data; uv=me.uv_layers[0].data; T=tp.reshape(-1,3)
par=list(range(len(me.polygons)))
def find(a):
    while par[a]!=a: par[a]=par[par[a]]; a=par[a]
    return a
key={}
for p in me.polygons:
    for li in p.loop_indices:
        u=uv[li].uv; k=(me.loops[li].vertex_index,round(u.x*4e4),round(u.y*4e4))
        if k in key: par[find(p.index)]=find(key[k])
        else: key[k]=p.index
isl={}
for p in me.polygons: isl.setdefault(find(p.index),[]).append(p)
for ps in isl.values():
    c=sum((T[i] for p in ps for i in p.vertices),np.zeros(3))/sum(len(p.vertices) for p in ps); mi=ps[0].material_index
    k={0:1.0,1:2.1,2:.75,3:1.0,4:1.9,5:.5}[mi]
    if mi==0:
        if abs(c[0])>.25 and c[2]>.1: k=1.35
        elif c[1]<-.02 and c[2]<.3: k=.6       # sat on
        elif c[2]<-.3: k=.8
    for p in ps:
        for li in p.loop_indices: uv[li].uv=uv[li].uv*k
print('islands',len(isl)); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True,margin=.0025,shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
me=out.data; uv=me.uv_layers[0].data; me.vertices.foreach_set('co',pose); me.update(); me.calc_loop_triangles(); print('uv max',max(q.uv.x for q in uv),max(q.uv.y for q in uv)); print('tris',len(me.loop_triangles),round(time.time()-T0),'s')
# what the painter needs to know about every triangle
tri=me.loop_triangles; UV=np.array([[uv[l].uv[:] for l in t.loops] for t in tri]); P3=np.array([[pose[3*v:3*v+3] for v in t.vertices] for t in tri]); T3=np.array([[T[v] for v in t.vertices] for t in tri]); MI=np.array([t.material_index for t in tri])
np.savez(OUT+'/tris.npz',uv=UV,p=P3,t=T3,m=MI)
# bake: folds as a normal map, and the shade in them
for o in sc.objects: o.hide_render=o not in highs+[out]
sc.render.engine='CYCLES'; sc.cycles.samples=1; sc.render.bake.use_selected_to_active=True; sc.render.bake.cage_extrusion=.012; sc.render.bake.max_ray_distance=.03; sc.render.bake.margin=6
def img(n,cs,S=2048):
    i=bpy.data.images.new(n,S,S,float_buffer=False); i.colorspace_settings.name='Non-Color'
    for m in me.materials:
        m.use_nodes=True; nd=m.node_tree.nodes.new('ShaderNodeTexImage'); nd.image=i; m.node_tree.nodes.active=nd
    return i
def bake(kind,n):
    i=img(n,0,1024 if kind=='AO' else 2048); bpy.ops.object.select_all(action='DESELECT')
    for h in highs: h.select_set(True)
    out.select_set(True); bpy.context.view_layer.objects.active=out; bpy.ops.object.bake(type=kind); i.filepath_raw=f'{OUT}/{n}.png'; i.file_format='PNG'; i.save(); print(kind,round(time.time()-T0),'s')
bake('NORMAL','b_nrm')
sc.cycles.samples=12; w=bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=.25; bake('AO','b_ao')
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/driver_low.blend'); print('done',round(time.time()-T0))
