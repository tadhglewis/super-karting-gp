import sys,glob,numpy as np
from PIL import Image
f=sorted(glob.glob(sys.argv[1])); a=0
for p in f:
    x=np.asarray(Image.open(p).convert('RGB'),dtype=np.float32)/255; a=a+np.where(x<=.04045,x/12.92,((x+.055)/1.055)**2.4)
a/=len(f); y=np.where(a<=.0031308,a*12.92,1.055*a**(1/2.4)-.055)
Image.fromarray((y*255+.5).clip(0,255).astype('uint8')).save(sys.argv[2]); print(len(f))
