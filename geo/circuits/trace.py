# trace.py nc|pk : pulls rough points onto the middle of the tarmac in the scan. Writes <id>_track.npz and a picture
import sys,numpy as np
from scipy.interpolate import splprep,splev
from scipy.ndimage import map_coordinates,gaussian_filter,gaussian_filter1d,median_filter
from PIL import Image,ImageDraw
W=dict(nc=[(-120,45),(-90,97),(-60,152),(-50,170),(0,195),(25,205),(35,195),(25,178),(-10,143),(-38,118),(-42,102),(-30,70),(-23,55),(-35,44),(-55,55),(-72,62),(-85,42),(-100,17),(-115,-10),(-108,-25),(-95,-20),(-70,3),(-48,23),(-20,18),(20,12),(29,25),(22,47),(5,75),(-7,102),(5,115),(40,145),(70,167),(95,155),(125,140),(132,128),(122,117),(90,121),(68,137),(52,130),(45,112),(53,100),(80,95),(102,91),(108,78),(90,45),(65,0),(43,-38),(28,-50),(0,-35),(-42,-9),(-55,-18),(-72,-50),(-90,-65),(-125,-45),(-155,-28),(-157,-12)],
 pk=[(-100,-46),(-65,-78),(-45,-82),(-28,-70),(-15,-57),(8,-53),(22,-57),(40,-57),(70,-48),(100,-37),(130,-28),(142,-12),(145,3),(135,15),(118,14),(90,0),(62,-12),(45,-3),(45,9),(75,24),(110,38),(121,52),(110,69),(85,62),(45,45),(15,34),(5,22),(7,2),(2,-18),(-15,-33),(-40,-36),(-65,-31),(-75,-15),(-82,0),(-95,6),(-108,-4),(-122,-2),(-130,12),(-118,23),(-85,29),(-60,14),(-38,-4),(-25,3),(-25,20),(-35,40),(-60,50),(-78,55),(-110,46),(-150,36),(-172,28),(-175,12),(-160,2),(-130,-22)])
k=sys.argv[1]; z=np.load(k+'_zoom.npz'); I=gaussian_filter(z['I'],2.0); x0,x1,y0,y1,r=z['b']
def close(P,s,n=None):
    P=np.vstack([P,P[:1]]); t,_=splprep(P.T,s=s,per=True); u=np.linspace(0,1,12001); q=np.array(splev(u,t)); d=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=1)))]; L=d[-1]; n=int(round(L)); return np.array(splev(np.interp(np.arange(n)/n*L,d,u),t)).T,L
C,L=close(np.array(W[k],float),0)
def nrm(C): T=np.roll(C,-1,0)-np.roll(C,1,0); T/=np.hypot(*T.T)[:,None]; return np.c_[-T[:,1],T[:,0]]
samp=lambda p:map_coordinates(I,[(p[...,1]-y0)/r-.5,(p[...,0]-x0)/r-.5],order=1,mode='nearest')
mid=np.median(samp(C)); grass=np.percentile(I,75); TH=(mid+grass)/2; print('tarmac',mid,'grass',grass)
wm=lambda a,n:median_filter(a,n,mode='wrap'); wg=lambda a,s:gaussian_filter1d(a,s,mode='wrap'); o=np.arange(0,9,.1)
def sides(C):
    N=nrm(C); out=[]
    for s in(1,-1):
        v=samp(C[:,None]+s*o[None,:,None]*N[:,None]); hit=v>TH; hit[:,:12]=False; out.append(np.where(hit.any(1),o[hit.argmax(1)],9.))
    return N,out
for it in range(24):
    N,(a,b)=sides(C); w=a+b; ok=(w>5)&(w<12); base=np.median(w[ok]); lim=base/2+1.4
    a2=np.where(a>=lim,np.minimum(base-np.minimum(b,lim),a),a); b2=np.where(b>=lim,np.minimum(base-np.minimum(a2,lim),b),b); m=np.clip(wg((wm(a2,9)-wm(b2,9))/2,2),-1.5,1.5); C,L=close(C+N*m[:,None]*.7,len(C)*(.02 if it<22 else .004))
# Where another road joins there is no edge to see: leave those points out and carry the curve and the widths across
Z=dict(nc=[(-98,90,13),(-68,140,16),(-53,160,15),(-48,-10,11)],pk=[(-160,40,17),(-27,38,15),(-19,-33,9)])[k]
drop=np.zeros(len(C),bool)
for zx,zy,zr in Z: drop|=np.hypot(C[:,0]-zx,C[:,1]-zy)<zr
i0=int(np.argmax(~drop&np.roll(drop,1))); C=np.roll(C,-i0,0); drop=np.roll(drop,-i0)
K=C[~drop]; K=K[::3]; C,L=close(K,len(K)*.004); drop=np.zeros(len(C),bool)
for zx,zy,zr in Z: drop|=np.hypot(C[:,0]-zx,C[:,1]-zy)<zr
N,l=sides(C); l=[np.where(drop,9.,q) for q in l]; W2=[]
for d in l: d=np.where(d>base/2+1.2,np.nan,d); i=np.arange(len(d)); g=~np.isnan(d); W2.append(wg(wm(np.interp(i,i[g],d[g],period=len(d)),9),3))
T=np.roll(C,-1,0)-np.roll(C,1,0); h=np.unwrap(np.arctan2(T[:,1],T[:,0])); kk=wg(np.gradient(h),2)
print(k,'length',round(L,1),'width',round(base,2),'halves',[(round(float(q.min()),1),round(float(q.max()),1)) for q in W2],'last shift',abs(m).max().round(2),'tightest m',(1/abs(kk).max()).round(1))
np.savez(k+'_track.npz',C=C,a=W2[0],b=W2[1]); im=Image.open(k+'_crop.png'); s=im.width/(x1-x0); d=ImageDraw.Draw(im); f=lambda p:[tuple(q) for q in np.c_[(p[:,0]-x0)*s,(y1-p[:,1])*s]]
for p,c in((C,(255,220,0)),(C+N*W2[0][:,None],(0,220,0)),(C-N*W2[1][:,None],(0,180,255))): d.line(f(np.vstack([p,p[:1]])),fill=c,width=3)
im.save(k+'_trace.png')
