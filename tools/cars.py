# cars.py : vans, cars and trailers for the paddock. A body is drawn through sections along its length; doors, glass and lamps are painted on from the side, front and back.
# Writes godot/art/cars.png (colour; where the second is red, the colour of the car goes over it), cars_m.png (own paint, roughness, glass) and art/out/cars.bin
import os,struct,numpy as np
from PIL import Image,ImageDraw,ImageFilter
D=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); W=2048; PX=150; SS=3
R=np.random.default_rng(4)
def lerp(P,x): P=sorted(P); return np.interp(x,[p[0] for p in P],[p[1] for p in P])
def soft(P,n=3):       # rounds the corners of an outline
    P=[np.array(p,float) for p in P]
    for _ in range(n):
        Q=[P[0]]
        for a,b in zip(P[:-1],P[1:]): Q+=[a*.75+b*.25,a*.25+b*.75]
        P=Q+[P[-1]]
    return [tuple(p) for p in P]
# x forward, z up. top: outline of the roof from the nose to the tail
CARS=dict(
 van=dict(top=[(2.96,.80),(2.93,1.02),(2.62,1.22),(2.08,1.40),(1.72,1.90),(1.28,2.44),(.75,2.58),(-2.75,2.60),(-2.93,2.50),(-2.95,2.40)],w=.99,z0=.34,belt=1.32,tumble=.075,nose=.30,wheels=(1.98,-1.70),wr=.345,r=.11),
 car=dict(top=[(2.08,.62),(2.05,.74),(1.86,.84),(1.05,.98),(.92,1.03),(.12,1.42),(-.35,1.48),(-1.20,1.44),(-1.72,1.16),(-1.92,1.00),(-1.98,.80)],w=.885,z0=.24,belt=.93,tumble=.20,nose=.34,wheels=(1.28,-1.26),wr=.315,r=.10),
 truck=dict(top=[(2.62,.86),(2.60,1.06),(2.40,1.14),(1.30,1.24),(1.12,1.30),(.55,1.80),(.20,1.86),(-.55,1.86),(-.78,1.76),(-.90,1.22),(-1.00,1.18),(-2.62,1.18),(-2.66,1.10)],w=.965,z0=.40,belt=1.18,tumble=.15,nose=.30,wheels=(1.72,-1.55),wr=.39,r=.08),
 trailer=dict(top=[(2.02,1.55),(2.00,2.0),(1.90,2.22),(1.72,2.32),(-1.85,2.34),(-1.96,2.30),(-1.98,2.2)],w=1.0,z0=.44,belt=9,tumble=0,nose=.10,wheels=(-.05,-.78),wr=.30,r=.06))
col=np.full((W,W,3),40,'u1'); msk=np.zeros((W,W,3),'u1'); out=[]
for row,(name,c) in enumerate(CARS.items()):
    L=c['top'][0][0]; T=c['top'][-1][0]; top=soft(c['top'][1:-1],3); top=[c['top'][0]]+top+[c['top'][-1]]; z0=c['z0']; H=max(p[1] for p in top)+.06; lw=int((L-T+.1)*PX); hh=int(H*PX)+4; vw=int(2.2*PX); oy=row*512+4
    # ---- paint
    S=PX*SS; pic=lambda w:(Image.new('RGB',(w*SS,hh*SS),(255,255,255)),Image.new('RGB',(w*SS,hh*SS),(255,95,0)))
    sd,sm=pic(lw); fr,fm=pic(vw); bk,bm=pic(vw)
    def pen(a,b,ox):
        A,B_=ImageDraw.Draw(a),ImageDraw.Draw(b); q=lambda P:[((x-ox)*S,(hh/PX-z)*S) for x,z in P]
        def poly(P,colr,rough=120,glass=0,r=0):
            
            for _ in range(r and 3): P=[tuple(np.array(e)*k+np.array(f)*(1-k)) for e,f in zip(P,P[1:]+P[:1]) for k in(.82,.18)]
            A.polygon(q(P),fill=colr); B_.polygon(q(P),fill=(0,rough,glass))
        def line(P,wd=.012,colr=(70,70,72),lit=True):
            if lit: A.line(q([(x+.009,z-.009) for x,z in P]),fill=(255,255,255),width=int(wd*S*.8))
            A.line(q(P),fill=colr,width=max(int(wd*S),1),joint='curve'); 
        def round_(x,z,r,colr,rough=120,glass=0): e=q([(x-r,z+r),(x+r,z-r)]); A.ellipse(e[0]+e[1],fill=colr); B_.ellipse(e[0]+e[1],fill=(0,rough,glass))
        return poly,line,round_
    GL=(16,20,23); BL=(26,26,28)
    # In the side picture the nose is on the right
    poly,line,dot=pen(sd,sm,T-.05); topz=lambda x:lerp([(p[0],p[1]) for p in top],x)
    for x in c['wheels']:
        r=c['wr']; dot(x,r+.02,r+.095,(14,14,15),220); 
    if name=='van':
        poly([(T,z0),(L,z0),(L,.52),(T,.52)],BL,170); 
        for x in c['wheels']: dot(x,.365,.45,(12,12,13),230)
        poly([(.98,1.36),(1.92,1.36),(1.74,1.78),(1.30,2.20),(.98,2.20)],GL,25,255,2); line([(1.62,1.36),(1.62,1.86)],.03,(12,12,13),False)
        line([(.86,.52),(.86,2.32),(1.24,2.32),(1.86,1.72),(2.02,1.30),(1.62,.80),(1.62,.52)]); line([(-.62,.52),(-.62,2.40),(.80,2.40),(.80,.52)]); line([(T+.06,2.46),(L-1.6,2.46)],.018,(110,110,112))
        line([(T,1.02),(-.62,1.02)],.02,(105,105,108)); line([(-.62,1.30),(-2.85,1.30)],.022,(60,60,62)); line([(T+.05,.86),(.8,.86)],.05,(34,34,36),False); poly([(.92,1.12),(1.08,1.12),(1.08,1.17),(.92,1.17)],BL,90); poly([(-.52,1.12),(-.36,1.12),(-.36,1.17),(-.52,1.17)],BL,90)
        poly([(2.52,1.12),(2.92,1.00),(2.94,.84),(2.72,.86)],(190,194,196),30,120,1); poly([(T,1.0),(T+.07,1.0),(T+.07,1.72),(T,1.72)],(120,8,6),40,60)
        poly([(.70,1.62),(-.50,1.62),(-.50,2.16),(.70,2.16)],(0,0,0)) if 0 else None
    elif name=='car':
        poly([(T,z0),(L,z0),(L,.34),(T,.34)],BL,170)
        for x in c['wheels']: dot(x,.325,.385,(12,12,13),230)
        poly([(.62,.96),(.05,1.33),(-.35,1.385),(-1.12,1.35),(-1.52,1.04),(-1.35,.97)],GL,25,255,2); poly([(-.30,.96),(-.38,.96),(-.44,1.42),(-.36,1.42)],(20,20,21),60); poly([(-1.10,.95),(-1.15,.95),(-1.20,1.40),(-1.13,1.40)],(20,20,21),60)
        line([(.80,.34),(.84,.80),(.72,.96)]); line([(-.36,.34),(-.34,.94)]); line([(-1.22,.95),(-1.12,.74),(-.98,.56),(-.93,.34)]); line([(1.7,.78),(-1.85,.86)],.02,(150,150,152)); poly([(-.18,.80),(-.02,.80),(-.02,.835),(-.18,.835)],(60,60,62),80); poly([(-.95,.82),(-.79,.82),(-.79,.855),(-.95,.855)],(60,60,62),80)
        poly([(1.62,.80),(2.03,.70),(2.05,.60),(1.80,.62)],(200,204,206),25,120,1); poly([(T,.76),(T+.05,.98),(T+.28,1.02),(T+.30,.80)],(130,8,6),35,80,1)
    elif name=='truck':
        poly([(T,z0),(L,z0),(L,.56),(T,.52)],BL,170)
        for x in c['wheels']: dot(x,.40,.485,(12,12,13),230)
        poly([(.95,1.22),(.45,1.70),(.12,1.76),(-.50,1.76),(-.66,1.64),(-.70,1.22)],GL,25,255,1); poly([(.02,1.2),(.10,1.2),(.08,1.80),(0,1.80)],(20,20,21),60)
        line([(1.08,.56),(1.10,1.20)]); line([(.05,.56),(.05,1.20)]); line([(-.80,.52),(-.80,1.26)],.02); line([(2.3,1.02),(-2.6,1.02)],.02,(150,150,152)); poly([(.18,1.04),(.36,1.04),(.36,1.08),(.18,1.08)],(50,50,52),80); poly([(-.68,1.04),(-.50,1.04),(-.50,1.08),(-.68,1.08)],(50,50,52),80)
        poly([(2.30,1.08),(2.58,1.02),(2.60,.86),(2.38,.86)],(200,204,206),25,120,1); poly([(T,.82),(T+.08,.82),(T+.08,1.14),(T,1.14)],(130,8,6),35,80)
    else:
        poly([(T,z0),(L,z0),(L,.62),(T,.62)],(150,152,154),90); line([(T,.63),(L,.63)],.02); line([(T,2.24),(L,2.24)],.02,(120,120,122))
        for x in np.arange(T+.12,L,.41): line([(x,.62),(x,2.24)],.009,(168,168,170))
        for x in np.arange(T+.06,L,.10): 
            for z in (.66,2.20): dot(x,z,.008,(120,120,122),90)
        line([(1.0,.66),(1.0,2.06),(1.66,2.06),(1.66,.66),(1.0,.66)],.016); poly([(1.05,1.3),(1.12,1.3),(1.12,1.42),(1.05,1.42)],(60,60,62),70); poly([(T+.02,.7),(T+.09,.7),(T+.09,.86),(T+.02,.86)],(140,10,8),40,40); poly([(L-.12,.7),(L-.05,.7),(L-.05,.78),(L-.12,.78)],(200,90,10),40,40)
    # The front and the back, seen from ahead and from behind
    F=pen(fr,fm,-1.1); K=pen(bk,bm,-1.1); m=lambda P:[(-x,z) for x,z in P][::-1]
    def plate(p,z): p[0]([(-.26,z),(.26,z),(.26,z+.12),(-.26,z+.12)],(214,212,196),110); [p[0]([(x,z+.025),(x+.045,z+.025),(x+.045,z+.095),(x,z+.095)],(40,50,90),110) for x in(-.20,-.13,-.06,.05,.12,.19-.03)]
    if name=='van':
        F[0]([(-1.1,.3),(1.1,.3),(1.1,.60),(-1.1,.60)],BL,170); F[0]([(-.52,.62),(.52,.62),(.60,1.0),(-.60,1.0)],(18,18,19),80,0,1); [F[1]([(-.5,z),(.5,z)],.02,(120,122,124),False) for z in(.72,.81,.90)]; F[2](0,.82,.07,(190,192,194),40); [F[0](P,(205,209,212),25,120,1) for P in([(.62,.80),(.97,.86),(.95,1.10),(.66,1.02)],m([(.62,.80),(.97,.86),(.95,1.10),(.66,1.02)]))]
        F[0]([(-.90,1.42),(.90,1.42),(.80,2.34),(-.80,2.34)],GL,22,255,1); F[1]([(-.7,1.45),(.1,1.52)],.02,(8,8,8),False); F[1]([(-.02,1.45),(.72,1.52)],.02,(8,8,8),False); F[1]([(-.86,1.38),(.86,1.38)],.03,BL,False); plate(F,.44)
        K[0]([(-1.1,.3),(1.1,.3),(1.1,.52),(-1.1,.52)],BL,170); K[1]([(0,.52),(0,2.46)],.018); K[1]([(-.90,.54),(-.90,2.46),(.90,2.46),(.90,.54)],.016)
        for s in(-1,1): f=(lambda P:P) if s>0 else m; K[0](f([(.10,1.42),(.76,1.42),(.72,2.24),(.10,2.24)]),GL,25,255,2); K[0](f([(.86,.96),(.975,.96),(.965,1.62),(.86,1.62)]),(150,10,8),35,90); K[0](f([(.86,1.18),(.975,1.18),(.97,1.30),(.86,1.30)]),(210,206,200),35,90); [K[0](f([(.84,z),(.94,z),(.94,z+.09),(.84,z+.09)]),(70,70,72),90) for z in(.70,1.75,2.30)]
        K[0]([(.05,1.12),(.22,1.12),(.22,1.17),(.05,1.17)],BL,80); plate(K,.62)
    elif name=='car':
        F[0]([(-1.1,.2),(1.1,.2),(1.1,.32),(-1.1,.32)],BL,170); F[0]([(-.55,.32),(.55,.32),(.62,.50),(-.62,.50)],(16,16,17),100,0,1); F[0]([(-.42,.58),(.42,.58),(.46,.68),(-.46,.68)],(16,16,17),80,0,1); F[2](0,.64,.05,(190,192,194),40); [F[0](P,(208,212,215),22,120,1) for P in([(.48,.58),(.84,.62),(.86,.78),(.52,.70)],m([(.48,.58),(.84,.62),(.86,.78),(.52,.70)]))]
        F[0]([(-.74,1.02),(.74,1.02),(.60,1.40),(-.60,1.40)],GL,22,255,1); plate(F,.40)
        K[0]([(-1.1,.2),(1.1,.2),(1.1,.40),(-1.1,.40)],BL,170); K[0]([(-.66,1.06),(.66,1.06),(.56,1.38),(-.56,1.38)],GL,25,255,2); K[1]([(-.68,.52),(-.62,1.02)]); K[1]([(.68,.52),(.62,1.02)]); K[1]([(-.68,.52),(.68,.52)]); [K[0](P,(150,10,8),32,90,1) for P in([(.56,.76),(.88,.76),(.84,1.00),(.60,.98)],m([(.56,.76),(.88,.76),(.84,1.00),(.60,.98)]))]; plate(K,.66)
    elif name=='truck':
        F[0]([(-1.1,.3),(1.1,.3),(1.1,.58),(-1.1,.58)],BL,150); F[0]([(-.62,.64),(.62,.64),(.66,1.02),(-.66,1.02)],(16,16,17),80,0,1); [F[1]([(-.62,z),(.62,z)],.035,(165,168,170),False) for z in(.74,.86)]; [F[0](P,(208,212,215),22,120,1) for P in([(.68,.78),(.95,.80),(.94,1.04),(.70,1.02)],m([(.68,.78),(.95,.80),(.94,1.04),(.70,1.02)]))]; F[0]([(-.82,1.30),(.82,1.30),(.68,1.78),(-.68,1.78)],GL,22,255,1); plate(F,.42)
        K[0]([(-1.1,.3),(1.1,.3),(1.1,.58),(-1.1,.58)],(120,122,124),70); K[1]([(-.76,.62),(-.76,1.14),(.76,1.14),(.76,.62),(-.76,.62)],.016); K[0]([(-.62,1.30),(.62,1.30),(.58,1.74),(-.58,1.74)],GL,25,255,1); K[0]([(-.12,1.0),(.12,1.0),(.12,1.06),(-.12,1.06)],BL,80); [K[0](P,(150,10,8),32,90) for P in([(.80,.70),(.95,.70),(.95,1.12),(.80,1.12)],m([(.80,.70),(.95,.70),(.95,1.12),(.80,1.12)]))]; plate(K,.42)
    else:
        for p in(F,K): p[0]([(-1.1,.4),(1.1,.4),(1.1,.62),(-1.1,.62)],(120,122,124),90); p[1]([(-1,2.22),(1,2.22)],.02)
        F[0]([(-.98,.62),(.98,.62),(.98,1.15),(-.98,1.15)],(150,152,154),70)
        K[1]([(-.88,.66),(-.88,2.12),(.88,2.12),(.88,.66),(-.88,.66)],.022); [K[0]([(x-.02,.66),(x+.02,.66),(x+.02,2.12),(x-.02,2.12)],(130,132,134),70) for x in(-.55,.55)]; [K[0]([(x-.07,1.1),(x+.07,1.1),(x+.07,1.16),(x-.07,1.16)],(60,60,62),70) for x in(-.55,.55)]; [K[0](P,(150,10,8),32,90) for P in([(.80,.48),(.96,.48),(.96,.58),(.80,.58)],m([(.80,.48),(.96,.48),(.96,.58),(.80,.58)]))]; plate(K,.46)
    pics=[]
    for a,b in((sd,sm),(fr,fm),(bk,bm)):
        a=np.array(a.resize((a.width//SS,a.height//SS),Image.LANCZOS)).astype('f4'); b=np.array(b.resize((b.width//SS,b.height//SS),Image.LANCZOS)).astype('f4'); h_,w_=a.shape[:2]; z=(hh-np.arange(h_)[:,None])/PX
        spot=np.array(Image.fromarray(R.random((h_//5+1,w_//5+1)).astype('f4')).resize((w_,h_),Image.BICUBIC)); dirt=np.clip(1.15-(z-z0)/.60+(spot-.5)*.45,0,1)*.34; run=np.array(Image.fromarray(R.random((1,w_//5+1)).astype('f4')).resize((w_,h_),Image.BICUBIC))
        a*=(1-.05*run)[...,None]; a=a*(1-dirt[...,None])+np.array([118,104,86])*dirt[...,None]*np.clip(a.mean(-1,keepdims=True)/200+.25,0,1); b[...,1]=b[...,1]+(200-b[...,1])*dirt; pics.append((a,b))
    ox=[4,4+lw+8,4+lw+8+vw+8]
    for x,(a,b) in zip(ox,pics): col[oy:oy+hh,x:x+a.shape[1]]=a.clip(0,255); msk[oy:oy+hh,x:x+a.shape[1]]=b.clip(0,255)
    # ---- shape
    xs=np.unique(np.concatenate([np.linspace(L,L-.5,14),[p[0] for p in top],np.linspace(L-.5,T+.3,14),np.linspace(T+.3,T,8),*[[x+c['wr']*1.35*np.cos(a) for a in np.linspace(0,np.pi,7)] for x in c['wheels']]]))[::-1]
    def half(x,z,tz):      # half the width at a place
        w=c['w']; k=np.clip((L-x)/c['nose'],0,1); w-=c['nose']*.62*(1-np.sqrt(1-(1-k)**2)); k=np.clip((x-T)/.12,0,1); w-=.07*(1-np.sqrt(1-(1-k)**2)); w-=.03*((z-.85)/.6)**2*(z<.85); 
        if z>c['belt']: w-=c['tumble']*((z-c['belt'])/(H-c['belt']))**1.15
        return w
    bed=(lambda x:name=='truck' and x<-.86)
    G=[]
    for x in xs:
        tz=float(topz(x)); r=min(c['r'],(tz-z0)*.4); zs=list(z0+(tz-r-z0)*np.linspace(0,1,9)); sec=[(half(x,z,tz),z) for z in zs]; wt=half(x,tz-r,tz)
        sec+=[(wt-r*(1-np.cos(a)),tz-r+r*np.sin(a)) for a in np.linspace(0,np.pi/2,5)[1:]]; ye=sec[-1][0]; sec+=[(ye*u,tz+.035*(1-u*u)) for u in(.66,.33,0)]
        G.append([(x,-y,z) for y,z in sec]+[(x,y,z) for y,z in sec[-2::-1]])
    G=np.array(G); nx_,ns=G.shape[:2]; V=[];N=[];U=[];I=[]
    dx=np.gradient(G,axis=0); ds=np.gradient(G,axis=1); nn=np.cross(ds,dx); nn/=np.linalg.norm(nn,axis=2)[...,None]+1e-9
    mid=G.mean((0,1)); nn*=np.where(((G-mid)*nn).sum(-1,keepdims=True)<0,-1,1) if (((G-mid)*nn).sum(-1)<0).mean()>.5 else 1
    def uv(p,n):
        x,y,z=p
        if abs(n[1])>.60: q=(ox[0]+(x-T+.05)*PX,z)
        elif n[0]>.12 or (n[2]>.5 and x>L-.6): q=(ox[1]+(y+1.1)*PX,z)
        elif n[0]<-.35: q=(ox[2]+(1.1-y)*PX,z)
        else: return ((ox[0]+(T+.4-T+.05)*PX+10*0+ (y+1)*3)/W,(oy+hh-(.0+ (2.50 if name in('van','trailer') else c['belt']-.10))*PX)/W)   # Roof: plain paint
        return (q[0]/W,(oy+hh-q[1]*PX)/W)
    def tri(P,Nn):
        g=np.cross(P[1]-P[0],P[2]-P[0]); l=np.linalg.norm(g)
        if l<1e-7: return
        g/=l
        if (g*sum(Nn)).sum()<0: P=[P[0],P[2],P[1]]; Nn=[Nn[0],Nn[2],Nn[1]]; g=-g
        g=g if (g*sum(Nn)).sum()>0 else -g
        for p,n in zip(P,Nn): I.append(len(V)); V.append(p); N.append(n); U.append(uv(p,g))
    for i in range(nx_-1):
        for j in range(ns-1):
            q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]; 
            for t in((0,1,2),(0,2,3)): tri([G[q[k]] for k in t],[nn[q[k]] for k in t])
    for e,dirn in((0,1.),(-1,-1.)):
        ring=G[e]; cen=np.array([ring[0][0],0,(ring[:,2].min()+ring[:,2].max())/2]); n=np.array([dirn,0,0])
        for j in range(ns): 
            a,b=ring[j],ring[(j+1)%ns]; tri([cen,a,b],[n,n,n])
    # flat floor, so that light does not come through
    # ---- wheels, mirrors and the rest: plain parts take their colour from a small swatch
    sw={}
    def swatch(key,colr,rough,glass=0):
        if key not in sw: x=1720+len(sw)*24; sw[key]=((x+12)/W,(oy+12)/W); col[oy:oy+24,x:x+24]=colr; msk[oy:oy+24,x:x+24]=(255 if key=='own' else 0,rough,glass)
        return sw[key]
    def flat(P,colr):      # quad, its front by the right hand rule
        P=np.array(P,float); n=np.cross(P[1]-P[0],P[2]-P[0]); n/=np.linalg.norm(n)+1e-9
        for k in(0,1,2,0,2,3): I.append(len(V)); V.append(P[k]); N.append(n); U.append(colr)
    def box(x,y,z,a,b,h,colr):
        q=lambda i,j,k:(x+i*a/2,y+j*b/2,z+k*h/2)
        for f in([(1,-1,-1),(1,1,-1),(1,1,1),(1,-1,1)],[(-1,1,-1),(-1,-1,-1),(-1,-1,1),(-1,1,1)],[(1,1,-1),(-1,1,-1),(-1,1,1),(1,1,1)],[(-1,-1,-1),(1,-1,-1),(1,-1,1),(-1,-1,1)],[(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)],[(-1,1,-1),(1,1,-1),(1,-1,-1),(-1,-1,-1)]): flat([q(*v) for v in f],colr)
    rubb=swatch('r',(24,24,25),215); rim=swatch('m',(168,170,173),75); dark=swatch('d',(14,14,15),200); own=swatch('own',(255,255,255),90); blk=swatch('b',(30,30,32),130)
    n_=20
    for x in c['wheels']:
        for s in(-1,1):
            r=c['wr']; yo=(c['w']+(.01 if name!='trailer' else .10))*s; prof=[(r*.93,-.20,rubb),(r,-.16,rubb),(r,-.03,rubb),(r*.95,0,rubb),(r*.70,0,rubb),(r*.66,-.012,rim),(r*.60,-.05,rim)]      # radius, depth inwards
            for k in range(n_):
                a,b=2*np.pi*k/n_,2*np.pi*(k+1)/n_; P=lambda q,t:(x+q[0]*np.cos(t),yo+q[1]*s,r+q[0]*np.sin(t))
                for q0,q1 in zip(prof[:-1],prof[1:]): f=[P(q0,a),P(q1,a),P(q1,b),P(q0,b)]; flat(f if s>0 else f[::-1],q1[2])
                sp=(k%4)<2; e=(r*.60,-.05,0); g_=(0,-.05 if 0 else -.03,0); f=[P(e,a),P(g_,a),P(g_,b),P(e,b)]; flat((f if s>0 else f[::-1]),rim if sp else dark)
    if name!='trailer':
        mx={'van':(1.72,1.62,.30),'car':(.62,1.03,.15),'truck':(.92,1.32,.22)}[name]
        for s in(-1,1): box(mx[0],s*(c['w']+.13),mx[1],.10,.17,mx[2],own if name=='car' else blk); box(mx[0],s*(c['w']+.02),mx[1]-.05,.05,.14,.05,blk); box(mx[0]-.052,s*(c['w']+.13),mx[1],.006,.14,mx[2]-.03,swatch('g',(60,66,70),20,255))
    if name=='truck':      # Load in the back, a spare tyre and a box
        flat([(-2.58,-.80,1.215),(-1.0,-.80,1.215),(-1.0,.80,1.215),(-2.58,.80,1.215)],dark); box(-1.25,0,1.38,.42,1.5,.32,swatch('box',(150,152,155),70))
    if name=='trailer':
        for s in(-1,1): 
            box(-.42,s*(c['w']+.10),.70,1.55,.26,.04,blk); box(.35,s*(c['w']+.10),.60,.04,.26,.22,blk); box(-1.19,s*(c['w']+.10),.60,.04,.26,.22,blk)
        a=2.0
        for s in(-1,1): flat([(a,s*.62,.48),(a+1.15,s*.05,.48),(a+1.15,s*.05-.06*s,.48),(a,s*.62-.10*s,.48)] if s>0 else [(a,s*.62-.10*s,.48),(a+1.15,s*.05-.06*s,.48),(a+1.15,s*.05,.48),(a,s*.62,.48)],blk); box(a+.55,s*.34,.46,1.2,.05,.07,blk) if 0 else None
        box(a+1.1,0,.47,.35,.09,.09,blk); box(a+.95,.12,.36,.06,.06,.66,rim); box(-.3,0,2.40,.55,.4,.12,rim)
    V=np.array(V); N=np.array(N); V=np.stack([V[:,0],V[:,2],-V[:,1]],1); N=np.stack([N[:,0],N[:,2],-N[:,1]],1); I=np.array(I); t=I.reshape(-1,3); g=np.cross(V[t[:,1]]-V[t[:,0]],V[t[:,2]]-V[t[:,0]]); bad=(g*(N[t].sum(1))).sum(1)<0; t[bad]=t[bad][:,[0,2,1]]
    out.append((99999,np.hstack([V,N,np.array(U)]).astype('<f4'),t.ravel())); print(name,len(t),'height',H,'length',L-T)
Image.fromarray(col).save(D+'/godot/art/cars.png'); Image.fromarray(msk).save(D+'/godot/art/cars_m.png')
with open(D+'/art/out/cars.bin','wb') as f:
    f.write(struct.pack('<I',len(out)))
    for most,V,I in out: f.write(struct.pack('<III',most,len(V),len(I))); f.write(V.tobytes()); f.write(I.astype('<i4').tobytes())
