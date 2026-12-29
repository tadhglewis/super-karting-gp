# The signal beside each pit box and the parts of the lift. python3 tools/blender/box_light.py ; then godot --headless -s tools/bake_signal.gd
# Z up, the front looks to -Y. Vertex colour: what it is made of (r = kind / 16), shade (g)
import bpy,bmesh,math,struct,os,numpy as np
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
pi=math.pi; bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; B=[]
STEEL,BLACK,PAINT,RUBBER,RED,GREEN,PLATE,CABLE,WHITE,YELLOW=range(10)
def add(v,f,k,uv=None):
    me=bpy.data.meshes.new('m'); me.from_pydata([tuple(q) for q in v],[],f); o=bpy.data.objects.new('m',me); sc.collection.objects.link(o); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); o['kind']=k; B.append(o); return o
def bevel(o,w,s=2,a=.6):
    m=o.modifiers.new('b','BEVEL'); m.width=w; m.segments=s; m.limit_method='ANGLE'; m.angle_limit=a; me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data=me; return o
def box(c,s,k,b=.003,top=1.,seg=2):
    v=[Vector((x*s[0]/2*(top if z>0 else 1),y*s[1]/2*(top if z>0 else 1),z*s[2]/2))+Vector(c) for x in(-1,1) for y in(-1,1) for z in(-1,1)]; o=add(v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],k); return bevel(o,b,seg) if b else o
def lathe(P,c,ax,k,n=24,cap=True,arc=2*pi):
    ax=Vector(ax).normalized(); u=ax.cross(Vector((0,0,1)) if abs(ax.z)<.9 else Vector((1,0,0))).normalized(); w=ax.cross(u); full=arc>6.28; m=n if full else n+1
    v=[Vector(c)+ax*h+(u*math.cos(i*arc/n+(0 if full else -arc/2-pi/2))+w*math.sin(i*arc/n+(0 if full else -arc/2-pi/2)))*r for h,r in P for i in range(m)]; f=[(j*m+i,j*m+(i+1)%m,(j+1)*m+(i+1)%m,(j+1)*m+i) for j in range(len(P)-1) for i in range(n)]
    if cap and full: f+=[tuple(range(m)),tuple((len(P)-1)*m+i for i in range(m))]
    return add(v,f,k)
def tube(P,r,k,n=8):
    P=[Vector(p) for p in P]; v=[];f=[]; s=None
    for i,p in enumerate(P):
        t=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); s=(s-t*s.dot(t)).normalized() if s else t.orthogonal().normalized(); w=t.cross(s); v+=[p+(s*math.cos(a*2*pi/n)+w*math.sin(a*2*pi/n))*r for a in range(n)]
    for i in range(len(P)-1): f+=[(i*n+a,i*n+(a+1)%n,(i+1)*n+(a+1)%n,(i+1)*n+a) for a in range(n)]
    return add(v,f,k)
def bolt(c,ax,r=.007): ax=Vector(ax); lathe([(0,r*1.7),(.0015,r*1.7)],c,ax,STEEL,12); lathe([(.0015,r),(.007,r),(.0085,r*.8)],c,ax,STEEL,6)
# --- the foot: a block of moulded rubber as under road signs, with a grip at each end
box((0,0,.050),(.66,.36,.100),RUBBER,.016,.90,3)
for x in(-.245,.245): box((x,0,.101),(.055,.20,.012),BLACK,.004)
for x in(-.13,.13):
    for y in(-1,1): box((x,y*.1665,.052),(.13,.004,.045),WHITE,.001).rotation_euler=(0,0,0)
box((0,0,.106),(.15,.15,.014),STEEL,.003); lathe([(0,.042),(.055,.042),(.058,.040),(.058,.031)],(0,0,.112),(0,0,1),STEEL,24)
for x in(-.055,.055):
    for y in(-.055,.055): bolt((x,y,.113),(0,0,1))
bolt((0,-.042,.145),(0,-1,0),.006)
# --- the pole
lathe([(.10,.030),(1.93,.030),(1.935,.031),(1.945,.031),(1.952,.024)],(0,0,0),(0,0,1),STEEL,24)
# --- the light: a housing with two lenses under hoods, a lid at the back and brackets round the pole
H=1.16; box((0,-.105,H),(.25,.115,.50),BLACK,.022,1.,3); box((0,-.164,H),(.225,.010,.475),BLACK,.004)
for z,k in((H+.118,RED),(H-.118,GREEN)):
    lathe([(0,.098),(.012,.098),(.016,.092),(.016,.084)],(0,-.166,z),(0,-1,0),BLACK,36,False)
    lathe([(.004,.086),(.012,.070),(.017,.045),(.019,.0)],(0,-.166,z),(0,-1,0),k,32,False)
    a=1.62*pi; o=lathe([(.006,.097),(.150,.101),(.150,.098),(.010,.094)],(0,-.166,z),(0,-1,0),BLACK,40,False,a)
    for v in o.data.vertices:      # Cut at a slant, longest at the top
        up=(v.co.z-z)/.1; v.co.y=-.166+(v.co.y+.166)*(.62+.38*up)
for z in(H+.19,H-.19):
    box((0,-.020,z),(.105,.055,.032),STEEL,.004); lathe([(-.016,.0305),(-.016,.035),(.016,.035),(.016,.0305)],(0,0,z),(0,0,1),STEEL,24,False); box((0,.038,z),(.050,.010,.032),STEEL,.002); bolt((0,.043,z),(0,1,0),.006)
box((0,-.046,H),(.20,.006,.42),BLACK,.002)
# --- the cable out of its bottom, round the pole and down into the foot
P=[(.055,-.10,H-.25),(.057,-.10,H-.275),(.060,-.085,H-.315),(.052,-.052,H-.36)]
for i in range(41): t=i/40; a=-.75+t*1.6; P.append((math.cos(a)*.036,math.sin(a)*.036,H-.40-t*(H-.40-.19)))
P+=[(.035,.045,.165),(.045,.080,.135),(.050,.115,.112),(.055,.150,.104),(.06,.172,.090),(.06,.19,.05),(.06,.21,.012),(.06,.40,.008)]
tube(P,.0065,CABLE,8); lathe([(0,.014),(.018,.014),(.022,.009)],(.055,-.10,H-.25),(0,0,-1),BLACK,14)
for z in(.74,.42): lathe([(-.006,.0315),(-.006,.0445),(.006,.0445),(.006,.0315)],(0,0,z),(0,0,1),BLACK,18,False)
# --- the plate with the number: folded sheet on two brackets, painted on both sides
Z=1.71; box((0,-.044,Z),(.40,.022,.40),PAINT,.010,1.,3); box((0,-.0558,Z),(.368,.0012,.368),PLATE,0); box((0,-.0322,Z),(.368,.0012,.368),PLATE,0)
for z in(Z-.11,Z+.11): box((0,-.028,z),(.09,.012,.026),STEEL,.002); lathe([(-.013,.0305),(-.013,.035),(.013,.035),(.013,.0305)],(0,0,z),(0,0,1),STEEL,24,False); bolt((0,.034,z),(0,1,0),.006)
for x in(-.17,.17):
    for z in(-.17,.17): bolt((x,-.055,Z+z),(0,-1,0),.0045)
SIGNAL=B; B=[]
# --- the lift: a frame let into the ground, a plate, and one arm of its scissors. Long side along Y
for x in(-.262,.262): box((x,0,.004),(.050,1.12,.012),YELLOW,.003)
for y in(-.535,.535): box((0,y,.004),(.47,.050,.012),YELLOW,.003)
box((0,0,-.002),(.48,1.03,.006),BLACK,0); FRAME=B; B=[]
box((0,0,-.012),(.44,.96,.024),STEEL,.004)
for x in(-.16,.16): box((x,0,.008),(.085,.80,.018),RUBBER,.005)
for x in(-.2,.2): box((x,0,-.036),(.030,.90,.026),STEEL,.003)
BED=B; B=[]
box((0,0,0),(.022,.88,.042),PAINT,.006)
for y in(-.415,0,.415): lathe([(-.022,.017),(-.022,.017),(-.018,.019),(.018,.019),(.022,.017)],(0,y,0),(1,0,0),STEEL,16)
ARM=B
def pack(L,occlude):
    dg=bpy.context.evaluated_depsgraph_get(); V=[];tr=[];off=0; bv=[]; bf=[]
    for o in L:
        me=o.data; me.calc_loop_triangles(); base=len(bv); bv+=[v.co.copy() for v in me.vertices]; bf+=[tuple(base+i for i in t.vertices) for t in me.loop_triangles]
    T=BVHTree.FromPolygons(bv,bf); rng=np.random.default_rng(1); D=rng.normal(size=(40,3)); D/=np.linalg.norm(D,axis=1)[:,None]
    for o in L:
        me=o.data
        for p in me.polygons: p.use_smooth=True
        me.set_sharp_from_angle(angle=.62); me.calc_loop_triangles(); nn=me.corner_normals
        for t in me.loop_triangles:
            for l in t.loops:
                c=me.vertices[me.loops[l].vertex_index].co; n=Vector(nn[l].vector); hit=0
                if occlude:
                    for d in D:
                        d=Vector(d); d=d if d.dot(n)>0 else -d
                        if (T.ray_cast(c+n*.002+d*.001,d,.35)[0] is not None): hit+=1
                shade=1-.75*hit/len(D); up=1. if True else 0
                V.append((c.x,c.z,-c.y,n.x,n.z,-n.y,c.x*(-1 if n.y>0 else 1),c.z,o['kind']/16,shade))
    return np.array(V,'<f4')
D=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
with open(D+'/art/out/signal.bin','wb') as f:
    for n,L in(('signal',SIGNAL),('frame',FRAME),('bed',BED),('arm',ARM)): V=pack(L,True); f.write(struct.pack('<I',len(V))); f.write(V.tobytes()); print(n,len(V)//3,'triangles')
