"""Speaks every line of race control with Kokoro (Apache 2.0). python3 voice.py <model folder> <out folder>"""
import sys, os, json, subprocess, numpy as np, soundfile as sf
from kokoro_onnx import Kokoro
M,O=sys.argv[1:3]; os.makedirs(O,exist_ok=True)
L={
'hello':["Welcome to Mooresville. Go karts have no suspension, so if it hurts, it's working."],
'lights':["Hold your lane. Wait for the lights.","Nice and tidy in your lanes. Wait for it.","Two by two, please. Lights are coming."],
'go':["Green, green, green!","And they're off! Green flag!","Go, go, go!"],
'to_go_10':["Ten laps to go."],'to_go_5':["Five laps to go."],'to_go_3':["Three laps to go."],'to_go_2':["Two laps to go."],
'last_lap':["Last lap! Elbows out.","This is the last lap. Make it count.","Final lap. Now would be a good time to be brilliant."],
'finish_1':["You won! Fantastic drive.","First place! The trophy is plastic, but the glory is real.","That's the win! Somebody get this driver a sausage roll."],
'finish_2':["Second place. So close!","Second. Technically, that is the first of the losers."],'finish_3':["Third place! That's a podium.","Third! You get to stand on the short step."],
'finish_mid':["Chequered flag. Good, honest racing.","That's the flag. Solid effort.","And that's the finish. The kart's still in one piece. Mostly."],
'finish_last':["Chequered flag. Last place, but you had the best view of the race.","That's the flag. Somebody has to be last. Thank you for volunteering."],
'limits_1':["Track limits. The white line is not a suggestion.","All four wheels off. That's one."],'limits_2':["Track limits again. That's two. Next one's a warning flag.","That's two. The grass is not part of the track."],
'limits_last':["Black and white flag. Final warning for track limits.","Last warning. Next time you're off, it's five seconds."],
'pen_limits':["Five seconds for track limits. I did warn you.","Five second penalty. Track limits."],
'pen_early':["Too keen! Five seconds for a false start.","You jumped the start. Five seconds."],
'pen_lane':["Out of your lane before the lights. Three seconds."],
'pen_cut':["That was not a corner, that was a picnic. Five seconds for the shortcut.","Shortcut. Five seconds."],
'pen_contact':["Contact. Five seconds. These are not bumper cars.","You put them in the grass. Five second penalty."],
'pen_fairing':["Your front fairing is hanging off. Five seconds.",],'pen_orange':["You ignored the orange flag. Ten seconds."],
'no_stop':["You never made your pit stop. Forty seconds. Ouch."],
'blue':["Blue flag. Let the faster kart through, please.","Blue flag. Someone's in a hurry behind you."],
'yellow':["Yellow flag. Someone's stopped ahead.","Yellows. Careful, there's a kart facing the wrong way.","Yellow flag. Have a look, but don't stop to chat."],
'orange':["Black and orange flag. That kart is broken. Bring it in for repairs.","Something's bent. Come to the pits, and we'll hit it with a hammer."],
'bumped':["Ooh, you got a tap from behind.","Someone just introduced themselves to your rear bumper."],
'spin':["Round you go!","And around it goes. Very pretty.","That's a spin. Point it the other way.","Lovely pirouette. The judges are impressed."],
'crash':["Ouch. The barrier's fine, thanks for asking.","Big hit! Is everything still attached?","That's a lot of tyres to put back.","Into the barrier! I felt that from here."],
'rescue':["The marshals have put you back. Say thank you.","Back on track. Off you go."],
'pit_in':["In the pit lane. The limiter's on.","Coming in. We're ready for you."],'service':["Hit the green to tighten the nuts!","Wheels off. Hit the green!"],'pit_go':["Go, go, go!","All done. Go!"],
'must_stop':["Don't forget, you still have to stop.","You haven't made your pit stop yet."],
'tyres':["Those rear tyres are nearly gone. Come in soon.","Your tyres are balder than me. Box when you can."],
'fastest':["Fastest lap of the race!","That's the fastest lap. Very nice."],'best':["Your best lap so far.","Personal best. Lovely."],
'lead':["You're in the lead!","P one. Now stay there."],'fuel':["You're almost out of fuel. Lift off early, or come in."],
}
for i,w in enumerate("two three four five six seven eight nine ten eleven twelve".split(),2): L[f'p_{i}']=[f"P {w}."]
k=Kokoro(M+'/kokoro-v1.0.onnx',M+'/voices-v1.0.bin'); index={}
V=k.get_voice_style('bm_george')*.65+k.get_voice_style('bm_fable')*.35
from concurrent.futures import ThreadPoolExecutor
def one(a):
    key,i,t=a; f=f'{key}_{chr(97+i)}'; x,sr=k.create(t,voice=V,speed=1.08,lang='en-gb'); x=np.asarray(x); on=np.nonzero(np.abs(x)>.01)[0]; x=x[max(on[0]-400,0):on[-1]+1800]
    # Through the speakers of the track: cut the lows and highs, press it together
    from scipy.signal import butter,sosfilt
    y=sosfilt(butter(2,[210,5200],'band',fs=sr,output='sos'),x); y=np.tanh(y/np.abs(y).max()*2.0)*.8; y=.8*y+.2*x/np.abs(x).max()*.8; y/=np.abs(y).max()*1.06
    w=f'/tmp/{f}.wav'; sf.write(w,y,sr); subprocess.run(['ffmpeg','-y','-loglevel','error','-i',w,'-ac','1','-ar','24000','-c:a','libvorbis','-q:a','2',f'{O}/{f}.ogg'],check=True); return key,f,len(y)/sr,t
for key,f,d,t in map(one,[(a,i,t) for a,v in L.items() for i,t in enumerate(v)]): index.setdefault(key,[]).append([f,round(d,2),t])
json.dump(index,open(O+'/lines.json','w')); print(sum(len(v) for v in index.values()),'lines',sum(x[1] for v in index.values() for x in v),'s')
