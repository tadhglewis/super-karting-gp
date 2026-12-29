"""Paints the driver's suit, gloves, boots and helmets. python3 driver_paint.py <folder of driver3.py> <godot/art>
driver_paint: red = team colour one, green = team colour two, blue = grey ink where there is neither. driver_relief: normal (r, g), shade (b). driver_helmet: four designs under each other, painted the same way."""
import sys,math,json,numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont,ImageFilter
D,O=sys.argv[1:3]; N=2048; K=1.055; FT='/root/kart/godot/fonts/BarlowCondensed-'
q=np.load(D+'/tris.npz'); uv,P,T,M=q['uv'],q['p'],q['t'],q['m']
pos=np.zeros((N,N,3),np.float32); tpo=np.zeros((N,N,3),np.float32); reg=np.full((N,N),-1,np.int8)
for u,p,t,m in zip(uv,P,T,M):       # every pixel learns its place on the standing and on the sitting driver
    a=np.stack([u[:,0]*N-.5,(1-u[:,1])*N-.5],1); x0,y0=np.maximum(np.floor(a.min(0)-1.5),0).astype(int); x1,y1=np.minimum(np.ceil(a.max(0)+2.5),N).astype(int)
    if x1<=x0 or y1<=y0: continue
    X,Y=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1)); d=(a[1,0]-a[0,0])*(a[2,1]-a[0,1])-(a[2,0]-a[0,0])*(a[1,1]-a[0,1])
    if abs(d)<1e-9: continue
    b=((X-a[0,0])*(a[2,1]-a[0,1])-(a[2,0]-a[0,0])*(Y-a[0,1]))/d; c=((a[1,0]-a[0,0])*(Y-a[0,1])-(X-a[0,0])*(a[1,1]-a[0,1]))/d; g=1.6/max(math.sqrt(abs(d)),1.); g=min(g,.6); k=(b>-g)&(c>-g)&(b+c<1+g); k2=k&((reg[y0:y1,x0:x1]<0)|((b>=0)&(c>=0)&(b+c<=1)))
    w=np.stack([1-b-c,b,c],-1); reg[y0:y1,x0:x1][k2]=m; pos[y0:y1,x0:x1][k2]=(w@p)[k2]; tpo[y0:y1,x0:x1][k2]=(w@t)[k2]
x,y,z=[tpo[...,i]/K for i in range(3)]; ax=np.abs(x); side=np.sign(x); S=reg==0; R=np.zeros((N,N)); G=np.zeros((N,N)); B=np.full((N,N),.055); H=np.zeros((N,N))    # H: height in millimetres
sm=lambda a,b,v:np.clip((v-a)/(b-a),0,1)**2*(3-2*np.clip((v-a)/(b-a),0,1)); band=lambda v,c,w,f=.0006:sm(w/2+f,w/2-f,np.abs(v-c))
def lay(mask,r=0,g=0,b=0):
    global R,G,B
    m=np.clip(mask,0,1); R=R*(1-m)+r*m; G=G*(1-m)+g*m; B=B*(1-m)+b*m
def axis(a,b):    # along, around (0 is outward), for a limb
    a,b=np.array(a,float),np.array(b,float); d=(b-a); L=np.linalg.norm(d); d/=L; v=np.stack([ax,y,z],-1)-a; s=v@d; v=v-s[...,None]*d; o=np.array([1,0,.35]); o-=d*(o@d); o/=np.linalg.norm(o); f=np.cross(d,o); return s,np.arctan2(v@f,v@o),L
sh,el,wr=(.168,.015,.525),(.313,.013,.349),(.431,.176,.245); s1,a1,L1=axis(sh,el); s2,a2,L2=axis(el,wr); s3,a3,L3=axis((.110,.012,.049),(.158,.032,-.369)); s4,a4,L4=axis((.158,.032,-.369),(.22,0,-.745))
arm=S&(ax>.185)&(z>.10); arm|=S&(ax>.15)&(z>.40)&(ax*.77+(z-.525)*-.64>.155*.77+.0); fore=arm&(s2>0); up=arm&~fore; leg=S&(z<-.02)&~arm; tor=S&~arm&~leg; front=y>.0
# base colours: team colour one, the second colour on the sleeves, dark sides and insides
lay(S,1,0,0)
sidep=tor&(ax>.115+.05*np.abs(z-.12)); lay(sidep*1.,0,0,.045)
lay(tor*sm(.405,.407,z+.10*ax-.0)*1.,0,1,0); lay(tor*band(z+.10*ax,.398,.008),0,0,.9)
lay(up*1.,0,1,0); sw=np.sin(a1*1.0+s1*9); lay(up*sm(.0,.01,s1-.115-.02*np.cos(a1))*1.,1,0,0); lay(up*band(s1-.02*np.cos(a1),.110,.009),0,0,.9)
lay(fore*1.,1,0,0); lay(fore*sm(.0,.004,s2-.135+.03*np.cos(a2)),0,0,.82); lay(fore*band(s2+.03*np.cos(a2),.128,.007),0,0,.05)
ek=sm(-.06,.06,s2); inv=np.where(arm,cv2.GaussianBlur((np.cos(a1)*(1-ek)+np.cos(a2)*ek).astype(np.float32),(0,0),1.5),1.); crook=arm*sm(.075,.045,np.abs(s2)); inner=(inv<-.62)&(crook<.5); lay((arm&inner)*1.,0,0,.05)
lay(leg*1.,1,0,0); ca=np.where(z>-.369,np.cos(a3),np.cos(a4)); lay(leg*sm(.62,.64,ca),0,0,.82); lay(leg*sm(.80,.815,ca),0,1,0); lay(leg*sm(-.35,-.38,ca),0,0,.045); lay(leg*sm(-.475,-.479,z+.03*ca),0,0,.05)
lay((tor&(z<.075)&(z>.045))*1.,0,0,.05)
# sewing: a groove with a row of stitches at each side
def seam(v,along,mask,w=.0012):
    global H,B
    H=H-mask*1.1*np.exp(-(v/.0016)**2)
    for o in(-.0042,.0042): st=mask*np.exp(-((v-o)/.0007)**2)*(np.sin(along*2*math.pi/.0042)>-.2); H+=st*.35; H-=mask*.25*np.exp(-((v-o)/.0016)**2); B=np.maximum(B,st*.28)
quilt=arm&~inner; 
seam(z-.050,x,tor); seam(z-.078,x,tor); seam((ax-.115-.05*np.abs(z-.12)),z,tor&front); seam(z+.10*ax-.398,x,tor&front); seam(ax-.152,z,(S&(z>.42)&(z<.56))*1.)
seam(s1-.02*np.cos(a1)-.110,a1*.05,up); seam(s2+.03*np.cos(a2)-.131,a2*.04,fore); seam((ca-.63)*.07,z,leg); seam(z+.03*ca+.477,ca*.08,leg); seam((inv+.62)*.045,np.where(fore,s2,s1),arm)
# ribbed stretch panels: small of the back, knees, elbows, under the arms
def rib(m,v,p=.0085,h=.42): global H; H+=m*h*np.sin(v*2*math.pi/p)
kn=leg&(np.abs(z+.36)<.045)&(ca>-2)&(y>.02); lay(kn*1.,0,0,.06); rib(kn,z); rib(tor&~front&(z>.09)&(z<.20),z); lay((tor&~front&(z>.09)&(z<.20))*1.,0,0,.05); rib(arm&inner,np.where(fore,s2,s1)); seam(np.abs(z+.36)-.045,x,leg&(y>.02))
# quilting on the shoulders
sho=S&(z>.46)&(ax<.2)&(ax>.05); d1=(ax+z)*.7071; d2=(ax-z)*.7071
for d in(d1,d2): H-=sho*.5*np.exp(-(((d/.016+.5)%1-.5)*.016/.0011)**2)
# zip and its flap, belt loop
zp=tor&front; H+=zp*.7*sm(.016,.0145,np.abs(x-.004)); seam(np.abs(x-.004)-.0145,z,zp&(z<.56)); H+=zp*(np.abs(x)<.003)*.6*np.sin(z*2*math.pi/.0034)*0
# weave and the small dents every cloth has
rs=np.random.RandomState(4)
def nz(sz,k):
    a=cv2.resize(rs.rand(sz,sz).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC); return (a-.5)*k
H+=S*(nz(70,.30)+nz(420,.03))
# creases of a loose sleeve: they run round the arm at a slant, close together behind the elbow and above the cuff, few on the flat of the forearm
def crease(s,a,seed,lam,L):
    r=np.random.RandomState(seed); w=s/lam; 
    for k,c in((1,.55),(2,.35),(3,.22)): w=w+c*np.sin(k*a+r.rand()*6.28+s*(9+14*r.rand()))
    w=w+.35*np.sin(s*70+a*2+r.rand()*6); amp=.35+.65*np.clip(.5+.8*np.sin(a*2+s*41+r.rand()*6)+.5*np.sin(a*3-s*67+r.rand()*6),0,1); t=np.abs((w%1)-.5)*2; return amp*(np.exp(-(t/.30)**2)-.42*np.exp(-((t-.62)/.26)**2))
edge=lambda s,a,b: np.exp(-(s/a)**2)+np.exp(-((s-b)/a)**2)
fold=up*crease(s1,a1,3,.038,L1)*(.55+.9*np.clip(edge(s1,.07,L1),0,1))+fore*crease(s2,a2,8,.034,L2)*(.5+1.0*np.clip(edge(s2,.06,L2-.02),0,1)); fold+=tor*crease(z*1.0+.25*x,np.arctan2(y,x*1.3),12,.052,.5)*.5
fold=np.where(S,fold,0)*(1-.55*crook); H+=fold*2.3
def word(t,f,size,ital=0):
    F=ImageFont.truetype(FT+f+'.ttf',size); b=F.getbbox(t); im=Image.new('L',(b[2]-b[0]+8,b[3]-b[1]+8)); ImageDraw.Draw(im).text((4-b[0],4-b[1]),t,font=F,fill=255); return np.asarray(im)/255.
def stamp(t,U,V,mask,w,col,f='ExtraBoldItalic',back=None,pad=.18):   # t a word or picture, U,V in metres from its middle, w its width
    a=word(t,f,150) if isinstance(t,str) else t; h=w*a.shape[0]/a.shape[1]; pu,pv=(U/w+.5)*(a.shape[1]-1),(.5-V/h)*(a.shape[0]-1)
    if back is not None:
        e=h*pad; bx=mask*(sm(e*1.0+h/2,h/2+e*1.0-.0008,np.abs(V)))*(sm(w/2+e*1.4,w/2+e*1.4-.0008,np.abs(U))); lay(bx,*back); 
        global H; H+=bx*.5; ed=np.minimum(h/2+e-np.abs(V),w/2+e*1.4-np.abs(U)); H+=mask*.35*np.exp(-((ed-.0012)/.0006)**2)
    k=(pu>=0)&(pu<=a.shape[1]-1)&(pv>=0)&(pv<=a.shape[0]-1)&(mask>0); v=cv2.remap(cv2.GaussianBlur(a.astype(np.float32),(0,0),max(.4,a.shape[1]/(w*1500)/2.2)),pu.astype(np.float32),pv.astype(np.float32),cv2.INTER_LINEAR); lay(v*k,*col); H+=v*k*.12
# made-up sponsors, the same as on the banners round the track
f=tor&(y>.0); b=tor&(y<.0)
lay(f*band(z,.345,.058)*(ax<.150),0,0,.045); seam(np.abs(z-.345)-.029,x,f&(ax<.15)); stamp('SUPER KARTING GP',-x,z-.345,f,.215,(0,0,.93)); stamp('NOVA TYRES',-(x+.058),z-.283,f&(x<.0),.082,(0,0,.04),'Bold',(0,0,.90)); stamp('LOW SUN',-(x-.064),z-.283,f&(x>0),.072,(0,0,.93),'ExtraBoldItalic',(0,0,.05)); stamp('SLIPSTREAM OIL',-x,z-.225,f,.15,(0,0,.93),'ExtraBoldItalic',(0,0,.05)); stamp('GRIPP',-x,z-.150,f,.105,(0,0,.05),'ExtraBoldItalic',(0,0,.90))
# What shows above the seat: a dark yoke over the shoulders with white piping, the name across the shoulder blades, stretch panels beside the arms
bz=z+.16*ax*ax/.17; lay(b*sm(.512,.514,bz)*(ax<.21),0,0,.045); lay(b*band(bz,.510,.006),0,0,.93); lay(b*band(bz,.502,.007),1,0,0); seam(bz-.506,x,b*1.); seam(ax-.139,z,b*(z<.505)*(z>.40)); seam(x,z,b*(z>.512)); stamp('GRIPP',x,z-.32,b,.13,(0,0,.92),'ExtraBoldItalic',(0,0,.05)); stamp('NOVA TYRES',x,z-.255,b,.15,(0,0,.05),'Bold',(0,0,.9))
rr=.052
for t,at,w,c,bk in(('GRIPP',.045,.066,(0,0,.92),(0,0,.045)),('NOVA',.078,.050,(0,0,.05),(0,0,.90)),('LOW SUN',.152,.066,(0,0,.92),None),('SLIPSTREAM',.190,.074,(0,0,.92),None)): stamp(t,a1*rr*-side,-(s1-at),up*(np.abs(a1)<1.2),w,c,'ExtraBoldItalic',bk)
stamp('SUPER KARTING GP',s2-.070,a2*.042*-side,fore*(np.abs(a2)<1.2)*(x>0),.085,(0,0,.93)); stamp('SUPER KARTING GP',-(s2-.070),a2*.042*-side*-1,fore*(np.abs(a2)<1.2)*(x<0),.085,(0,0,.93))
for sg,t in((1,'NOVA TYRES'),(-1,'SUPER KARTING GP')):      # read from in front of the kart, down the thigh
    m=leg&(np.sign(x)==sg)&(z>-.30)&(y>.03); stamp(t,-(x-sg*.128),z+.19,m,.074,(0,0,.93),'ExtraBoldItalic',(0,0,.05))
lay(S*(z>.575)*(ax<.12),0,0,.04)      # balaclava
for s_,sg in(('L',-1),('R',1)):      # what shows past the gauntlet belongs to the glove
    I_=json.load(open('/root/kart/art/driver.json')); w_=np.array(I_['hand'+s_]); d_=w_-np.array(I_['elbow'+s_]); d_/=np.linalg.norm(d_); q=S&(pos[...,0]*sg>0)&(((pos-w_)@d_)>-.012)&(np.linalg.norm(pos-w_,axis=-1)<.16); lay(q*1.,0,0,.045)
# gloves: dark, a coloured back, printed grip, seams along the fingers
g=reg==1; px,py,pz=[pos[...,i] for i in range(3)]; lay(g*1.,0,0,.045); s5,a5,_=axis(wr,(.461,.248,.189)); back=np.cos(a5-1.0); print('glove',np.percentile(a5[g],[5,50,95]),np.percentile(s5[g],[5,50,95])); 
# The back of the hand is the side away from the wheel, seen in the pose it is modelled in
ax_=np.array([0,.60,-.72]); ax_/=np.linalg.norm(ax_); rel=pos-np.array([0,.120,.515]); al=rel@ax_; rad=np.linalg.norm(rel-al[...,None]*ax_,axis=-1)-.165; ur=np.array([0,.72,.60])/np.linalg.norm([.72,.60]); up_=rel@ur
bk=g*sm(.018,.022,rad)*sm(-.090,-.086,al)*sm(.034,.030,al); lay(bk,1,0,0); lay(bk*band(al+.55*up_,.004,.011),0,0,.90); lay(bk*band(al+.55*up_,.018,.006),0,1,0); lay(g*sm(.018,.022,rad)*band(al,.030,.012),0,0,.10)
seam((rad-.020),al,g*sm(-.090,-.086,al)*sm(.034,.030,al)); seam(al-.031,up_,g*(rad>.018)); H+=g*(rad<.014)*.45*((np.sin(al*2*math.pi/.0052)*np.sin(up_*2*math.pi/.0052))>.1); H+=g*(nz(600,.25)); 
# every finger: seams along both sides, pads on the back between the knuckles, a printed grip inside, creases at the joints
def sp(Q,k=24):
    out=[]; n=len(Q)
    for i in range(n-1):
        a,b,c_,d=(Q[i-1] if i else Q[0]*2-Q[1]),Q[i],Q[i+1],(Q[i+2] if i<n-2 else Q[-1]*2-Q[-2]); t=np.arange(k)[:,None]/k; out.append(.5*((2*b)+(c_-a)*t+(2*a-5*b+4*c_-d)*t*t+(3*b-a-3*c_+d)*t**3))
    return np.concatenate(out+[Q[-1:]])
gi=np.nonzero(g); gp=pos[gi]; best=np.full(len(gp),9.); fs=np.zeros(len(gp)); fa=np.zeros(len(gp)); fk=np.zeros(len(gp),int); I_=json.load(open('/root/kart/art/driver.json')); cw=np.array([0,.120,.515]); fj=np.zeros(len(gp))
for s_ in 'LR':
    for f_,Q in enumerate(I_['fingers'][s_]):
        Q=np.array(Q); Q[0]=Q[0]+(Q[1]-Q[0])*(.45 if f_==0 else -.10); C_=sp(Q); mid=Q.mean(0); rr=(mid-cw)-ax_*((mid-cw)@ax_); sd=np.cross(rr,ax_); sd/=np.linalg.norm(sd); rimc=cw+rr/np.linalg.norm(rr)*.165
        from scipy.spatial import cKDTree
        dd,ii=cKDTree(C_).query(gp); ii=np.clip(ii,1,len(C_)-2); T_=C_[ii+1]-C_[ii-1]; T_/=np.linalg.norm(T_,axis=1)[:,None]; r_=gp-C_[ii]; S_=np.cross(T_,ax_) if f_==0 else sd-T_*(T_@sd)[:,None]; S_/=np.linalg.norm(S_,axis=1)[:,None]; U_=np.cross(T_,S_); U_*=np.sign(((C_[ii]-rimc)*U_).sum(1))[:,None]
        k=dd<best; best[k]=dd[k]; fs[k]=(ii/24)[k]; fa[k]=np.arctan2((r_*U_).sum(1),(r_*S_).sum(1))[k]; fk[k]=f_
on=(best<.0165)&(fs>.02); F_=np.zeros((N,N)); FS=np.zeros((N,N)); FA=np.zeros((N,N)); FK=np.zeros((N,N)); FK[gi]=fk; F_[gi]=on; FS[gi]=fs; FA[gi]=fa; lay(F_,0,0,.05); fr=FS%1
sideq=np.minimum(np.abs(FA),np.abs(np.abs(FA)-math.pi))*.0115; seam(sideq,FS*.024,F_,.0009); lay(F_*sm(.0016,.0011,sideq),0,0,.16)
end_=np.where(FK==0,2.55,1.05); pad=F_*sm(.80,.72,np.abs(FA-math.pi/2)+.25*np.clip(FS-end_+.5,0,1)**2)*sm(.16,.22,FS)*sm(end_,end_-.05,FS); lay(pad,1,0,0); H+=pad*1.1      # One panel along the thumb, one on the first part of every finger
inn=F_*(FA<-.35)*(FA>-2.8)*(FS<2.05); H+=inn*.5*((np.sin(FS*48)*np.sin(FA*9))>.0); lay(inn*((np.sin(FS*48)*np.sin(FA*9))>.0),0,0,.20)
lay(F_*(FK>0)*sm(1.1,1.2,FS),0,0,.075); H+=F_*(FK>0)*(FS>1.1)*nz(260,.5); seam((FS-2.30)*.024,FA*.0115,F_*(FK>0),.0008)
H-=F_*(FA>0)*1.0*np.exp(-(((FS+.5)%1-.5)/.035)**2)*(FS<2.6)
c=reg==4; lay(c*1.,0,0,.05); 
for s,sg in(('L',-1),('R',1)):
    I=json.load(open('/root/kart/art/driver.json')); w=np.array(I['hand'+s]); e=np.array(I['elbow'+s]); d=(w-e)/np.linalg.norm(w-e); v=(pos-w)@d; m=c&(px*sg>0); lay(m*band(v,-.018,.017),0,1,0); lay(m*band(v,-.052,.024),1,0,0); seam(v+.068,py,m); seam(v+.040,py,m); seam(v+.030,py,m); r=pos-w-v[...,None]*d; u=np.cross(d,[sg,0,0]); u/=np.linalg.norm(u); aa=np.arctan2(r@np.cross(d,u),r@u); stamp('GRIPP',aa*.04*sg,-(v+.052)*1.,m*(np.abs(aa)<1.2),.048,(0,0,.93))
# boots
t=reg==2; lay(t*1.,0,0,.04)
for s,sg in(('L',-1),('R',1)):
    an=np.array(I['ankle'+s]); d=np.array([sg*.03,.70,.71]); d/=np.linalg.norm(d); sn=np.array([0,.71,-.70]); v=(pos-an)@d; h=(pos-an)@sn; w=px-an[0]; m=t&(px*sg>0); aw=np.abs(w); tong=m*sm(.021,.018,aw)*sm(-.045,-.040,v)*sm(.098,.093,v)*sm(.060,.055,h); sidep=m*sm(.021,.024,aw)*sm(-.02,-.016,v+.3*(h-.03))*sm(.108,.104,v+.25*(h-.03)); toe=m*sm(.128,.131,v-.012*np.cos(aw*50))
    lay(sidep,0,0,.86); sl=np.sin((v*.8+h)*2*math.pi/.075); lay(sidep*sm(.15,.25,sl),1,0,0); lay(sidep*band(sl,.20,.10,.03),0,0,.05); lay(toe,0,0,.10); lay(m*sm(.060,.063,h)*sm(-.05,-.045,v),0,0,.80); lay(tong,0,0,.055)     # Suede and leather panels, a tongue, a pale edge along the sole
    seam(aw-.022,v,m*(v>-.04)*(v<.10)*(h<.06)); seam(v-.129+.012*np.cos(aw*50),w,m); seam(h-.058,v,m); H+=toe*.5+sidep*.7
    for sx in(-1,1):       # crossed laces and their eyelets
        e=np.abs(((v-sx*w*.42)/.0135+.5)%1-.5)*.0135; lc=tong*sm(.0024,.0017,e)*(np.abs(v-.03)<.062); lay(lc,0,0,.93); H+=lc*2.2
    ey=m*sm(.0032,.0026,np.hypot(aw-.0235,(((v)/.0135+.5)%1-.5)*.0135))*(np.abs(v-.03)<.062); lay(ey,0,0,.35)
s=reg==5; lay(s*1.,0,0,.03); H+=s*1.5*np.sign(np.sin(py*2*math.pi/.010))
br=reg==3; lay(br*1.,0,0,.04); a=np.arctan2(py-I['head'][1],px); H+=br*(nz(500,.6)); lay(br*(np.abs(np.sin(a*7))>.985),0,0,.12)
# dust and wear
dirt=np.clip(nz(60,1)+nz(200,.8)+.05,0,1)*np.where(S,.35,1); B=np.clip(B*(1-.25*dirt),0,1); wear=1-np.where(S,.05,.13)*np.clip(nz(90,1.6)+nz(300,1.),0,1); R*=wear; G*=wear
im=np.clip(np.stack([R,G,B**(1/2.2)],-1),0,1)*255; ok=(reg>=0).astype(np.uint8)
def spread(a,ok,n=8):
    a=a.astype(np.float32); k=np.ones((3,3),np.float32); o=ok.astype(np.float32)
    for _ in range(n): s=cv2.filter2D(a*o[...,None],-1,k); c=cv2.filter2D(o,-1,k); f=(o==0)&(c>0); a[f]=s[f]/c[f][:,None]; o[f]=1
    return a
Image.fromarray(spread(im,ok).astype(np.uint8)).save(O+'/driver_paint.png')
# relief: the folds from the simulation, the sewing from the heights above. How many metres one pixel is comes from the triangles
nm=np.asarray(Image.open(D+'/b_nrm.png').convert('RGB')).astype(np.float32)/127.5-1; bad=(nm[...,2]<.25)|(reg<0); nm[bad]=(0,0,1); ao=cv2.bilateralFilter(np.asarray(Image.open(D+'/b_ao.png').convert('L').resize((N,N),Image.BICUBIC)).astype(np.float32)/255,9,.25,3)
gx=np.stack([cv2.Sobel(pos[...,i],cv2.CV_32F,1,0,ksize=1,scale=.5) for i in range(3)],-1); m=np.linalg.norm(gx,axis=-1); m=np.clip(cv2.medianBlur(m.astype(np.float32),5),.0002,.004)
H=np.where(ok>0,H,0).astype(np.float32); H=cv2.GaussianBlur(H,(0,0),.6); dx=cv2.Sobel(H,cv2.CV_32F,1,0,ksize=1,scale=.5)/1000/m; dy=cv2.Sobel(H,cv2.CV_32F,0,1,ksize=1,scale=.5)/1000/m; er=cv2.erode(ok,np.ones((5,5),np.uint8)); dx=np.clip(dx,-1.2,1.2)*er; dy=np.clip(dy,-1.2,1.2)*er
fx=nm[...,0]/nm[...,2]; fy=nm[...,1]/nm[...,2]
# The simulated cloth is rough where layers touch: keep its large folds and drop the grit, without letting neighbours in the picture mix
def calm(a,m,s,cap):
    a=np.clip(a,-cap,cap).astype(np.float32); m=m.astype(np.float32); a=cv2.medianBlur(a*m,5); b=cv2.GaussianBlur(a,(0,0),s); w=cv2.GaussianBlur(m,(0,0),s); return b/np.maximum(w,.05)
fx=np.where(S,calm(fx,S,4.5,.8)*1.25,fx); fy=np.where(S,calm(fy,S,4.5,.8)*1.25,fy); ao=np.where(S,calm(cv2.medianBlur((ao*255).astype(np.uint8),9)/255.,S,6,1.),ao)
nx=fx*1.15-dx; ny=fy*1.15+dy; nx=nx*(1-.85*crook); ny=ny*(1-.85*crook); ao=ao*(1-.8*crook)+.8*crook; q_=np.sqrt(nx*nx+ny*ny)+1e-6; q_=np.minimum(1,.85*np.tanh(q_/.85)/q_); nx=nx*q_; ny=ny*q_; l=np.sqrt(nx*nx+ny*ny+1); shade=np.clip(np.where(S,.45+.55*ao,ao)*(1-.30*np.clip(-cv2.GaussianBlur(fold.astype(np.float32),(0,0),2)*2.2,0,1))*(1-.35*np.clip(-cv2.GaussianBlur(H,(0,0),1.2),0,1)),0,1)
Image.fromarray(spread(np.stack([(nx/l*.5+.5)*255,(ny/l*.5+.5)*255,shade*255],-1),ok).astype(np.uint8)).save(O+'/driver_relief.png'); print('suit painted')
# ---- helmets
W_,h_=1024,512; U,V=np.meshgrid((np.arange(W_)+.5)/W_,1-(np.arange(h_)+.5)/h_); th=(U-.5)*2*math.pi; hz=V*.282-.150; at=np.abs(th); out=[]
arc=np.where(hz>.05,.135*np.sqrt(np.clip(1-((hz-.0)/.134)**2,0,1)),.135); hx=np.sin(th)*arc; hy=np.cos(th)*arc
def hw(t,cx,cz,w,col,f='ExtraBoldItalic',mir=False):
    a=word(t,f,120); hh=w*a.shape[0]/a.shape[1]; uu=-(th-cx)*.135; pu,pv=(uu/w+.5)*(a.shape[1]-1),(.5-(hz-cz)/hh)*(a.shape[0]-1); k=(pu>=0)&(pu<=a.shape[1]-1)&(pv>=0)&(pv<=a.shape[0]-1); v=cv2.remap(a.astype(np.float32),pu.astype(np.float32),pv.astype(np.float32),cv2.INTER_AREA); lay(v*k,*col)
def common():
    lay(sm(-.128,-.132,hz),0,0,.03)
    for c in(.17,-.17): lay(sm(.060,.052,np.abs(th-c))*sm(.0075,.006,np.abs(hz+.098)),0,0,.015)
    for c in(.33,-.33): lay(sm(.035,.028,np.abs(th-c))*sm(.010,.008,np.abs(hz-.092)),0,0,.015)
    for c in(math.pi*.93,-math.pi*.93): lay(sm(.05,.04,np.abs(th-c))*sm(.009,.007,np.abs(hz+.06)),0,0,.015)
for k in range(4):
    R=np.zeros((h_,W_)); G=R*0; B=R*0+.9
    if k==0:    # swooshes, white chin
        lay(1.*(hz>-.02+.0*at),1,0,0); e=hz-(-.045+.050*np.sin(at*1.15-.4)); lay(sm(-.001,.001,e),1,0,0); lay(band(e,-.010,.012),0,0,.03); lay(band(e,-.026,.006),0,1,0)
        for j in range(3): lay(band(hz-.055-.035*np.sin(at*1.4+j*.5),.012*j,.006-.0015*j)*sm(.5,.9,at),0,0,.03 if j%2==0 else .9)
        lay(sm(.030,.027,np.hypot(hx,(hy+.01)*.8))*(hz>.06),0,1,0)
    if k==1:    # stripes over the top
        lay(1.,0,1,0); lay(1.*(hz<-.06),1,0,0); 
        for w,c in((.034,(0,0,.9)),(.028,(1,0,0)),(.006,(0,0,.9))): lay(sm(w,w-.0012,np.abs(hx))*((hz>.045)|(at>2.0)),*c)
        lay(band(hz,-.06,.006),0,0,.9); lay(band(hz+.02*np.cos(th*2),.052,.005)*(at>1.6),0,0,.03)
    if k==2:    # shards
        lay(1.,0,0,.04); rs=np.random.RandomState(9)
        for j in range(26):
            c=rs.uniform(.2,3.1); z0=rs.uniform(-.11,.12); w=rs.uniform(.05,.35); sl=rs.uniform(-.09,.09); h=rs.uniform(.006,.026); d=(at-c); lay(sm(0,.004,w-np.abs(d))*sm(0,.0012,h*(1-np.abs(d)/w)-np.abs(hz-z0-sl*d)),*((1,0,0) if j%3 else (0,1,0)) if j%7 else (0,0,.9))
        lay(sm(.10,.103,hz),1,0,0)
    if k==3:    # bright, with rays at the back
        lay(1.,1,0,0); bk=np.arctan2(hz-.0,(math.pi-at)*.135); rad=np.hypot(hz,(math.pi-at)*.135); lay((np.sin(bk*14)>0)*sm(.030,.032,rad)*sm(.125,.115,rad)*(at>1.7),0,1,0); lay(sm(.030,.028,rad),0,0,.93); lay(sm(.024,.022,rad),0,0,.04); lay(sm(.004,-.004,hz+.075-.02*np.cos(at*2)),0,0,.04); lay(band(hz-.02*np.cos(at*2),-.070,.005),0,0,.93)
        lay(sm(.062,.060,np.hypot(hx*1.1,hy-.02))*(hz>.05)*(np.sin(np.arctan2(hx,hy)*10)>0),0,0,.93)
    c=(0,0,.93) if k!=0 else (0,0,.05); hw('SUPER KARTING GP',0,.068,.125,(0,0,.93)); 
    for sg in(-1,1): hw('NOVA',sg*1.95,-.075,.060,c); hw('LOW SUN',sg*1.15,-.095,.060,c); hw('GRIPP',sg*2.35,.028,.070,(0,0,.93) if k!=1 else (1,0,0)) if k!=3 else None
    common(); n=cv2.resize(np.random.RandomState(k).rand(64,128).astype(np.float32),(W_,h_),interpolation=cv2.INTER_CUBIC); R*=1-.05*n; out.append(np.clip(np.stack([R,G,B**(1/2.2)],-1),0,1))
Image.fromarray((np.concatenate(out)*255).astype(np.uint8)).save(O+'/driver_helmet.png'); print('helmets painted')
