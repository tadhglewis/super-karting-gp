"""Writes godot/voice/script.json, the one list of everything that is said in the game. python3 tools/script.py
To change a voice, replace godot/voice/<id>.ogg. Nothing else needs to change: the game finds the clip by its id and reads its length from it."""
import json,os
WHO={
'engineer':dict(name='Your engineer',heard='On the radio in your helmet, only by you',age='about 35',gender='man',accent='British, plain and natural, the same from the first word to the last',voice='Low, calm, close to the microphone. A friend who has done this for years. Dry sense of humour.',
  never='Never a reader, a trailer voice or a cartoon. Never bored: when something goes wrong or right, it is heard at once.',placeholder='VoxCPM2 (Apache 2.0), invented voice'),
'commentator':dict(name='The track commentator',heard='On the loudspeakers round the track, by everybody',age='about 50',gender='man',accent='British',voice='Warm, a bit rough, full of life. Close to panic when it gets tight. Words tumble out.',
  never='Never flat at the end of a sentence: the last word is as loud as the first.',placeholder='VoxCPM2 (Apache 2.0) from an invented Ming 3.0 clip')}
E,C='engineer','commentator'; L=[]
def say(event,when,*lines):
    for i,(who,text,feeling,pace,energy) in enumerate(lines): L.append(dict(id=f'{event}_{"abcdef"[i]}',event=event,who=who,when=when,text=text,feeling=feeling,pace=pace,energy=energy))
say('hello','First time on the track, sitting in the kart',(E,"Radio check. You with me?","friendly, relaxed, half a smile",'easy',2),(E,"Morning! Let's have some fun.","warm, cheerful",'easy',3))
say('lights','Everyone is on the grid and the red lights are about to come on',(C,"Everybody's on the grid!","excited, building up",'quick',4),(C,"Here come the lights!","tense and thrilled",'quick',4),(E,"Watch the lights.","calm, focused, almost a whisper",'slow',2))
say('go','The red lights go out',(C,"And they're off!","shouting, thrilled, stretches the last word",'fast',5),(C,"Go, go, go!","shouting over the engines",'fast',5),(C,"Lights out!","shouting, explosive",'fast',5))
for n,w in((10,'Ten'),(5,'Five'),(3,'Three'),(2,'Two')): say(f'to_go_{n}',f'{w} laps are left',(E,f"{w} laps to go.","calm, informing" if n>3 else "focused, tightening up",'easy' if n>3 else 'quick',2 if n>3 else 3))
say('last_lap','You start the last lap',(C,"This is the last lap!","shouting, close to panic",'fast',5),(E,"Last lap! Give it everything!","urgent, pushing you on",'fast',5),(C,"Don't look back!","panicked, laughing",'fast',5))
say('finish_1','You win',(C,"They've won it!","shouting for joy, voice cracking",'fast',5),(E,"Yes! Get in!","shouting for joy into the radio",'fast',5),(E,"You've only gone and won it!","laughing, amazed",'quick',5))
say('finish_2','You finish second',(C,"Second place! So close!","breathless, thrilled",'fast',4),(E,"Second! What a drive!","proud, happy",'quick',4))
say('finish_3','You finish third',(C,"And that's a podium!","delighted, loud",'fast',4),(E,"Third! I'll take that!","pleased, laughing",'quick',4))
say('finish_mid','You finish in the middle',(E,"That's the flag. Good job.","warm, winding down",'easy',2),(C,"Across the line they come!","loud, cheerful",'quick',4))
say('finish_last','You finish last',(E,"Well, you got your money's worth.","dry, kind, amused",'easy',2),(E,"Next time, mate.","kind, gently cheering you up",'easy',2))
say('limits_1','First warning for leaving the track with all four wheels',(E,"That's one warning.","dry, mild",'easy',2),(E,"Careful with the white lines.","friendly, a little warning in it",'easy',2))
say('limits_2','Second warning for track limits',(E,"That's two warnings now.","firmer, a bit annoyed",'quick',3),(E,"Come on, stay on the track!","annoyed, insisting",'quick',4))
say('limits_last','Last warning for track limits',(E,"Last warning. I mean it.","serious, firm",'slow',3))
say('pen_limits','Five seconds for track limits',(E,"Five seconds! For track limits!","exasperated",'quick',4))
say('pen_cut','Five seconds for taking a shortcut',(E,"They saw that shortcut!","caught out, half laughing",'quick',4))
say('pen_contact','Five seconds for pushing somebody off',(E,"Five seconds! You hit them!","angry, shocked",'fast',4),(E,"Hey! That was your fault!","angry, loud",'fast',5))
say('pen_fairing','Five seconds for a front bumper that hangs loose',(E,"Your bumper's hanging off!","alarmed, a little amused",'quick',4))
say('pen_orange','Ten seconds for ignoring the orange flag',(E,"That flag was for us!","exasperated, loud",'fast',5))
say('no_stop','Forty seconds because you never made your pit stop',(E,"Oh no. We never stopped.","realising it with dread",'slow',3))
say('blue','A faster kart wants to come past',(E,"Blue flag. Let them past.","quick, calm",'quick',2),(E,"Faster kart behind you.","calm, informing",'quick',2))
say('yellow','There is a kart stopped or facing the wrong way ahead',(E,"Yellow flag! Slow down!","urgent, loud",'fast',5),(E,"Careful! There's a kart stopped ahead!","alarmed",'fast',5))
say('orange','Your kart is too damaged and must be repaired',(E,"You're damaged! Come in, come in!","worried, urgent",'fast',5),(E,"Something's broken. Pit now.","serious, tense",'quick',4))
say('bumped','Another kart hits you from behind',(E,"Hey! They just hit you!","outraged",'fast',5),(E,"Oi! Watch it!","outraged, shouting at the other driver",'fast',5))
say('spin','You spin',(E,"Whoa, whoa, whoa!","scared, rising",'fast',5),(E,"You're facing the wrong way!","alarmed, half laughing",'fast',4),(C,"Oh, they've spun it!","shocked, thrilled",'fast',5))
say('crash','You hit a barrier or another kart hard',(E,"Oh! Are you okay?","shocked, really worried",'fast',5),(C,"Oh, that's a huge crash!","horrified, loud",'fast',5),(E,"Ouch! I felt that!","wincing, loud",'fast',5))
say('rescue','The marshals have put you back on the track',(E,"You're back on. Go!","relieved, pushing",'quick',3))
say('pit_in','You drive into the pit lane',(E,"We're ready for you.","focused, calm",'quick',2),(E,"Nice and steady.","calm, guiding",'easy',2))
say('service','The mechanics change your tyres and you press a button in time',(E,"Hit the green! Hit the green!","shouting, hurried, working hard",'fast',5))
say('pit_go','Your pit stop is done',(E,"Go, go, go!","shouting, urgent",'fast',5),(E,"All done! Go!","shouting, out of breath",'fast',5))
say('must_stop','You still have to make a pit stop',(E,"We still need to stop.","reminding, calm",'easy',2),(E,"Don't forget your pit stop!","insisting, a bit worried",'quick',4))
say('tyre_warn','A tyre is nearly worn through',(E,"That tyre's about to blow!","worried, urgent",'fast',4),(E,"Easy on that tyre.","uneasy, low",'slow',2))
say('tyre_burst','A tyre bursts',(E,"The tyre's gone! Hold on!","shocked, shouting",'fast',5),(C,"Oh, that's a blowout!","shocked, thrilled",'fast',5))
say('tyres','The rear tyres are nearly worn out',(E,"Your rear tyres are nearly gone.","concerned, plain",'easy',2))
say('fastest','You set the fastest lap of the race',(C,"That's the fastest lap!","amazed, loud",'fast',5),(E,"Fastest lap! Look at you!","proud, delighted",'quick',4))
say('best','You beat your own best lap',(E,"That's your best lap yet.","pleased, warm",'easy',3),(E,"Oh, that was quick!","pleasantly surprised",'quick',4))
say('lead','You take the lead',(E,"You're in the lead!","thrilled, loud",'fast',5),(C,"We have a new leader!","excited, loud",'fast',5))
say('fuel','You are nearly out of fuel',(E,"We're almost out of fuel!","worried, urgent",'quick',4))
for n,w in enumerate("second third fourth fifth sixth seventh eighth ninth tenth eleventh twelfth".split(),2): say(f'p_{n}',f'You move up to {w} place',(E,f"You're up to {w}!" if n<7 else f"That's {w}.","excited, one more to go" if n==2 else "pleased, cheering you on" if n<7 else "pleased, encouraging",'quick',4 if n<7 else 3))
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../godot/voice/script.json'); json.dump(dict(how="One clip per line, named <id>.ogg, mono. Energy runs from 1 (calm) to 5 (shouting). Replace a file and the game uses it.",who=WHO,lines=L),open(O,'w'),indent=1,ensure_ascii=False); print(len(L),'lines',sum(len(l['text']) for l in L),'letters')
