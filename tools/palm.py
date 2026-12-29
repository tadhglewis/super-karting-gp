"""Draws one leaf of a date palm, from its foot (left) to its tip: art/palm.png. The trees are put together in tools/stone.py.
Run: python3 tools/palm.py godot"""
import sys,numpy as np,cv2
W,H=2048,512; R=np.random.default_rng(6); im=np.zeros((H,W,3),'f4'); im[:]=(.12,.17,.06); al=np.zeros((H,W),'f4'); pt=lambda q:np.round(np.array(q)*16).astype('i4').reshape(-1,1,2)
for i in range(330):      # Narrow leaflets on both sides, longest in the first third, and they all lean to the tip
    f=(i//2)/165; s=1 if i%2 else -1; x=60+f*(W-190); L=(.20+.80*np.sin(np.pi*min(f*.9+.16,1))**.7)*H*.50*(1-.45*f**3); a=np.radians(62-34*f+R.uniform(-9,9)); d=np.array([np.cos(a),s*np.sin(a)]); L=min(L/np.sin(a)*.93,H*.49/np.sin(a)); p=np.array([x,H/2]); e=p+d*L; o=np.array([-d[1],d[0]])*R.uniform(4.2,6.2); m=p+d*L*.45
    g=np.array([.27,.36,.13])*R.uniform(.62,1.25)*np.array([R.uniform(.9,1.35),1,R.uniform(.8,1.1)]); q=[p-o*.5,m-o,e,m+o,p+o*.5]; cv2.fillPoly(im,[pt(q)],tuple(map(float,g)),cv2.LINE_AA,4); cv2.fillPoly(al,[pt(q)],1.,cv2.LINE_AA,4); cv2.fillPoly(im,[pt([p,m-o,e])],tuple(map(float,g*.72)),cv2.LINE_AA,4)
rib=[(0,H/2-13),(W-70,H/2-2),(W-70,H/2+2),(0,H/2+13)]; cv2.fillPoly(im,[pt(rib)],(.40,.40,.17),cv2.LINE_AA,4); cv2.fillPoly(al,[pt(rib)],1.,cv2.LINE_AA,4)
m=al>.3; near=cv2.GaussianBlur(im*m[...,None],(0,0),9); na=cv2.GaussianBlur(m.astype('f4'),(0,0),9); im=np.where(m[...,None],im,near/np.maximum(na,1e-3)[...,None])
cv2.imwrite(sys.argv[1]+'/art/palm.png',cv2.resize((np.clip(np.dstack([im[...,::-1],al]),0,1)*255).astype('u1'),(1024,256),interpolation=cv2.INTER_AREA))
