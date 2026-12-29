"""Real trees for close by, from the Poly Haven models (CC0): a light trunk with its main branches, and sprays of leaves on cards.
Run: python3 tools/blender/trees.py art/src <cache> <name>     One tree at a time; tools/trees.py puts them together."""
import sys,json,math,os,numpy as np,bpy
from scipy.cluster.vq import kmeans2
from scipy.spatial import cKDTree
SRC,OUT,NAME=sys.argv[-3:]
# file, mesh, leaves, solid materials with their picture, clusters, how big a spray in the picture is
T=dict(pine_a=('pine_tree_01',0,'pine_tree_01_twig',{'pine_tree_01_trunk_a':'trunk_a','pine_tree_01_bark':'bark'},420),
 pine_b=('pine_tree_01',1,'pine_tree_01_twig',{'pine_tree_01_trunk_b':'trunk_b','pine_tree_01_bark':'bark'},360),
 jacaranda=('jacaranda_tree',0,'jacaranda_tree_leaves',{'jacaranda_tree_trunk':'trunk','jacaranda_tree_branches':'branches'},1100),
 island=('island_tree_01',0,'island_tree_01_leaves',{'island_tree_01':'','island_tree_01_branches':'branches'},460),
 small=('tree_small_02',0,'tree_small_02_leaves',{'tree_small_02_trunk':'','tree_small_02_branches':'branch'},480))
f,mi,leaf,solid,K=T[NAME]; g=json.load(open(f'{SRC}/{f}/{f}.gltf')); B=np.memmap(f'{SRC}/{f}/{f}.bin',mode='r'); R=np.random.default_rng(5)
def acc(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; t={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0); assert v.get('byteStride',0) in (0,n*np.dtype(t).itemsize); return np.frombuffer(B[o:o+a['count']*n*np.dtype(t).itemsize].tobytes(),t).reshape(-1,n)
P={g['materials'][p['material']]['name']:p for p in g['meshes'][mi]['primitives']}
def part(name): p=P[name]; return acc(p['attributes']['POSITION']),acc(p['attributes']['TEXCOORD_0']),acc(p['indices']).reshape(-1,3).astype(int)
def pic(name,what):
    m=[m for m in g['materials'] if m['name']==name][0]; return f"{SRC}/{f}/"+g['images'][g['textures'][m['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]['uri']
def mesh(v,u,t,name='m'):
    use,inv=np.unique(t,return_inverse=True); inv=inv.reshape(-1,3); me=bpy.data.meshes.new(name); me.vertices.add(len(use)); me.vertices.foreach_set('co',v[use].astype('f4').ravel()); me.loops.add(inv.size); me.loops.foreach_set('vertex_index',inv.ravel().astype('i4')); me.polygons.add(len(inv)); me.polygons.foreach_set('loop_start',np.arange(0,inv.size,3,dtype='i4'))
    l=me.uv_layers.new(); uv=u[use][inv.ravel()].copy(); uv[:,1]=1-uv[:,1]; l.data.foreach_set('uv',uv.astype('f4').ravel()); me.update(); me.validate(); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); return o
bpy.ops.wm.read_factory_settings(use_empty=True); res={}
lv,lu,lt=part(leaf); cen=lv[lt].mean(1)
# --- wood: the biggest pieces, welded and thinned
for k,(name,_) in enumerate(solid.items()):
    v,u,t=part(name); q=np.round(v/2e-4).astype(int); _,w=np.unique(q,axis=0,return_inverse=True); w=w.ravel()
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    n=w.max()+1; _,lab=connected_components(coo_matrix((np.ones(len(t)*2),(np.r_[w[t[:,0]],w[t[:,1]]],np.r_[w[t[:,1]],w[t[:,2]]])),(n,n))); tl=lab[w[t[:,0]]]
    a=v[t]; ar=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1); area=np.bincount(tl,ar); lo=np.full((len(area),3),9e9); hi=-lo; np.minimum.at(lo,tl,a.min(1)); np.maximum.at(hi,tl,a.max(1)); thick=area/np.linalg.norm(hi-lo,axis=1)
    order=np.argsort(-thick*np.linalg.norm(hi-lo,axis=1)); keep=order[:1 if k==0 and len(order)<4 else (22 if NAME=='jacaranda' else 260)]; print(NAME,name,len(t),'pieces',len(area)); t=t[np.isin(tl,keep)]
    o=mesh(v,u,t); goal=2200 if k==0 else 3200; bpy.context.view_layer.objects.active=o; bpy.context.view_layer.update()
    m=o.modifiers.new('w','WELD'); m.merge_threshold=.004 if NAME=='jacaranda' else .0004; m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1,goal/len(t)); m.use_collapse_triangulate=True
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); L=len(e.loops); co=np.empty(len(e.vertices)*3,'f4'); e.vertices.foreach_get('co',co); co=co.reshape(-1,3); vi=np.empty(L,'i4'); e.loops.foreach_get('vertex_index',vi); uv=np.empty(L*2,'f4'); e.uv_layers[0].data.foreach_get('uv',uv); no=np.empty(len(e.vertices)*3,'f4'); e.vertices.foreach_get('normal',no); lt_=np.empty(len(e.loop_triangles)*3,'i4'); e.loop_triangles.foreach_get('loops',lt_)
    res[f'w{k}_v']=co[vi]; res[f'w{k}_n']=no.reshape(-1,3)[vi]; uv=uv.reshape(-1,2); uv[:,1]=1-uv[:,1]; res[f'w{k}_u']=uv; res[f'w{k}_t']=lt_.reshape(-1,3); res[f'w{k}_pic']=pic(name,0); print('  kept',len(lt_)//3); bpy.data.objects.remove(o)
# --- leaves: groups, each to be shown by crossed cards
s=cen[R.choice(len(cen),min(60000,len(cen)),False)]; c,lab=kmeans2(s,K,minit='++',seed=3,iter=12); out=[]
for i in range(K):
    q=s[lab==i]
    if len(q)<12: continue
    m=q.mean(0); w,E=np.linalg.eigh(np.cov((q-m).T)); out.append(np.r_[m,E[:,2]*math.sqrt(w[2]),E[:,1]*math.sqrt(w[1]),E[:,0]*math.sqrt(max(w[0],1e-6)),len(q)])
C=np.array(out); res['c']=C; res['leaves']=s
# --- pictures of four real sprays, seen flat on, with the twigs they hang on
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=24; sc.cycles.use_denoising=False; sc.render.resolution_x=sc.render.resolution_y=512; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'; sc.cycles.transparent_max_bounces=64; sc.cycles.max_bounces=2
W=bpy.data.worlds.new('w'); W.use_nodes=True; W.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); sc.world=W
def mat(p,alpha):
    m=bpy.data.materials.new('m'); m.use_nodes=True; N=m.node_tree.nodes; L=m.node_tree.links; b=N['Principled BSDF']; im=N.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(os.path.abspath(p)); L.new(im.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=1; b.inputs['Specular IOR Level'].default_value=0
    if alpha:      # the pictures have no alpha: outside a leaf they are black
        q=N.new('ShaderNodeSeparateColor'); q.mode='HSV'; r=N.new('ShaderNodeMapRange'); r.inputs[1].default_value=.012; r.inputs[2].default_value=.03; L.new(im.outputs[0],q.inputs[0]); L.new(q.outputs[2],r.inputs[0]); L.new(r.outputs[0],b.inputs['Alpha'])
    return m
lp=pic(leaf,0); print('leaf',lp,g['materials'][P[leaf]['material']].get('alphaMode')); ML=mat(lp,True); wood=list(solid)[1]; bv,bu,bt=part(wood); MB=mat(pic(wood,0),False); bc=bv[bt].mean(1)
size=np.median(np.linalg.norm(C[:,3:6],axis=1))*2.3; flat=np.linalg.norm(C[:,9:12],axis=1)/np.linalg.norm(C[:,3:6],axis=1); pick=np.argsort(flat*1.0-.004*C[:,12]/C[:,12].mean())[[2,9,17,30]]; res['size']=size
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=size*2; co_=bpy.data.objects.new('c',cam); bpy.context.collection.objects.link(co_); sc.camera=co_
from mathutils import Matrix
for j,i in enumerate(pick):
    m=C[i,:3]; X,Y,Z=[C[i,a:a+3]/np.linalg.norm(C[i,a:a+3]) for a in (3,6,9)]; ax=np.array([0,1.,0]); 
    if X@(m-lv.mean(0))<0: X=-X
    Z=np.cross(X,Y)
    def near(q): d=q-m; return ((d@X/size/.93)**2+(d@Y/size/.93)**2<1)&(abs(d@Z)<size*.55)
    a=mesh(lv,lu,lt[near(cen)]); a.data.materials.append(ML); b=mesh(bv,bu,bt[near(bc)]); b.data.materials.append(MB)
    co_.matrix_world=Matrix([[*r,p] for r,p in zip(np.stack([X,Y,Z],1),m+Z*size*2)]+[[0,0,0,1]]); sc.render.filepath=f'{OUT}/{NAME}_{j}.png'; bpy.ops.render.render(write_still=True); bpy.data.objects.remove(a); bpy.data.objects.remove(b)
np.savez(f'{OUT}/{NAME}.npz',**res); print(NAME,'clusters',len(C),'size',size,'flat',flat.mean())
