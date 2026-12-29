import numpy as np
from scipy.interpolate import splprep,splev
from scipy.ndimage import map_coordinates,gaussian_filter,gaussian_filter1d,median_filter
from PIL import Image,ImageDraw
z=np.load('zoom.npz'); I=gaussian_filter(z['I'],2.2); x0,x1,y0,y1,r=z['b']
W=[(-28,31),(-10,62),(8,95),(16,110),(8,118),(-15,122),(-34,124),(-50,113),(-80,88),(-112,65),(-115,53),(-103,39),(-86,33),(-76,42),(-73,65),(-62,78),(-38,97),(-22,99),(-15,90),(-22,76),(-45,46),(-75,8),(-85,3),(-110,10),(-143,20),(-148,30),(-139,50),(-140,68),(-136,82),(-115,100),(-80,118),(-68,135),(-72,155),(-88,167),(-104,166),(-120,150),(-145,105),(-170,60),(-184,40),(-186,25),(-175,8),(-150,-9),(-135,-19),(-118,-20),(-109,-32),(-101,-44),(-88,-50),(-74,-45),(-55,-16)]
def close(P,s,n=None):
    P=np.vstack([P,P[:1]]); t,_=splprep(P.T,s=s,per=True); L=np.hypot(*np.diff(np.array(splev(np.linspace(0,1,8001),t)),axis=1)).sum()
    u=np.linspace(0,1,8001); q=np.array(splev(u,t)); d=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=1)))]; n=n or int(round(L))
    uu=np.interp(np.arange(n)/n*L,d,u); return np.array(splev(uu,t)).T,L
C,L=close(np.array(W,float),0)
def nrm(C):
    T=np.roll(C,-1,0)-np.roll(C,1,0); T/=np.hypot(*T.T)[:,None]; return np.c_[-T[:,1],T[:,0]]
samp=lambda p:map_coordinates(I,[(p[...,1]-y0)/r-.5,(p[...,0]-x0)/r-.5],order=1,mode='nearest')
wm=lambda a,n:median_filter(a,n,mode='wrap'); wg=lambda a,s:gaussian_filter1d(a,s,mode='wrap')
for it in range(14):
    N=nrm(C); o=np.arange(0,9,.1); l=[]
    for s in(1,-1):
        v=samp(C[:,None]+s*o[None,:,None]*N[:,None]); hit=v>33000; hit[:,:15]=False
        d=np.where(hit.any(1),o[hit.argmax(1)],9.); l.append(d)
    a,b=l; w=a+b; ok=(w>6)&(w<11.5); base=np.median(w[ok])
    # at junctions the edge is missing: hold the side that is good, with the usual width
    a2=np.where(a>=6.8,np.minimum(base-np.minimum(b,base/2+1),a),a); b2=np.where(b>=6.8,np.minimum(base-np.minimum(a2,base/2+1),b),b)
    a2=wm(a2,9);b2=wm(b2,9); m=np.clip(wg((a2-b2)/2,2),-1.5,1.5); C,L=close(C+N*m[:,None]*.7,len(C)*(0.02 if it<13 else 0.004))
print('length',L,'width',base,np.percentile(a2+b2,[1,10,50,90,99]),'max shift',abs(m).max())
np.savez('track.npz',C=C,wl=wg(np.clip(a2,3.2,6),3)[:0],w=0)
# final widths on final C
N=nrm(C);l=[]
for s in(1,-1):
    v=samp(C[:,None]+s*o[None,:,None]*N[:,None]); hit=v>33000; hit[:,:15]=False; d=np.where(hit.any(1),o[hit.argmax(1)],9.)
    d=np.where(d>5.6,np.nan,d); i=np.arange(len(d)); g=~np.isnan(d); d=np.interp(i,i[g],d[g],period=len(d)); l.append(wg(wm(d,9),3))
np.savez('track.npz',C=C,a=l[0],b=l[1]); print('left/right',l[0].min(),l[0].max(),l[1].min(),l[1].max())
T=np.roll(C,-1,0)-np.roll(C,1,0); h=np.unwrap(np.arctan2(T[:,1],T[:,0])); k=wg(np.gradient(h),2); print('min radius',1/abs(k).max())
im=Image.open('zoom.png'); d=ImageDraw.Draw(im); s=1.3/r; f=lambda p:[tuple(q) for q in np.c_[(p[:,0]-x0)*s,(y1-p[:,1])*s]]
for p,c in((C,(255,255,0)),(C+N*l[0][:,None],(0,255,0)),(C-N*l[1][:,None],(0,200,255))): d.line(f(np.vstack([p,p[:1]])),fill=c,width=2)
for i in range(0,len(C),50): d.text(f(C[i:i+1])[0],str(i),fill=(255,0,255))
im.save('trace.png')
