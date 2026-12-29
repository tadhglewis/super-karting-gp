import sys,numpy as np
from scipy.stats import binned_statistic_2d as bs
from scipy.ndimage import distance_transform_edt as edt
from PIL import Image,ImageDraw
k,x0,x1,y0,y1,r,s=sys.argv[1],*map(float,sys.argv[2:8]); P=np.load(k+'.npy',mmap_mode='r'); g=P[(P[:,4]==2)&(P[:,0]>x0)&(P[:,0]<x1)&(P[:,1]>y0)&(P[:,1]<y1)]
w,h=round((x1-x0)/r),round((y1-y0)/r); im=bs(g[:,1],g[:,0],g[:,3],'mean',[h,w],[[y0,y1],[x0,x1]])[0]; i=edt(np.isnan(im),return_distances=False,return_indices=True); im=im[tuple(i)]
np.savez(k+'_zoom.npz',I=im.astype('f4'),b=np.array([x0,x1,y0,y1,r])); a,b=np.percentile(im,[2,98]); I=Image.fromarray((np.clip((im[::-1]-a)/(b-a),0,1)*255).astype('u1')).resize((int((x1-x0)*s),int((y1-y0)*s))).convert('RGB'); d=ImageDraw.Draw(I)
for x in range(int(x0//50*50+50),int(x1),50): d.line([((x-x0)*s,0),((x-x0)*s,I.height)],fill=(255,120,0) if x%100==0 else (90,140,255),width=1); d.text(((x-x0)*s+2,2),str(x),fill=(255,0,0))
for y in range(int(y0//50*50+50),int(y1),50): d.line([(0,(y1-y)*s),(I.width,(y1-y)*s)],fill=(255,120,0) if y%100==0 else (90,140,255),width=1); d.text((2,(y1-y)*s+2),str(y),fill=(255,0,0))
I.save(k+'_crop.png'); z=g[:,2]; print(k,len(g)/((x1-x0)*(y1-y0)),'ground heights',np.percentile(z,[1,50,99]))
