"""Speaks every line: the engineer on the kart radio and the commentator at the track.
python3 -m venv v && v/bin/pip install ptts soundfile scipy; v/bin/python tools/voice.py godot/voice [line ...]
The model is Phonon (Apache 2.0); it needs a minute without a graphics card."""
import sys,os,glob,json,subprocess,tempfile,numpy as np
CALM="Calm, quick and casual, talking over the radio to a friend."
SHOUT="Shouting with real excitement over the engines, breathless, voice nearly cracking."
L={
'hello':[('e',"Alright, radio check. Yeah, got you. No suspension on these, so, uh... you'll feel it.","Relaxed and friendly, a bit of a grin at the end, small hesitation."),
 ('e',"Morning. Yeah, I can hear you fine. Have a couple of easy laps first, yeah?","Relaxed, warm, chatty.")],
'lights':[('c',"Here we go, watch those lights!","Excited, tense, building up, quick."),
 ('c',"Hold it... hold it...","Tense and drawn out, holding the breath, anticipation."),
 ('c',"Engines are up! Wait for it...","Excited and tense, hushed at the end, anticipation.")],
'go':[('c',"Green, green, green!",SHOUT),('c',"And they're away!",SHOUT+" Stretches the last word."),('c',"Lights out! Go, go, go!",SHOUT)],
'to_go_10':[('e',"Okay, ten to go. Ten.",CALM),('e',"Ten laps left. Settle in, yeah?","Calm, easy, reassuring.")],
'to_go_5':[('e',"Five to go, mate. Five.",CALM),('e',"Yeah, five laps left. Keep it smooth.","Calm, quick, reassuring.")],
'to_go_3':[('e',"Three to go. Head down now.","Focused, quick, a bit more intense."),('e',"Okay, three laps. Three laps left.","Calm but focused, quick.")],
'to_go_2':[('e',"Two to go. Two more.","Focused, quick, a bit of tension."),('e',"Two laps, mate. Come on.","Low, focused, encouraging.")],
'last_lap':[('c',"This is it! Last lap!",SHOUT),('c',"Final lap, folks! Who wants it?",SHOUT+" Playful question."),('e',"Last lap, last lap. Everything you've got.","Urgent, intense, quick, pushing hard.")],
'finish_1':[('c',"They've done it! They've won it!",SHOUT+" Overjoyed."),('e',"Yes! Get in! That's the win, mate!","Shouting with joy, laughing, voice cracking."),('c',"There's the flag, and that is a win! What a drive!",SHOUT+" Overjoyed.")],
'finish_2':[('c',"Second at the line! Oh, that was close!",SHOUT),('e',"P2. Ah, so close. Really good drive, that.","Breathes out, a bit disappointed but warm and proud.")],
'finish_3':[('c',"And that's third! That's a podium!",SHOUT+" Delighted."),('e',"P3, mate! That's a podium. I'll take that.","Delighted, smiling, warm, half laughing.")],
'finish_mid':[('c',"And across the line they come!","Excited, warm, loud, winding down after a race."),('e',"Okay, that's the flag. Good job. Bring it home.","Relieved, warm, slowing down, breathing out."),('e',"That's it, chequered flag. Yeah, decent, that.","Relaxed, warm, dry, content.")],
'finish_last':[('e',"Yeah, that's the flag. Not our day, that. We'll go again.","Kind, a bit tired, sighs, gently encouraging."),('e',"Okay, that's it. Last, but... hey, kart's in one piece.","Dry, kind, amused, a small sigh.")],
'limits_1':[('e',"Careful, that's track limits. That's one.","Quick, matter of fact, mild."),('e',"Ah, all four wheels off there. That's one warning.","Dry, casual, slightly amused."),('e',"They've seen that. One warning, track limits.","Low, confiding, quick.")],
'limits_2':[('e',"Yeah, that's two now. Watch the lines.","Dry, a bit stern, a small sigh first."),('e',"Track limits again, mate. That's two.","Slightly annoyed, quick, stern."),('e',"Two warnings now. Come on, keep it in.","Stern but friendly, insisting.")],
'limits_last':[('e',"That's the black and white flag. Last warning, okay?","Serious, firm, slow on the last words."),('e',"Okay, no more. Next one's five seconds.","Serious, firm, low voice."),('e',"Last warning on track limits. I mean it, last one.","Serious, firm, stressing the word mean.")],
'pen_limits':[('e',"Ah, they've done it. Five seconds, track limits.","Disappointed, sighs, then matter of fact."),('e',"Five second penalty. Track limits. Yeah, I know.","Flat, resigned, dry.")],
'pen_cut':[('e',"Yeah, you can't cut that. Five seconds.","Dry, amused, shaking the head."),('e',"They didn't like the shortcut. That's five seconds.","Dry, amused, confiding.")],
'pen_contact':[('e',"Five seconds, contact. You put them off, mate.","Stern, disappointed, serious."),('e',"That's on you, that one. Five seconds for contact.","Stern, quiet, serious."),('e',"Easy, easy! Five seconds for the contact.","Alarmed and loud at first, then stern.")],
'pen_fairing':[('e',"Your front bumper's hanging off. That's five seconds.","Matter of fact, quick, a little annoyed."),('e',"Five seconds. Front fairing's come loose, look.","Dry, a little annoyed.")],
'pen_orange':[('e',"You didn't come in for the orange flag. That's ten seconds.","Annoyed, stern, exasperated."),('e',"Ten seconds! I told you, that flag was for us.","Exasperated, louder, annoyed.")],
'no_stop':[('e',"Ah, we never stopped. That's forty seconds.","Realising it with dread, sighs, pained."),('e',"We forgot the pit stop. Forty seconds. Ouch.","Pained, dry, sheepish.")],
'blue':[('e',"Blue flag, blue flag. Let them by.","Quick, clipped, calm."),('e',"Faster kart behind. Blue flag, let them through.","Quick, calm, matter of fact."),('e',"Okay, blues. Don't fight this one.","Calm, low, advising.")],
'yellow':[('e',"Yellow, yellow! Kart stopped ahead.","Urgent, loud, alert, fast."),('e',"Careful, careful, yellow flag.","Urgent, warning, fast."),('e',"Yellow flag. Someone's in trouble up there, easy.","Concerned, quick, alert.")],
'orange':[('e',"Something's broken on the kart. Box this lap, box this lap.","Worried, urgent, quick."),('e',"That's the orange flag, that's for us. Come in, we'll fix it.","Concerned at first, then reassuring, quick.")],
'bumped':[('e',"Hey! They've just hit you!","Outraged, loud, sudden, high voice."),('e',"Ooh, that's a tap from behind. You're alright.","Winces, then calm and reassuring."),('e',"Oi! Did you feel that? Cheeky.","Indignant, half laughing.")],
'spin':[('e',"Oh! Round it goes. Okay, get it pointed the right way.","Startled, then calm and quick."),('e',"Whoa, whoa! Okay. Okay, you're fine. Go again.","Startled and loud, then breathes out, calming."),('e',"Yeah, that's a spin. It happens. Go, go.","Dry, amused, then quick and pushing."),('e',"Bit too much throttle, that. Off you go.","Dry, teasing, a smile in the voice.")],
'crash':[('e',"Oh! That's a big one. You okay?","Shocked, loud, sudden, then worried and quieter."),('e',"Ouch! I heard that from here!","Wincing, loud, half laughing."),('e',"Oh no. Talk to me, are you alright?","Alarmed, worried, breathless."),('e',"Oof, that was a proper whack. Still going, though?","Pained, then dry and relieved.")],
'rescue':[('e',"Okay, marshals have got you. Off you go.","Relieved, calm, quick."),('e',"Right, you're back on. Nice and easy.","Calm, reassuring.")],
'pit_in':[('e',"Okay, limiter's on. We're ready for you.","Focused, quick, calm."),('e',"Yep, I see you. Come on in, nice and steady.","Calm, warm, guiding.")],
'service':[('e',"Wheels are off! Hit the green!","Loud, urgent, hurried, working hard."),('e',"Go on, nuts! Hit the green, hit the green!","Loud, urgent, hurried, pushing.")],
'pit_go':[('e',"Go, go, go!","Shouting, urgent, loud."),('e',"Done! Go! Go!","Shouting, urgent, loud, out of breath.")],
'must_stop':[('e',"Don't forget, we still need to stop.","Casual, reminding, quick."),('e',"Mate, we've still got to box. Soon, yeah?","A bit worried, friendly, insisting.")],
'tyre_warn':[('e',"Careful, that tyre's about to go. Go easy on it.","Concerned, quick, low."),('e',"You've got a tyre going bald there, mate. Ease off, or box.","Worried, quick, close to the microphone."),('e',"Hear that flapping? That's your tyre. Be gentle.","Uneasy, dry, quick.")],
'tyre_burst':[('e',"Oh! Tyre's gone! Hold it, hold it. Bring it home slowly.","Shocked and loud at first, then calm."),('e',"That was the tyre. Okay, limp it round to the pits.","Startled, then steady, quick."),('e',"Bang, there it goes. You can still drive it. Box, box.","Startled, then dry and quick.")],
'tyres':[('e',"Rears are nearly gone. Come in when you can.","Concerned, quick, matter of fact."),('e',"Yeah, those rear tyres are done, mate. Box soon.","Serious, low, quick.")],
'fastest':[('c',"Oh, that is the fastest lap of the race!",SHOUT+" Amazed."),('c',"Fastest lap! Look at that!",SHOUT+" Amazed."),('e',"That's fastest lap, by the way. Just saying.","Dry, proud, understated, smiling.")],
'best':[('e',"Oh, nice! That's your best lap.","Pleasantly surprised, warm, bright."),('e',"Yeah, that's a personal best. Lovely, that.","Warm, pleased, understated."),('e',"There it is. Quickest you've done.","Satisfied, warm, smiling.")],
'lead':[('e',"That's the lead! You're leading this!","Excited, loud, delighted, rising."),('e',"P1! Okay, okay. Now just breathe.","Excited at first, then calming down."),('e',"You're in front, mate. Clear track, go.","Quick, eager, a smile in the voice.")],
'fuel':[('e',"We're low on fuel. Really low. Lift early, or come in.","Worried, serious, quick."),('e',"Fuel's nearly out, mate. You need to box.","Worried, serious, insisting.")],
}
W="two three four five six seven eight nine ten eleven twelve".split()
P={2:["Yes! That's P2!","P2, P2. One more, come on.","Second now. Go on, next one."],
3:["Nice one! P3!","That's P3, mate. Podium place.","Up to third. Keep going."],
4:["Good move! That's P4.","P4 now. Keep it coming.","Fourth. Podium's right there."],
5:["Yeah, P5. Nice.","Good, that's P5. Next one.","Up to fifth. Good work."],
6:["Okay, P6. Keep going.","Lovely, that's P6.","Sixth now. Come on."],
7:["P7. Yeah, good.","That's P7. Who's next?"],8:["P8 now. Good.","Nice, that's P8."],9:["P9. Keep it going.","Okay, that's P9."],10:["P10. That's better.","Into the top ten, nice."],
11:["P11. Keep pushing.","That's P11, mate."],12:["P12. It's a start.","Okay, P12. Come on."]}
M=["Pleased, bright, quick, on a hot radio.","Upbeat, quick, encouraging.","Warm, eager, quick."]
for n,v in P.items(): L[f'p_{n}']=[('e',t,("Excited, delighted, loud. " if n==2 and i==0 else '')+M[i]) for i,t in enumerate(v)]
JOBS=[(f'{k}_{chr(97+i)}',r,t,h) for k,v in L.items() for i,(r,t,h) in enumerate(v)]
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
VOICE={'e':('Reuben',radio),'c':('Alfie',horn)}; SEED={}
def main(O,only):
    import ptts,soundfile as sf
    m=ptts.TTS("hf://gradium/phonon-31m-en",lang="en",quant="f32"); T=tempfile.mkdtemp(); I={}
    for i,(n,r,t,h) in enumerate(JOBS):
        f=f'{O}/{n}.ogg'
        if not only or n in only:
            m.save(f'{T}/a.wav',t.replace('Oi!','Oy!').replace('uh...','uh,'),voice=VOICE[r][0],seed=SEED.get(n,3)+(int(os.environ.get('SEED','0'))))
            x,sr=sf.read(f'{T}/a.wav'); x=trim(x.astype(np.float64),sr); k=int(.008*sr); x[:k]*=np.linspace(0,1,k); k=int(.05*sr); x[-k:]*=np.linspace(1,0,k); ogg(level(VOICE[r][1](x,sr,np.random.default_rng(i)),sr),sr,f)
        z,q=sf.read(f); I.setdefault(n.rsplit('_',1)[0],[]).append([n,round(len(z)/q,2),t])
    for f in glob.glob(O+'/*.ogg*'):
        if os.path.basename(f).split('.')[0] not in {j[0] for j in JOBS}: os.remove(f)
    json.dump(I,open(O+'/lines.json','w')); print(len(JOBS),'lines',sum(os.path.getsize(f) for f in glob.glob(O+'/*.ogg'))//1000,'kB')
if __name__=='__main__': main(sys.argv[1],set(sys.argv[2:]))
