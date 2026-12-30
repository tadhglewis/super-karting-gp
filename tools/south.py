"""Draws the plants of the old South: two curtains of Spanish moss, a clump of ferns, an azalea in bloom: art/south.png, four pictures in one. The cards are placed in tools/city.py and geo/savannah/landmarks.py.
Run: python3 tools/south.py godot"""
import sys,numpy as np,cv2
S=1024; R=np.random.default_rng(11); pt=lambda q:np.round(np.array(q)*16).astype('i4').reshape(-1,1,2)
def line(im,al,P,w0,w1,c):
    """A strand that gets thinner along its way."""
    P=np.array(P,float); d=np.gradient(P,axis=0); d/=np.linalg.norm(d,axis=1)[:,None]+1e-9; o=np.stack([-d[:,1],d[:,0]],1)*np.linspace(w0,w1,len(P))[:,None]/2; q=np.vstack([P+o,(P-o)[::-1]]); cv2.fillPoly(im,[pt(q)],tuple(map(float,c)),cv2.LINE_AA,4); cv2.fillPoly(al,[pt(q)],1.,cv2.LINE_AA,4)
def moss(tails):
    im=np.zeros((S,S,3),'f4'); im[:]=(.20,.215,.165); al=np.zeros((S,S),'f4'); C=[(R.uniform(.12,.88)*S,R.uniform(.45,.97)) for _ in range(tails)]
    for i in range(1500):
        c,deep=C[int(R.integers(tails))]; x=c+R.normal()*S*.066; L=S*.94*deep*(1-min(abs(x-c)/(S*.25),.85))*R.uniform(.35,1.); y0=R.uniform(0,.30)*S*(R.random()<.7); n=9; f=np.linspace(0,1,n); a=R.uniform(6,26); X=x+(c-x)*f*.30+a*np.sin(f*R.uniform(4,9)+R.uniform(0,6)); g=np.array([.285,.30,.25])*R.uniform(.4,1.2)*(1-.25*(i<700)); X=np.clip(X,8,S-8); line(im,al,np.stack([X,np.minimum(y0+f*L,S-8)],1),R.uniform(6,11),3,g)
    return im,al
def fern():
    im=np.zeros((S,S,3),'f4'); im[:]=(.05,.09,.03); al=np.zeros((S,S),'f4')
    for i in range(64):      # Fronds that come out of one foot and bend over
        t=R.uniform(-1.25,1.25); L=S*R.uniform(.55,.92)*(1-.16*abs(t)); n=14; f=np.linspace(0,1,n); x=S/2+np.sin(t*(1+.35*f))*L*f*.62; y=S-10-L*f*np.cos(t*.72)+S*.30*f**2.4*abs(t); P=np.stack([np.clip(x,30,S-30),np.clip(y,20,S-6)],1); g=np.array([.095,.20,.055])*R.uniform(.55,1.5)*np.array([R.uniform(.9,1.4),1,1])
        for j in range(1,n):
            for h in (0,.5):
                q=P[j-1]+(P[j]-P[j-1])*h; d=P[j]-P[j-1]; d/=np.linalg.norm(d)+1e-9; w=S*.085*np.sin(np.pi*min((j+h)/n*.92+.10,1))
                for s in (1,-1): e=q+(np.array([-d[1],d[0]])*s*.85+d*.55)*w; line(im,al,[q,(q+e)/2,e],15,5,g*(1. if s>0 else .74))
        line(im,al,P,7,3,g*.7)
    return im,al
def azalea():
    im=np.zeros((S,S,3),'f4'); im[:]=(.05,.09,.035); al=np.zeros((S,S),'f4')
    for i in range(2600):
        t=R.uniform(0,np.pi); r=np.sqrt(R.random())*S*.47; q=np.array([S/2+np.cos(t)*r,S-8-np.sin(t)*r*1.42*(.95+.05*np.sin(t*7))]); q[1]=np.clip(q[1],24,S-20); up=1-q[1]/S; a=R.uniform(0,6.28)
        if i>900 and R.random()<.24: c=np.array([.78,.20,.36]) if R.random()<.7 else np.array([.88,.52,.62]); c=c*R.uniform(.7,1.1); [cv2.ellipse(im,(int(q[0]+9*np.cos(a+k*1.257)),int(q[1]+9*np.sin(a+k*1.257))),(11,8),float(np.degrees(a+k*1.257)),0,360,tuple(map(float,c*(1-.08*k))),-1,cv2.LINE_AA) for k in range(5)]; cv2.circle(al,(int(q[0]),int(q[1])),18,1.,-1,cv2.LINE_AA)
        else: g=np.array([.11,.20,.06])*R.uniform(.55,1.35)*(.55+.75*up); cv2.ellipse(im,(int(q[0]),int(q[1])),(24,11),float(np.degrees(a)),0,360,tuple(map(float,g)),-1,cv2.LINE_AA); cv2.ellipse(al,(int(q[0]),int(q[1])),(24,11),float(np.degrees(a)),0,360,1.,-1,cv2.LINE_AA)
    return im,al
Q=[moss(7),moss(5),fern(),azalea()]; O=[]
for im,al in Q:      # Colour runs on under the clear parts, so that small sizes get no dark edge
    m=al>.3; near=cv2.GaussianBlur(im*m[...,None],(0,0),12); na=cv2.GaussianBlur(m.astype('f4'),(0,0),12); im=np.where(m[...,None],im,np.where(na[...,None]>1e-3,near/np.maximum(na,1e-3)[...,None],im)); O.append(cv2.resize(np.dstack([np.clip(im*1.35,0,1),al]),(512,512),interpolation=cv2.INTER_AREA))
A=np.vstack([np.hstack(O[:2]),np.hstack(O[2:])]); cv2.imwrite(sys.argv[1]+'/art/south.png',(np.clip(A[...,[2,1,0,3]],0,1)*255).astype('u1'))
