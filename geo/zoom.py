import numpy as np
from scipy.stats import binned_statistic_2d as bs
from scipy.ndimage import distance_transform_edt, gaussian_filter
from PIL import Image,ImageDraw
P=np.load('moor.npy'); x0,x1,y0,y1=-215,75,-80,205; r=0.25
g=P[(P[:,4]==2)&(P[:,0]>x0)&(P[:,0]<x1)&(P[:,1]>y0)&(P[:,1]<y1)]
nx,ny=int((x1-x0)/r),int((y1-y0)/r)
def grid(v,s='mean'):
    a=bs(g[:,1],g[:,0],v,s,[ny,nx],[[y0,y1],[x0,x1]])[0]
    i=distance_transform_edt(np.isnan(a),return_distances=False,return_indices=True); return a[tuple(i)]
I=grid(g[:,3],'median'); Z=grid(g[:,2]); np.savez('zoom.npz',I=I,Z=Z,b=[x0,x1,y0,y1,r])
print(len(g)/((x1-x0)*(y1-y0)),'pts/m2',np.percentile(I,[2,10,50,90,98]),np.percentile(Z,[1,50,99]))
a=I[::-1]; im=Image.fromarray(np.clip((a-2000)/(np.percentile(I,97)-2000)*255,0,255).astype('u1')).convert('RGB')
im=im.resize((nx*13//10,ny*13//10),Image.LANCZOS); d=ImageDraw.Draw(im); s=1.3/r
for x in range(-200,75,20): d.line([( (x-x0)*s,0),((x-x0)*s,im.height)],fill=(255,60,60) if x%100==0 else (110,60,160)); d.text(((x-x0)*s+2,2),str(x),fill=(255,0,0))
for y in range(-80,205,20): d.line([(0,(y1-y)*s),(im.width,(y1-y)*s)],fill=(255,60,60) if y%100==0 else (110,60,160)); d.text((2,(y1-y)*s+1),str(y),fill=(255,0,0))
im.save('zoom.png'); print(im.size)
