"""Makes every sound from nothing. python3 sounds.py <out folder>. Loops are WAV, so they can be repeated without a gap."""
import sys, os, numpy as np, wave
from scipy.signal import fftconvolve, butter, sosfilt, sosfiltfilt
O=sys.argv[1]; os.makedirs(O,exist_ok=True); SR=32000; R=np.random.default_rng(5)
def save(n,x,peak=.85):
    x=np.asarray(x); x=x/np.abs(x).max()*peak
    with wave.open(f'{O}/{n}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
def band(n,lo,hi,o=2): return butter(o,[lo,hi],'band',fs=SR,output='sos')
def loopnoise(n,shape):
    f=np.fft.rfftfreq(n,1/SR); s=shape(np.maximum(f,1))*np.exp(2j*np.pi*R.random(len(f))); s[0]=0; return np.fft.irfft(s,n)*n**.5
# A single cylinder two-stroke fires once every turn. Each bang rings in the exhaust, and no two are the same
def engine(rpm,load,secs=1.0):
    per=SR*60/rpm; k=int(round(secs*SR/per)); n=int(round(k*per)); x=np.zeros(n)
    t=np.arange(int(SR*.03))/SR
    def ring(f,d,a): return a*np.exp(-t*d)*np.sin(2*np.pi*f*t)
    scale=(rpm/9000)**.35
    pulse=ring(210*scale,190,1.0)+ring(430*scale,260,.8)+ring(880*scale,420,.55*load+.12)+ring(1750*scale,700,.42*load+.05)+ring(3300,1300,.22*load)+ring(5200,2200,.10*load)
    pulse+=load*.55*np.exp(-t*650)*R.normal(size=len(t))*(t<.012); pulse[:6]*=np.linspace(0,1,6)
    for i in range(k):
        a=1+R.normal()*(.07 if load>.5 else .24); 
        if load<.5 and R.random()<.22: a*=.35          # Off the gas it misses beats
        p=int(round(i*per+R.normal()*per*.006))%n; idx=(p+np.arange(len(t)))%n; np.add.at(x,idx,pulse*a)
    x+=loopnoise(n,lambda f:1/(1+(f/2400)**2)*(f>300))*np.std(x)*(.10+.10*load)     # Air going in
    # Chain and gears: a whine at a multiple of the revs
    tt=np.arange(n)/n; x+=np.std(x)*.16*np.sin(2*np.pi*k*11*tt+.4*np.sin(2*np.pi*k*tt)); return np.tanh(x/np.std(x)*.55)
for r in (3000,6000,9500,13500):
    save(f'engine_{r}_on',engine(r,1.0)); 
    if r>3000: save(f'engine_{r}_off',engine(r,.25))
n=SR*2; save('wind',loopnoise(n,lambda f:1/(1+(f/420)**1.6)*(f>40))*(1+.25*np.sin(2*np.pi*np.arange(n)/n*3)))
n=int(SR*1.5); sq=loopnoise(n,lambda f:np.exp(-((f-1050)/170)**2)+.6*np.exp(-((f-1580)/200)**2)+.25*np.exp(-((f-2400)/420)**2)+.05*np.exp(-((f-700)/200)**2)); save('squeal',sq)
save('rub',loopnoise(n,lambda f:np.exp(-((np.log(f/420))/.75)**2)))
save('grass',loopnoise(n,lambda f:1/(1+(f/900)**1.2)*(f>90))*(1+.5*np.abs(loopnoise(n,lambda f:(f<30)*1.)/3)))
x=np.zeros(int(SR*.5)); # Kerb: thumps at a steady beat
for i in range(10):
    p=int(i*len(x)/10); t=np.arange(int(SR*.045))/SR; idx=(p+np.arange(len(t)))%len(x); x[idx]+=np.exp(-t*90)*np.sin(2*np.pi*95*t)*(1+R.normal()*.15)+.25*np.exp(-t*200)*R.normal(size=len(t))
save('kerb',x)
t=np.arange(int(SR*.55))/SR
save('hit_soft',np.exp(-t*16)*np.sin(2*np.pi*70*t*np.exp(-t*2))+.6*np.exp(-t*24)*sosfilt(band(0,120,900),R.normal(size=len(t)))*3)
save('hit_hard',np.exp(-t*20)*np.sin(2*np.pi*95*t)+1.2*np.exp(-t*30)*sosfilt(band(0,300,4200),R.normal(size=len(t)))*2+.35*sum(np.exp(-t*(14+i*5))*np.sin(2*np.pi*f*t) for i,f in enumerate((830,1370,2210,3140))))
save('hit_kart',np.exp(-t*30)*np.sin(2*np.pi*150*t)+.9*np.exp(-t*45)*sosfilt(band(0,250,2600),R.normal(size=len(t)))*2+.18*sum(np.exp(-t*(22+i*6))*np.sin(2*np.pi*f*t) for i,f in enumerate((610,1120,1890))))
t=np.arange(int(SR*.9))/SR; gun=np.zeros(len(t))
for i in range(26): p=int((.05+i*.024)*SR); u=np.arange(int(SR*.02))/SR; gun[p:p+len(u)]+=np.exp(-u*230)*(np.sin(2*np.pi*620*u)+.8*R.normal(size=len(u)))
save('gun',gun+.12*np.sin(2*np.pi*(300+500*np.clip(t*3,0,1))*t)*(t<.75))
# A blowout: a crack, the air going out, and a thud from below
K=np.random.default_rng(11); t=np.arange(int(SR*1.1))/SR; N=lambda: K.normal(size=len(t))
save('bang',1.5*np.exp(-t*150)*N()+1.3*np.exp(-t*17)*np.sin(2*np.pi*(62+70*np.exp(-t*30))*t)+np.exp(-t*24)*sosfilt(band(0,200,2600),N())*2.2+.34*np.exp(-t*5.5)*np.minimum(t*40,1)*sosfilt(band(0,900,6500),N())+.5*sum(g*np.exp(-np.maximum(t-d,0)*40)*(t>d)*sosfilt(band(0,200,1800),N()) for d,g in ((.11,.8),(.19,.5),(.31,.4))),.95)
x=np.zeros(int(SR*.8))     # A loose strip slaps the floor tray, eight times a loop
for i in range(8):
    p=int((i+K.normal()*.05)*len(x)/8); u=np.arange(int(SR*.07))/SR; idx=(p+np.arange(len(u)))%len(x); g=1+K.normal()*.22
    x[idx]+=g*(np.exp(-u*75)*np.sin(2*np.pi*(120+K.normal()*8)*u)+.55*np.exp(-u*130)*np.convolve(K.normal(size=len(u)),np.ones(5)/5,'same')*1.6)
save('flap',x)
t=np.arange(int(SR*.13))/SR; save('click',np.exp(-t*60)*np.sin(2*np.pi*1150*t)+.4*np.exp(-t*160)*R.normal(size=len(t)),.5); save('good',np.exp(-t*24)*(np.sin(2*np.pi*1320*t)+.4*np.sin(2*np.pi*1980*t)),.5); save('bad',np.exp(-t*26)*np.sign(np.sin(2*np.pi*170*t)),.35)
t=np.arange(int(SR*.32))/SR; e=np.minimum(1,np.minimum(t*200,(.32-t)*60)); save('beep',e*(np.sin(2*np.pi*760*t)+.2*np.sin(2*np.pi*1520*t)),.5); save('chime',np.exp(-t*7)*(np.sin(2*np.pi*(660)*t)*(t<.12)+np.sin(2*np.pi*880*t)*(t>=.12)),.5)
n=int(SR*1.5); tt=np.arange(n)/n     # Metal over asphalt: a rough grind with ringing in it
def metal(f): return .30*np.exp(-((np.log(f/900))/.8)**2)+sum(g*np.exp(-((f-c)/w)**2) for c,w,g in ((1240,40,.9),(1890,55,.7),(2760,80,.6),(4150,140,.4)))
save('rim',loopnoise(n,metal)*(1+.45*np.sin(2*np.pi*13*tt)+.3*loopnoise(n,lambda f:(f<40)*1.)/8),.8)
print(sorted(os.listdir(O)))
