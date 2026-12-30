"""Shapes for landmarks: walls with real openings, arches, columns, mouldings, balustrades, domes, clocks, letters. All of it goes into the same mesh as the houses with real shapes (tools/homes.py), for shaders/home.gdshader.
A Pen draws on one wall: x along it, y up, z out of it. `Kit.fine` holds what is too small to see from far away."""
import numpy as np, shapely
from shapely.geometry import Polygon
from homes import Pen,KIND,tint
A=np.array
def put(k,P,col,kind,uv,n,sh=1.,own=0.):
    """A triangle: three points as (east, height, north), seen from the side n points to."""
    P=A(P,float); n=A(n,float); q=k.k; f=-np.cross(P[1]-P[0],P[2]-P[0])
    if f@(n if n.ndim==1 else n.mean(0))<0: P=P[[0,2,1]]; uv=[uv[0],uv[2],uv[1]]; n=n if n.ndim==1 else n[[0,2,1]]
    N=n if n.ndim==2 else [n/(np.linalg.norm(n)+1e-9)]*3; k.v+=list(P); k.n+=list(N); t=P[1]-P[0]; k.t+=[t/(np.linalg.norm(t)+1e-9)]*3; k.u+=[tuple(u) for u in uv]; k.c+=[(*col,(KIND[kind]+.5)/16)]*3; k.w=getattr(k,'w',[]); k.w+=[(own,sh)]*3; k.i+=[(q,q+2,q+1)]; k.k+=3
def thin(k,on=True):
    """From here on the shapes are too flat to be missed from far away (city.py, finish), until the next `thin(k,False)`."""
    k.thin=getattr(k,'thin',[]); n=len(k.i)
    if on: k.thin.append([n,None])
    elif k.thin and k.thin[-1][1] is None: k.thin[-1][1]=n
def flat(p,g,z,col,kind,sh=1.,own=0.,uv0=(0,0)):
    """A flat shape on the wall, holes and all."""
    out=np.r_[p.o[0],0,p.o[1]]
    for h in getattr(g,'geoms',[g]):
        if h.geom_type!='Polygon' or h.area<1e-4: continue
        for t in shapely.constrained_delaunay_triangles(h).geoms:
            e=A(t.exterior.coords)[:3]; put(p.k,[p.at(x,z,y) for x,y in e],col,kind,e-uv0,out,sh,own)
def rim(p,ring,z0,z1,col,kind='trim',inside=True,sh=.75):
    """The edge of a shape, from z0 out to z1. inside: the sides of an opening, which look into it."""
    if abs(z1-z0)<.75: thin(p.k)
    e=A(ring)[:,:2]; e=e if Polygon(e).exterior.is_ccw else e[::-1]
    for a,b in zip(e,np.roll(e,-1,0)):
        L=np.hypot(*(b-a))
        if L<1e-3: continue
        d=(b-a)/L; n=A([d[1],-d[0]])*(-1 if inside else 1); N=p.d*n[0]; N=[N[0],n[1],N[1]]; s_=sh*(.75 if n[1]<-.5 else 1); q=[p.at(a[0],z0,a[1]),p.at(b[0],z0,b[1]),p.at(b[0],z1,b[1]),p.at(a[0],z1,a[1])]; uv=[(0,z0),(L,z0),(L,z1),(0,z1)]
        put(p.k,[q[0],q[1],q[2]],col,kind,[uv[0],uv[1],uv[2]],N,s_); put(p.k,[q[0],q[2],q[3]],col,kind,[uv[0],uv[2],uv[3]],N,s_)
    if abs(z1-z0)<.75: thin(p.k,False)
def slab(p,g,z0,z1,col,kind='trim',sh=1.):
    """A flat shape that stands out from the wall."""
    slim=abs(z1-z0)<.5 and g.area>0 and 2*g.area/g.length<.42
    if slim: thin(p.k)
    flat(p,g,z1,col,kind,sh)
    if slim: thin(p.k,False)
    for h in getattr(g,'geoms',[g]):
        if h.geom_type=='Polygon': rim(p,h.exterior.coords[:-1],z0,z1,col,kind,False,sh*.85); [rim(p,r.coords[:-1],z0,z1,col,kind,True,sh*.7) for r in h.interiors]
def hole(x,y,w,h,arch=False,n=10):
    """An opening: x is its middle, y its foot, h up to where it ends or, with a round head, up to where the head starts."""
    e=[(x-w/2,y),(x+w/2,y),(x+w/2,y+h)]
    e+=[(x+w/2*np.cos(t),y+h+w/2*np.sin(t)) for t in np.linspace(0,np.pi,n+1)[1:-1]] if arch else []
    return Polygon(e+[(x-w/2,y+h)])
def ring(x,y,r0,r1,n=16,a=0.,b=np.pi): t=np.linspace(a,b,n+1); return Polygon([(x+r1*np.cos(v),y+r1*np.sin(v)) for v in t]+[(x+r0*np.cos(v),y+r0*np.sin(v)) for v in t[::-1]])
def glass(p,g,z,style=0,own=.3,bars=(0,0),bar=(.05,.06,.05),thick=.05,sh=1.):
    """Panes at the back of an opening, with bars in front: how many up and across."""
    if g.is_empty: return
    x0,y0,x1,y1=g.bounds; flat(p,g,z,(min((x1-x0)/6,1),min((y1-y0)/6,1),(style+.5)/8),'glass',sh,own,(x0,y0)); e=p.fine
    for i in range(1,bars[0]+1): x=x0+(x1-x0)*i/(bars[0]+1); flat(e,shapely.box(x-thick/2,y0,x+thick/2,y1).intersection(g),z+.05,bar,'iron')
    for i in range(1,bars[1]+1): y=y0+(y1-y0)*i/(bars[1]+1); flat(e,shapely.box(x0,y-thick/2,x1,y+thick/2).intersection(g),z+.05,bar,'iron')
    if thick>0: flat(e,g.difference(g.buffer(-thick*1.3,join_style=2)),z+.05,bar,'iron')
def wall(p,g,holes,z,col,kind,deep=.35,reveal=None,fill=True,**k):
    """A wall with openings cut out of it, their sides, and glass at the back."""
    flat(p,g.difference(shapely.union_all(holes)) if holes else g,z,col,kind)
    for i,h in enumerate(holes):
        rim(p,h.exterior.coords[:-1],z-deep,z,reveal or col,'trim')
        if fill: glass(p,h,z-deep,own=(k.get('own',.3)+i*.37)%1,**{a:b for a,b in k.items() if a!='own'})
def arch(p,x,y,r0,r1,z0,z1,col,joints=0,key=True,kind='trim',n=16):
    """The stones round a round head, with the joints between them, and the keystone."""
    if not joints: slab(p,ring(x,y,r0,r1,n),z0,z1,col,kind)
    else:
        g=.030/r1
        for i in range(joints): t0,t1=np.pi*i/joints,np.pi*(i+1)/joints; slab(p,ring(x,y,r0,r1,max(2,n//joints),t0+g,t1-g),z0,z1,tint(col,1.03 if i%2 else .95),kind)
    if key: w=max(r1*.055,.14); slab(p,Polygon([(x-w*.8,y+r0-.08),(x+w*.8,y+r0-.08),(x+w*1.25,y+r1+.14),(x-w*1.25,y+r1+.14)]),z0,z1+.12,col,kind)
def lathe(k,c,prof,n,col,kind,turn=0.,smooth=True,sh=1.,arc=None):
    """A round or many-sided body round the point c, from a list of (radius, height) from the bottom up."""
    a=np.linspace(*(arc or (0,2*np.pi)),n+1)+turn; slim=max(r for r,_ in prof)<.7 and max(y for _,y in prof)-min(y for _,y in prof)<7
    if slim: thin(k)
    for (r0,y0),(r1,y1) in zip(prof[:-1],prof[1:]):
        L=np.hypot(r1-r0,y1-y0)
        if L<1e-4: continue
        up,out=(r0-r1)/L,(y1-y0)/L; s_=sh*(.62 if up<-.6 else 1)
        for i in range(n):
            m=(a[i]+a[i+1])/2; f=lambda r,y,t:[c[0]+r*np.cos(t),y,c[1]+r*np.sin(t)]; N=lambda t:np.array([np.cos(t)*out,up,np.sin(t)*out]); q=[f(r0,y0,a[i]),f(r0,y0,a[i+1]),f(r1,y1,a[i+1]),f(r1,y1,a[i])]; W=(a[i+1]-a[i])*max(r0,r1); uv=[(i*W,0),(i*W+W,0),(i*W+W,L),(i*W,L)]; ns=[N(a[i]),N(a[i+1]),N(a[i+1]),N(a[i])] if smooth else [N(m)]*4
            for j in ((0,1,2),(0,2,3)):
                P=A([q[v] for v in j]); nn=A([ns[v] for v in j]); cr=-np.cross(P[1]-P[0],P[2]-P[0])
                if np.linalg.norm(cr)<1e-7: continue
                o=[0,1,2] if cr@N(m)>0 else [0,2,1]; b=k.k; k.v+=list(P[o]); k.n+=list(nn[o]); k.t+=[np.array([-np.sin(m),0,np.cos(m)])]*3; k.u+=[uv[j[v]] for v in o]; k.c+=[(*col,(KIND[kind]+.5)/16)]*3; k.w=getattr(k,'w',[]); k.w+=[(.3,s_)]*3; k.i+=[(b,b+2,b+1)]; k.k+=3
    if slim: thin(k,False)
def column(p,x,z,y0,y1,r,col,n=10,kind='trim'):
    h=y1-y0; q=p.at(x,z,0); c=(q[0],q[2]); lathe(p.k,c,[(r*1.35,y0),(r*1.35,y0+r*.5),(r*1.05,y0+r*.9),(r,y0+r*1.1),(r*.86,y1-r*1.6),(r*1.02,y1-r*1.4),(r*.9,y1-r*1.2),(r*1.3,y1-r*.6)],n,col,kind); p.box(x-r*1.4,x+r*1.4,y1-r*.6,y1,z-r*1.4,z+r*1.4,col,'trim','lrd')
def moulding(p,x0,x1,y,h,out,col,dent=0.,ends=True):
    """A cornice of height h that ends at y, on small blocks `dent` metres apart."""
    p.run(x0,x1,[(0,y-h),(.10*out,y-h),(.16*out,y-.80*h),(.16*out,y-.52*h),(.62*out,y-.40*h),(.72*out,y-.36*h),(.72*out,y-.20*h),(.84*out,y-.14*h),(out,y-.03*h),(out,y),(0,y+.03)],col,'trim',ends)
    if dent: n=max(2,int((x1-x0)/dent)); w=dent*.24; [p.fine.box(x0+(x1-x0)*(i+.5)/n-w,x0+(x1-x0)*(i+.5)/n+w,y-.66*h,y-.40*h,.16*out,.58*out,col,'trim','lrd',.9) for i in range(n)]
def rail(p,x0,x1,y,h,col,z=0.,step=.34,thick=.26,posts=0.,kind='trim'):
    """A balustrade: a foot, turned posts, and a rail on top."""
    p.box(x0,x1,y,y+.16*h,z-thick/2,z+thick/2,col,kind,'lru'); p.box(x0,x1,y+.82*h,y+h,z-thick*.62,z+thick*.62,col,kind); n=max(1,int((x1-x0)/step)); w=step*.24
    for i in range(n):
        x=x0+(x1-x0)*(i+.5)/n; e=p.fine
        for s in (1,-1): e.quad([e.at(x-s*w,z+s*w*.8,y+.16*h),e.at(x+s*w,z+s*w*.8,y+.16*h),e.at(x+s*w*.55,z+s*w*.8,y+.82*h),e.at(x-s*w*.55,z+s*w*.8,y+.82*h)],col,kind)
        e.left(x-w*.8,z-w*.8,z+w*.8,y+.16*h,y+.82*h,col,kind,.8); e.right(x+w*.8,z-w*.8,z+w*.8,y+.16*h,y+.82*h,col,kind,.8)
def clock(p,x,y,r,z,rimcol,face=(.80,.79,.72),hands=(10,10),n=20):
    from shapely.geometry import Point
    P=p; c=Point(x,y); slab(P,c.buffer(r*1.16,quad_segs=n//4).difference(c.buffer(r*.96,quad_segs=n//4)),z,z+.10,rimcol); flat(P,c.buffer(r,quad_segs=n//4),z+.04,face,'trim'); e=p.fine if r>.8 else P; ink=(.02,.02,.02)
    if r>.8:
        for i in range(12): t=i*np.pi/6; u=A([np.sin(t),np.cos(t)]); v=A([u[1],-u[0]])*r*.035; flat(e,Polygon([c.coords[0]+u*r*q+v*s for q,s in ((.74,-1),(.92,-1),(.92,1),(.74,1))]),z+.055,ink,'iron')
    for t,l,w in ((2*np.pi*(hands[0]+hands[1]/60)/12,.55,.055),(2*np.pi*hands[1]/60,.82,.035)): u=A([np.sin(t),np.cos(t)]); v=A([u[1],-u[0]])*r*w; flat(e,Polygon([A([x,y])-u*r*.12-v,A([x,y])+u*r*l-v*.5,A([x,y])+u*r*l+v*.5,A([x,y])-u*r*.12+v]),z+.065,ink,'iron')
def words(p,text,x,y,h,z,col,font,gap=.02):
    """Letters on a wall, x their middle."""
    from fontTools.ttLib import TTFont; from fontTools.pens.recordingPen import DecomposingRecordingPen
    f=TTFont(font); G=f.getGlyphSet(); m=f.getBestCmap(); s=h/f['OS/2'].sCapHeight; X=0; S=[]
    for ch in text:
        g=G[m[ord(ch)]]; q=DecomposingRecordingPen(G); g.draw(q); R=[]; c=[]
        for op,a in q.value:
            if op=='moveTo': c=[a[0]]
            elif op=='lineTo': c.append(a[0])
            elif op in('qCurveTo','curveTo'): b=c[-1]; e=a[-1]; mid=np.mean(a[:-1],0) if len(a)>1 else e; c+=[tuple((A(b)+2*mid+e)/4),e]
            elif op in('closePath','endPath') and len(c)>2: R.append(Polygon(c).buffer(0))
        o=Polygon()
        for r in sorted(R,key=lambda r:-r.area): o=o.symmetric_difference(r)
        S.append(shapely.transform(o,lambda v,X=X:(v+[X,0])*s)); X+=g.width+gap*1000
    for o in S: flat(p,shapely.transform(o,lambda v:v+[x-X*s/2,y]),z,col,'trim')
def globes(k,g,c,y,h,col,r=.24,arms=3):
    """An old street lamp of cast iron: a fluted post on a foot, and round lights. k takes the post, g the lights."""
    lathe(k,c,[(.42,y),(.42,y+.28),(.30,y+.36),(.26,y+.75),(.33,y+.82),(.16,y+1.0),(.13,y+h*.42),(.20,y+h*.44),(.11,y+h*.48),(.085,y+h*.80),(.17,y+h*.82),(.07,y+h*.86),(.06,y+h*.96)],8,col,'iron')
    for i in range(arms+1):
        t=2*np.pi*i/max(arms,1); q=A(c,float)+A([np.cos(t),np.sin(t)])*(.52 if i<arms else 0); z=y+h*.86 if i<arms else y+h*.97
        if i<arms:
            for (r0,y0),(r1,y1) in (((.08,h*.72),(.36,h*.78)),((.36,h*.78),(.52,h*.85))): u=A([np.cos(t),np.sin(t)]); v=A([-u[1],u[0]])*.035; a,b=A(c)+u*r0,A(c)+u*r1; [put(k,[[(a-v*s)[0],y+y0,(a-v*s)[1]],[(b-v*s)[0],y+y1,(b-v*s)[1]],[(b+v*s)[0],y+y1+.05,(b+v*s)[1]]],col,'iron',[(0,0)]*3,(v[0]*s,.3,v[1]*s)) or put(k,[[(a-v*s)[0],y+y0,(a-v*s)[1]],[(b+v*s)[0],y+y1+.05,(b+v*s)[1]],[(a+v*s)[0],y+y0+.07,(a+v*s)[1]]],col,'iron',[(0,0)]*3,(v[0]*s,.3,v[1]*s)) for s in (1,-1)]
        lathe(k,q,[(.10,z-.06),(.13,z+.03)],6,col,'iron'); lathe(g,q,[(.10,z),(r*.8,z+r*.35),(r,z+r*.95),(r*.75,z+r*1.6),(.02,z+r*2)],8,(1.,.94,.80),'iron'); lathe(k,q,[(.09,z+r*1.95),(.03,z+r*2.6)],5,col,'iron')
def palm(k,g,c,y,h,r_,R=4.6,n=34,thick=1.):
    """A date palm: g takes the trunk, k the leaves (art/palm.png), which stand up in the middle and hang at the sides."""
    lathe(g,c,[(a_*thick,b_) for a_,b_ in [(.62,y-.3),(.50,y+.5),(.44,y+h*.8),(.62,y+h*.93),(.80,y+h),(.45,y+h+.5)]],9,(.105,.080,.055),'tile'); k.w=getattr(k,'w',[])
    for i in range(n):
        f=(i+.5)/n; t=i*2.39996+r_.uniform(-.2,.2); el=1.30-1.75*f+r_.uniform(-.1,.1); L=R*r_.uniform(.88,1.1)*(.8+.3*f); u=A([np.cos(t),np.sin(t)]); v=A([-u[1],u[0]]); p=A([0.,y+h+.2]); wd=.60*r_.uniform(.9,1.1); N=5; P=[]
        for j in range(N+1): P.append(p.copy()); p=p+A([np.cos(el),np.sin(el)])*L/N; el-=.30+.10*j*(1-f*.5)
        tint_=r_.uniform(.48,.75)*(.75 if f>.86 else 1); c_=(tint_*(1.25 if f>.86 else 1),tint_,tint_*.95)
        for j in range(N):
            for s in (1,-1):
                q=[]; droop=.30
                for z,e in ((j,0),(j+1,0),(j+1,1),(j,1)): x=A(c)+u*(.35+P[z][0])+v*s*e*wd; q.append([x[0],P[z][1]-droop*e*wd,x[1]])
                uv=[(j/N,.5),((j+1)/N,.5),((j+1)/N,.5+.49*s),(j/N,.5+.49*s)]; m=k.k; q,uv=(q,uv) if s>0 else (q[::-1],uv[::-1]); k.quad(q,uv,c_); up=.55 if f<.6 else .3; k.w+=[(0,.45+.55*min(1,(abs(uv_[0])+.25))) for uv_ in uv]; e_=A([u[0]*(1-up),up+.35,u[1]*(1-up)]); k.n[m:m+4]=[e_/np.linalg.norm(e_)]*4
def beam(k,a,b,w,col,kind='iron',sides=3):
    """A thin rod from a to b (east, height, north)."""
    a,b=A(a,float),A(b,float); d=b-a; L=np.linalg.norm(d); d/=L; e=np.cross(d,[0,1,0] if abs(d[1])<.9 else [1,0,0]); e/=np.linalg.norm(e); f=np.cross(d,e); t=[2*np.pi*i/sides for i in range(sides)]; O=[(e*np.cos(v)+f*np.sin(v))*w/2 for v in t]
    for i in range(sides): p,q=O[i],O[(i+1)%sides]; n=p+q; put(k,[a+p,a+q,b+q],col,kind,[(0,0)]*3,n); put(k,[a+p,b+q,b+p],col,kind,[(0,0)]*3,n)
def lancet(x,y,w,h,n=6,k=1.):
    """An opening with a pointed head: h up to where the point starts. k: how tall the point is, next to its width."""
    h=max(h,.2); r=w*k; a=np.linspace(0,np.arccos((r-w/2)/r),n+1); R=[(x+w/2-r+r*np.cos(t),y+h+r*np.sin(t)) for t in a]; return Polygon([(x-w/2,y),(x+w/2,y)]+R+[(2*x-p,q) for p,q in R[::-1][1:]])
def lay(kit,land,g,step,up,col,kind):
    """A thin floor that follows the ground: g is its outline from above, step how large its pieces are, up how far it lies above the ground."""
    x0,n0,x1,n1=g.bounds
    for x in np.arange(x0,x1,step):
        for n in np.arange(n0,n1,step):
            s=g.intersection(shapely.box(x,n,x+step,n+step))
            for t in (shapely.constrained_delaunay_triangles(s).geoms if not s.is_empty and s.area>.01 else []):
                v=A(t.exterior.coords)[:3]; v=v if Polygon(v).exterior.is_ccw else v[::-1]; put(kit('home',(x+step/2,n+step/2)),[(a,float(land(a,b))+up,b) for a,b in v],col,kind,[tuple(a) for a in v],(0,1,0))
def blob(k,c,r,col,d=(1,0),n=9,m_=6):
    """A stretched ball: how far it goes along d, up, and across."""
    d=np.array(d,float); o=np.array([-d[1],d[0]]); P=[[(lambda a,u,s:(c[0]+d[0]*a+o[0]*s,c[1]+u,c[2]+d[1]*a+o[1]*s))(r[0]*np.sin(f)*np.cos(t),r[1]*np.cos(f),r[2]*np.sin(f)*np.sin(t)) for t in np.linspace(0,2*np.pi,n+1)] for f in np.linspace(0,np.pi,m_+1)]
    for i in range(m_):
        for j in range(n):
            q=[np.array(P[a][b]) for a,b in ((i,j),(i,j+1),(i+1,j+1),(i+1,j))]; N=lambda v: tuple((v-np.array(c))/np.array([r[0]**2,r[1]**2,r[0]**2])); 
            if i: put(k,q[:3],col,'iron',[(0,0),(1,0),(1,1)],np.array([N(v) for v in q[:3]]))
            if i<m_-1: put(k,[q[0],q[2],q[3]],col,'iron',[(0,0),(1,1),(0,1)],np.array([N(v) for v in (q[0],q[2],q[3])]))
