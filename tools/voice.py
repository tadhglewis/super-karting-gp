"""Records placeholders for godot/voice/script.json. python tools/voice.py <folder for takes> <clip of the engineer> <clip of the commentator> [id ...]
Needs voxcpm, soundfile, scipy, ffmpeg. Several takes of each lively line; the one with the highest and liveliest voice that stays up to its end is kept."""
import sys,os,json,subprocess,numpy as np,torch,soundfile as sf
if not hasattr(torch.jit,"script"): torch.jit.script=lambda f=None,**k: f if f else (lambda g:g)
HERE=os.path.dirname(os.path.abspath(__file__)); O=HERE+'/../godot/voice/'
# ---- the radio and the horn
def even(x,sr,q=.35):
    """Holds loud and quiet closer together, slowly enough to leave the life in it"""
    from scipy.signal import sosfilt,butter
    e=np.sqrt(np.maximum(sosfilt(butter(1,9,fs=sr,output='sos'),x**2),1e-9)); t=np.percentile(e,75); return x*np.clip((np.maximum(e,.06*t)/t)**-q,.6,1.9)
def radio(x,sr,rng):
    from scipy.signal import butter,sosfilt
    x=even(x,sr); x=x/np.abs(x).max(); b=lambda lo,hi,y,n=2: sosfilt(butter(n,[lo,hi],'band',fs=sr,output='sos'),y)
    y=np.tanh(b(300,3800,x)*2.2)/np.tanh(2.2); y=.50*y+.55*b(110,9000,x)
    a,z=int(.075*sr),int(.11*sr); y=np.concatenate([np.zeros(a),y,np.zeros(z)]); n=b(500,3600,rng.standard_normal(len(y))); n/=n.std(); e=np.full(len(y),.0025)
    e[:a]=.05*np.linspace(.35,1,a)**2; e[a:a+int(.03*sr)]=np.linspace(.05,.0045,int(.03*sr)); e[-z:]=.075*np.linspace(1,0,z)**1.6; y=y+n*e
    for at,g in ((int(.012*sr),.10),(len(y)-z,.14)): k=np.arange(int(.006*sr)); y[at:at+len(k)]+=g*np.sin(2*np.pi*1300*k/sr)*np.exp(-k/(.0014*sr))
    return y
def horn(x,sr,rng):
    from scipy.signal import butter,sosfilt,iirpeak,lfilter
    x=even(x,sr); x=x/np.abs(x).max(); y=sosfilt(butter(2,[260,6200],'band',fs=sr,output='sos'),x)
    for f,q,g in ((1150,1.6,.30),(2500,2.2,.35)): c,d=iirpeak(f,q,fs=sr); y=y+g*lfilter(c,d,y)
    y=np.tanh(y/np.abs(y).max()*1.6)/np.tanh(1.6); y=.82*y+.18*x; y=np.concatenate([y,np.zeros(int(.42*sr))]); o=y.copy(); far=sosfilt(butter(1,2600,fs=sr,output='sos'),y)
    for ms,g in ((97,.17),(163,.10),(241,.055)): d=int(ms/1000*sr); o[d:]+=g*far[:-d]
    t=np.arange(int(.35*sr))/sr; h=rng.standard_normal(len(t))*np.exp(-t/.09)*(t>.02); h/=np.sqrt((h**2).sum()); o+=.07*np.convolve(far,h)[:len(o)]
    o[-int(.12*sr):]*=np.linspace(1,0,int(.12*sr)); return o
def level(y,sr,to=.155):
    """The same loudness for every line, with the peaks held softly"""
    h=int(.03*sr); e=np.sqrt(np.array([np.mean(y[i:i+h]**2) for i in range(0,len(y)-h,h)])); y=y*(to/np.sqrt(np.mean(e[e>.12*e.max()]**2))); a=np.abs(y); k=.6; return np.where(a>k,np.sign(y)*(k+(.92-k)*np.tanh((a-k)/(.92-k))),y)
def trim(x,sr,th=.02,pre=.06,post=.12):
    e=np.sqrt(np.convolve(x**2,np.ones(int(sr*.02))/int(sr*.02),'same')); on=np.nonzero(e>th*e.max())[0]; return x[max(0,on[0]-int(pre*sr)):on[-1]+int(post*sr)]
def ogg(y,sr,f): subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-ac','1','-ar','24000','-c:a','libvorbis','-q:a','3',f],input=y.astype(np.float32).tobytes(),check=True)
def life(x,sr):
    """How high and lively the voice is, and whether the second half keeps up with the first"""
    n=int(.04*sr); f=[];e=[]
    for i in range(0,len(x)-n,n//2):
        w=x[i:i+n]; w=w-w.mean(); r=np.correlate(w,w,'full')[n-1:]; a,b=int(sr/450),int(sr/70); k=a+int(np.argmax(r[a:b])); e.append(np.sqrt((w**2).mean()))
        if r[0]>1e-4*n*.1 and r[k]/r[0]>.45: f.append(np.log2(sr/k))
    f=np.array(f) if len(f)>5 else np.zeros(6); h=len(e)//2; keep=np.mean(e[h:])/max(np.mean(e[:h]),1e-6); half=len(f)//2
    return float(np.median(f)+.8*np.std(f)+.5*min(np.median(f[half:])-np.median(f[:half]),.1)+.3*min(np.log2(max(keep,.05)),0))
def main(T,refs,only):
    from voxcpm import VoxCPM
    os.makedirs(T,exist_ok=True); torch.set_num_threads(4); m=VoxCPM.from_pretrained("openbmb/VoxCPM2",load_denoiser=False); sr=m.tts_model.sample_rate
    for i,l in enumerate(json.load(open(O+'script.json'))['lines']):
        if only and l['id'] not in only or not only and os.path.exists(f"{T}/{l['id']}.done"): continue
        best=None
        for k in range(2 if l['energy']>3 else 1):
            torch.manual_seed(100+k+int(os.environ.get('SEED','0'))); x=np.asarray(m.generate(text=f"({l['feeling']}, {l['pace']} pace, natural){l['text']}",reference_wav_path=refs[l['who']],cfg_value=2.0,inference_timesteps=8),dtype=np.float64); x=trim(x,sr); s=life(x,sr)-.4*max(0,len(x)/sr-.6-.095*len(l['text']))
            if best is None or s>best[0]: best=(s,x)
        x=best[1]; k=int(.008*sr); x[:k]*=np.linspace(0,1,k); k=int(.05*sr); x[-k:]*=np.linspace(1,0,k); ogg(level((radio if l['who']=='engineer' else horn)(x,sr,np.random.default_rng(i)),sr),sr,O+l['id']+'.ogg'); open(f"{T}/{l['id']}.done",'w').write(str(best[0])); print(l['id'],round(best[0],2),round(len(x)/sr,1),flush=True)
if __name__=='__main__': main(sys.argv[1],dict(engineer=sys.argv[2],commentator=sys.argv[3]),set(sys.argv[4:]))
