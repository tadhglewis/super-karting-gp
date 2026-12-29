"""What the streets hide. For every 12 m of the lap: which pieces of the world can be seen from the road at all. The game leaves the others out (world.gd, look_from), so a city costs little more than the street you are in.
A piece counts as hidden only when houses stand in the way of every one of its points, from three places across the road and from as high as a camera gets there. Near pieces always stay, for their shadows."""
import numpy as np
from shapely import contains_xy
STEP=12; NEAR=48.; EYE=4.
HIGH=dict(tree=11.,folk=1.9,block=1.,tyres=1.)
def points(m,blob,kind):
    if kind: a=np.frombuffer(blob,'<f4',m['b'][1]//4,m['b'][0]).reshape(-1,16); p=np.c_[a[:,3],a[:,7]+(13. if kind.startswith('real') else HIGH.get(kind,3.)),-a[:,11]]
    else: p=np.frombuffer(blob,'<f4',m['v'][1]//4,m['v'][0]).reshape(-1,3)*np.array([1.,1.,-1.])
    p=np.asarray(p,float); p=p[np.lexsort((-p[:,1],))]; _,i=np.unique(np.round(p[:,[0,2]]/3.),axis=0,return_index=True); p=p[i]      # The highest point of every 3 metres
    return p if len(p)<=260 else p[np.linspace(0,len(p)-1,260).astype(int)]
def seen(meshes,insts,blob,houses,land,C,LF,box,pit):
    x0,x1,y0,y1=box; gx,gy=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); top=np.full(gx.shape,-99.,'f4')      # Eaves above the sea on every square metre, a little inside the walls
    for H in houses:
        p=H['p'].buffer(-.7)
        if p.is_empty: continue
        a,b,c,d=p.bounds; i0,i1,j0,j1=max(int(a-x0),0),int(c-x0)+2,max(int(b-y0),0),int(d-y0)+2; sx,sy=gx[j0:j1,i0:i1],gy[j0:j1,i0:i1]
        if sx.size==0: continue
        q=contains_xy(p,sx,sy); base=float(np.min(land(*np.array(H['p'].exterior.coords)[:-1].T))); s=top[j0:j1,i0:i1]; s[q]=np.maximum(s[q],base+H['h']-.4)
    P=[points(m,blob,'') for m in meshes]+[points(m,blob,m['kind']) for m in insts]; own=np.repeat(np.arange(len(P)),[len(p) for p in P]); P=np.vstack(P); n=len(meshes)+len(insts); bins=int(np.ceil(len(C)/STEP)); out=np.zeros((bins,n),bool)
    eyes=[[C[min(b*STEP+STEP//2,len(C)-1)]+LF[min(b*STEP+STEP//2,len(C)-1)]*lat for lat in (-3.,0.,3.)] for b in range(bins)]; pits=set()
    for q in pit[::5]:      # And from the pit lane
        b=int(np.argmin(((C-q)**2).sum(1)))//STEP; eyes[b].append(np.asarray(q,float)); pits.add(b)
    for b in range(bins):
        for e in eyes[b]:
            ey=float(land(*e))+EYE; dx,dn,dy=P[:,0]-e[0],P[:,2]-e[1],P[:,1]-ey; far=np.hypot(dx,dn); near=far<NEAR; out[b][np.unique(own[near])]=True
            left=~near&~out[b][own]; k=np.flatnonzero(left)
            if not len(k): continue
            for steps in (24,150):      # A quick look finds most of what is hidden
                if not len(k): break
                f=np.linspace(0,1,steps)[None,1:-1]**1.3; X=e[0]+dx[k,None]*f; Y=e[1]+dn[k,None]*f; Z=ey+dy[k,None]*f; u,v=np.floor(X-x0).astype(int),np.floor(Y-y0).astype(int); ok=(u>=0)&(v>=0)&(u<top.shape[1])&(v<top.shape[0]); t=np.where(ok,top[np.clip(v,0,top.shape[0]-1),np.clip(u,0,top.shape[1]-1)],-99.)
                k=k[~((t>Z)&(f*far[k,None]<far[k,None]-3.)).any(1)]
            out[b][np.unique(own[k])]=True
    wide=out.copy()
    for d in (-2,-1,1,2): wide|=np.roll(out,d,0)
    print('seen from the road: on average',round(float(wide.mean()*n)),'of',n,'pieces, at most',int(wide.sum(1).max()))
    return dict(step=STEP,pits=sorted(pits),at=[np.packbits(r,bitorder='little').tobytes().hex() for r in wide])
