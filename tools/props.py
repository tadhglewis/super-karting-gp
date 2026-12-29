# props.py : puts the scanned things from Poly Haven (CC0, fetched with tools/polyhaven.py into art/src/props) in one sheet.
# Writes godot/art/props.png (colour), props_n.png (bumps in red and green, roughness in blue) and art/out/props.bin for tools/bake_props.gd
import json,os,struct,numpy as np
from PIL import Image
D=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); C=5; S=408; W=2048
# name, most triangles, colour change
LIST=[('covered_car',6000),('Barrel_01',1200),('barrel_03',1200),('plastic_jerrycan',900),('metal_jerrycan_green',900),('cardboard_box_01',400),('concrete_road_barrier_02',900),('metal_tool_chest',1800),('tool_cart',5000),('plastic_monobloc_chair_01',1600),('metal_trash_can',1500),('old_tyre',1200),('portable_generator',14000),('korean_fire_extinguisher_01',1200),('wooden_picnic_table',1600),('propane_tank',1100),('trashbag',900),('folding_wooden_stool',900),('plastic_crate_01',2000),('metal_toolbox',1300),('exterior_aircon_unit',2000),('utility_box_01',1100),('painted_wooden_bench',630)]
TY={5123:'<u2',5125:'<u4',5126:'<f4',5121:'u1'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
col=np.zeros((W,W,3),'u1'); nor=np.zeros((W,W,3),'u1'); nor[...]=(128,128,200); slot=0; out=[]
for name,most in LIST:
    p=f'{D}/art/src/props/{name}/'; g=json.load(open(p+name+'.gltf')); B=[open(p+b['uri'],'rb').read() for b in g['buffers']]
    def acc(i):
        a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; n=NC[a['type']]; t=np.dtype(TY[a['componentType']]); o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',t.itemsize*n)
        r=np.lib.stride_tricks.as_strided(np.frombuffer(B[v['buffer']],'u1',offset=o,count=st*(a['count']-1)+t.itemsize*n),(a['count'],t.itemsize*n),(st,1)); return np.frombuffer(r.tobytes(),t).reshape(a['count'],n)
    def mat(n):
        if 'matrix' in n: return np.array(n['matrix'],float).reshape(4,4).T
        M=np.eye(4); x,y,z,w=n.get('rotation',(0,0,0,1)); s=n.get('scale',(1,1,1))
        M[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])*np.array(s); M[:3,3]=n.get('translation',(0,0,0)); return M
    V=[];I=[];base=0;mine={}
    def walk(i,M):
        global slot,base
        n=g['nodes'][i]; M=M@mat(n)
        if 'mesh' in n:
            for q in g['meshes'][n['mesh']]['primitives']:
                m=g['materials'][q['material']]
                if 'rust' in m['name'] or m.get('alphaMode')=='BLEND': continue
                key=m['pbrMetallicRoughness']['baseColorTexture']['index']
                if key not in mine:
                    x,y=slot%C*S,slot//C*S; img=lambda t:Image.open(p+g['images'][g['textures'][t]['source']]['uri']).convert('RGB').resize((S,S),Image.LANCZOS)
                    pr=m['pbrMetallicRoughness']; arm=np.array(img(pr['metallicRoughnessTexture']['index'])).astype('f4') if 'metallicRoughnessTexture' in pr else None
                    col[y:y+S,x:x+S]=np.array(img(key))*((.35+.65*arm[...,:1]/255) if arm is not None and 'occlusionTexture' in m else 1); nn=np.array(img(m['normalTexture']['index'])); rr=arm[...,1] if arm is not None else 180
                    nn[...,2]=rr; nor[y:y+S,x:x+S]=nn; mine[key]=slot; slot+=1
                k=mine[key]; a=q['attributes']; v=acc(a['POSITION']); no=acc(a['NORMAL']); uv=acc(a['TEXCOORD_0']); uv=np.where((uv<0)|(uv>1),uv%1,uv)
                v=v@M[:3,:3].T+M[:3,3]; no=no@np.linalg.inv(M[:3,:3]); no/=np.linalg.norm(no,axis=1)[:,None]+1e-9
                uv=(uv*(S-3)+1.5+np.array([k%C*S,k//C*S]))/W; ix=acc(q['indices'])[:,0].astype('i4'); V.append(np.hstack([v,no,uv]).astype('<f4')); I.append(ix+base); base+=len(v)
    base=0
    for i in g['scenes'][g.get('scene',0)]['nodes']: walk(i,np.eye(4))
    V=np.vstack(V); I=np.concatenate(I); lo,hi=V[:,:3].min(0),V[:,:3].max(0); V[:,0]-=(lo[0]+hi[0])/2; V[:,2]-=(lo[2]+hi[2])/2; V[:,1]-=lo[1]; out.append((most,V,I)); print(name,len(I)//3,np.round(hi-lo,2),'slots',slot)
Image.fromarray(col).save(D+'/godot/art/props.png'); Image.fromarray(nor).save(D+'/godot/art/props_n.png')
with open(D+'/art/out/props.bin','wb') as f:
    f.write(struct.pack('<I',len(out)))
    for most,V,I in out: f.write(struct.pack('<III',most,len(V),len(I))); f.write(V.tobytes()); f.write(I.astype('<i4').tobytes())
