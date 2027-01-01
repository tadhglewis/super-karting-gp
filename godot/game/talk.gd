class_name Talk
extends RefCounted
## Who says what, and when: your engineer on the radio, the commentator on the loudspeakers, and the rivals next to you. The lines are in voice/script.json, and Sound plays the clips.
##
## Only one of them speaks at a time. What is said depends on how much it matters:
## SHOUT   now or never: "On your left!", "Pit, pit, pit!". It cuts off anyone who says something less urgent
## NEWS    the next thing said: the lead, a penalty, the last lap
## INFO    waits for a piece of straight, so that nobody talks while you brake and turn: gaps, warnings, the weather
## CHAT    only on a quiet straight, with nobody near and after some silence: jokes and small talk
## Everything goes stale after a few seconds, and is checked again when its turn comes. What is no longer true is never said.

enum { CHAT, INFO, NEWS, SHOUT }
## Event: [how much it matters, seconds until it is stale, seconds before the same event comes again]. What isn't here is INFO for 5 seconds.
const WHEN := {
	"hello": [NEWS, 3, 0], "grid": [NEWS, 3, 0], "grid_pole": [NEWS, 3, 0], "grid_last": [NEWS, 3, 0], "grid_wet": [NEWS, 3, 0], "grid_long": [NEWS, 3, 0], "grid_city": [NEWS, 3, 0], "grid_night": [NEWS, 3, 0], "trial_go": [NEWS, 4, 0], "quali_go": [NEWS, 4, 0], "lights": [NEWS, 2.2, 0], "go": [SHOUT, 1, 0], "start_good": [INFO, 4, 0], "start_bad": [INFO, 4, 0],
	"left": [SHOUT, 0.5, 14], "right": [SHOUT, 0.5, 14], "three_wide": [SHOUT, 0.5, 40], "clear": [INFO, 1.5, 20], "behind_close": [INFO, 2, 45], "stuck": [INFO, 3, 40], "cracked": [SHOUT, 1.2, 12], "lawn": [INFO, 3, 150], "on_your_own": [INFO, 4, 90], "wrong_way": [SHOUT, 1, 8], "catching": [INFO, 3, 60], "hunted": [INFO, 3, 60],
	"lead": [NEWS, 3, 20], "pass": [NEWS, 2, 8], "pass_inside": [NEWS, 2, 8], "pass_two": [NEWS, 2.5, 20], "pass_again": [NEWS, 2, 25], "lost": [INFO, 3, 18], "lost_lead": [NEWS, 2.5, 20], "lost_many": [INFO, 4, 60],
	"halfway": [INFO, 8, 0], "last_lap": [NEWS, 3, 0], "last_lap_lead": [NEWS, 3, 0], "last_lap_chased": [NEWS, 3, 0], "last_lap_chase": [NEWS, 3, 0], "last_lap_last": [NEWS, 3, 0], "last_corner_lead": [SHOUT, 1, 0], "last_corner_chase": [SHOUT, 1, 0],
	"finish_1": [SHOUT, 4, 0], "finish_1_close": [SHOUT, 4, 0], "finish_1_easy": [SHOUT, 4, 0], "finish_1_back": [SHOUT, 4, 0], "finish_2": [SHOUT, 4, 0], "finish_2_close": [SHOUT, 4, 0], "finish_3": [SHOUT, 4, 0], "finish_mid": [SHOUT, 4, 0], "finish_up": [SHOUT, 4, 0], "finish_last": [SHOUT, 4, 0], "finish_out": [SHOUT, 4, 0], "quali_through": [NEWS, 4, 0], "quali_out": [NEWS, 4, 0],
	"pen_limits": [NEWS, 6, 0], "pen_contact": [NEWS, 6, 0], "pen_safety": [NEWS, 6, 0], "pen_fairing": [NEWS, 8, 0], "pen_orange": [NEWS, 6, 0], "no_stop": [NEWS, 8, 0], "blue": [NEWS, 3, 16], "yellow": [SHOUT, 1.5, 16], "safety": [SHOUT, 4, 0], "safety_wait": [CHAT, 12, 0], "safety_last": [SHOUT, 3, 0], "safety_green": [SHOUT, 1.5, 0],
	"bumped": [NEWS, 1.2, 20], "bumped_again": [NEWS, 1.5, 20], "spin": [SHOUT, 1, 9], "spin_2": [NEWS, 4, 9], "crash": [SHOUT, 1, 14], "crash_big": [SHOUT, 1, 14], "crash_2": [NEWS, 4, 14], "crash_3": [NEWS, 4, 14], "bits": [INFO, 5, 30], "bumper": [NEWS, 5, 30], "rescue": [NEWS, 2.5, 0], "orange": [SHOUT, 4, 0],
	"must_stop": [INFO, 8, 0], "pit_lap": [NEWS, 4, 20], "pit_now": [SHOUT, 1.5, 10], "pit_last": [SHOUT, 1.5, 10], "pit_missed": [NEWS, 4, 0], "pit_in": [NEWS, 3, 0], "pit_in_hurt": [NEWS, 3, 0], "service": [SHOUT, 1, 0], "pit_go": [SHOUT, 1, 0], "pit_perfect": [SHOUT, 1, 0], "pit_out": [NEWS, 2.5, 0], "pit_out_new": [NEWS, 3, 0], "pit_out_wet": [NEWS, 3, 0], "rival_pits": [INFO, 4, 12], "leader_pits": [NEWS, 4, 12],
	"tyre_hot": [INFO, 5, 45], "tyre_warn": [NEWS, 4, 12], "tyre_burst": [SHOUT, 2, 0], "burst_home": [SHOUT, 2, 0], "tyres": [INFO, 10, 0], "fuel": [INFO, 10, 0], "rain_soon": [INFO, 10, 0], "rain": [NEWS, 5, 0], "rain_over": [INFO, 8, 0], "wets": [NEWS, 6, 0], "slicks": [NEWS, 6, 0],
	"fastest": [NEWS, 5, 0], "fastest_gone": [INFO, 6, 60], "best": [INFO, 5, 0], "near_best": [INFO, 5, 0], "beat_ghost": [NEWS, 6, 0], "quali_top": [NEWS, 5, 0],
	"grudge": [NEWS, 4, 20], "calm": [CHAT, 8, 40], "payback": [SHOUT, 1.5, 0], "even": [NEWS, 4, 0], "justice": [NEWS, 6, 0], "chat": [CHAT, 3, 25], "crowd": [CHAT, 3, 110],
	"feud_ahead": [NEWS, 7, 30], "feud_behind": [NEWS, 7, 30], "feud_back": [NEWS, 2, 20], "feud_even": [INFO, 4, 30],
	"r_grid": [NEWS, 2, 0], "r_past": [INFO, 1.2, 12], "r_passed": [INFO, 1.2, 12], "r_angry": [NEWS, 1.5, 8], "r_coming": [NEWS, 1.2, 8], "r_even": [NEWS, 1.5, 0], "r_sorry": [NEWS, 1.2, 12], "r_reply": [NEWS, 1.5, 8], "r_won": [NEWS, 6, 0], "r_beaten": [NEWS, 6, 0],
}
const AIR := 0.35          ## Seconds between two lines, at least
const REST := 1.6          ## and before INFO,
const HUSH := 9.0          ## and before CHAT
const HEAR := 13.0         ## Metres. A rival further off than this isn't heard
const ROW := 26.0          ## but two who shout at each other are heard from further
const SEES := 70.0         ## and the engineer sees them from here
const ANSWER := 0.15       ## Seconds until someone answers
## Who sounds like what. The same driver is always the same person, with a voice that fits how they drive and what they say in the campaign (PEOPLE in Season)
const VOICES := {
	hothead = ["Two-Stroke Tina", "Fiona Flint", "Rosa Delgado", "Tyre Wall Tess"],
	granny = ["Marge Overtaker", "Drift Doris"],
	nonna = ["Nonna Turbo"],
	cool = ["Professor Annie", "Hana Okabe", "Vera Veloce", "Greta Holm", "Bea Bexley", "Slipstream Sue", "Penny Farthing"],
	scatty = ["Dizzy Lindqvist", "Late Lena", "Uma Strand"],
	grumbler = ["Wide Load Walt", "Barry Patch", "Clive Pemberton", "Monty Marbles", "Oily Olaf"],
	jolly = ["No-Brakes Bruno", "Colin Kerb", "Gravel Gus", "Pit Lane Pete"],
	show_off = ["Slick Ricky", "Larry Locke", "Sideways Sid", "Theo Swift", "Kai Kingsley", "Chad Sterling"],
}
static var rehearse := false      ## Lines without a clip count too, as long as they would take to say. For tests: test/talk.gd
var play := func(_line: Dictionary, _from: Racer) -> void: pass      ## Sound puts on the clip
var stop := func() -> void: pass                                     ## and takes it off
var race: Race
var now := 0.0             ## Seconds in which the race wasn't paused
var lines := {}            ## Event to its lines
var _busy := 0.0            ## How much of the last half minute somebody was talking, 0 to 1. After a lot of it, small news needs a longer silence
var saying := {}           ## What is being said, or empty: {key, rank, from, line, then}
var until := 0.0           ## and when it is over
var _queue: Array[Dictionary] = []
var _bag := {}             ## Event to the lines that weren't said yet. Nobody repeats himself before he has said them all
var _last := {}            ## Event to the line said last
var _at := {}              ## Event to when it was said
var _silent := 0.0         ## Since when nobody speaks
# What they remember of this race
var _n := {}               ## Event to how often it happened
var _duels := {}           ## Racer to how often we went past each other
var _near := {}            ## Racer to where it was: metres ahead of me along the track, and since when it is beside me
var _called := {}          ## Racer to when its coming alongside was called out
var _tipped := {}          ## Racers about whom there was a tip
var _won := []             ## When I won a place, and when I lost one: [time, how many]
var _follows: Racer        ## Who is right in front, and how long they have been
var _follow_for := 0.0
var _chaser: Racer
var _chase_for := 0.0
var _gaps := {}            ## The gaps a lap ago: {ahead = [racer, seconds], behind = ...}
var _gap_lap := 0
var _began := 0            ## The place I started from
var _phase := -1
var _started := false      ## Said how the start went
var _to_pits := INF        ## Seconds to the way in, a moment ago
var _want_pit := ""
var _missed_in := 0.0
var _mine := false         ## The fastest lap was mine
var _wrong := 0.0
var _small := randf_range(25.0, 45.0)
var _tick := 0.0

func _init() -> void:
	for l: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://voice/script.json")).lines:
		var there := ResourceLoader.exists("res://voice/%s.ogg" % l.id)
		if not there and not rehearse: continue
		if not lines.has(l.event): lines[l.event] = []
		lines[l.event].append({id = l.id, who = l.who, text = l.text, then = l.get("then", ""), clip = there})

## A new race: nobody remembers the last one, but no joke comes twice because of that.
func begin(r: Race) -> void:
	race = r; quiet(); _at.clear(); _n.clear(); _duels.clear(); _near.clear(); _called.clear(); _tipped.clear(); _won.clear(); _gaps.clear(); _follows = null; _chaser = null; _follow_for = 0.0; _chase_for = 0.0; _gap_lap = 0; _phase = -1; _started = false; _to_pits = INF; _want_pit = ""; _missed_in = 0.0; _mine = false; _wrong = 0.0; _mowing = 0.0; _small = now + randf_range(25.0, 45.0)
	_began = r.me.slot + 1 if r and r.me else 0

func quiet() -> void:
	_queue.clear(); if saying: stop.call()
	saying = {}; until = 0.0; _silent = now

# --- saying something

## The first of these events that has lines, and that wasn't said too short a time ago, waits for its turn. `still` is asked again when it comes. `from` is the rival who says it, and `then` what follows, if `then_still`, said by `by` when it is a rival. `to` is the other bot it is meant for, when it isn't me.
func say(keys: Variant, still := Callable(), from: Racer = null, then: Array = [], then_still := Callable(), by: Racer = null, to: Racer = null) -> bool:
	for key: String in keys if keys is Array else [keys]:
		if not lines.has(key): continue
		var w := _when(key)
		if now - float(_at.get(key, -999.0)) < w[2]: continue
		if _queue.any(func(q: Dictionary) -> bool: return q.key == key): return true
		var it := {key = key, rank = w[0], until = now + w[1], still = still, from = from, then = then, then_still = then_still, by = by, to = to}
		if w[0] == SHOUT: _queue = _queue.filter(func(q: Dictionary) -> bool: return q.rank > INFO)
		var i := 0; while i < _queue.size() and _queue[i].rank >= w[0]: i += 1      # The more it matters the sooner, and else who came first
		_queue.insert(i, it)
		if w[0] == SHOUT and saying and saying.rank < SHOUT: stop.call(); saying = {}; until = now      # Cuts in
		return true
	return false

func _when(key: String) -> Array:
	if WHEN.has(key): return WHEN[key]
	return WHEN.get("r_" + key.get_slice("_", 1), [INFO, 1.2, 12]) if key.begins_with("r_") else [INFO, 5, 0]      # r_past_lena goes by r_past

## A rival shouts at me, if it is a bot and near enough. Then somebody can have a word about that, and has it anyway when the rival keeps quiet.
func shout(r: Racer, what: String, then: Array = [], still := Callable(), near := HEAR) -> void:
	var v := voice_of(r) if r else ""
	var close := func() -> bool: return race.me != null and r in race.racers and r.pit == Racer.TRACK and r.sim.pos.distance_to(race.me.sim.pos) < near
	if v == "" or not close.call() or not say(words(r, what), close, r, then, still): if then: say(then, still)

## What only this driver would say, by any part of their name (r_past_tina), or else anybody with that voice.
static func words(r: Racer, what: String) -> Array: return (Array(r.name.to_lower().split(" ")) + [voice_of(r)]).map(func(part: String) -> String: return what + "_" + part)

static func voice_of(r: Racer) -> String:
	if r.who == Racer.ME or r.who == Racer.REMOTE and not r.bot(): return ""      # A friend can speak for themselves
	for v: String in VOICES: if r.name in VOICES[v]: return v
	return ""

func step(delta: float) -> void:
	now += delta; _busy += ((1.0 if saying else 0.0) - _busy) * minf(delta / 30.0, 1.0)
	if saying and now >= until:
		var was := saying; saying = {}; _silent = now; var then: Array = was.then if was.then else ([was.line.then] if was.line.then else [])
		for key: String in then:      # The answer comes at once, unless something urgent waits
			var by: Racer = was.by if key.begins_with("r_") else null
			if lines.has(key) and not _queue.any(func(q: Dictionary) -> bool: return q.rank == SHOUT): _queue.push_front({key = key, rank = maxi(was.rank, INFO), until = now + 1.5, still = was.then_still if was.then else Callable(), from = by, by = null, to = was.from if by and was.to else null, then = [], then_still = Callable(), answer = true}); break
	if saying: return
	_queue = _queue.filter(func(q: Dictionary) -> bool: return q.until >= now)
	for q: Dictionary in _queue:
		if not _may(q): continue
		_queue.erase(q)
		if q.still.is_valid() and not q.still.call(): return
		_start(q); return

func _may(q: Dictionary) -> bool:
	var since := now - _silent
	if q.has("answer"): return since >= ANSWER
	match q.rank:
		SHOUT: return since >= 0.05
		NEWS: return since >= AIR
		INFO: return since >= (AIR if q.from else REST) + maxf(_busy - 0.2, 0.0) * 20.0 and (q.from != null or _easy() or q.until - now < 0.8)      # Sooner in a corner than never
	return since >= HUSH and _easy() and _alone()

func _start(q: Dictionary) -> void:
	var all: Array = lines[q.key]; var bag: Array = _bag.get(q.key, [])
	if bag.is_empty(): bag = range(all.size()); bag.shuffle(); if all.size() > 1 and bag[-1] == _last.get(q.key, -1): bag.push_front(bag.pop_back())
	var i: int = bag.pop_back(); _bag[q.key] = bag; _last[q.key] = i; _at[q.key] = now
	q.line = all[i]; saying = q; until = now + 60.0; play.call(q.line, q.from)

## Sound says how long the clip is. Without one: about how long it takes to say.
func lasts(secs: float) -> void: until = now + secs
static func guess(text: String) -> float: return text.length() / 15.0 + 0.5

## A straight, and off the brake.
func _easy() -> bool:
	var me := race.me if race else null; if me == null or race.phase != Race.GREEN or me.pit != Racer.TRACK or me.finished: return true
	if me.sim.brake > 0.15: return false
	for k in 5: if absf(race.track.at(race.track.curve, me.s + me.sim.speed() * 0.3 * k)) > 0.022: return false
	return true

func _alone() -> bool:
	var me := race.me; return me != null and not race.racers.any(func(r: Racer) -> bool: return r != me and not r.out and r.pit == Racer.TRACK and r.sim.pos.distance_squared_to(me.sim.pos) < 400.0)

func _count(what: String) -> int: _n[what] = int(_n.get(what, 0)) + 1; return _n[what]

# --- what race control, the menus and the pits tell

## Everything race.gd says to me that somebody has a word about.
func heard(what: String, more: Dictionary) -> void:
	var me := race.me; var n := int(more.get("n", 0)); var r: Racer = null
	for o in race.racers: if more.has("name") and o.name == more.name: r = o
	match what:
		"to_go": say("to_go_%d" % n)
		"last_lap": _last_lap()
		"finish": _flag(int(more.place), int(more.of))
		"timed_out": var good: bool = me.best_lap > 0.0 and (int(more.place) <= race.stay if race.session < race.parts else int(more.place) <= ceili(int(more.of) / 2.0)); say("quali_through" if good else "quali_out")
		"limits": say("limits_%d" % n)
		"penalty": say("pen_" + str(more.why))
		"pit_in": _want_pit = ""; say(["pit_in_hurt", "pit_in"] if me.broken.size() > 1 or me.sim.steering + me.sim.bent_axle + me.sim.engine > 0.5 else "pit_in")
		"pit_step": if more.what == "up" and "tyres" in me.jobs: say("service", func() -> bool: return race.me and race.me.pit == Racer.SERVICE and race.me.steps.any(func(q: Dictionary) -> bool: return q.get("hit", -1) == 0))      # Not before the lift is up: there is nothing to hit until then
		"pit_go": say(["pit_perfect", "pit_go"] if me.fresh.size() > 1 and me.hits() == me.fresh.size() else "pit_go")
		"pit_out": say((["pit_out_wet", "pit_out"] if me.sim.wets else ["pit_out_new", "pit_out"]) if me.fresh.size() == 4 and "tyres" in me.jobs else "pit_out")
		"cut": say("rescue")
		"tyre_burst": say(["burst_home", "tyre_burst"] if race.laps - me.lap < 1 and not race.timed() else "tyre_burst")
		"fastest": _mine = true; say(["quali_top", "fastest"] if race.session else "fastest")
		"spin": say("spin" if _count("spin") == 1 else ["spin_2", "spin"])
		"bumped": _bumped(me.hit_by)
		"grudge": shout(r, "r_angry", ["grudge"])
		"payback": say("payback", Callable(), null, words(r, "r_coming") if r and voice_of(r) else [], Callable(), r)
		"even": shout(r, "r_even", ["even"])
		"feud", "feud_back", "feud_even": _feud(what, r, race.racers.filter(func(o: Racer) -> bool: return o.name == more.with)[0])
		"rival_pits":
			if r and r.place == 1 and me.place <= 4: say(["leader_pits", "rival_pits"])
			elif more.mine or more.why not in ["stop", "swap"]: say("rival_pits")
		_: say(what)

## Somebody ran into me. The second time it is that one again. Else a bot has an excuse, now and then.
func _bumped(r: Racer) -> void:
	if r and _count("by " + r.name) > 1: say(["bumped_again", "bumped"])
	elif r and randf() < 0.5: shout(r, "r_sorry", ["bumped"])
	else: say("bumped")

## Two bots have fallen out: `r` was hit by `o`, and wants it back. They shout at each other, and the engineer tells me what it is good for.
func _feud(what: String, r: Racer, o: Racer) -> void:
	var me := race.me; if me == null or me.finished or me.pit != Racer.TRACK or race.timed(): return
	var far := func(q: Racer) -> float: return q.sim.pos.distance_to(me.sim.pos)
	var mad := func() -> bool: return race.me == me and not me.finished and race.temper.feud() == r and far.call(r) < SEES
	if far.call(r) >= SEES: return
	var loud: bool = far.call(r) < ROW
	match what:
		"feud":
			if loud: say(words(r, "r_angry"), func() -> bool: return far.call(r) < ROW, r, words(o, "r_reply"), func() -> bool: return far.call(o) < ROW, o, o)
			var l := race.track.length; say("feud_ahead" if fposmod(r.s - me.s, l) < l * 0.5 else "feud_behind", mad)
		"feud_back":
			if not loud or not say(words(r, "r_coming"), mad, r, ["feud_back"], mad, null, o): say("feud_back", mad)
		"feud_even":
			if not loud or not say(words(r, "r_even"), func() -> bool: return far.call(r) < ROW, r, ["feud_even"], Callable(), null, o): say("feud_even", func() -> bool: return far.call(r) < SEES)

## I hit something, at this many m/s. `kart` says that it was another kart.
func crashed(hard: float, kart: bool) -> void:
	if hard <= 5.0 or now - float(_at.get("crashed", -99.0)) < 14.0: return
	_at.crashed = now; var n := _count("crash"); say(["crash_big", "crash"] if hard > 9.0 else (["crash"] if n == 1 or kart else (["crash_2", "crash"] if n == 2 else ["crash_3", "crash"])))

func lost_part(front: bool) -> void: say(["bumper", "bits"] if front else "bits")

## My place changed from `was` to `is_`, and stayed like that for a moment.
func moved(was: int, is_: int) -> void:
	var me := race.me; var t := race.time; _won = _won.filter(func(w: Array) -> bool: return t - w[0] < 14.0); _won.append([t, was - is_]); var sum := 0; for w: Array in _won: sum += w[1]
	var true_ := func() -> bool: return race.me == me and me.place == is_ and me.pit == Racer.TRACK and not me.finished
	if is_ < was:
		var r: Racer = race.order[is_] if is_ < race.order.size() else null; var fought := r != null and r.pit == Racer.TRACK and not r.spun and r.sim.pos.distance_to(me.sim.pos) < 30.0
		var again := false
		if fought: _duels[r] = int(_duels.get(r, 0)) + 1; again = _duels[r] > 2
		var what: Array = ["lead"] if is_ == 1 else ["p_%d" % is_]
		if is_ > 1 and sum >= 2 and fought: what = ["pass_two"] + what
		elif is_ > 1 and again: what = ["pass_again"] + what
		elif is_ > 1 and fought and randf() < 0.55: what = (["pass_inside", "pass"] if absf(race.track.at(race.track.curve, me.s - 12.0)) > 0.03 and signf(me.lat - r.lat) == signf(race.track.at(race.track.curve, me.s - 12.0)) else ["pass"]) + what
		if fought and is_ > 1 and randf() < 0.35: shout(r, "r_passed", what, true_)
		else: say(what, true_)
	else:
		var r: Racer = race.order[is_ - 2]; var fought := r.sim.pos.distance_to(me.sim.pos) < 30.0
		if fought: _duels[r] = int(_duels.get(r, 0)) + 1
		var what: Array = ["lost_lead", "lost"] if was == 1 else (["lost_many", "lost"] if sum <= -3 else ["lost"])
		if fought and was > 1 and randf() < 0.6: shout(r, "r_past", what, true_)
		else: say(what, true_)

## On the grid: the one thing that is special about this race, or a rival has a word.
func grid(first: bool) -> void:
	var me := race.me; var beside: Racer = null
	if race.practice: say("hello" if first and lines.has("hello") else "trial_go"); return
	if race.session: say("quali_go"); return
	for r in race.racers: if r.slot == (me.slot ^ 1): beside = r
	var what := []
	if me.sim.wets: what.append("grid_wet")
	if race.long: what.append("grid_long")
	if me.slot == 0: what.append("grid_pole")
	elif me.slot == race.racers.size() - 1 and me.slot > 2: what.append("grid_last")
	if race.hour == 4: what.append("grid_night")
	elif race.hour == 1: what.append("grid_morning")
	if race.track.city: what.append("grid_city")
	if first: say(["hello", "grid"])
	elif beside and randf() < 0.3: shout(beside, "r_grid", ["grid"])
	else: say([what.pick_random(), "grid"] if what and randf() < 0.75 else "grid")

func _last_lap() -> void:
	var me := race.me; var ahead := gap(-1); var behind := gap(1)
	if me.place == 1: say((["last_lap_chased"] if behind < 0.9 else ["last_lap_lead"]) + ["last_lap"])
	elif ahead < 1.2: say(["last_lap_chase", "last_lap"])
	elif behind < 0.5: say(["last_lap_chased", "last_lap"])
	elif me.place == race.racers.size() and me.place > 2: say(["last_lap_last", "last_lap"])
	else: say("last_lap")

func _flag(p: int, of: int) -> void:
	_queue.clear(); var me := race.me; var what := []; var behind := gap(1); var up := _began - p
	if p == 1:
		if behind < 0.5: what.append("finish_1_close")
		elif _began >= 5 and _began >= of - 1: what.append("finish_1_back")
		elif behind > 5.0: what.append("finish_1_easy")
	elif p == 2 and race.order[0] != me and race.order[0].finished and me.time - race.order[0].time < 0.5: what.append("finish_2_close")
	elif p > 3 and p < of and up >= 4: what.append("finish_up")
	what.append("finish_%d" % p if p <= 3 else ("finish_last" if p == of else "finish_mid")); say(what)
	for r in race.racers:      # Who came in just before or after has the last word
		if r != me and voice_of(r) and absi(r.place - me.place) == 1 and r.sim.pos.distance_to(me.sim.pos) < 20.0: shout(r, "r_beaten" if r.place > me.place else "r_won", [], Callable(), 45.0); break

## Seconds to the one before me (-1) or after me (1) in the race. 99 when there is none.
func gap(way: int) -> float:
	var me := race.me; var i := me.place - 1 + way
	if i < 0 or i >= race.order.size() or race.order[i].out or race.order[i].pit != Racer.TRACK: return 99.0
	var o := race.order[i]; return absf(o.done - me.done) / maxf((me if way < 0 else o).sim.speed(), 8.0)

# --- what the engineer sees for himself

## Ten times a second, while I race.
func watch(delta: float) -> void:
	_tick -= delta; if _tick > 0.0 or race == null or race.me == null: return
	_tick += 0.1; var me := race.me
	if race.phase != _phase:
		_phase = race.phase
		if _phase == Race.OVER and me.out and not race.timed(): _queue.clear(); say("finish_out")
		if _phase == Race.LIGHTS and not race.timed(): say("lights")
	if race.phase != Race.GREEN or me.finished: return
	_ways(me)
	if me.pit != Racer.TRACK: _near.clear(); _to_pits = INF; _missed_in = 0.0; return
	_beside(me)
	if race.timed(): return
	_pit_calls(me)
	if race.guide.on:
		if race.time - race.safety_from > 9.0 and not _n.has("waited"): _count("waited"); say("safety_wait", func() -> bool: return race.guide.on)
	else: _company(me); _gap_report(me); _ends(me)
	if not _started and race.time > 7.0:
		_started = true; var up := _began - me.place
		if up >= 2: say("start_good")
		elif up <= -2: say("start_bad")
	if race.laps >= 6 and me.lap == race.laps / 2 + 1 and not _n.has("halfway") and race.laps - me.lap + 1 not in [2, 3, 5, 10]: _count("halfway"); say("halfway")
	if race.fastest and race.fastest != me and _mine: _mine = false; say("fastest_gone")
	elif race.fastest == me: _mine = true
	if now > _small:
		_small = now + randf_range(1.0, 2.0)
		if race.time > 20.0 and race.laps - me.lap >= 1 and not race.guide.on and now - _silent > HUSH and _alone() and _easy() and _need(me) == "" and not me.sim.hot(): _small = now + randf_range(28.0, 50.0); say("crowd" if randf() < 0.35 and me.place <= 3 else "chat")

## Facing the wrong way, or mowing the lawn: three wheels or more in the grass, and for a while. Two are only past a kerb.
var _mowing := 0.0
func _ways(me: Racer) -> void:
	var back := me.pit == Racer.TRACK and me.sim.forward().dot(race.track.heads[me.sim.at]) < -0.4; _wrong = _wrong + 0.1 if back else 0.0
	if _wrong > 1.3: say("wrong_way", func() -> bool: return _wrong > 0.0)
	var off := 0; for g: int in me.sim.ground: off += int(g not in [Track.ASPHALT, Track.KERB, Track.PAVED])
	_mowing = _mowing + 0.1 if off >= 3 and me.sim.speed() > 8.0 and me.pit == Racer.TRACK and not me.spun else 0.0
	if _mowing > 0.35: say("lawn")

## The karts right around me. Only who comes up from behind is called out: the others you see.
func _beside(me: Racer) -> void:
	var l := race.track.length; var left := false; var right := false; var new: Racer = null
	for r in race.racers:
		if r == me: continue
		var d := fposmod(r.s - me.s + l * 0.5, l) - l * 0.5
		if r.out or r.finished or r.pit != Racer.TRACK or r.ghost > 0.0 or absf(d) > 20.0: _near.erase(r); continue
		var x := r.lat - me.lat; var n: Dictionary = _near.get_or_add(r, {behind = -99.0, d = d})
		if d < -1.9: n.behind = race.time
		if absf(d) < 1.7 and absf(x) < 3.2 and absf(x) > 0.9:
			if x > 0.0: left = true
			else: right = true
			if n.d <= -1.7 and race.time - n.behind < 0.5: new = r
		elif d < -3.0 and _called.has(r):
			if race.time - _called[r] < 7.0: say("clear", func() -> bool: return not _near.values().any(func(o: Dictionary) -> bool: return absf(o.d) < 2.5))
			_called.erase(r)
		elif d > 2.5: _called.erase(r)
		n.d = d
	if race.time < 4.0 or race.guide.on or me.sim.speed() < 8.0: return
	if left and right: say("three_wide")
	elif new: if say("left" if new.lat > me.lat else "right", func() -> bool: return new in _near and absf(_near[new].d) < 2.2): _called[new] = race.time

## Somebody has been right in front of me or right behind me for a while.
func _company(me: Racer) -> void:
	var front: Racer = null; var back: Racer = null
	for r: Racer in _near:
		if _near[r].d > 1.0 and _near[r].d < 9.0 and (front == null or _near[r].d < _near[front].d): front = r
		if _near[r].d < -1.0 and _near[r].d > -8.0 and (back == null or _near[r].d > _near[back].d): back = r
	if front and front.place > me.place: front = null      # A lap behind: no fight
	if back and back.place < me.place: back = null
	_follow_for = _follow_for + 0.1 if front and front == _follows else 0.0; _follows = front; _chase_for = _chase_for + 0.1 if back and back == _chaser else 0.0; _chaser = back
	if race.time < 12.0: return
	if _follow_for > 7.0: if say((_tips(front) if front not in _tipped else []) + ["stuck"], func() -> bool: return _follows == front): _tipped[front] = true; _follow_for = -12.0
	if _chase_for > 5.0: if say("behind_close", func() -> bool: return _chaser == back): _chase_for = -15.0

## What the engineer knows about a bot, from what it is really like: see Craft.
static func _tips(r: Racer) -> Array:
	var c: Dictionary = r.craft if r.craft else (Craft.ALL.get(r.name, {}) if r.bot() else {}); var t := []
	if c.is_empty(): return t
	if c.get("calm", 0.5) <= 0.3: t.append("tip_nerves")
	if c.get("late", 0.0) >= 0.010: t.append("tip_late")
	if c.get("tight", 0.0) <= -0.006: t.append("tip_slow")
	if c.get("fast", 0.0) <= -0.006: t.append("tip_fast")
	if c.get("guard", 0.5) >= 0.7: t.append("tip_door")
	if c.get("steady", 0.8) <= 0.15: t.append("tip_wild")
	t.shuffle(); return t

## Once a lap, a third of the way round: how far away the next ones are, or that one of them comes closer.
func _gap_report(me: Racer) -> void:
	if me.lap < 2 or me.lap == _gap_lap or me.lap >= race.laps or race.fastest == null or fposmod(me.s, race.track.length) < race.track.length * 0.33 or fposmod(me.s, race.track.length) > race.track.length * 0.5: return
	_gap_lap = me.lap; var front := gap(-1); var back := gap(1); var was := _gaps; _gaps = {}
	if front < 99.0: _gaps.front = [race.order[me.place - 2], front]
	if back < 99.0: _gaps.back = [race.order[me.place], back]
	var gone := func(way: String, by: float) -> bool: return was.has(way) and _gaps.has(way) and was[way][0] == _gaps[way][0] and was[way][1] - _gaps[way][1] > by
	if gone.call("front", 0.35) and front < 4.0 and front > 0.3: say("catching"); return
	if gone.call("back", 0.35) and back < 3.0 and back > 0.3: say("hunted"); return
	var way := -1 if front < 6.0 and (front <= back * 1.5 or me.lap % 2 == 0) else 1
	if front > 7.0 and back > 5.0: say("on_your_own"); return
	var key := _far(gap(way)); if key: say(("ahead_" if way < 0 else "behind_") + key, func() -> bool: return _far(gap(way)) == key)

static func _far(secs: float) -> String: return "" if secs < 0.35 else "half" if secs < 0.72 else "" if secs < 0.82 else "one" if secs < 1.3 else "" if secs < 1.65 else "two" if secs < 2.35 else "" if secs < 2.65 else "three" if secs < 3.4 else "" if secs < 4.5 else "five" if secs < 5.6 else ""

## The last seconds before the flag.
func _ends(me: Racer) -> void:
	var left := race.laps * race.track.length - me.done; var v := me.sim.speed()
	if me.lap < race.laps or left > v * 6.5 or left < v * 2.0 or _n.has("ends"): return
	if gap(-1) < 0.7: _count("ends"); say("last_corner_chase")
	elif me.place <= 3 and gap(1) < 0.8: _count("ends"); say("last_corner_lead")

## Why I should come in, or nothing. "last" is the last chance to make the stop that I must.
func _need(me: Racer) -> String:
	if race.laps - me.lap < 1: return ""
	if race.long and me.stops == 0 and race.laps - me.lap == 1: return "last"
	if race.long and me.stops == 0 and me.told_stop == me.lap: return "stop"
	if me.orange_lap >= 0 or me.sim.puncture[0] + me.sim.puncture[1] + me.sim.puncture[2] + me.sim.puncture[3] > 0.5: return "broken"
	if me.told_tyres or me.told_fuel: return "worn"
	return "sky" if race._sky_told.has("slicks" if me.sim.wets else "wets") and race._sky_stop(me, 0.2) else ""

## "Pit this lap" some corners before the way in, and "Pit, pit, pit!" right before it. Once a lap each.
func _pit_calls(me: Racer) -> void:
	var l := race.track.length; var left := fposmod(race.pits.from - me.s, l); var was := _to_pits; _to_pits = left
	if _missed_in > 0.0:
		_missed_in -= 0.1
		if _missed_in <= 0.0 and race.pits.gap(me.sim.pos) < 0.5: say("pit_missed")
	if left > was + l * 0.5:      # Just past it
		if _want_pit == "now": _missed_in = 2.0
		_want_pit = ""
	if left > l * 0.3 or _want_pit == "now": return
	var need := _need(me); if need == "": return
	if left < maxf(me.sim.speed() * 3.6, 30.0): _want_pit = "now"; say(["pit_last", "pit_now"] if need == "last" else "pit_now")
	elif _want_pit == "" and left > me.sim.speed() * 7.0:
		_want_pit = "soon"; if not ["wets", "slicks", "must_stop", "orange", "tyres", "fuel"].any(func(k: String) -> bool: return now - float(_at.get(k, -99.0)) < 9.0): say("pit_lap")
