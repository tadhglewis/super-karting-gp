"""Is the way clear, and is it closed? python3 tools/clear.py [track ...] (every track if none is named).
1. Whatever is drawn between 5 cm and 2 m above the track or the pit lane is in the way: you would drive through it.
2. Whatever wall stands there.
3. In a street (STREET in track.gd), a kart must not find a way out between the walls."""
import sys,json,os,re,numpy as np,cv2,zstandard
from scipy.spatial import cKDTree
G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','godot'); bad=0; STREET=re.findall(r'"(\w+)"',re.search(r'const STREET[^\n]*',open(G+'/game/track.gd').read())[0])
FLAT={'ground','far','track','kerb','water','river','pool','sidewalk'}
def groups(P,far=3.0):
    out=[]; left=np.ones(len(P),bool); t=cKDTree(P[:,:2])
    for i in range(len(P)):
        if left[i]: q=[j for j in t.query_ball_point(P[i,:2],far) if left[j]]; left[q]=False; out.append((P[i],len(q)))
    return out
for name in sys.argv[1:] or ['mooresville',*sorted(os.listdir(G+'/tracks'))]:
    D=G if name=='mooresville' else G+'/tracks/'+name; T=json.load(open(D+'/data/track.json')); N=T['n']; W=json.load(open(D+'/world/world.json')); PJ=json.load(open(D+'/data/pits.json')); HW=PJ['half']
    raw=np.frombuffer(zstandard.ZstdDecompressor().decompressobj().decompress(open(D+'/world/world.zst','rb').read()),'u1'); get=lambda r,t:raw[r[0]:r[0]+r[1]].copy().view(t)
    C=np.array(T['c']).reshape(-1,2); L,R=np.array(T['l']),np.array(T['r']); F=np.roll(C,-1,0)-np.roll(C,1,0); F/=np.linalg.norm(F,axis=1)[:,None]; LF=np.stack([-F[:,1],F[:,0]],1); tc=cKDTree(C); lane=np.r_[np.array(PJ['path'])[:,:2],np.array(PJ['out'])[:,:2]]; tl=cKDTree(lane)
    def gaps(p):      # Metres outside the track, metres from the middle of the pit lane
        d,i=tc.query(p); u=((p-C[i])*LF[i]).sum(1); return np.where(d>12,d-5,np.where(u>0,u-L[i],-u-R[i])),tl.query(p)[0]
    low=[]
    for m in W['meshes']:
        if m['mat'] in ('ground','track'): low.append(get(m['v'],'<f4').reshape(-1,3))
    low=np.concatenate(low); tg=cKDTree(low[:,[0,2]]); found={}
    def look(P,what):      # x, up, south
        q=P[:,[0,2]]*[1,-1]; g,l=gaps(q); ok=(g<-.15)|(l<HW-.35)
        if not ok.any(): return
        q,P,g,l=q[ok],P[ok],g[ok],l[ok]; k=tg.query(P[:,[0,2]],k=16)[1]; up=P[:,1]-low[k,1].max(1); ok=(up>(.05 if what!='paint' else .25))&(up<2.)
        if ok.any(): found.setdefault(what,[]).append(np.c_[q,up,g,l][ok])
    for m in W['meshes']:
        if m['mat'] in FLAT: continue
        v=get(m['v'],'<f4').reshape(-1,3); t=v[get(m['i'],'<i4').reshape(-1,3)]; e=np.max([np.linalg.norm(t[:,a]-t[:,b],axis=1) for a,b in ((0,1),(1,2),(2,0))],0); t=t[gaps(t.mean(1)[:,[0,2]]*[1,-1])[0]<e+20]; t=t[:200000]
        if not len(t): continue
        e=np.max([np.linalg.norm(t[:,a]-t[:,b],axis=1) for a,b in ((0,1),(1,2),(2,0))],0)
        for n in range(1,41):
            s=t[np.clip(np.ceil(e/.5),1,40)==n]
            if len(s): u=np.array([(i/n,j/n) for i in range(n+1) for j in range(n+1-i)]); look((s[:,None,0]+(s[:,1]-s[:,0])[:,None]*u[None,:,:1]+(s[:,2]-s[:,0])[:,None]*u[None,:,1:]).reshape(-1,3),m['mat'])
    for m in W['insts']:
        if m['kind'] in ('tuft','leaf'): continue
        b=get(m['b'],'<f4').reshape(m['count'],-1)[:,[3,7,11]]; look(np.concatenate([b+[0,.4,0],b+[0,1.,0]]),m['kind'])
    w=np.array([q[:6] for q in W['walls']],float); wm=(w[:,:2]+w[:,2:4])/2; g,l=gaps(wm); ok=(g<w[:,5]-.05)|(l<HW+w[:,5]-.05); 
    print('==',name,'half lane',HW,'walls in the way',int(ok.sum()),wm[ok][:4].round(1).tolist()); bad+=int(ok.sum())
    for k,q in found.items():
        for p,n in groups(np.concatenate(q))[:12]: print('  IN THE WAY %-9s at %.1f/%.1f, %.1f m up, %.1f outside the edge, %.1f from the lane (%d)'%(k,*p[:5],n)); bad+=1
    if name in STREET:
        S=4; x0,y0=C.min(0)-80; x1,y1=C.max(0)+80; w_,h_=int((x1-x0)*S),int((y1-y0)*S); X,Y=np.meshgrid(np.arange(w_)/S+x0,np.arange(h_)/S+y0); g,l=gaps(np.stack([X.ravel(),Y.ravel()],1)); g=g.reshape(X.shape); l=l.reshape(X.shape)
        shut=np.zeros((h_,w_),'u1'); P=lambda x,y:(int(round((x-x0)*S*16)),int(round((y-y0)*S*16)))
        for q in w: cv2.line(shut,P(*q[:2]),P(*q[2:4]),1,max(int((2*q[5]+1.0)*S),1),cv2.LINE_8,4)
        free=(shut==0).astype('u1'); n_,lab=cv2.connectedComponents(free,connectivity=4); on=np.unique(lab[(g<-1)&(free>0)]); reach=np.isin(lab,on[on>0]); out=reach&(g>14)&(l>HW+14)
        print('  ways out',int(out.sum()/S/S),'m2')
        if out.any():
            edge=reach&(np.abs(g-6)<.3)&(l>HW+5); 
            for p,n in groups(np.stack([X[edge],Y[edge],g[edge]],1),6.)[:10]: print('    past %.0f/%.0f'%tuple(p[:2]))
            bad+=1
sys.exit(bad>0)
