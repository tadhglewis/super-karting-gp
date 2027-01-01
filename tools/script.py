"""Writes godot/voice/script.json, the one list of everything that is said in the game. python3 tools/script.py
To change a voice, replace godot/voice/<id>.ogg. Nothing else needs to change: the game finds the clip by its id and reads its length from it. A line without a clip is never said, so a new one can wait here for its recording.
When each event is said, and what it may interrupt, is in godot/game/talk.gd. `then` is the event that answers a line, a moment later. Write a new id for a new text, so that an old clip never says something else than its caption.

How they talk:
- In the heat of it, few words: what it is, then what to do. Said twice when it must not be missed, as on a real race radio: "Pit, pit, pit!"
- Jokes wait for a straight with nobody around, and no line may make fun of somebody who is trying hard without being kind about it. Only the engineer may be blunt about it.
- The engineer talks like a real race engineer: short and calm, the information first, then what to do. Blunt when it goes wrong, and praise is short. Jokes are dry and said with a straight face.
- The engineer can't hear the driver, and knows it.
- It's "pit", not "box": everybody knows what a pit stop is.
- Everybody only says what somebody in their place can know. The engineer has the timing, the cameras and the radio. The commentator sees the track, talks to the crowd and never to a driver. A rival only knows what just happened between you.
- A rival is the same person here as in PEOPLE in season.gd: what they shout has to fit what they say there.
- Every line has to be true whenever it can be said: in the rain, at night, in a quick race without points.
- Nobody says a name, a he or a she about the player or a rival: no clip could fit them all. Numbers are words."""
import json,os
NEAR='Shouted from a kart next to you, over the engines, from where it is'
WHO={
'engineer':dict(name='Your race engineer',heard='On the radio in your helmet, only by you',age='about 40',gender='man',accent='Strong German, in good English that is always easy to understand',voice='Firm and clear, at a normal distance from the microphone. Calm, exact and brisk, like a real race engineer. Blunt and a bit impatient, and funny without noticing.',
  never='Never breathy, soft, warm or whispering. Never a cartoon German. No small talk.'),
'commentator':dict(name='The track commentator',heard='On the loudspeakers round the track, by everybody',age='about 50',gender='man',accent='British',voice='Warm, a bit rough, full of life. Close to panic when it gets tight. Words tumble out. He treats a kart race like a world final.',
  never='Never flat at the end of a sentence: the last word is as loud as the first.'),
'hothead':dict(name='A rival with a short fuse',heard=NEAR,age='about 28',gender='woman',accent='British, quick',voice='Fast, fiery and loud. Zero to furious in a second, and enjoys it. She has sat next to engines too long and shouts even when it is quiet.',
  never='Never whiny, never really hateful.'),
'granny':dict(name='A sweet old rival',heard=NEAR,age='about 70',gender='woman',accent='British, polite, a little posh',voice='Kind, twinkling, and completely ruthless. Says terrible things as if she offers you cake.',
  never='Never frail or confused. She is quicker than you.'),
'nonna':dict(name='Nonna Turbo',heard=NEAR,age='about 75',gender='woman',accent='Italian, warm, good English',voice="Everybody's grandmother. Loud, loving, worried that you don't eat. Racing is how she shows affection.",
  never='Never a cartoon Italian. She means every word.'),
'cool':dict(name='A rival who is better than you and knows it',heard=NEAR,age='about 40',gender='woman',accent='British, precise',voice='Calm, clear and dry, also when she shouts. Never in a hurry. Corrects you like a teacher.',
  never='Never angry. The colder, the more dangerous.'),
'scatty':dict(name='A rival who is never quite sure what is going on',heard=NEAR,age='about 33',gender='woman',accent='British, friendly',voice='Cheerful, flustered, out of breath, always half a step behind her own kart. Apologises while she overtakes you.',
  never='Never stupid, never sad about it.'),
'grumbler':dict(name='A big old grump',heard=NEAR,age='about 60',gender='man',accent='British, northern',voice='Deep, gravelly, put upon. Everything is an inconvenience, you most of all.',
  never='Never a villain.'),
'jolly':dict(name='A cheerful menace',heard=NEAR,age='about 50',gender='man',accent='British, West Country',voice='Jolly, bouncing, always laughing at his own disasters. Has crashed everywhere and loved it.',
  never='Never mean. He likes you, also when he hits you.'),
'show_off':dict(name='A young show-off',heard=NEAR,age='about 22',gender='man',accent='British, cocky',voice='Loves himself, his hair and his paint. Laughs at his own jokes. Voice jumps up when it goes wrong.',
  never='Never nasty: you would still have a drink with him.')}
E,C='engineer','commentator'; L=[]
def say(event,when,*lines):
    """One event. Each line: who, text, feeling, pace, energy, and if it has one, a dict with `then` or its own `id`. None keeps the letter of a line that is gone."""
    for i,l in enumerate(lines):
        if l is None: continue
        who,text,feeling,pace,energy,*more=l; L.append({**dict(id=f'{event}_{"abcdefghijklmnop"[i]}',event=event,who=who,when=when,text=text,feeling=feeling,pace=pace,energy=energy),**(more[0] if more else {})})

# ---- On the grid
say('hello','Your very first race, sitting on the grid',(E,"Radio check.","calm, matter-of-fact",'easy',2,{'then':'hello_yes'}),None)
say('hello_yes','Right after that. The driver can\'t answer',(E,"No reply. I'll assume it works.","deadpan",'easy',2))
say('grid','On the grid, nothing special about today',(E,"Systems good. Ready when you are.","calm, matter-of-fact",'easy',2),(E,"Clean start. Clean first lap.","calm, matter-of-fact",'slow',2),(E,"Try to bring it back in one piece.","deadpan",'easy',2))
say('grid_morning','A race in the morning',(E,"Morning. Let's get to work.","calm, matter-of-fact",'easy',3,{'id':'hello_b'}))
say('grid_pole','You start first',(E,"We start first. Keep it that way.","calm, matter-of-fact",'easy',2),(E,"Pole position. Good launch, cover the inside.","calm, matter-of-fact",'easy',2))
say('grid_last','You start last',(E,"We start last. Plenty of karts to pass.","calm, matter-of-fact",'easy',2),(E,"We start last. Nobody can hit you from behind.","deadpan",'easy',2))
say('grid_wet','It rains at the start',(E,"Track is wet. Brake early, be smooth.","calm, matter-of-fact",'easy',2),(E,"Rain tyres on. Smooth inputs, please.","calm, matter-of-fact",'easy',2))
say('grid_long','A long race, in which you must stop once',(E,"Long race today. One stop is mandatory.","calm, matter-of-fact",'easy',2),(E,"Manage the tyres. I'll call the stop.","calm, matter-of-fact",'easy',2))
say('grid_city','A street track with walls on both sides',(E,"Walls on both sides. Do not touch them.","stern, blunt",'easy',2),(E,"Street track. There is no run-off. Be precise.","stern, blunt",'easy',2))
say('grid_night','A race at night',(E,"Night race. Use your reference points.","calm, matter-of-fact",'slow',2),(E,"Night race. Same plan.","calm, matter-of-fact",'easy',3))
say('lights','Everyone is on the grid and the red lights are about to come on',(C,"Everybody's on the grid!","excited, building up",'quick',4),(C,"Here come the lights!","tense and thrilled",'quick',4),(E,"Watch the lights.","brisk, clear",'slow',2),(C,"Hold on to your hats, here we go!","bubbling over, can't wait",'quick',4),(E,"Eyes on the lights. Nothing else.","brisk, clear",'slow',2))
say('go','The red lights go out',(C,"And they're off!","shouting, thrilled, stretches the last word",'fast',5),(C,"Go, go, go!","shouting over the engines",'fast',5),(C,"Lights out!","shouting, explosive",'fast',5),(C,"They're away! Look at them go!","shouting, overjoyed",'fast',5))
say('start_good','A few seconds in, you have won places',(E,"Good start. Very good start.","pleased, firm",'quick',4),(E,"Good launch. Places gained. Keep going.","pleased, firm",'quick',4))
say('start_bad','A few seconds in, you have lost places',(E,"Poor start. Long race. Recover it.","calm, matter-of-fact",'quick',3),(E,"That start was slow. We both know it.","deadpan",'easy',2))

# ---- Karts around you. Shouts, short and clear
say('left','A kart comes up beside you on your left',(E,"On your left!","urgent, firm, loud",'fast',4),(E,"Kart on the left!","urgent, firm, loud",'fast',4))
say('right','A kart comes up beside you on your right',(E,"On your right!","urgent, firm, loud",'fast',4),(E,"Kart on the right!","urgent, firm, loud",'fast',4))
say('three_wide','There is a kart on both sides of you',(E,"Three wide! Hold your line!","urgent, firm, loud",'fast',5),(C,"They're three wide! Three wide!","disbelief, shouting, voice climbing",'fast',5))
say('clear','That kart dropped back again and you kept your place',(E,"All clear. Good defence.","brisk, clear",'easy',3),(E,"You're clear. Push now.","brisk, clear",'quick',3),(E,"They've dropped back. All clear.","calm, matter-of-fact",'easy',2))
say('behind_close','A kart has been right behind you for a while',(E,"Kart right behind. Cover the inside.","brisk, clear",'quick',3),(E,"Pressure from behind. Don't give them a gift.","deadpan",'easy',2),(E,"Ignore the mirrors. Hit your marks.","stern, blunt",'quick',3))
say('stuck','You have been right behind a kart for a while',(E,"Stay patient. They will make a mistake.","calm, matter-of-fact",'easy',2),(E,"Focus on the exit. Then attack.","calm, matter-of-fact",'easy',2),(E,"Show them the nose. Apply some pressure.","brisk, clear",'easy',3),(E,"You are faster than this kart. So pass it.","stern, blunt",'quick',3))
say('tip_late','The one you are stuck behind brakes late, and comes out of corners slowly',(E,"This one brakes late. Attack on the exit.","calm, matter-of-fact",'quick',3))
say('tip_slow','The one you are stuck behind is weak in slow corners',(E,"They're weak in the slow corners. Attack there.","calm, matter-of-fact",'quick',3))
say('tip_fast','The one you are stuck behind is weak in fast corners',(E,"They lift in the fast corners. Don't.","calm, matter-of-fact",'quick',3))
say('tip_door','The one you are stuck behind always covers the inside',(E,"They always cover the inside. Try the outside.","calm, matter-of-fact",'quick',3))
say('tip_nerves','The one you are stuck behind can\'t stand pressure',(E,"This one cracks under pressure. Stay close.","calm, matter-of-fact",'quick',3))
say('tip_wild','The one you are stuck behind makes a lot of mistakes',(E,"This one is erratic. Leave a margin.","stern, blunt",'easy',3))
say('cracked','A rival under your pressure is about to make a mistake',(E,"They're struggling! Attack now!","urgent, firm, loud",'fast',5),(E,"Mistake ahead! Go now!","urgent, firm, loud",'fast',5))
say('lawn','You had a wheel in the grass',(E,"The track is the grey part.","deadpan",'easy',2),(E,"Keep it on the track, please.","stern, blunt",'easy',2),(E,"That was grass. Grass is slower.","deadpan",'easy',2))
say('wrong_way','You stand or drive the wrong way round',(E,"You are facing the wrong way.","urgent, firm, loud",'fast',4,{'id':'spin_b'}),(E,"Wrong way! Turn it round!","urgent, firm, loud",'fast',5),(E,"Wrong way! Wrong way!","urgent, firm, loud",'fast',5))

# ---- How far away the others are. Calm facts, only when there is time for them
W={'half':'half a second','one':'one second','two':'two seconds','three':'three seconds','five':'five seconds'}
for k,w in W.items():
    say(f'ahead_{k}',f'The kart ahead is {w} away',(E,{'half':"Gap ahead, half a second.",'one':"Gap ahead, one second.",'two':"Gap ahead, two seconds.",'three':"Gap ahead, three seconds.",'five':"Gap ahead, five seconds. We can close that."}[k],"calm, matter-of-fact" if k!='half' else "brisk, clear",'easy',2 if k!='half' else 3))
    if k!='five': say(f'behind_{k}',f'The kart behind is {w} away',(E,{'half':"Gap behind, half a second. Defend.",'one':"Gap behind, one second.",'two':"Gap behind, two seconds. Under control.",'three':"Gap behind, three seconds. No threat."}[k],"calm, matter-of-fact" if k!='half' else "brisk, clear",'easy',2 if k!='half' else 3))
say('on_your_own','Nobody is near you, ahead or behind',(E,"No traffic. Focus on your lap times.","calm, matter-of-fact",'easy',2),(E,"Clear ahead, clear behind. Good.","calm, matter-of-fact",'easy',2))
say('catching','You come closer to the one ahead every lap',(E,"You are closing the gap. Same again.","brisk, clear",'quick',3),(E,"Gap is coming down. They know it, too.","brisk, clear",'easy',3))
say('hunted','The one behind comes closer every lap',(E,"Kart behind is catching. We need more pace.","stern, blunt",'quick',3),(E,"The kart behind is quicker. Respond, please.","calm, matter-of-fact",'easy',2))

# ---- Places
say('lead','You take the lead',(E,"That's the lead. You are first.","pleased, firm",'fast',5),(C,"We have a new leader!","excited, loud",'fast',5,{'then':'lead_you'}),(E,"You are leading the race. Now defend it.","pleased, firm",'fast',4))
say('lead_you','The engineer, right after the commentator said there is a new leader',(E,"He means you. Stay focused.","deadpan",'quick',4))
AFTER={2:"You are second. One to go.",3:"That's third. Good work.",4:"That's fourth. Podium is next.",5:"That's fifth. Keep pushing.",6:"That's sixth. Keep pushing."}
for n,w in enumerate("second third fourth fifth sixth seventh eighth ninth tenth eleventh twelfth".split(),2): say(f'p_{n}',f'You move up to {w} place',(E,AFTER.get(n,f"That's {w}."),"pleased, firm" if n<4 else "brisk, clear",'quick',4 if n<7 else 3))
say('pass','You passed a rival',(E,"Good move.","pleased, firm",'fast',4),(E,"Yes! That's the place!","pleased, firm",'fast',5),(C,"Oh, what a move!","thrilled, shouting",'fast',5),(E,"Brave. It worked. Good.","pleased, firm",'fast',5),(E,"Clean pass. Next one.","brisk, clear",'quick',3))
say('pass_inside','You passed a rival on the inside of a corner',(C,"Straight down the inside! Brilliant!","shouting, thrilled",'fast',5),(E,"Down the inside! Very good!","pleased, firm",'fast',5))
say('pass_two','You passed two or more in a few seconds',(E,"Two in one go! Excellent!","pleased, firm",'fast',5),(C,"They're carving through the field!","amazed, shouting",'fast',5))
say('pass_again','You passed the same rival again, after they passed you back',(E,"Place regained. Now defend it.","brisk, clear",'quick',4),(C,"These two again! I love this!","shouting, overjoyed",'fast',5),(E,"You two again. Finish it this time.","deadpan",'easy',3))
say('lost','Somebody passed you',(E,"Place lost. Get it back.","stern, blunt",'quick',3),(E,"Let them go. Follow, then attack.","calm, matter-of-fact",'quick',3),(E,"Okay. Stay with them.","calm, matter-of-fact",'quick',3),(E,"That was too easy for them. Respond.","stern, blunt",'quick',4))
say('lost_lead','Somebody took the lead from you',(E,"We've lost the lead. There is time.","calm, matter-of-fact",'quick',3),(C,"The lead changes hands!","excited, loud",'fast',5))
say('lost_many','You lost three or more places in a short time',(E,"Okay. Reset. Focus on the next corner.","calm, matter-of-fact",'easy',2),(E,"We are losing places. Concentrate.","stern, blunt",'quick',3))

# ---- Laps
say('halfway','Half of the race is done',(E,"Half distance. Keep it consistent.","calm, matter-of-fact",'easy',2),(E,"Half distance. The second half counts, too.","deadpan",'easy',2))
for n,w in((10,'Ten'),(5,'Five'),(3,'Three'),(2,'Two')): say(f'to_go_{n}',f'{w} laps are left',(E,f"{w} laps to go.","calm, matter-of-fact" if n>3 else "brisk, clear",'easy' if n>3 else 'quick',2 if n>3 else 3))
say('last_lap','You start the last lap',(C,"This is the last lap!","shouting, close to panic",'fast',5),(E,"Last lap! Everything you've got!","urgent, firm, loud",'fast',5),None)
say('last_lap_lead','The last lap, and you lead with some room',(E,"Last lap. No risks. Bring it home.","stern, blunt",'quick',3),(E,"Last lap. We lead. Do nothing clever.","stern, blunt",'quick',4))
say('last_lap_chased','The last lap, with a kart right behind you',(C,"They're nose to tail! One lap to go!","shouting, voice climbing",'fast',5),(E,"Last lap! Kart right behind! Defend!","urgent, firm, loud",'fast',5))
say('last_lap_chase','The last lap, with a kart to catch right ahead',(E,"Last lap! Go and get them!","urgent, firm, loud",'fast',5),(E,"One lap. One kart. Use everything.","brisk, clear",'quick',4))
say('last_lap_last','The last lap, and you are last',(E,"Last lap. Bring it home clean.","calm, matter-of-fact",'easy',3),(E,"Last lap. We've had better days.","deadpan",'easy',3))
say('last_corner_lead','Seconds from the line, you lead and somebody is close',(E,"Last corner! Defend! Defend!","urgent, firm, loud",'fast',5),(E,"Don't lift! Don't lift!","urgent, firm, loud",'fast',5))
say('last_corner_chase','Seconds from the line, and you are right behind somebody',(E,"Last corner! Go now! Now!","urgent, firm, loud",'fast',5),(C,"It's going to the line!","shouting, voice breaking",'fast',5))

# ---- The flag. After it there is time for a longer one
say('finish_1','You win',(C,"They've won it!","shouting for joy, voice cracking",'fast',5,{'then':'after_win'}),(E,"Yes! That's the win!","thrilled, loud",'fast',5,{'then':'after_win'}),(E,"P one! You have won the race!","thrilled, loud",'quick',5,{'then':'after_win'}))
say('finish_1_close','You win by less than half a second',(C,"By a whisker! By a whisker!","shouting himself hoarse, beside himself",'fast',5,{'then':'after_close'}),(E,"You've got it! You've got the win!","thrilled, loud",'fast',5,{'then':'after_close'}))
say('finish_1_easy','You win with a lot of room',(C,"They were in a race of their own!","amazed, loud, full of respect",'quick',4,{'then':'after_easy'}),(E,"That's the win. Nobody was close.","pleased, firm",'quick',4,{'then':'after_easy'}))
say('finish_1_back','You win from the back of the grid',(C,"From the back of the grid to the top!","shouting, can't believe it",'fast',5,{'then':'after_back'}))
say('after_win','On the way home after a win',(E,"Excellent drive. You earned that one.","pleased, firm",'easy',3),(E,"I had some doubts. I've deleted the emails.","deadpan",'easy',3))
say('after_close','On the way home after a very close win',(E,"That was far too close. Good job.","deadpan",'easy',3),(E,"Next time, win by more. Well done.","deadpan",'easy',3))
say('after_easy','On the way home after an easy win',(E,"Good pace. We were bored on the pit wall.","deadpan",'easy',2))
say('after_back','On the way home after a win from the back',(E,"From the back to first! Outstanding!","thrilled, loud",'quick',5))
say('finish_2','You finish second',(C,"Second place! So close!","breathless, thrilled",'fast',4),(E,"Second place. Strong drive.","pleased, firm",'quick',4,{'then':'after_podium'}))
say('finish_2_close','You finish second, less than half a second behind the winner',(E,"Second. So close. Very, very close.","pleased, firm",'fast',5,{'then':'after_so_close'}),(C,"You couldn't put a hand between them!","shouting, amazed",'fast',5,{'then':'after_so_close'}))
say('finish_3','You finish third',(C,"And that's a podium!","delighted, loud",'fast',4,{'then':'after_podium'}),(E,"Third. That's a podium. Good job.","pleased, firm",'quick',4,{'then':'after_podium'}))
say('after_podium','On the way home after second or third',(E,"Good result for the team. Thank you.","pleased, firm",'easy',3),(E,"Strong result. Good execution. Well done.","pleased, firm",'easy',3))
say('after_so_close','On the way home after losing by very little',(E,"One more lap and you had them.","calm, matter-of-fact",'easy',3),(E,"That one hurts. Nothing wrong with the drive.","stern, blunt",'easy',3))
say('finish_mid','You finish in the middle',(E,"That's the flag. Okay. Good job.","calm, matter-of-fact",'easy',2),(C,"Across the line they come!","loud, cheerful",'quick',4,{'then':'after_mid'}))
say('after_mid','On the way home from a place in the middle',(E,"Solid. There is more to find.","calm, matter-of-fact",'easy',2),(E,"Clean race. We'll go through the data.","calm, matter-of-fact",'easy',2))
say('finish_out','The race is over before you got home',(E,"That's the flag. We ran out of time.","calm, matter-of-fact",'easy',2),(E,"Race is over. They're stacking the chairs.","deadpan",'easy',2))
say('finish_up','You finish in the middle, far higher than you started',(E,"That's the flag. You passed half the field.","pleased, firm",'quick',4),(E,"A lot of places gained. Strong recovery.","pleased, firm",'easy',3))
say('finish_last','You finish last',(E,"Last. We need to talk about that one.","stern, blunt",'easy',2),(E,"Not our day.","calm, matter-of-fact",'easy',2))

# ---- Race control
say('limits_1','First warning for leaving the track with all four wheels',(E,"Track limits. That's one warning.","stern, blunt",'easy',2),(E,"Watch the white lines, please.","stern, blunt",'easy',2))
say('limits_2','Second warning for track limits',(E,"Track limits again. Two warnings.","stern, blunt",'quick',3),(E,"Stay inside the white lines!","stern, blunt",'quick',4))
say('limits_last','Last warning for track limits',(E,"Final warning. I mean it.","stern, blunt",'slow',3),(E,"Once more and it's five seconds.","stern, blunt",'quick',3))
say('pen_limits','Five seconds for track limits',(E,"Five second penalty. Track limits.","stern, blunt",'quick',4,{'then':'pen_told_you'}))
say('pen_told_you','Right after that',(E,"I did say. Three times.","deadpan",'easy',2))
say('pen_contact','Five seconds for pushing somebody off',(E,"Five second penalty. You hit them.","stern, blunt",'fast',4),(E,"That contact was your fault.","stern, blunt",'fast',5),(E,"Five second penalty. We deserved that.","stern, blunt",'quick',3))
say('pen_safety','Five seconds for running into the safety kart',(E,"Penalty. You hit the safety kart.","stern, blunt",'fast',5,{'then':'pen_safety_why'}))
say('pen_safety_why','Right after that',(E,"It's bright orange. It has lights on.","deadpan",'slow',2))
say('pen_fairing','Five seconds for a front bumper that hangs loose',(E,"Penalty. Your bumper is hanging off.","stern, blunt",'quick',4))
say('pen_orange','Ten seconds for ignoring the orange flag',(E,"That flag was for us.","stern, blunt",'fast',5))
say('no_stop','Forty seconds because you never made your pit stop',(E,"Forty seconds. We never stopped.","stern, blunt",'slow',3))
say('blue','A faster kart wants to come past',(E,"Blue flag. Let them past.","brisk, clear",'quick',2),(E,"Faster kart behind you.","brisk, clear",'quick',2))
say('yellow','There is a kart stopped or facing the wrong way ahead',(E,"Yellow flag! Slow down!","urgent, firm, loud",'fast',5),(E,"Stopped kart ahead! Careful!","urgent, firm, loud",'fast',5),(E,"Kart stopped! Kart stopped!","urgent, firm, loud",'fast',5))
say('justice','A rival pushed you off and gets a penalty',(E,"Five seconds for them. Good.","pleased, firm",'fast',4),(E,"They got five seconds. I may have complained.","deadpan",'quick',4))
say('safety','Karts are stopped on the track, and the safety kart comes out',(E,"Safety kart! Safety kart! Slow down!","urgent, firm, loud",'fast',4),(C,"And here comes the safety kart!","excited, surprised",'quick',4))
say('safety_wait','You drive in the line behind the safety kart',(E,"Hold position. No overtaking.","calm, matter-of-fact",'easy',2),(E,"The field is closed up. Be ready.","brisk, clear",'easy',3),(E,"Hold position. Yes, it's slow. That's the idea.","deadpan",'easy',2))
say('safety_last','The safety kart switches its lamps off: the race goes on in five seconds',(E,"Lights are off. Restart is next.","brisk, clear",'quick',4))
say('safety_green','The safety kart is gone and the race is on again',(E,"Green! Green! Go!","urgent, firm, loud",'fast',5),(C,"And we're racing again!","thrilled, loud",'fast',5))

# ---- When it goes wrong
say('bumped','Another kart hits you from behind',(E,"Contact from behind! Carry on!","urgent, firm, loud",'fast',5),(E,"Contact! I'm reporting that.","stern, blunt",'fast',5))
say('bumped_again','The same rival hits you again',(E,"Same kart again! That's twice!","stern, blunt",'fast',5),(E,"Same kart again. I've got their number.","deadpan",'quick',3))
say('spin','You spin',(E,"You're spinning! Hold on!","urgent, firm, loud",'fast',5),None,(C,"Oh, they've spun it!","shocked, thrilled",'fast',5),(E,"It's gone! Catch it! Catch it!","urgent, firm, loud",'fast',5))
say('spin_2','You spin again in the same race',(E,"That's two spins. Two is enough.","deadpan",'easy',2),(E,"Second spin. You are overdriving it.","stern, blunt",'easy',3),(E,"Gentle on the throttle. The rear is loose.","calm, matter-of-fact",'easy',2))
say('crash','You hit a barrier or another kart hard',(E,"Big hit. Are you okay?","urgent, firm, loud",'fast',5,{'then':'crash_okay'}),None,(E,"Contact! That was a big one!","urgent, firm, loud",'fast',5),(E,"That's contact. Reset. Keep going.","stern, blunt",'fast',4))
say('crash_okay','Right after that, and no answer came',(E,"No answer. I'll take that as a yes.","deadpan",'easy',2))
say('crash_big','A very hard crash',(C,"Oh, that's a huge crash!","horrified, loud",'fast',5,{'id':'crash_b','then':'crash_alive'}),(E,"Are you okay? Talk to me! Are you okay?","urgent, firm, loud",'fast',5))
say('crash_alive','The engineer, right after the commentator saw a huge crash',(E,"Driver, respond! Are you okay?","urgent, firm, loud",'fast',4))
say('crash_2','Your second hard crash of the race',(E,"The wall won't move. We've checked.","deadpan",'easy',2),(E,"Another hit. Calm it down.","stern, blunt",'quick',4))
say('crash_3','Your third hard crash of the race, or more',(E,"The mechanics would like a word.","deadpan",'easy',2),(E,"We are running out of spare parts.","deadpan",'easy',3),(E,"That's three. What are you doing?","stern, blunt",'easy',3))
say('bits','Some bodywork came off your kart',(E,"We've lost some bodywork. Should be fine.","calm, matter-of-fact",'easy',3),(E,"Minor damage. Carry on.","calm, matter-of-fact",'quick',3))
say('bumper','Your front bumper came off',(E,"Front bumper is gone.","brisk, clear",'quick',4),(E,"No front bumper. Turn in gently.","calm, matter-of-fact",'easy',3))
say('rescue','The marshals have put you back on the track',(E,"You're back on track. Go.","brisk, clear",'quick',3),(E,"Good work by the marshals. Go.","brisk, clear",'quick',3))
say('orange','Your kart is too damaged and must be repaired',(E,"Damage! Pit now! Pit now!","urgent, firm, loud",'fast',5),(E,"The damage is serious. Pit for repairs.","stern, blunt",'quick',4))

# ---- Pits. The call comes three times: why, this lap, and now
say('must_stop','You still have to make a pit stop',(E,"Reminder. We still need to stop.","calm, matter-of-fact",'easy',2),(E,"Don't forget the stop!","stern, blunt",'quick',4))
say('pit_lap','A few corners before the way in, and you have a reason to stop',(E,"Pit this lap. Pit this lap.","calm, matter-of-fact",'quick',3),(E,"We are stopping this lap. Crew is ready.","calm, matter-of-fact",'quick',3))
say('pit_now','Just before the way in, and you have a reason to stop',(E,"Pit, pit, pit!","urgent, firm, loud",'fast',5),(E,"Pit now! Pit now!","urgent, firm, loud",'fast',5),(E,"In, in, in! Follow the blue signs!","urgent, firm, loud",'fast',5))
say('pit_last','Just before the way in, and it is the last chance for the stop you must make',(E,"Last chance! Pit, pit, pit!","urgent, firm, loud",'fast',5))
say('pit_missed','You drove past the way in, after that call',(E,"Negative! You missed the pit entry!","stern, blunt",'fast',4,{'then':'pit_missed_ok'}),(E,"You missed the entry. Pit next lap.","stern, blunt",'easy',2))
say('pit_missed_ok','Right after that',(E,"New plan. Next lap. Try turning.","deadpan",'easy',2))
say('pit_in','You drive into the pit lane',(E,"Crew is ready.","calm, matter-of-fact",'quick',2),(E,"Bring it in. Nice and steady.","calm, matter-of-fact",'easy',2),(E,"Kart coming in! Crew, stand by!","brisk, clear",'quick',4))
say('pit_in_hurt','You drive into the pit lane with a badly damaged kart',(E,"We see the damage. All of it.","deadpan",'easy',3))
say('service','The mechanics change your tyres and you press a button in time',(E,"Hit the green! Hit the green!","urgent, firm, loud",'fast',5))
say('pit_go','Your pit stop is done',(E,"Go, go, go!","urgent, firm, loud",'fast',5),(E,"All done! Go!","urgent, firm, loud",'fast',5))
say('pit_perfect','Every wheel was in the green, as you leave',(E,"Perfect stop! Go, go!","pleased, firm",'fast',5),(E,"Every wheel perfect! Go!","pleased, firm",'fast',5))
say('pit_out','You leave the pits and steer again',(E,"Back on track. Push now.","calm, matter-of-fact",'easy',2))
say('pit_out_new','You leave the pits on new tyres, which are still cold',(E,"New tyres are cold. Build them up.","calm, matter-of-fact",'easy',2),(E,"Cold tyres. Give them two corners.","calm, matter-of-fact",'easy',2))
say('pit_out_wet','You leave the pits on new rain tyres',(E,"You're on rain tyres. Find the grip.","calm, matter-of-fact",'easy',3))
say('rival_pits','A damaged rival drives into the pits',(E,"A rival is in the pits.","brisk, clear",'easy',3),(C,"And there's trouble! They're coming in!","excited, loud",'fast',5))
say('leader_pits','The leader drives into the pits while you race for the front',(E,"Leader is in the pits! Push now!","urgent, firm, loud",'fast',5))

# ---- Tyres, fuel and the sky
say('tyre_hot','Your tyres are too hot',(E,"Tyre temperatures are high. Manage them.","calm, matter-of-fact",'easy',2),(E,"Tyres are overheating. Stop sliding.","stern, blunt",'easy',3))
say('tyre_warn','A tyre is nearly worn through',(E,"Tyre is critical! It won't last!","urgent, firm, loud",'fast',4),(E,"Look after that tyre.","stern, blunt",'slow',2))
say('tyre_burst','A tyre bursts',(E,"Puncture! Puncture! Hold on!","urgent, firm, loud",'fast',5),(C,"Oh, that's a blowout!","shocked, thrilled",'fast',5))
say('burst_home','A tyre bursts on the last lap',(E,"Puncture! Keep going! Bring it home!","urgent, firm, loud",'fast',5))
say('tyres','The rear tyres are nearly worn out',(E,"Rear tyres are nearly finished.","calm, matter-of-fact",'easy',2))
say('fuel','You are nearly out of fuel',(E,"Fuel is critical.","stern, blunt",'quick',4))
say('rain_soon','Rain will come within a minute',(E,"Rain expected within a minute.","calm, matter-of-fact",'easy',2))
say('rain','It starts to rain',(E,"Rain now. Brake earlier.","brisk, clear",'quick',4),(C,"Here comes the rain! Here comes the fun!","gleeful, loud",'quick',5))
say('rain_over','The rain has stopped',(E,"Rain has stopped. Stay on the dry line.","calm, matter-of-fact",'easy',2))
say('wets','It is time to change to rain tyres',(E,"Pit for rain tyres. We're ready.","brisk, clear",'quick',3))
say('slicks','The track is dry enough for normal tyres',(E,"Track is dry enough. Pit for slicks.","brisk, clear",'quick',3))

# ---- Lap times
say('fastest','You set the fastest lap of the race',(C,"That's the fastest lap!","amazed, loud",'fast',5),(E,"Fastest lap of the race. Very good.","pleased, firm",'quick',4),(E,"Purple. That's the fastest lap.","pleased, firm",'easy',3))
say('fastest_gone','A rival beats your fastest lap of the race',(E,"We've lost the fastest lap.","calm, matter-of-fact",'easy',3),(E,"Your fastest lap is gone. Want it back?","deadpan",'easy',3))
say('best','You beat your own best lap',(E,"Personal best. More of that.","pleased, firm",'easy',3),(E,"Good lap. Your best so far.","pleased, firm",'quick',4))
say('near_best','Within a tenth of your best lap',(E,"One tenth off your best.","calm, matter-of-fact",'quick',3),(E,"Nearly your best. One clean lap will do it.","calm, matter-of-fact",'easy',3))
say('beat_ghost','You beat the lap somebody dared you to beat',(E,"You've beaten their lap! Send it back!","pleased, firm",'quick',5))
say('trial_go','You start a time trial, alone on the track',(E,"Track is clear. Build up to it.","calm, matter-of-fact",'easy',2),(E,"No traffic. Find the limit.","calm, matter-of-fact",'easy',2))
say('foul','You left the track on a timed lap',(E,"Track limits. That lap won't count.","stern, blunt",'easy',2),(E,"Too wide. Lap deleted. Go again.","stern, blunt",'easy',2))
say('quali_go','Qualifying starts',(E,"Warm-up lap first. Then one clean lap.","calm, matter-of-fact",'easy',2),(E,"One good lap. That's all we need.","calm, matter-of-fact",'easy',2))
say('quali_top','You are quickest of all so far in qualifying',(E,"P one! That's top of the times!","pleased, firm",'fast',5),(C,"That's the quickest so far!","excited, loud",'fast',5))
say('quali_through','Qualifying is over and you go on, or start near the front',(E,"Session over. That's a good lap.","pleased, firm",'easy',3),(E,"Good lap. That is enough.","pleased, firm",'easy',2))
say('quali_out','Qualifying is over and it did not go well',(E,"Not enough. We'll fix it in the race.","stern, blunt",'easy',2))

# ---- You and a rival
say('grudge','You ran into a rival',(E,"Careful. They will remember that.","stern, blunt",'easy',3),(E,"You've made an enemy there.","deadpan",'easy',3))
say('calm','A rival you angered has calmed down',(E,"They've calmed down. Keep it that way.","calm, matter-of-fact",'easy',2))
say('payback','A rival you hit earlier is coming for you',(E,"Careful! They want revenge!","urgent, firm, loud",'fast',5),(E,"Here they come! Behind you!","urgent, firm, loud",'fast',5),(C,"Oh, this is personal!","thrilled, shouting",'fast',5))
say('even','The rival had their revenge and it is settled',(E,"Okay. That's settled. Move on.","deadpan",'easy',2),(E,"You had that coming. Carry on.","deadpan",'easy',3))

# ---- Two rivals who have fallen out with each other, and not with you
say('feud_ahead','Two rivals in front of you have fallen out with each other',(E,"Two karts fighting ahead. Wait for the gap.","calm, matter-of-fact",'quick',3),(E,"They're losing time fighting. Close in.","calm, matter-of-fact",'quick',3))
say('feud_behind','Two rivals behind you have fallen out with each other',(E,"They're fighting behind you. Use it. Push.","calm, matter-of-fact",'quick',3))
say('feud_back','One of two rivals who fell out goes for the other, close to you',(E,"Trouble. Stay clear of those two!","urgent, firm, loud",'fast',4),(C,"Oh, that's payback! That's payback!","thrilled, shouting",'fast',5))
say('feud_even','One of two rivals who fell out had their revenge on the other',(E,"They've finished arguing. Back to work.","deadpan",'easy',2))

# ---- When nothing happens: the engineer fills the silence, and the commentator notices you
say('chat','A quiet straight, with nobody around',(E,"Pace is good. Keep it there.","calm, matter-of-fact",'easy',2),(E,"Nothing to report. Enjoy it.","deadpan",'easy',2),(E,"Tyres good. Fuel good. Driver, unclear.","deadpan",'easy',2,{'then':'chat_sandwich'}),
  (E,"No need to reply. I prefer it.","deadpan",'easy',3),(E,"Good rhythm. Same again next lap.","calm, matter-of-fact",'easy',2),(E,"All the numbers look good from here.","calm, matter-of-fact",'easy',2),
  (E,"Head down. Nobody else out here.","calm, matter-of-fact",'easy',2),(E,"Relax your hands. Look further ahead.","calm, matter-of-fact",'slow',2),(E,"Smoother is faster. That's physics.","deadpan",'easy',3),(E,"I've seen your data. We'll talk later.","deadpan",'easy',3))
say('chat_sandwich','A moment after that joke about the driver',(E,"That was a joke. Mostly.","deadpan",'easy',2))
say('crowd','The commentator sees you go past on your own',(C,"Somebody's having a good day out there!","cheerful, loud",'quick',4,{'then':'crowd_you'}),(C,"Look at that! Smooth as butter!","delighted, loud",'quick',4,{'then':'crowd_butter'}),(C,"I've been doing this thirty years, and I still love it!","bursting with joy",'quick',4,{'then':'crowd_years'}))
say('crowd_you','The engineer answers the commentator',(E,"He means you. Ignore him. Focus.","deadpan",'easy',3))
say('crowd_butter','The engineer answers the commentator',(E,"Ignore the butter. Drive.","deadpan",'easy',2))
say('crowd_years','The engineer answers the commentator',(E,"He says that every week.","deadpan",'easy',2))

# ---- The rivals themselves, when they are right next to you. Which driver has which voice is in talk.gd. First what anybody with that voice can say
def rival(event,when,**by):
    for who,lines in by.items(): say(f'{event}_{who}',when,*[(who,t,f+". Shouted over engines",'fast' if who not in('cool','grumbler') else 'quick',4 if who in('granny','cool','grumbler') else 5) for t,f in lines])
rival('r_grid','On the grid, to you in the next place',hothead=[("Stay out of my way!","fierce, grinning")],granny=[("Good luck, dear! You'll need it!","sweet, twinkling")],nonna=[("Did you eat? You look thin!","warm, really concerned")],cool=[("Try not to be in my way.","calm, polite, cold")],scatty=[("Is it today? Oh! It's now!","flustered, cheerful")],grumbler=[("Don't you dare hit me.","weary, as if it always happens")],jolly=[("See you in the first wall!","laughing, really looking forward to it")],show_off=[("Get a good look at my back!","cocky, laughing")])
rival('r_past','They just passed you',hothead=[("Out of my way!","fierce, triumphant"),("Too slow! Too slow!","gleeful, sharp")],granny=[("Excuse me, dear!","polite, gleeful")],cool=[("And that's how it's done.","calm, like a teacher")],scatty=[("Sorry! Coming through!","flustered, apologising")],grumbler=[("Move over, will you?","grumbling, loud"),("About time!","impatient, gruff")],jolly=[("Hello! Goodbye!","laughing, bouncing past")],show_off=[("See you later!","sing-song, laughing"),("Easy! So easy!","crowing, laughing")])
rival('r_passed','You just passed them',hothead=[("Hey! Get back here!","furious"),("Oh, it's on now!","furious, thrilled")],granny=[("Ooh, you little devil!","delighted, scandalised")],cool=[("Enjoy it. It won't last.","calm, certain")],scatty=[("Where did you come from?","startled, high")],grumbler=[("Oh, for goodness' sake.","disgusted, weary"),("Fine. Go on, then.","sulking, loud")],jolly=[("Nice one! I'm coming back!","laughing, delighted")],show_off=[("No way! No way!","voice jumping up, shocked"),("That didn't count!","indignant, voice cracking")])
rival('r_angry','You ran into them and now they are angry',hothead=[("You'll pay for that! You hear me?","furious, over the top")],granny=[("Rude! Very rude!","scandalised, sharp")],cool=[("That was a mistake.","ice cold, quiet threat, still loud")],scatty=[("Ow! What was that for?","shocked, hurt")],grumbler=[("I'll have you for that!","growling")],jolly=[("Oh, we're playing it like that?","laughing, but he means it")],show_off=[("My paint! Look at my paint!","horrified, high")])
rival('r_coming','They come to pay you back',hothead=[("Remember me?","relishing it, loud")],granny=[("Coo-ee! Only me!","sweet, terrifying")],cool=[("I believe it's my turn.","calm, terrifying")],scatty=[("This is for before! I think!","brave, not quite sure")],grumbler=[("Oi! You! Come here!","growling, loud")],jolly=[("Knock, knock!","gleeful, sing-song")],show_off=[("Guess who's back!","sing-song, cocky")])
rival('r_even','They had their revenge',hothead=[("Now we're even!","triumphant, laughing")],granny=[("There. All forgiven!","sweet, satisfied")],cool=[("There. That's settled.","calm, satisfied")],scatty=[("Did I get you? I got you!","surprised, delighted")],grumbler=[("That's better.","gruff, satisfied")],jolly=[("All square! Good fun, that!","laughing, sincere")],show_off=[("And that's how you do it!","crowing")])
rival('r_sorry','They ran into you, and did not mean to',hothead=[("You were in the way!","defensive, loud")],granny=[("Just a little tap!","sweet, giggling")],nonna=[("I tapped you with love!","warm, not one bit sorry")],cool=[("You were on my line.","calm, factual, not sorry")],scatty=[("Sorry! Sorry! Was that you?","mortified, flustered")],grumbler=[("You stopped! You just stopped!","outraged, wrong")],jolly=[("Whoops! I bounced!","laughing, half sorry")],show_off=[("My bad! My bad!","laughing, careless")])
rival('r_reply','Another rival they ran into has just shouted at them. They shout back',hothead=[("Come on, then! Come and get me!","fierce, loving it")],granny=[("Don't be such a baby, dear!","sweet, merciless")],nonna=[("It was a kiss, not a hit!","loud, warm, not sorry")],cool=[("Then leave me some room.","calm, cold")],scatty=[("Was that me? I think that was me!","flustered, honest")],grumbler=[("Stop moaning and drive!","gruff, annoyed")],jolly=[("That's how I say hello!","laughing")],show_off=[("Aww, did that hurt?","mocking, cocky")])
rival('r_won','After the flag, they finished just ahead of you',hothead=[("Better luck next time!","triumphant, out of breath")],granny=[("Nothing personal, dear!","sweet, gloating")],nonna=[("Forty years! I still have it!","proud, laughing, out of breath")],cool=[("Slow in, fast out. Write it down.","calm, like a teacher, a bit pleased")],scatty=[("I beat you? I beat you!","amazed, overjoyed")],grumbler=[("Still got it.","smug, gruff, loud")],jolly=[("I stayed on the track! Did you see?","proud, laughing")],show_off=[("Did you get my good side?","crowing, laughing")])
rival('r_beaten','After the flag, you finished just ahead of them',hothead=[("I want a rematch! Now!","furious, out of breath")],granny=[("Enjoy it, dear. I won't forget.","sweet, quietly threatening")],nonna=[("Very good! Now come and eat!","proud of you, laughing")],cool=[("Clean drive. Annoyingly clean.","dry, honest respect")],scatty=[("You were ahead of me? Since when?","honestly puzzled")],grumbler=[("My kart's broken. That's why.","sulking, loud")],jolly=[("Good race! I nearly had you!","laughing, warm")],show_off=[("My visor was dirty! Doesn't count!","indignant, high")])

# ---- and then what only they would say: the twelve of the campaign. Goes before the lines above
def driver(name,key,who,note,**by):
    for event,(text,feeling) in by.items(): say(f'r_{event}_{key}',f'{dict(past="Just passed you",passed="You just passed them",angry="You ran into them and now they are angry",coming="Comes to pay you back",even="Had their revenge")[event]}. This is {name}: {note}',(who,text,feeling+". Shouted over engines",'fast' if who not in('cool','grumbler') else 'quick',4 if who in('granny','cool','grumbler') else 5))
driver('Dizzy Lindqvist','dizzy','scatty','spins all the time',past=("Am I going the right way?","cheerful, honestly asking"),passed=("Weren't you behind me?","confused"),angry=("I was facing forwards for once!","indignant, hurt"),coming=("It was you! I think it was you!","brave, unsure"),even=("Now we're both dizzy!","delighted"))
driver('Marge Overtaker','marge','granny','the best there is, and keeps a list',past=("Out of the way, dear!","sweet, unstoppable"),passed=("Enjoy it while it lasts, dear.","sweet, certain"),angry=("You're on my list now!","sweet, ice cold"),coming=("Time to cross you off, dear!","sweet, terrifying"),even=("Crossed off. Lovely!","deeply satisfied"))
driver('Slick Ricky','ricky','show_off','loves his paint and his hair',past=("Take a picture! Quick!","crowing"),passed=("You'll miss the best view!","cocky, a bit hurt"),angry=("Nobody scratches the paint!","horrified, voice cracking"),coming=("This is for the paint!","mock heroic"),even=("Your kart looks better now!","laughing"))
driver('Nonna Turbo','nonna','nonna','an old lady who feeds everybody',past=("Too slow! Eat something!","loud, loving"),passed=("Very good! Now give it back!","proud and competitive"),angry=("No dessert for you!","outraged, shaking a finger"),coming=("Nonna is coming for you!","loud, gleeful"),even=("Good! Now we are friends again!","warm, at once"))
driver('No-Brakes Bruno','bruno','jolly','brakes later than is wise',past=("No brakes! No brakes!","whooping, out of control"),passed=("You braked later than me?","amazed, impressed"),angry=("I was braking! I'm always braking!","wounded, loud"),coming=("I'm not braking this time!","gleeful"),even=("That was me not braking!","roaring with laughter"))
driver('Two-Stroke Tina','tina','hothead','deaf from her own engine',past=("Can't hear you! Bye!","shouting much too loud, happy"),passed=("What? What did you say?","shouting much too loud"),angry=("I heard that one!","furious, much too loud"),coming=("Can you hear me now?","fierce joy, much too loud"),even=("Loud and clear? Good!","triumphant, much too loud"))
driver('Wide Load Walt','walt','grumbler','wide, slow and hard to pass',past=("Mind out. Wide load!","gruff, unbothered"),passed=("There was no gap there!","outraged, gruff"),angry=("I'll be even wider next time!","growling"),coming=("Make room. Lots of room!","growling, looking forward to it"),even=("I only leaned on you.","innocent, gruff"))
driver('Professor Annie','annie','cool','precise, never wastes a metre',past=("You turned in too early.","calm, helpful, deadly"),passed=("Hm. That was quite tidy.","surprised, dry"),angry=("That was my corner!","ice cold"),coming=("I'd like my corner back.","polite, terrifying"),even=("Corner returned. Thank you.","calm, satisfied"))
driver('Colin Kerb','colin','jolly','drives over every kerb there is',past=("Love a good kerb!","voice shaking from the bumps, happy"),passed=("Leave me some kerb!","laughing, pleading"),angry=("You put me on the grass!","shocked, as if the grass is lava"),coming=("This'll rattle your teeth!","gleeful"),even=("Still got all your teeth?","laughing, curious"))
driver('Late Lena','lena','scatty','late for everything',past=("Sorry! Running late!","flustered, flying past"),passed=("Wait for me!","out of breath"),angry=("I'll get you back! Later!","furious, already behind"),coming=("Told you I'd get round to it!","proud, out of breath"),even=("Better late than never!","delighted"))
driver('Gravel Gus','gus','jolly','always ends up in the gravel',past=("Look! I'm still on the track!","proud, amazed"),passed=("Save me a spot in the gravel!","laughing"),angry=("My boots are full again!","outraged, laughing"),coming=("Your turn for the gravel!","gleeful"),even=("How's the grass? Nice, isn't it?","warm, honest interest"))
driver('Hana Okabe','hana','cool','waits for you in the slow corners',past=("You left the door open. Thank you.","polite, cool"),passed=("I'll see you at the hairpin.","calm promise"),angry=("I'll be waiting. Somewhere slow.","quiet threat, still loud"),coming=("Here's that slow corner.","calm, pleased"),even=("As I promised.","calm, satisfied"))

ids=[l['id'] for l in L]; assert len(ids)==len(set(ids)),[i for i in ids if ids.count(i)>1]; events={l['event'] for l in L}; assert all(l.get('then',l['event']) in events for l in L)
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../godot/voice/script.json'); json.dump(dict(how="One clip per line, named <id>.ogg, mono. Energy runs from 1 (calm) to 5 (shouting). Replace a file and the game uses it. `then` is the event that answers the line.",who=WHO,lines=L),open(O,'w'),indent=1,ensure_ascii=False); print(len(L),'lines',sum(len(l['text']) for l in L),'letters')
