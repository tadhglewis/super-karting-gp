"""Skies for other times of day and for rain, from Poly Haven (CC0). python3 tools/skies.py <folder with the 2k .hdr files>
The same way of packing as sky.png in tools/textures.py: 8 bits hold up to 8 times white, as a cube root. Each is made as bright as the afternoon one first; world.gd sets how bright it is in the game."""
import cv2,sys,os,numpy as np
from PIL import Image
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../godot/art/')
now=(np.asarray(Image.open(O+'sky.png').resize((1024,275)))/255.)**3*8; to=np.median(now.mean(-1))
for name,out in dict(industrial_sunset_puresky='sky_morning',kloofendal_48d_partly_cloudy_puresky='sky_midday',belfast_sunset_puresky='sky_sunset',kloppenheim_02_puresky='sky_night',mud_road_puresky='sky_rain').items():
    a=cv2.imread(f'{sys.argv[1]}/{name}_2k.hdr',-1)[...,::-1]; a=a[:550]*to/np.median(a[:512].mean(-1)); l=cv2.GaussianBlur(a.mean(-1),(0,0),4); y,x=np.unravel_index(np.argmax(l),l.shape)
    Image.fromarray(np.clip(np.cbrt(np.clip(a/8,0,1))*255+np.random.default_rng(1).uniform(-.5,.5,a.shape[:2]+(1,))+.5,0,255).astype('u1')).save(O+out+'.png'); print(out,'brightest at %.3f'%(x/2048),os.path.getsize(O+out+'.png')//1024,'KB')
