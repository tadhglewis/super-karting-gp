"""Draws the pictures of garden plants: two hydrangeas in bloom, a leafy shrub and a tall one (art/plants.png), and the side of a clipped hedge (art/hedge.png).
Run: python3 tools/plants.py godot"""
import sys,numpy as np,cv2
D=sys.argv[1]; R=np.random.default_rng(4); S=1024
def leaf(im,al,c,ang,L,wd,col,fold):
    t=np.linspace(0,1,9); w=np.sin(np.pi*t**.8)*wd; d=np.array([np.cos(ang),np.sin(ang)]); o=np.array([-d[1],d[0]]); mid=c+d*(t[:,None]-.3)*L; pts=lambda q:np.round(q*16).astype('i4').reshape(-1,1,2)
    for s,f in ((1,1+fold),(-1,1-fold)): cv2.fillPoly(im,[pts(np.vstack([mid,(mid+o*s*w[:,None])[::-1]]))],tuple(float(v*f) for v in col),cv2.LINE_AA,4)
    cv2.polylines(im,[pts(mid)],False,tuple(float(v*1.45) for v in col),max(1,int(wd*.09)),cv2.LINE_AA,4); cv2.fillPoly(al,[pts(np.vstack([mid+o*w[:,None],(mid-o*w[:,None])[::-1]]))],1.,cv2.LINE_AA,4)
def head(im,al,c,r,col):
    """A flower head: a ball of small flowers with four petals."""
    cv2.circle(al,tuple(int(v) for v in c),int(r*.93),1.,-1,cv2.LINE_AA); cv2.circle(im,tuple(int(v) for v in c),int(r*.93),tuple(float(v*.35) for v in col),-1,cv2.LINE_AA); n=95
    for i in range(n):
        q=(i+.5)/n; rr=r*np.sqrt(1-q)*.97; a=i*2.39996+R.uniform(-.2,.2); p=c+rr*np.array([np.cos(a),np.sin(a)]); lit=.62+.50*np.sqrt(max(1-(rr/r)**2,0))-.32*(p[1]-c[1])/r; k=r*.135; t0=R.uniform(0,1.57); v=np.clip(np.array(col)*lit*R.uniform(.85,1.12),0,1)
        for j in range(4): e=p+k*.75*np.array([np.cos(t0+j*1.571),np.sin(t0+j*1.571)]); cv2.circle(im,tuple(int(z) for z in np.round(e*16)),int(k*.62*16),tuple(float(z) for z in v*R.uniform(.92,1.06)),-1,cv2.LINE_AA,4); cv2.circle(al,tuple(int(z) for z in np.round(e*16)),int(k*.62*16),1.,-1,cv2.LINE_AA,4)
        cv2.circle(im,tuple(int(z) for z in np.round(p*16)),int(k*.18*16),tuple(float(z) for z in v*.72),-1,cv2.LINE_AA,4)
def bush(heads,cols,L,n,tall=.80,green=(.20,.32,.10)):
    im=np.zeros((S,S,3),'f4'); im[:]=np.array(green)*.45; al=np.zeros((S,S),'f4'); rows=[]
    spots=[]
    while len(spots)<heads:
        a=R.uniform(.12,np.pi-.12); r=R.uniform(.12,.96); z=np.array([.5+.40*r*np.cos(a),1-tall*r*np.sin(a)*.93-.05]); spots.append(z) if all(np.hypot(*(z-w))>.098 for w in spots) else 0
    for i in range(n+heads):
        f=i>=n; a=R.uniform(0,np.pi); r=(R.uniform(0,1)**.5 if not f else R.uniform(.25,.90)); x=.5+.44*r*np.cos(a)*(1.0 if not f else .92); y=1-tall*r*np.sin(a)*(.95 if f else 1.)-.03; x,y=spots[i-n] if f else (x,y); rows.append((R.uniform(0,1)+(.9 if f else 0)-.35*r,f,x*S,y*S,r))
    for _,f,x,y,r in sorted(rows):
        c=np.array([x,y]); up=1-y/S
        if f: head(im,al,c,R.uniform(.050,.072)*S,cols[int(R.integers(len(cols)))])
        else: g=np.array(green)*(.35+.95*up+.35*r)*R.uniform(.75,1.3)*np.array([R.uniform(.9,1.25),1,R.uniform(.7,1.1)]); leaf(im,al,c,np.arctan2(y-S*.95,x-S*.5)+R.uniform(-.9,.9),L*R.uniform(.7,1.15)*S,L*.27*S*R.uniform(.8,1.1),g,R.uniform(.05,.22))
    return im,al
def cell(im,al,s=512):
    e=im.copy(); m=al>.5; k=cv2.inpaint((np.clip(im,0,1)*255).astype('u1'),(~m).astype('u1')*255,3,cv2.INPAINT_TELEA)/255. if False else e; near=cv2.GaussianBlur(e*al[...,None],(0,0),24); na=cv2.GaussianBlur(al,(0,0),24)[...,None]; e=np.where(al[...,None]>.4,e,near/np.maximum(na,1e-3)); q=np.dstack([np.clip(e,0,1),al]); return cv2.resize(q.astype('f4'),(s,s),interpolation=cv2.INTER_AREA)
PINK=[(.86,.30,.47),(.80,.22,.40),(.90,.52,.62),(.88,.40,.42),(.92,.80,.80)]; BLUE=[(.45,.47,.85),(.62,.55,.86),(.86,.84,.80),(.72,.66,.88),(.90,.60,.72)]
A=np.vstack([np.hstack([cell(*bush(25,PINK,.105,520)),cell(*bush(23,BLUE,.105,520))]),np.hstack([cell(*bush(0,PINK,.10,520,.86)),cell(*bush(0,PINK,.055,1500,.93,(.16,.25,.09)))])])
out=(np.clip(A,0,1)*255).astype('u1'); cv2.imwrite(D+'/art/plants.png',cv2.cvtColor(out,cv2.COLOR_RGBA2BGRA))
# the hedge: small leaves without an edge, so that it can repeat
im=np.zeros((S,S,3),'f4'); im[:]=(.018,.035,.010); al=np.zeros((S,S),'f4')
for i in range(5200):
    q=i/5200; c=R.uniform(0,S,2); g=np.array([.22,.32,.10])*(.22+.95*q)*R.uniform(.75,1.25)*np.array([R.uniform(.85,1.3),1,R.uniform(.7,1.2)]); a=R.uniform(0,6.283); L=R.uniform(30,46); f=R.uniform(.05,.25)
    for dx in (-S,0,S):
        for dy in (-S,0,S):
            if -60<c[0]+dx<S+60 and -60<c[1]+dy<S+60: leaf(im,al,c+[dx,dy],a,L,L*.30,g,f)
cv2.imwrite(D+'/art/hedge.png',cv2.cvtColor((np.clip(cv2.resize(im,(512,512),interpolation=cv2.INTER_AREA),0,1)*255).astype('u1'),cv2.COLOR_RGB2BGR))
