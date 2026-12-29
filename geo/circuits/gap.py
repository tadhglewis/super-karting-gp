# Drivable room along the route, from the scan: lowest thing 0.25-3 m above ground each side of the middle, and building outlines
import json,sys,numpy as np
from scipy.stats import binned_statistic_2d as bs
from scipy.ndimage import distance_transform_edt as edt,gaussian_filter as gf
k=sys.argv[1]; J=json.load(open(k+'_route.json')); C=np.array(J['route']); P=np.load(k+'.npy',mmap_mode='r'); h=450; r=.5; n=1800
g=P[P[:,4]==2]; Z=bs(g[:,1],g[:,0],g[:,2],'min',[n,n],[[-h,h]]*2)[0]; hole=edt(np.isnan(Z),return_distances=True,return_indices=True); Zf=gf(Z[tuple(hole[1])],1.5)
o=np.arange(-12,12.1,.5); d=np.roll(C,-3,0)-np.roll(C,3,0); d/=np.hypot(*d.T)[:,None]; N=np.c_[-d[:,1],d[:,0]]; Q=C[:,None]+o[None,:,None]*N[:,None]
at=lambda A:A[np.clip(((Q[...,1]+h)/r).astype(int),0,n-1),np.clip(((Q[...,0]+h)/r).astype(int),0,n-1)]
z=at(Zf); q=P[(P[:,4]!=2)&(P[:,4]!=7)&(P[:,4]!=18)]; ix=((q[:,1]+h)/r).astype(int).clip(0,n-1); iy=((q[:,0]+h)/r).astype(int).clip(0,n-1); up=q[:,2]-Zf[ix,iy]
W=np.zeros((n,n)); m=(up>.4)&(up<2.6); np.add.at(W,(ix[m],iy[m]),1); w=at(W)
print(k,'ground heights along lap',z[:,24].min(),z[:,24].max(),'steepest %',100*np.abs(np.gradient(gf(z[:,24],6))).max(),'share of lap without ground point within 2 m',(at(hole[0])[:,24]>4).mean())
for i in range(0,len(C),60):
    s=w[i:i+60].mean(0); zz=np.median(z[i:i+60],0); print(i,C[i].round().astype(int).tolist(),''.join('#' if a>.6 else '+' if a>.2 else '.' for a in s),'kerb/slope cm',(100*(zz-zz[24]))[::6].round().astype(int).tolist())
