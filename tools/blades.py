"""Four strips of real grass, from the pictures art/clump.py makes, in one texture. Run: python3 tools/blades.py godot"""
import sys,numpy as np,cv2
from PIL import Image
A=np.zeros((1024,1024,4),'f4')
for i in range(4):
    q=cv2.resize(np.array(Image.open(f'art/out/clump_{i}.png')).astype('f4')/255,(1024,256),interpolation=cv2.INTER_AREA); al=q[...,3].copy(); c=q[...,:3]
    y=np.linspace(1,0,256)[:,None]; grey=np.clip(1-((c.max(-1)-c.min(-1))/(c.max(-1)+1e-4)-.10)/.12,0,1); dark=np.clip((.30-c.max(-1))/.10,0,1)
    al*=1-np.clip(cv2.GaussianBlur((grey*dark*(al>.3)).astype('f4'),(0,0),2)*3,0,1)*np.clip((y-.12)/.08,0,1)   # Seed heads that came out black
    b=c*al[...,None]; far=cv2.GaussianBlur(b,(0,0),24)/np.maximum(cv2.GaussianBlur(al,(0,0),24)[...,None],1e-3); near=cv2.GaussianBlur(b,(0,0),2); na=cv2.GaussianBlur(al,(0,0),2)[...,None]
    fill=np.where(na>.02,near/np.maximum(na,1e-3),far); A[i*256:i*256+256,:,:3]=np.where(al[...,None]>.5,c,fill); A[i*256:i*256+256,:,3]=np.clip(al*1.4,0,1)
A[...,:3]=np.clip(A[...,:3]*1.35,0,1)
im=Image.fromarray((np.clip(A,0,1)*255).astype('u1')); im.save(sys.argv[1]+'/art/blades.png'); print(A[...,:3][A[...,3]>.5].mean(0))
