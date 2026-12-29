# Full face helmet with a mirror visor, our own shape. python3 helmet.py outdir: writes helmet.npz-like json for the bake in Godot (through glb)
import bpy,bmesh,math,sys,json,numpy as np
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; pi=math.pi
I=json.load(open('/root/kart/art/driver.json')); C=Vector((0,I['eye'][1]-.062,I['eye'][2]-.030))
Z=[-.150,-.142,-.125,-.10,-.07,-.04,0,.04,.07,.095,.112,.124,.1305,.132]; A=[.090,.101,.110,.119,.1255,.128,.128,.123,.112,.095,.076,.052,.024,.001]; F=[.112,.128,.150,.161,.157,.150,.146,.137,.121,.098,.074,.047,.018,-.008]; B=[.088,.100,.114,.128,.139,.147,.152,.149,.139,.121,.101,.075,.040,.010]
def ip(z,t):   # smooth between the rows
    z=max(Z[0],min(Z[-1],z)); i=max(j for j in range(len(Z)-1) if Z[j]<=z); u=(z-Z[i])/(Z[i+1]-Z[i]); a,b=t[i],t[i+1]; m0=(t[i+1]-t[max(i-1,0)])/(Z[i+1]-Z[max(i-1,0)]); m1=(t[min(i+2,len(Z)-1)]-t[i])/(Z[min(i+2,len(Z)-1)]-Z[i]); h=Z[i+1]-Z[i]
    return (2*u**3-3*u*u+1)*a+(u**3-2*u*u+u)*m0*h+(3*u*u-2*u**3)*b+(u**3-u*u)*m1*h
def pt(th,z,o=0):   # th 0 at the front, positive to the right
    s,c=math.sin(th),math.cos(th); a=ip(z,A); f=ip(z,F) if c>0 else ip(z,B); e=2.25 if c>0 else 2.05; r=(abs(s/a)**e+abs(c/f)**e)**(-1/e); q=Vector((s*r,c*r,z))
    if o:
        d=1e-3; k=pt(th+d,z)-pt(th-d,z); m=pt(th,min(z+d,.1319))-pt(th,z-d); n=k.cross(m); n=n.normalized() if n.length>1e-12 else Vector((0,0,1)); n=n if n.dot(q)>0 else -n; q+=n*o
    return q
OB=[]
def mesh(name,v,f,mat,uvs):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(q) for q in v],[],f); u=me.uv_layers.new(name='UVMap')
    for l in me.loops: u.data[l.index].uv=uvs(l.vertex_index) if not isinstance(uvs,list) else uvs[l.vertex_index]
    m=bpy.data.materials.get(mat) or bpy.data.materials.new(mat); me.materials.append(m)
    for p in me.polygons: p.use_smooth=True
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); OB.append(o); return o
def grid(name,ths,zs,off,mat,wrap=False,flip=False):   # off(th index, z index)
    nu,nv=len(ths),len(zs); v=[pt(t,z if not callable(z) else z(t),off(i,j) if callable(off) else off) for j,z in enumerate(zs) for i,t in enumerate(ths)]; uvs=[(ths[i]/(2*pi)+.5,((zs[j] if not callable(zs[j]) else zs[j](ths[i]))+.150)/.282) for j in range(nv) for i in range(nu)]
    return mesh(name,v,[(j*nu+i,j*nu+i+1,(j+1)*nu+i+1,(j+1)*nu+i) for j in range(nv-1) for i in range(nu-1)],mat,uvs)
def ss(a,b,x): t=max(0,min(1,(x-a)/(b-a))); return t*t*(3-2*t)
top=lambda t:.054-.012*ss(.6,1.62,abs(t)); bot=lambda t:-.040+.018*ss(.5,1.62,abs(t))
N=60; ths=[-pi+2*pi*i/N for i in range(N+1)]; zs=[-.150+.2819*(j/36) for j in range(37)]
def shell(i,j):
    t,z=ths[i],zs[j]; a=abs(t); o=0
    inside=min(ss(-.004,.004,z-bot(t)),ss(-.004,.004,top(t)-z),ss(1.70,1.58,a)); o-=.012*inside                        # eye port
    o+=.0035*ss(.010,.0,abs(z-(top(t)+.014)))*ss(1.3,.9,a)                                                              # brow
    o+=.004*ss(.012,.004,abs(z+.098))*ss(.55,.35,a)-.006*ss(.006,.002,abs(z+.098))*ss(.45,.40,a)*ss(.03,.06,a)          # chin vents
    o-=.0035*ss(-.118,-.126,z)*ss(-.150,-.146,z)*0
    o+=.010*ss(2.35,2.75,a)*ss(.050,.085,z)*ss(.112,.092,z)                                                              # lip at the back
    for x in(.33,): o-=.005*ss(.05,.02,abs(a-x))*ss(.012,.006,abs(z-.092))                                               # vents in the forehead
    return o
grid('shell',ths,zs,shell,'helmet')
# the visor: a thin shell of its own, a little proud, with a rubber edge
vt=[-1.60+3.2*i/40 for i in range(41)]; vz=[(lambda k:(lambda t:bot(t)-.003+(top(t)-bot(t)+.006)*k))(k) for k in(0,.03,.12,.25,.4,.55,.7,.82,.92,.97,1)]
def vo(i,j):
    e=min(i,40-i)/3; k=min(j,10-j); return .0045 if k>0 and e>.4 else .0005
grid('visor',vt,vz,vo,'visor')
def tube(name,P,r,mat,seg=8):
    v=[];f=[];n=len(P)
    for i,p in enumerate(P):
        T=(P[(i+1)%n]-P[i-1]).normalized(); s=T.cross(p.normalized()).normalized(); u=T.cross(s); v+=[p+(s*math.cos(2*pi*j/seg)+u*math.sin(2*pi*j/seg))*r for j in range(seg)]
    f=[(i*seg+j,i*seg+(j+1)%seg,((i+1)%n)*seg+(j+1)%seg,((i+1)%n)*seg+j) for i in range(n) for j in range(seg)]; return mesh(name,v,f,mat,lambda i:(0,0))
edge=[pt(t,bot(t)-.004,.002) for t in vt]+[pt(1.63,bot(1.6)+(top(1.6)-bot(1.6))*k,.002) for k in(.2,.5,.8)]+[pt(t,top(t)+.004,.002) for t in vt[::-1]]+[pt(-1.63,bot(1.6)+(top(1.6)-bot(1.6))*k,.002) for k in(.8,.5,.2)]
tube('seal',edge,.0024,'trim',6); tube('rim',[pt(-pi+2*pi*i/48,-.149,-.001) for i in range(48)],.0065,'trim',8)
inner=[pt(-pi+2*pi*i/36,-.146,-.012) for i in range(36)]; mesh('lining',inner+[q*.72+Vector((0,0,.004)) for q in inner],[(i,(i+1)%36,36+(i+1)%36,36+i) for i in range(36)],'trim',lambda i:(0,0))
def disc(c,n,r,h,mat,seg=18):
    a=n.cross(Vector((0,0,1))).normalized(); b=n.cross(a); prof=[(-.004,r),(h*.7,r),(h,r*.85),(h,r*.35),(h*.75,r*.30),(h*.75,0.0001)]; v=[c+n*d+(a*math.cos(2*pi*j/seg)+b*math.sin(2*pi*j/seg))*q for d,q in prof for j in range(seg)]
    mesh('disc',v,[(i*seg+j,i*seg+(j+1)%seg,(i+1)*seg+(j+1)%seg,(i+1)*seg+j) for i in range(5) for j in range(seg)],mat,lambda i:(0,0))
for s in(-1,1):
    c=pt(s*1.50,.012,.0045); disc(c,Vector((s,.08,0)).normalized(),.0165,.0055,'trim')
    c=pt(s*1.36,.0,.0048); disc(c,Vector((s*.98,.2,0)).normalized(),.005,.0035,'post',10)        # posts that hold the tear-offs
tab=[pt(.98+.02*k,z,.0065+.004*k) for z in(-.012,.002) for k in range(6)]; mesh('tab',tab,[(i,i+1,7+i,6+i) for i in range(5)],'post',lambda i:(0,0))
for o in OB:
    for v in o.data.vertices: v.co=v.co+C-Vector(I['head'])
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if o.name in('shell','visor','lining'):
        # open sheets: turn them outward
        c0=C-Vector(I['head']); q=sum((f.normal.dot(f.calc_center_median()-c0)*f.calc_area() for f in bm.faces)); 
        if q<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    bm.to_mesh(o.data); bm.free()
bpy.ops.object.select_all(action='DESELECT')
for o in OB: o.select_set(True)
bpy.context.view_layer.objects.active=OB[0]; bpy.ops.object.join(); o=bpy.context.object; o.name='helmet'; o.data.calc_loop_triangles(); print('helmet tris',len(o.data.loop_triangles),[m.name for m in o.data.materials])
o.location=I['head']; bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1]+'/helmet.blend')
