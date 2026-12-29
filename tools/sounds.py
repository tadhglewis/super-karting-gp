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
# A single cylinder two-stroke fires once every turn. The pipe is worked out as a pipe: a pressure wave runs down the header, the widening cone sends a wave of suction back,
# the closing cone sends a push back, and what gets through the thin end goes into the silencer. That is where the ringing "ring-ding" of these engines comes from
def engine(rpm,load,secs=2.0):
    F=SR*3; per=F*60/rpm; k=int(round(secs*F/per)); n=int(round(k*per)); warm=int(F*.12); warm=int(round(warm/per))*per; N_=n+int(round(warm)); src=np.zeros(N_+4000); r=np.random.default_rng(int(rpm)+int(load*10))
    turns=int(round(warm/per))+k; amp=np.empty(k); weak=False
    for i in range(k):      # Off the gas it misses beats and catches up with a bang
        a=1+r.normal()*(.05 if load>.5 else .16)
        if load<.5: a=(.30 if not weak else 1.35)*a if r.random()<.55 else a*.8; weak=a<.5
        amp[i]=a
    blow=int(F*min(.0010,8.5/rpm)); u=np.arange(blow)/blow; shape=(np.sin(np.pi*u**.42)**1.5)*np.exp(-u*2.2)      # The port opens fast and the pressure falls off
    for t_ in range(turns):
        i=(t_-(turns-k))%k; at=int(round(t_*per+r.normal()*0)); src[at:at+blow]+=shape*amp[i]*(.35+.65*load)+load*.22*shape*np.convolve(r.normal(size=blow),np.ones(4)/4,'same')
    src=src[:N_]; c_=520.; d1=int(2*.34/c_*F); d2=int(2*.52/c_*F); d3=int(2*.86/c_*F); d4=int(2*.93/c_*F)       # Metres of pipe, in hot gas
    back=np.zeros(N_+d4+200); out=np.zeros(N_); B=64; lp=0.
    # The wave that comes back meets a closed port most of the time and goes round again
    from scipy.signal import lfilter
    a_=np.zeros(d4+40); w1=np.hanning(d2-d1); a_[d1:d2]-=.34*w1/w1.sum(); w2=np.hanning(d4-d3+30); a_[d3:d3+len(w2)]+=.46*w2/w2.sum()
    p=lfilter([1.],np.r_[1.,-a_[1:]],src); p=p/np.std(p); p=np.tanh(p*(.75+.35*load)); p=p+.55*np.diff(p,prepend=0)/np.std(np.diff(p,prepend=0))*(.35+.65*load)      # Strong waves steepen into shocks
    st=sosfilt(butter(1,8500,'low',fs=F,output='sos'),p); comb=np.zeros(60*3+1); comb[0]=1; comb[int(.00042*F)]=-.35; comb[int(.00097*F)]=.28; pipe=lfilter(comb,[1.],st); pipe=sosfilt(butter(2,55,'high',fs=F,output='sos'),pipe)
    x=pipe[-n:]; f=np.fft.rfftfreq(n,1/F); x=np.fft.irfft(np.fft.rfft(x)*np.clip(f/750,1,9)**(.08+.36*load)*(1+1.0/(1+(f/330)**2))/(1+(f/6800)**3),n); x/=np.std(x)      # The thin end lets the sharp part through best
    # The reed valve and the air box: a hollow honk that opens up with the gas
    tick=np.zeros(N_+4000); 
    for t_ in range(turns): at=int(round((t_+.46)*per)); g=np.hanning(int(F*min(.0024,22/rpm))); tick[at:at+len(g)]+=g*amp[(t_-(turns-k))%k]
    air=lambda f,q: sosfilt(butter(1,[f*(1-q),f*(1+q)],'band',fs=F,output='sos'),tick[:N_])[-n:]
    honk=air(210,.30)*1.0+air(430,.22)*.75+air(900,.18)*.35; x+=honk/np.std(honk)*(.80*load+.14)
    ph0=2*np.pi*k*np.arange(n)/n; x+=(.30+.30*load)*np.sin(ph0)+(.16+.14*load)*np.sin(2*ph0+.6)      # The knock you feel in the seat
    hiss=np.repeat(1,n)*0.; tt=np.arange(n)/n; ph=2*np.pi*k*tt; gate=.45+.55*np.cos(ph-2.2).clip(0)
    f=np.fft.rfftfreq(n,1/F); sp=np.exp(-((np.log(np.maximum(f,1)/2600))/.7)**2)*np.exp(2j*np.pi*r.random(len(f))); hiss=np.fft.irfft(sp,n); x+=hiss/np.std(hiss)*gate*(.04+.09*load)
    # Chain and gears whine, the piston ticks
    x+=(.015+.018*load)*np.sin(ph*11+.5*np.sin(ph))+.010*np.sin(ph*23+.3*np.sin(ph*2)); tk=np.zeros(n)
    for i in range(k): at=int((i+.08)*per); q=np.arange(int(F*.0016)); tk[(at+q)%n]+=np.exp(-q/F*2600)*np.sin(2*np.pi*4300*q/F)*(1+r.normal()*.3)
    x+=tk*(.10+.12*load)
    y=np.fft.irfft(np.fft.rfft(x)[:int(round(n/3))//2+1],int(round(n/3)))      # Down to the rate of the file, still one seamless loop
    return np.tanh(y/np.std(y)*.55)
for r in (2400,4200,6800,10200):
    save(f'engine_{r}_on',engine(r,1.0)); 
    if r>2400: save(f'engine_{r}_off',engine(r,.25))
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
def cracks(n_,span,lo=1400,hi=6500,seed=3):      # Plastic that splits and pieces that land: many short snaps, thick at first and thin later
    q=np.random.default_rng(seed); o=np.zeros(len(t))
    for i in range(n_):
        at=int(SR*span*q.random()**2.2); u=np.arange(min(int(SR*.03),len(t)-at))/SR; f_=np.exp(q.uniform(np.log(lo),np.log(hi))); o[at:at+len(u)]+=q.uniform(.3,1)*(1-at/SR/span*.7)*np.exp(-u*q.uniform(180,520))*(np.sin(2*np.pi*f_*u)+.7*q.normal(size=len(u)))
    return o
save('hit_hard',.75*cracks(46,.50)+np.exp(-t*20)*np.sin(2*np.pi*95*t)+1.2*np.exp(-t*30)*sosfilt(band(0,300,4200),R.normal(size=len(t)))*2+.35*sum(np.exp(-t*(14+i*5))*np.sin(2*np.pi*f*t) for i,f in enumerate((830,1370,2210,3140))))
save('hit_kart',.38*cracks(16,.22,900,4200,8)+np.exp(-t*30)*np.sin(2*np.pi*150*t)+.9*np.exp(-t*45)*sosfilt(band(0,250,2600),R.normal(size=len(t)))*2+.18*sum(np.exp(-t*(22+i*6))*np.sin(2*np.pi*f*t) for i,f in enumerate((610,1120,1890))))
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
# Fuel that burns late in the exhaust: a sharp front that rattles through the pipe (its length gives the note), and air pushed out below it
def pop(seed,secs,low,sharp,tail):
    q=np.random.default_rng(seed); t=np.arange(int(SR*secs))/SR; x=np.zeros(len(t)); b=int(SR*.0035); x[:b]+=np.linspace(1,-.6,b)*1.6; x[:int(SR*.02)]+=q.normal(size=int(SR*.02))*np.exp(-np.arange(int(SR*.02))/SR*sharp)*.9
    k=np.zeros(int(SR*.05)); k[0]=1
    for n_,g in ((1,-.62),(2,.42),(3,-.28),(4,.18),(5,-.12)): k[int(n_*.0052*SR*q.uniform(.97,1.03))]+=g
    y=fftconvolve(x,k)[:len(t)]; y=y+.8*sum(np.exp(-t*(34+i*14))*np.sin(2*np.pi*f*t+i)*g for i,(f,g) in enumerate(((182*q.uniform(.94,1.06),.7),(410*q.uniform(.94,1.06),.45),(845,.25))))
    y+=low*np.exp(-t*21)*np.sin(2*np.pi*(58+75*np.exp(-t*45))*t)+tail*np.exp(-t*13)*sosfilt(band(0,160,1500),q.normal(size=len(t)))
    return np.tanh(y*1.3)*np.minimum(1,(secs-t)*60)
for i in (1,2,3): save(f'pop{i}',pop(20+i,.32,.35,420,.35),.85)
save('pop_big',pop(31,.60,1.5,240,1.1),.95)
# Rain on a helmet and on the road: a hiss far away and thousands of single drops, some of them close. And tyres that throw water: a wide hiss that tears
W=np.random.default_rng(77)
def wash(n,shape):
    f=np.fft.rfftfreq(n,1/SR); s=shape(np.maximum(f,1))*np.exp(2j*np.pi*W.random(len(f))); s[0]=0; x=np.fft.irfft(s,n); return x/np.std(x)
n=int(SR*3.0); x=wash(n,lambda f:np.exp(-((np.log(f/3800))/1.0)**2)+.12/(1+(f/300)**2))*.30
for i in range(2600):
    near=W.random()**6; u=np.arange(int(SR*W.uniform(.002,.012)))/SR; f_=np.exp(W.uniform(np.log(900),np.log(7000))); p=int(W.random()*n); x[(p+np.arange(len(u)))%n]+=(.15+1.9*near)*np.exp(-u*W.uniform(300,1100))*np.sin(2*np.pi*f_*u+W.random()*6)
save('rain',np.tanh(x*.7),.7)
n=int(SR*1.5); g=wash(n,lambda f:(f<45)*(f>2)*1.); save('spray',wash(n,lambda f:np.exp(-((np.log(f/2600))/.85)**2)+.25*np.exp(-((np.log(f/420))/.6)**2))*(1+.35*np.clip(g,-2,2)),.8)
