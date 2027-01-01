"""Records the lines in godot/voice/script.json with ElevenLabs: python tools/voice.py [id ...]   Without ids: every line that has no clip yet.
Needs numpy, scipy, ffmpeg and the key of a paid plan in ELEVENLABS_API_KEY. TAKE=1 gives another try at a line. Listen to what comes out: a word can go wrong.
The engineer and the commentator are ElevenLabs' own voices. The rivals' were made there from the descriptions in script.json, and copy nobody."""
import sys,os,re,json,hashlib,subprocess,urllib.request,numpy as np
O=os.path.dirname(os.path.abspath(__file__))+'/../godot/voice/'
CAST={'engineer':'KypcHJtNFxodpv986jFu',
 'commentator':'IhWUE7qgn11G09qBNJtH',
 'hothead':'pep28L5lx4sErnPl5QmW',
 'granny':'9c96MKglycl1JHqlZefT',
 'nonna':'0XIpK8iwylsy5wL6DMZr',
 'cool':'G7KHAujqHmVVkVUVy8cP',
 'scatty':'e1w1LCPVbiPZh6GWGLq0',
 'grumbler':'3vWyi8WiTorvGb3V7RBd',
 'jolly':'botj6WZ1AAtMlugHOZ2H',
 'show_off':'0JeWwe8LsHGP01380NDc'}
# ---- the radio and the horn
def even(x,sr,q=.35):
    """Holds loud and quiet closer together, slowly enough to leave the life in it"""
    from scipy.signal import sosfilt,butter
    e=np.sqrt(np.maximum(sosfilt(butter(1,9,fs=sr,output='sos'),x**2),1e-9)); t=np.percentile(e,75); return x*np.clip((np.maximum(e,.06*t)/t)**-q,.6,1.9)
def radio(x,sr,rng):
    """A team radio: a narrow band, levelled hard, with a little grit. Nothing of the full voice under it, or the engineer sits right at your ear"""
    from scipy.signal import butter,sosfilt
    b=lambda lo,hi,y,n=4: sosfilt(butter(n,[lo,hi],'band',fs=sr,output='sos'),y)
    y=b(380,3400,even(x,sr,.6)); y=np.tanh(y/np.percentile(np.abs(y),99.5)*2.4)/np.tanh(2.4); y=b(330,3900,y,3); y/=np.abs(y).max()
    a,z=int(.07*sr),int(.1*sr); y=np.concatenate([np.zeros(a),y,np.zeros(z)]); n=b(600,3400,rng.standard_normal(len(y)),2); n/=n.std(); e=np.full(len(y),.006)
    e[:a]=.04*np.linspace(.3,1,a); e[-z:]=.05*np.linspace(1,0,z)**1.5; y=y+n*e
    for at,g in ((int(.01*sr),.12),(len(y)-z,.15)): k=np.arange(int(.006*sr)); y[at:at+len(k)]+=g*np.sin(2*np.pi*1300*k/sr)*np.exp(-k/(.0014*sr))
    return y
def horn(x,sr,rng):
    from scipy.signal import butter,sosfilt,iirpeak,lfilter,fftconvolve
    x=even(x,sr); x=x/np.abs(x).max(); y=sosfilt(butter(2,[260,6200],'band',fs=sr,output='sos'),x)
    for f,q,g in ((1150,1.6,.30),(2500,2.2,.35)): c,d=iirpeak(f,q,fs=sr); y=y+g*lfilter(c,d,y)
    y=np.tanh(y/np.abs(y).max()*1.6)/np.tanh(1.6); y=.82*y+.18*x; y=np.concatenate([y,np.zeros(int(.42*sr))]); o=y.copy(); far=sosfilt(butter(1,2600,fs=sr,output='sos'),y)
    for ms,g in ((97,.17),(163,.10),(241,.055)): d=int(ms/1000*sr); o[d:]+=g*far[:-d]
    t=np.arange(int(.35*sr))/sr; h=rng.standard_normal(len(t))*np.exp(-t/.09)*(t>.02); h/=np.sqrt((h**2).sum()); o+=.07*fftconvolve(far,h)[:len(o)]
    o[-int(.12*sr):]*=np.linspace(1,0,int(.12*sr)); return o
def level(y,sr,to=.155):
    """The same loudness for every line, with the peaks held softly"""
    h=int(.03*sr); e=np.sqrt(np.array([np.mean(y[i:i+h]**2) for i in range(0,len(y)-h,h)])); y=y*(to/np.sqrt(np.mean(e[e>.12*e.max()]**2))); a=np.abs(y); k=.6; return np.where(a>k,np.sign(y)*(k+(.92-k)*np.tanh((a-k)/(.92-k))),y)
def trim(x,sr,th=.02,pre=.06,post=.12):
    e=np.sqrt(np.convolve(x**2,np.ones(int(sr*.02))/int(sr*.02),'same')); on=np.nonzero(e>th*e.max())[0]; return x[max(0,on[0]-int(pre*sr)):on[-1]+int(post*sr)]
def ogg(y,sr,f): subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-ac','1','-ar','24000','-c:a','libvorbis','-q:a','3',f],input=y.astype(np.float32).tobytes(),check=True)
def pauses(x,sr,keep=.2):
    """Shortens the gaps between phrases"""
    h=int(.01*sr); e=np.sqrt(np.array([np.mean(x[i:i+h]**2) for i in range(0,len(x)-h,h)])); low=e<.025*e.max(); out=[]; at=i=0
    while i<len(low):
        j=i
        while j<len(low) and low[j]: j+=1
        gap=(j-i)*.01
        if gap>keep and i>0 and j<len(low): left=keep+.35*(gap-keep); out.append(x[at:i*h+int(left/2*sr)]); at=j*h-int(left/2*sr)
        i=max(j,i+1)
    return np.concatenate(out+[x[at:]])
def feed(x,sr,*how): return np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error',*how,'-ac','1','-ar',str(sr),'-f','f32le','-'],input=x,capture_output=True,check=True).stdout,np.float32).astype(float)
Z=dict(p.split('>') for p in 'are>arr brave>brafe close>klohs drive>drife everything>efferysink field>fielt five>fife further>furzer give>giff good>goot had>hatt has>hass have>haff hold>holt inside>insite is>iss joke>choke lead>leet leave>leaf need>neet never>neffer nothing>nossink of>off outside>outsite over>ofer position>posizion smooth>smooz smoother>smoozer than>zan that>zat the>ze their>zere them>zem then>zen there>zere they>zey third>third this>zis those>zose through>sroo very>ferry was>vass watch>votch what>vot white>vyte wide>vyde with>viz within>vizin word>verd work>verk worked>verkt works>verks your>yourr'.split())
def german(text):
    """The engineer's accent: asked for one, the voice hardly has it, so the words are written the way a German says them. The captions stay as they are. Not every word: a German 'second' or 'one' is hard to understand on a radio"""
    def one(m):
        w=m[0].lower(); w=Z.get(w) or re.sub('^r(?=[aeiou])','rr',re.sub('(?<=..)ing$','ink',re.sub('^th','s',w if w.startswith('who') else re.sub('^wh?(?![hr])','v',w)))); return w.capitalize() if m[0][0].isupper() else w
    return re.sub(r"\b(?<!')[A-Za-z]+",one,text.replace("won't",'vohnt')).replace('Pit zis','Pit this')
def say(l):
    """The dry voice. How a line feels goes before it in brackets, and the livelier it is, the freer the voice"""
    feel=[f.strip() for f in re.split('[,.]',l['feeling']) if f.strip() and 'engines' not in f]; free={1:.5,2:.45,3:.42,4:.35,5:.25}[l['energy']]
    text=l['text']
    if l['who']=='engineer': text=german(text); feel.insert(0,'very thick German accent'); free={'calm':.5,'deadpan':.5,'urgent':.35,'thrilled':.3}.get(feel[1],.45)   # steadier than the others, whatever happens
    else:
        feel=feel[:2 if l['who']=='commentator' else 1]
        if l['energy']>4 or l['who']!='commentator': feel.append('loud' if l['who']=='cool' else 'shouting')
    body={'text':f"[{', '.join(feel)}] {text}",'model_id':'eleven_v4','seed':100+int(os.environ.get('TAKE','0')),'voice_settings':{'stability':free,'similarity_boost':.75}}
    return urllib.request.urlopen(urllib.request.Request(f"https://api.elevenlabs.io/v1/text-to-speech/{CAST[l['who']]}?output_format=mp3_44100_128",json.dumps(body).encode(),{'content-type':'application/json','xi-api-key':os.environ.get('ELEVENLABS_API_KEY','')}),timeout=90).read()
def main(only):
    sr=44100
    for l in json.load(open(O+'script.json'))['lines']:
        if only and l['id'] not in only or not only and os.path.exists(f"{O}{l['id']}.ogg"): continue
        clean=l['who'] not in ('engineer','commentator'); x=trim(feed(say(l),sr,'-i','-'),sr,pre=.03 if clean else .06,post=.05 if clean else .12)
        # Calls in a race are short: first the pauses, then up to 15% faster
        want=(len(l['text'])/15+.5 if l['energy']>2 else len(l['text'])/13+1)*1.08
        if len(x)/sr>want: x=pauses(x,sr); x=feed(x.astype(np.float32).tobytes(),sr,'-f','f32le','-ar',str(sr),'-ac','1','-i','-','-af',f"atempo={min(max(len(x)/sr/want,1),1.15):.3f}")
        rng=np.random.default_rng(int(hashlib.sha1(l['id'].encode()).hexdigest()[:8],16)); y=level(x if clean else (radio if l['who']=='engineer' else horn)(x,sr,rng),sr)
        k=int(.006*sr); y[:k]*=np.linspace(0,1,k); y[-k:]*=np.linspace(1,0,k); ogg(y,sr,f"{O}{l['id']}.ogg"); print(l['id'],round(len(y)/sr,1),flush=True)
if __name__=='__main__': main(set(sys.argv[1:]))
