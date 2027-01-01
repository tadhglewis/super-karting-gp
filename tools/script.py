"""Writes godot/voice/script.json, the one list of everything that is said in the game. python3 tools/script.py
To change a voice, replace godot/voice/<id>.ogg. Nothing else needs to change: the game finds the clip by its id and reads its length from it. A line without a clip is never said, so a new one can wait here for its recording.
When each event is said, and what it may interrupt, is in godot/game/talk.gd. `then` is the event that answers a line, a moment later. Write a new id for a new text, so that an old clip never says something else than its caption.

How they talk:
- In the heat of it, few words: what it is, then what to do. Said twice when it must not be missed, as on a real race radio: "Pit, pit, pit!"
- Jokes wait for a straight with nobody around, and no line may make fun of somebody who is trying hard without being kind about it.
- The engineer can't hear the driver, and knows it. That is the running joke.
- Everybody only says what somebody in their place can know. The engineer has the timing, the cameras and the radio. The commentator sees the track, talks to the crowd and never to a driver. A rival only knows what just happened between you.
- A rival is the same person here as in PEOPLE in season.gd: what they shout has to fit what they say there.
- Every line has to be true whenever it can be said: in the rain, at night, in a quick race without points.
- Nobody says a name, a he or a she about the player or a rival: no clip could fit them all. Numbers are words."""
import json,os
NEAR='Shouted from a kart next to you, over the engines, from where it is'
WHO={
'engineer':dict(name='Your engineer',heard='On the radio in your helmet, only by you',age='about 35',gender='man',accent='British, plain and natural, the same from the first word to the last',voice='Low, warm, close to the microphone. A friend who has done this for years. Dry sense of humour: the worse it gets, the drier.',
  never='Never a reader, a trailer voice or a cartoon. Never bored: when something goes wrong or right, it is heard at once.'),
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
say('hello','Your very first race, sitting on the grid',(E,"Radio check. You with me?","friendly, relaxed, half a smile",'easy',2,{'then':'hello_yes'}),None)
say('hello_yes','Right after that. The driver can\'t answer',(E,"I'll take that as a yes.","dry, amused, to himself",'easy',2))
say('grid','On the grid, nothing special about today',(E,"Belt tight? Good. Off we go.","brisk, friendly, ticking a list",'easy',2),(E,"Deep breath. You know this one.","calm, sure of you",'slow',2),(E,"Right then. Try to bring it back in one piece.","dry, fond, half a sigh",'easy',2))
say('grid_morning','A race in the morning',(E,"Morning! Let's have some fun.","warm, cheerful",'easy',3,{'id':'hello_b'}))
say('grid_pole','You start first',(E,"Nobody in front of you. Keep it that way.","quiet, pleased, serious underneath",'easy',2),(E,"Front of the grid. Nice view, isn't it?","smug on your behalf",'easy',2))
say('grid_last','You start last',(E,"Starting last. The only way is up.","cheerful against the odds",'easy',2),(E,"Good news. Nobody can hit you from behind.","dry, straight-faced",'easy',2))
say('grid_wet','It rains at the start',(E,"It's wet out there. Be gentle with it.","calm, careful",'easy',2),(E,"Rain tyres on. Smooth hands today.","calm, focused",'easy',2))
say('grid_long','A long race, in which you must stop once',(E,"Long one today. One stop, don't forget.","calm, organised",'easy',2),(E,"Look after the tyres. I'll call you in.","calm, reassuring",'easy',2))
say('grid_city','A street track with walls on both sides',(E,"Walls on both sides. Don't touch them.","plain and serious, a bit dry at the end",'easy',2),(E,"Street track. There's no grass to save you here.","calm warning",'easy',2))
say('grid_night','A race at night',(E,"It's dark. Trust the lights and the line.","low, calm, almost secret",'slow',2),(E,"Night race. I love these.","quiet, honest delight",'easy',3))
say('lights','Everyone is on the grid and the red lights are about to come on',(C,"Everybody's on the grid!","excited, building up",'quick',4),(C,"Here come the lights!","tense and thrilled",'quick',4),(E,"Watch the lights.","calm, focused, almost a whisper",'slow',2),(C,"Hold on to your hats, here we go!","bubbling over, can't wait",'quick',4),(E,"Eyes on the lights. Nothing else.","calm, almost a whisper",'slow',2))
say('go','The red lights go out',(C,"And they're off!","shouting, thrilled, stretches the last word",'fast',5),(C,"Go, go, go!","shouting over the engines",'fast',5),(C,"Lights out!","shouting, explosive",'fast',5),(C,"They're away! Look at them go!","shouting, overjoyed",'fast',5))
say('start_good','A few seconds in, you have won places',(E,"Great start! Great start!","thrilled, pleasantly surprised",'quick',4),(E,"Where did that come from? Brilliant!","laughing, delighted",'quick',4))
say('start_bad','A few seconds in, you have lost places',(E,"Slow away. Doesn't matter. Long way to go.","calm, steadying",'quick',3),(E,"Bit sleepy, that start. We'll fix it.","dry, forgiving",'easy',2))

# ---- Karts around you. Shouts, short and clear
say('left','A kart comes up beside you on your left',(E,"On your left!","sharp, quick, clear",'fast',4),(E,"Kart on the left!","sharp, clear",'fast',4))
say('right','A kart comes up beside you on your right',(E,"On your right!","sharp, quick, clear",'fast',4),(E,"Kart on the right!","sharp, clear",'fast',4))
say('three_wide','There is a kart on both sides of you',(E,"Three wide! Hold your line!","urgent, a bit scared, enjoying it",'fast',5),(C,"They're three wide! Three wide!","disbelief, shouting, voice climbing",'fast',5))
say('clear','That kart dropped back again and you kept your place',(E,"All clear. Nicely held.","breathes out, impressed",'easy',3),(E,"You're clear. Go, go.","quick, relieved",'quick',3),(E,"They've backed off. Good.","relieved, calm",'easy',2))
say('behind_close','A kart has been right behind you for a while',(E,"They're right behind you. Cover the inside.","low, tense",'quick',3),(E,"Somebody's reading your number plate.","dry, a little worried",'easy',2),(E,"Don't look back. Just hit your marks.","calm, firm, steadying",'quick',3))
say('stuck','You have been right behind a kart for a while',(E,"Be patient. They'll make a mistake.","calm, low",'easy',2),(E,"Get a better exit, then go.","calm coaching",'easy',2),(E,"Show them your nose. Make them nervous.","sly, conspiring",'easy',3),(E,"You're quicker than this one. Find a way.","quiet, sure of it",'quick',3))
say('tip_late','The one you are stuck behind brakes late, and comes out of corners slowly',(E,"This one brakes late. Get them on the way out.","sly, sharing a secret",'quick',3))
say('tip_slow','The one you are stuck behind is weak in slow corners',(E,"They're slow in the tight stuff. Go there.","sly, sharing a secret",'quick',3))
say('tip_fast','The one you are stuck behind is weak in fast corners',(E,"They lift in the fast corners. You don't.","sly, sharing a secret",'quick',3))
say('tip_door','The one you are stuck behind always covers the inside',(E,"They always shut the door. Go round the outside.","knowing, quick",'quick',3))
say('tip_nerves','The one you are stuck behind can\'t stand pressure',(E,"Stay on them. This one hates pressure.","gleeful, low",'quick',3))
say('tip_wild','The one you are stuck behind makes a lot of mistakes',(E,"Leave some room. This one's a bit wild.","wary, amused",'easy',3))
say('cracked','A rival under your pressure is about to make a mistake',(E,"They're cracking! Get in there!","excited, loud",'fast',5),(E,"Mistake! Mistake! Go now!","excited, pouncing",'fast',5))
say('lawn','You had a wheel in the grass',(E,"The grass is for picnics.","dry, mild",'easy',2),(E,"That bit's not the track.","dry, helpful",'easy',2),(E,"Mowing the lawn, are we?","amused",'easy',2))
say('wrong_way','You stand or drive the wrong way round',(E,"You're facing the wrong way!","alarmed, half laughing",'fast',4,{'id':'spin_b'}),(E,"Turn round! You're going the wrong way!","alarmed, half laughing",'fast',5),(E,"Other way! Other way!","alarmed, loud",'fast',5))

# ---- How far away the others are. Calm facts, only when there is time for them
W={'half':'half a second','one':'one second','two':'two seconds','three':'three seconds','five':'five seconds'}
for k,w in W.items():
    say(f'ahead_{k}',f'The kart ahead is {w} away',(E,{'half':"Half a second to the one ahead.",'one':"One second to the kart ahead.",'two':"Two seconds to the kart ahead.",'three':"The next one's three seconds up the road.",'five':"Five seconds to the next one. Keep pushing."}[k],"calm, informing" if k!='half' else "focused, a bit excited",'easy',2 if k!='half' else 3))
    if k!='five': say(f'behind_{k}',f'The kart behind is {w} away',(E,{'half':"Half a second behind you. Careful.",'one':"One second behind you.",'two':"Two seconds behind you. You're fine.",'three':"Three seconds behind. Nice and safe."}[k],"calm, informing" if k!='half' else "tense, quiet",'easy',2 if k!='half' else 3))
say('on_your_own','Nobody is near you, ahead or behind',(E,"Nobody near you. Just drive your own race.","calm, easy",'easy',2),(E,"Big gap either side. Find a rhythm.","calm, easy",'easy',2))
say('catching','You come closer to the one ahead every lap',(E,"You're catching them. Keep doing that.","quietly excited",'quick',3),(E,"They can hear you coming now.","low, pleased, a bit wicked",'easy',3))
say('hunted','The one behind comes closer every lap',(E,"They're catching us. Pick it up a bit.","calm, serious",'quick',3),(E,"The one behind has woken up.","dry, wary",'easy',2))

# ---- Places
say('lead','You take the lead',(E,"You're in the lead!","thrilled, loud",'fast',5),(C,"We have a new leader!","excited, loud",'fast',5,{'then':'lead_you'}),(E,"You're leading! You're actually leading!","thrilled, can't quite believe it",'fast',5))
say('lead_you','The engineer, right after the commentator said there is a new leader',(E,"That's you. He means you.","laughing, proud",'quick',4))
for n,w in enumerate("second third fourth fifth sixth seventh eighth ninth tenth eleventh twelfth".split(),2): say(f'p_{n}',f'You move up to {w} place',(E,f"You're up to {w}!" if n<7 else f"That's {w}.","excited, one more to go" if n==2 else "pleased, cheering you on" if n<7 else "pleased, encouraging",'quick',4 if n<7 else 3))
say('pass','You passed a rival',(E,"Lovely move!","delighted, loud",'fast',4),(E,"Yes! Got them!","thrilled, loud",'fast',5),(C,"Oh, what a move!","thrilled, shouting",'fast',5),(E,"Sent it! I love it!","whooping",'fast',5),(E,"Very tidy. Next one.","calm, pleased, businesslike",'quick',3))
say('pass_inside','You passed a rival on the inside of a corner',(C,"Straight down the inside! Brilliant!","shouting, thrilled",'fast',5),(E,"Right down the inside! Perfect!","thrilled, proud",'fast',5))
say('pass_two','You passed two or more in a few seconds',(E,"Two for one! Beautiful!","laughing, thrilled",'fast',5),(C,"They're carving through the field!","amazed, shouting",'fast',5))
say('pass_again','You passed the same rival again, after they passed you back',(E,"Got them back! Now keep them there.","fierce, pleased",'quick',4),(C,"These two again! I love this!","shouting, overjoyed",'fast',5),(E,"You two again? Honestly.","dry, enjoying it",'easy',3))
say('lost','Somebody passed you',(E,"We lost one. Go and get it back.","calm, firm",'quick',3),(E,"Let them go. Now follow them.","calm, cunning",'quick',3),(E,"That's all right. Stay with them.","steadying",'quick',3),(E,"Cheeky. You're not having that, are you?","indignant, egging you on",'quick',4))
say('lost_lead','Somebody took the lead from you',(E,"We've lost the lead. Plenty of time.","tense but calm",'quick',3),(C,"The lead changes hands!","excited, loud",'fast',5))
say('lost_many','You lost three or more places in a short time',(E,"Okay. Forget that. Start again from here.","very calm, kind, firm",'easy',2),(E,"We're going backwards. Settle down.","calm, serious",'quick',3))

# ---- Laps
say('halfway','Half of the race is done',(E,"That's halfway. Good work so far.","calm, warm",'easy',2),(E,"Halfway. Drink some water. Oh. You can't.","starts routine, then realises, dry",'easy',2))
for n,w in((10,'Ten'),(5,'Five'),(3,'Three'),(2,'Two')): say(f'to_go_{n}',f'{w} laps are left',(E,f"{w} laps to go.","calm, informing" if n>3 else "focused, tightening up",'easy' if n>3 else 'quick',2 if n>3 else 3))
say('last_lap','You start the last lap',(C,"This is the last lap!","shouting, close to panic",'fast',5),(E,"Last lap! Give it everything!","urgent, pushing you on",'fast',5),None)
say('last_lap_lead','The last lap, and you lead with some room',(E,"Last lap. Nothing silly. Bring it home.","controlled, holding back excitement",'quick',3),(E,"One more lap. I'm not nervous. You're nervous.","fast, clearly very nervous",'quick',4))
say('last_lap_chased','The last lap, with a kart right behind you',(C,"They're nose to tail! One lap to go!","shouting, voice climbing",'fast',5),(E,"Last lap! They're right behind you!","urgent, heart in his mouth",'fast',5))
say('last_lap_chase','The last lap, with a kart to catch right ahead',(E,"Last lap! Go and get them!","urgent, pushing you on",'fast',5),(E,"One lap. One kart. You can do this.","low, intense, sure",'quick',4))
say('last_lap_last','The last lap, and you are last',(E,"Last lap. Let's enjoy this one.","kind, warm",'easy',3),(E,"Last lap. Finish in style.","dry, warm",'easy',3))
say('last_corner_lead','Seconds from the line, you lead and somebody is close',(E,"Last corner! Hold them! Hold them!","shouting, desperate",'fast',5),(E,"Nearly there! Don't lift!","shouting, desperate",'fast',5))
say('last_corner_chase','Seconds from the line, and you are right behind somebody',(E,"Last corner! Now! Go now!","shouting, desperate",'fast',5),(C,"It's going to the line!","shouting, voice breaking",'fast',5))

# ---- The flag. After it there is time for a longer one
say('finish_1','You win',(C,"They've won it!","shouting for joy, voice cracking",'fast',5,{'then':'after_win'}),(E,"Yes! Get in!","shouting for joy into the radio",'fast',5,{'then':'after_win'}),(E,"You've only gone and won it!","laughing, amazed",'quick',5,{'then':'after_win'}))
say('finish_1_close','You win by less than half a second',(C,"By a whisker! By a whisker!","shouting himself hoarse, beside himself",'fast',5,{'then':'after_close'}),(E,"You did it! Oh, you did it!","shouting, gasping with relief",'fast',5,{'then':'after_close'}))
say('finish_1_easy','You win with a lot of room',(C,"They were in a race of their own!","amazed, loud, full of respect",'quick',4,{'then':'after_easy'}),(E,"Where is everybody? That was perfect!","laughing, delighted",'quick',4,{'then':'after_easy'}))
say('finish_1_back','You win from the back of the grid',(C,"From the back of the grid to the top!","shouting, can't believe it",'fast',5,{'then':'after_back'}))
say('after_win','On the way home after a win',(E,"Wave to the crowd. Go on. You've earned it.","warm, proud, glowing",'easy',3),(E,"I never doubted it. I did doubt it. But still.","happy, rambling, laughing",'easy',3))
say('after_close','On the way home after a very close win',(E,"I need to sit down. I am sitting down.","exhausted, laughing",'easy',3),(E,"Never do that to me again. Actually, do.","breathless, laughing",'easy',3))
say('after_easy','On the way home after an easy win',(E,"I had time for a cup of tea there.","relaxed, smug",'easy',2))
say('after_back','On the way home after a win from the back',(E,"From the back! Who does that? You do that!","giddy, laughing",'quick',5))
say('finish_2','You finish second',(C,"Second place! So close!","breathless, thrilled",'fast',4),(E,"Second! What a drive!","proud, happy",'quick',4,{'then':'after_podium'}))
say('finish_2_close','You finish second, less than half a second behind the winner',(E,"Oh! So close! So, so close!","agonised, proud",'fast',5,{'then':'after_so_close'}),(C,"You couldn't put a hand between them!","shouting, amazed",'fast',5,{'then':'after_so_close'}))
say('finish_3','You finish third',(C,"And that's a podium!","delighted, loud",'fast',4,{'then':'after_podium'}),(E,"Third! I'll take that!","pleased, laughing",'quick',4,{'then':'after_podium'}))
say('after_podium','On the way home after second or third',(E,"Top three. That's cake for the whole crew.","happy, warm",'easy',3),(E,"Good result, good drive. Well done.","warm, sincere",'easy',3))
say('after_so_close','On the way home after losing by very little',(E,"One more lap and you had them.","sighing, warm",'easy',3),(E,"I'm not upset. I'm a bit upset. Great drive.","wry, warm",'easy',3))
say('finish_mid','You finish in the middle',(E,"That's the flag. Good job.","warm, winding down",'easy',2),(C,"Across the line they come!","loud, cheerful",'quick',4,{'then':'after_mid'}))
say('after_mid','On the way home from a place in the middle',(E,"Solid. We can build on that.","warm, practical",'easy',2),(E,"Good honest racing. I'll put the kettle on.","warm, content",'easy',2))
say('finish_out','The race is over before you got home',(E,"They've put the flag out. That's us done.","gentle, tired",'easy',2),(E,"Everyone's gone home. Us too, I think.","dry, kind",'easy',2))
say('finish_up','You finish in the middle, far higher than you started',(E,"That's the flag. You passed half the field!","proud, pleased",'quick',4),(E,"Look where you started. Look where you are.","warm, proud",'easy',3))
say('finish_last','You finish last',(E,"Well, you got your money's worth.","dry, kind, amused",'easy',2),(E,"Next time, mate.","kind, gently cheering you up",'easy',2))

# ---- Race control
say('limits_1','First warning for leaving the track with all four wheels',(E,"That's one warning.","dry, mild",'easy',2),(E,"Careful with the white lines.","friendly, a little warning in it",'easy',2))
say('limits_2','Second warning for track limits',(E,"That's two warnings now.","firmer, a bit annoyed",'quick',3),(E,"Come on, stay on the track!","annoyed, insisting",'quick',4))
say('limits_last','Last warning for track limits',(E,"Last warning. I mean it.","serious, firm",'slow',3),(E,"One more and it's five seconds.","serious, firm",'quick',3))
say('pen_limits','Five seconds for track limits',(E,"Five seconds! For track limits!","exasperated",'quick',4,{'then':'pen_told_you'}))
say('pen_told_you','Right after that',(E,"I did say. Three times.","dry, tired",'easy',2))
say('pen_contact','Five seconds for pushing somebody off',(E,"Five seconds! You hit them!","angry, shocked",'fast',4),(E,"Hey! That was your fault!","angry, loud",'fast',5),(E,"Five seconds for that one. Fair enough, too.","disappointed, honest",'quick',3))
say('pen_safety','Five seconds for running into the safety kart',(E,"You hit the safety kart! The safety kart!","appalled, voice cracking",'fast',5,{'then':'pen_safety_why'}))
say('pen_safety_why','Right after that',(E,"It's bright orange. It has lights on.","despairing, slow",'slow',2))
say('pen_fairing','Five seconds for a front bumper that hangs loose',(E,"Your bumper's hanging off!","alarmed, a little amused",'quick',4))
say('pen_orange','Ten seconds for ignoring the orange flag',(E,"That flag was for us!","exasperated, loud",'fast',5))
say('no_stop','Forty seconds because you never made your pit stop',(E,"Oh no. We never stopped.","realising it with dread",'slow',3))
say('blue','A faster kart wants to come past',(E,"Blue flag. Let them past.","quick, calm",'quick',2),(E,"Faster kart behind you.","calm, informing",'quick',2))
say('yellow','There is a kart stopped or facing the wrong way ahead',(E,"Yellow flag! Slow down!","urgent, loud",'fast',5),(E,"Careful! There's a kart stopped ahead!","alarmed",'fast',5),(E,"Kart stopped! Kart stopped!","alarmed, sharp",'fast',5))
say('justice','A rival pushed you off and gets a penalty',(E,"Ha! Five seconds for them!","gleeful, loud",'fast',4),(E,"They saw it. Five seconds. Justice!","gleeful",'quick',4))
say('safety','Karts are stopped on the track, and the safety kart comes out',(E,"Safety kart! Safety kart! Slow down!","urgent, loud",'fast',4),(C,"And here comes the safety kart!","excited, surprised",'quick',4))
say('safety_wait','You drive in the line behind the safety kart',(E,"Stay in line. Get your breath back.","calm, easy",'easy',2),(E,"Everyone's close now. Be ready.","low, planning something",'easy',3),(E,"Nice and slow. Like driving behind my nan.","dry, relaxed",'easy',2))
say('safety_last','The safety kart switches its lamps off: the race goes on in five seconds',(E,"Its lights are off. Get ready!","tense, building up",'quick',4))
say('safety_green','The safety kart is gone and the race is on again',(E,"Green! Green! Go!","shouting, thrilled",'fast',5),(C,"And we're racing again!","thrilled, loud",'fast',5))

# ---- When it goes wrong
say('bumped','Another kart hits you from behind',(E,"Hey! They just hit you!","outraged",'fast',5),(E,"Oi! Watch it!","outraged, shouting at the other driver",'fast',5))
say('bumped_again','The same rival hits you again',(E,"Them again! The same one!","outraged, pointing",'fast',5),(E,"I'm writing their number down.","icy, dry",'quick',3))
say('spin','You spin',(E,"Whoa, whoa, whoa!","scared, rising",'fast',5),None,(C,"Oh, they've spun it!","shocked, thrilled",'fast',5),(E,"It's gone! Catch it, catch it!","alarmed, leaning into it",'fast',5))
say('spin_2','You spin again in the same race',(E,"Round we go again.","resigned, fond",'easy',2),(E,"Okay. That's two. I'm getting dizzy.","dry, kind",'easy',3),(E,"Gently on the gas. It wants to spin.","calm coaching",'easy',2))
say('crash','You hit a barrier or another kart hard',(E,"Oh! Are you okay?","shocked, really worried",'fast',5,{'then':'crash_okay'}),None,(E,"Ouch! I felt that!","wincing, loud",'fast',5),(E,"Oof! Shake it off. Keep going!","wincing, then pushing",'fast',4))
say('crash_okay','Right after that, and no answer came',(E,"I'll take that as a yes. Carry on.","relieved, dry",'easy',2))
say('crash_big','A very hard crash',(C,"Oh, that's a huge crash!","horrified, loud",'fast',5,{'id':'crash_b','then':'crash_alive'}),(E,"No! No, no, no! Are you all right?","horrified, frightened",'fast',5))
say('crash_alive','The engineer, right after the commentator saw a huge crash',(E,"Talk to me! Anything broken?","scared, urgent",'fast',4))
say('crash_2','Your second hard crash of the race',(E,"The wall won't move. I've checked.","dry, kind",'easy',2),(E,"Another one? Easy, easy!","worried, loud",'quick',4))
say('crash_3','Your third hard crash of the race, or more',(E,"I'll get the big toolbox.","resigned, fond",'easy',2),(E,"We're running out of kart here.","dry, worried",'easy',3),(E,"I've stopped looking. Tell me when it's over.","hiding behind his hands, fond",'easy',3))
say('bits','Some bodywork came off your kart',(E,"Something fell off. Probably not important.","dry, not convinced",'easy',3),(E,"You've dropped a bit. Keep going.","calm, practical",'quick',3))
say('bumper','Your front bumper came off',(E,"There goes the front bumper!","alarmed",'quick',4),(E,"No front bumper now. Turn in gently.","calm, practical",'easy',3))
say('rescue','The marshals have put you back on the track',(E,"You're back on. Go!","relieved, pushing",'quick',3),(E,"Thank the marshals. And go!","brisk, friendly",'quick',3))
say('orange','Your kart is too damaged and must be repaired',(E,"You're damaged! Come in, come in!","worried, urgent",'fast',5),(E,"Something's broken. Pit now.","serious, tense",'quick',4))

# ---- Pits. The call comes three times: why, this lap, and now
say('must_stop','You still have to make a pit stop',(E,"We still need to stop.","reminding, calm",'easy',2),(E,"Don't forget your pit stop!","insisting, a bit worried",'quick',4))
say('pit_lap','A few corners before the way in, and you have a reason to stop',(E,"Pit this lap. Pit this lap.","clear, calm, like a real race radio",'quick',3),(E,"Come in this lap. We're ready.","clear, calm",'quick',3))
say('pit_now','Just before the way in, and you have a reason to stop',(E,"Pit, pit, pit!","urgent, clear, three quick beats",'fast',5),(E,"Pit now! Pit now!","urgent, clear",'fast',5),(E,"In, in, in! Follow the blue signs!","urgent, clear",'fast',5))
say('pit_last','Just before the way in, and it is the last chance for the stop you must make',(E,"Last chance! Pit, pit, pit!","very urgent, close to panic",'fast',5))
say('pit_missed','You drove past the way in, after that call',(E,"No, no! The pits were back there!","despairing, voice jumps",'fast',4,{'then':'pit_missed_ok'}),(E,"You missed it. Okay. Next lap, then.","breathes in, very calm",'easy',2))
say('pit_missed_ok','Right after that',(E,"It's fine. I'm fine. Next lap.","forced calm",'easy',2))
say('pit_in','You drive into the pit lane',(E,"We're ready for you.","focused, calm",'quick',2),(E,"Nice and steady.","calm, guiding",'easy',2),(E,"In you come. Gloves on, everyone!","brisk, turning to shout at the crew",'quick',4))
say('pit_in_hurt','You drive into the pit lane with a badly damaged kart',(E,"Oh dear. What did you do to it?","shocked, fond",'easy',3))
say('service','The mechanics change your tyres and you press a button in time',(E,"Hit the green! Hit the green!","shouting, hurried, working hard",'fast',5))
say('pit_go','Your pit stop is done',(E,"Go, go, go!","shouting, urgent",'fast',5),(E,"All done! Go!","shouting, out of breath",'fast',5))
say('pit_perfect','Every wheel was in the green, as you leave',(E,"Perfect stop! Go, go!","shouting, thrilled",'fast',5),(E,"Every wheel! Did you see that? Go!","shouting, thrilled",'fast',5))
say('pit_out','You leave the pits and steer again',(E,"She's all yours again.","calm, warm",'easy',2))
say('pit_out_new','You leave the pits on new tyres, which are still cold',(E,"New tyres. They're cold, so be gentle.","calm coaching",'easy',2),(E,"Cold tyres. Give them a corner or two.","calm coaching",'easy',2))
say('pit_out_wet','You leave the pits on new rain tyres',(E,"Rain tyres on. Now go and splash them.","relishing it",'easy',3))
say('rival_pits','A damaged rival drives into the pits',(E,"One of them's in the pits.","pleased, bright",'easy',3),(C,"And there's trouble! They're coming in!","excited, loud",'fast',5))
say('leader_pits','The leader drives into the pits while you race for the front',(E,"The leader's pitting! Push, push!","sudden excitement",'fast',5))

# ---- Tyres, fuel and the sky
say('tyre_hot','Your tyres are too hot',(E,"Your tyres are hot. Ease off a bit.","calm, a bit concerned",'easy',2),(E,"Those tyres are cooking. Slide less.","calm, dry",'easy',3))
say('tyre_warn','A tyre is nearly worn through',(E,"That tyre's about to blow!","worried, urgent",'fast',4),(E,"Easy on that tyre.","uneasy, low",'slow',2))
say('tyre_burst','A tyre bursts',(E,"The tyre's gone! Hold on!","shocked, shouting",'fast',5),(C,"Oh, that's a blowout!","shocked, thrilled",'fast',5))
say('burst_home','A tyre bursts on the last lap',(E,"Tyre's gone! Keep going! You're nearly home!","shouting, desperate, willing you on",'fast',5))
say('tyres','The rear tyres are nearly worn out',(E,"Your rear tyres are nearly gone.","concerned, plain",'easy',2))
say('fuel','You are nearly out of fuel',(E,"We're almost out of fuel!","worried, urgent",'quick',4))
say('rain_soon','Rain will come within a minute',(E,"There's rain on the way.","warning, calm",'easy',2))
say('rain','It starts to rain',(E,"Here's the rain. Brake early!","urgent, focused",'quick',4),(C,"Here comes the rain! Here comes the fun!","gleeful, loud",'quick',5))
say('rain_over','The rain has stopped',(E,"It's stopped. Stay on the dry line.","relieved, guiding",'easy',2))
say('wets','It is time to change to rain tyres',(E,"Come in, we've got rain tyres ready.","decided, brisk",'quick',3))
say('slicks','The track is dry enough for normal tyres',(E,"It's dry enough. Come in for slicks.","decided, pleased",'quick',3))

# ---- Lap times
say('fastest','You set the fastest lap of the race',(C,"That's the fastest lap!","amazed, loud",'fast',5),(E,"Fastest lap! Look at you!","proud, delighted",'quick',4),(E,"Nobody's gone quicker than that today.","quiet, impressed",'easy',3))
say('fastest_gone','A rival beats your fastest lap of the race',(E,"Somebody just beat your fastest lap. Rude.","mock offended",'easy',3),(E,"Your fastest lap's gone. Want it back?","teasing, daring you",'easy',3))
say('best','You beat your own best lap',(E,"That's your best lap yet.","pleased, warm",'easy',3),(E,"Oh, that was quick!","pleasantly surprised",'quick',4))
say('near_best','Within a tenth of your best lap',(E,"A tenth off. So close!","sucks air through his teeth",'quick',3),(E,"Nearly. One clean lap and you have it.","encouraging",'easy',3))
say('beat_ghost','You beat the lap somebody dared you to beat',(E,"You beat their lap! Send it back to them!","gleeful, laughing",'quick',5))
say('trial_go','You start a time trial, alone on the track',(E,"Nobody here but us. Take your time.","relaxed, quiet",'easy',2),(E,"All the track you want. Find some speed.","relaxed, warm",'easy',2))
say('foul','You left the track on a timed lap',(E,"That lap won't count.","plain, sorry",'easy',2),(E,"Too wide. Use it to warm up.","calm, practical",'easy',2))
say('quali_go','Qualifying starts',(E,"Warm it up, then give me one clean lap.","calm, focused",'easy',2),(E,"One good lap. That's all we need.","calm, focused",'easy',2))
say('quali_top','You are quickest of all so far in qualifying',(E,"Top of the list! Top of the list!","thrilled",'fast',5),(C,"That's the quickest so far!","excited, loud",'fast',5))
say('quali_through','Qualifying is over and you go on, or start near the front',(E,"Time's up. That's a good one.","pleased, winding down",'easy',3),(E,"That'll do nicely.","smug, warm",'easy',2))
say('quali_out','Qualifying is over and it did not go well',(E,"Time's up. We'll do it in the race.","calm, kind",'easy',2))

# ---- You and a rival
say('grudge','You ran into a rival',(E,"Careful. They'll remember that.","dry, a little worried, half amused",'easy',3),(E,"You've made an enemy there.","dry and amused",'easy',3))
say('calm','A rival you angered has calmed down',(E,"I think they've forgiven you.","relieved, amused",'easy',2))
say('payback','A rival you hit earlier is coming for you',(E,"Watch out! They want you back!","urgent warning, loud",'fast',5),(E,"Here they come! Behind you!","urgent warning, loud",'fast',5),(C,"Oh, this is personal!","thrilled, shouting",'fast',5))
say('even','The rival had their revenge and it is settled',(E,"Right. I'd call that even.","relieved, dry",'easy',2),(E,"Fair enough. You had that coming.","amused, close to laughing",'easy',3))

# ---- Two rivals who have fallen out with each other, and not with you
say('feud_ahead','Two rivals in front of you have fallen out with each other',(E,"Those two are fighting. Wait for your chance.","low, pleased, rubbing his hands",'quick',3),(E,"They've fallen out up there. This could be good.","amused, hopeful",'quick',3))
say('feud_behind','Two rivals behind you have fallen out with each other',(E,"There's a fight behind you. Lovely. Keep going.","amused, pleased with it",'quick',3))
say('feud_back','One of two rivals who fell out goes for the other, close to you',(E,"Here it comes. Stay clear of those two!","quick warning, enjoying it",'fast',4),(C,"Oh, that's payback! That's payback!","thrilled, shouting",'fast',5))
say('feud_even','One of two rivals who fell out had their revenge on the other',(E,"Well, they've settled that. Back to work.","dry, a bit sorry it is over",'easy',2))

# ---- When nothing happens: the engineer fills the silence, and the commentator notices you
say('chat','A quiet straight, with nobody around',(E,"You're driving really well, you know.","quiet, sincere",'easy',2),(E,"It's too quiet. I don't like it.","suspicious, low",'easy',2),(E,"I've got sandwiches here. Just saying.","casual, mouth nearly full",'easy',2,{'then':'chat_sandwich'}),
  (E,"My mum's watching. Do something good.","confiding, half joking",'easy',3),(E,"Nice rhythm, this. Keep it going.","calm, contented",'easy',2),(E,"You can talk back, you know. Oh, wait.","chatty, then realises",'easy',2),
  (E,"Head down. Nobody else out here.","calm, focused",'easy',2),(E,"Shoulders down. Breathe. Lovely.","soothing, calm",'slow',2),(E,"The crew's having a bet on you. No pressure.","mischievous",'easy',3),(E,"Smell that? Two-stroke. Best smell in the world.","breathes in, happy",'easy',3))
say('chat_sandwich','A moment after he said he has sandwiches',(E,"Had. I had sandwiches.","sheepish, chewing",'easy',2))
say('crowd','The commentator sees you go past on your own',(C,"Somebody's having a good day out there!","cheerful, loud",'quick',4,{'then':'crowd_you'}),(C,"Look at that! Smooth as butter!","delighted, loud",'quick',4,{'then':'crowd_butter'}),(C,"I've been doing this thirty years, and I still love it!","bursting with joy",'quick',4,{'then':'crowd_years'}))
say('crowd_you','The engineer answers the commentator',(E,"Is he talking about you? I think it's you.","whispering, pleased",'easy',3))
say('crowd_butter','The engineer answers the commentator',(E,"Butter. Now I'm hungry again.","dry, distracted",'easy',2))
say('crowd_years','The engineer answers the commentator',(E,"He says that every week.","dry, fond",'easy',2))

# ---- The rivals themselves, when they are right next to you. Which driver has which voice is in talk.gd. First what anybody with that voice can say
def rival(event,when,**by):
    for who,lines in by.items(): say(f'{event}_{who}',when,*[(who,t,f+". Shouted over engines",'fast' if who not in('cool','grumbler') else 'quick',4 if who in('granny','cool','grumbler') else 5) for t,f in lines])
rival('r_grid','On the grid, to you in the next place',hothead=[("Stay out of my way!","fierce, grinning")],granny=[("Good luck, dear! You'll need it!","sweet, twinkling")],nonna=[("Did you eat? You look thin!","warm, really concerned")],cool=[("Try not to be in my way.","calm, polite, cold")],scatty=[("Is it today? Oh! It's now!","flustered, cheerful")],grumbler=[("Don't you dare hit me.","weary, as if it always happens")],jolly=[("See you in the first wall!","laughing, really looking forward to it")],show_off=[("Get a good look at my back!","cocky, laughing")])
rival('r_past','They just passed you',hothead=[("Out of my way!","fierce, triumphant"),("Too slow! Too slow!","gleeful, sharp")],granny=[("Excuse me, dear!","polite, gleeful")],cool=[("And that's how it's done.","calm, like a teacher")],scatty=[("Sorry! Coming through!","flustered, apologising")],grumbler=[("Move over, will you?","grumbling, loud"),("About time!","impatient, gruff")],jolly=[("Hello! Goodbye!","laughing, bouncing past")],show_off=[("See you later!","sing-song, laughing"),("Easy! So easy!","crowing, laughing")])
rival('r_passed','You just passed them',hothead=[("Hey! Get back here!","furious"),("Oh, it's on now!","furious, thrilled")],granny=[("Ooh, you little devil!","delighted, scandalised")],cool=[("Enjoy it. It won't last.","calm, certain")],scatty=[("Where did you come from?","startled, high")],grumbler=[("Oh, for goodness' sake.","disgusted, weary"),("Fine. Go on, then.","sulking, loud")],jolly=[("Nice one! I'm coming back!","laughing, delighted")],show_off=[("No way! No way!","voice jumping up, shocked"),("That didn't count!","indignant, voice cracking")])
rival('r_angry','You ran into them and now they are angry',hothead=[("You'll pay for that! You hear me?","furious, over the top")],granny=[("Rude! Very rude!","scandalised, sharp")],cool=[("That was a mistake.","ice cold, quiet threat, still loud")],scatty=[("Ow! What was that for?","shocked, hurt")],grumbler=[("I'll have you for that!","growling")],jolly=[("Oh, we're playing it like that?","laughing, but he means it")],show_off=[("My paint! Look at my paint!","horrified, high")])
rival('r_coming','They come to pay you back',hothead=[("Remember me?","relishing it, loud")],granny=[("Coo-ee! Only me!","sweet, terrifying")],cool=[("I believe it's my turn.","calm, terrifying")],scatty=[("This is for before! I think!","brave, not quite sure")],grumbler=[("Oi! You! Come here!","growling, loud")],jolly=[("Knock, knock!","gleeful, sing-song")],show_off=[("Guess who's back!","sing-song, cocky")])
rival('r_even','They had their revenge',hothead=[("Now we're even!","triumphant, laughing")],granny=[("There. All forgiven!","sweet, satisfied")],cool=[("There. That's settled.","calm, satisfied")],scatty=[("Did I get you? I got you!","surprised, delighted")],grumbler=[("That's better.","deeply satisfied")],jolly=[("All square! Good fun, that!","laughing, sincere")],show_off=[("And that's how you do it!","crowing")])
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
driver('Wide Load Walt','walt','grumbler','wide, slow and hard to pass',past=("Mind out. Wide load!","gruff, unbothered"),passed=("There was no gap there!","outraged, gruff"),angry=("I'll be even wider next time!","growling"),coming=("Make room. Lots of room!","low, looking forward to it"),even=("I only leaned on you.","innocent, gruff"))
driver('Professor Annie','annie','cool','precise, never wastes a metre',past=("You turned in too early.","calm, helpful, deadly"),passed=("Hm. That was quite tidy.","surprised, dry"),angry=("That was my corner!","ice cold"),coming=("I'd like my corner back.","polite, terrifying"),even=("Corner returned. Thank you.","calm, satisfied"))
driver('Colin Kerb','colin','jolly','drives over every kerb there is',past=("Love a good kerb!","voice shaking from the bumps, happy"),passed=("Leave me some kerb!","laughing, pleading"),angry=("You put me on the grass!","shocked, as if the grass is lava"),coming=("This'll rattle your teeth!","gleeful"),even=("Still got all your teeth?","laughing, curious"))
driver('Late Lena','lena','scatty','late for everything',past=("Sorry! Running late!","flustered, flying past"),passed=("Wait for me!","out of breath"),angry=("I'll get you back! Later!","furious, already behind"),coming=("Told you I'd get round to it!","proud, out of breath"),even=("Better late than never!","delighted"))
driver('Gravel Gus','gus','jolly','always ends up in the gravel',past=("Look! I'm still on the track!","proud, amazed"),passed=("Save me a spot in the gravel!","laughing"),angry=("My boots are full again!","outraged, laughing"),coming=("Your turn for the gravel!","gleeful"),even=("How's the grass? Nice, isn't it?","warm, honest interest"))
driver('Hana Okabe','hana','cool','waits for you in the slow corners',past=("You left the door open. Thank you.","polite, cool"),passed=("I'll see you at the hairpin.","calm promise"),angry=("I'll be waiting. Somewhere slow.","quiet threat, still loud"),coming=("Here's that slow corner.","calm, pleased"),even=("As I promised.","calm, satisfied"))

ids=[l['id'] for l in L]; assert len(ids)==len(set(ids)),[i for i in ids if ids.count(i)>1]; events={l['event'] for l in L}; assert all(l.get('then',l['event']) in events for l in L)
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../godot/voice/script.json'); json.dump(dict(how="One clip per line, named <id>.ogg, mono. Energy runs from 1 (calm) to 5 (shouting). Replace a file and the game uses it. `then` is the event that answers the line.",who=WHO,lines=L),open(O,'w'),indent=1,ensure_ascii=False); print(len(L),'lines',sum(len(l['text']) for l in L),'letters')
