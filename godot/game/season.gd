class_name Season
extends RefCounted
## Several races that belong together: a championship you put together yourself, or the campaign with its three stages. It keeps the points, what the rivals remember of you and what is still
## bent on your kart, and says when there is something to save. It knows nothing of menus. In every list of drivers, "" is me.

signal changed              ## Something in kept() is new
const POINTS := [15, 12, 10, 8, 7, 6, 5, 4, 3, 2, 1]
const FASTEST := 1          ## For the fastest lap of the race
const PARTS := ["bumper", "pod_l", "pod_r", "tail", "steering", "bent_axle", "frame", "engine"]
const UP := 3               ## This place or better in the table moves you up

## The campaign. `on` is what kind of track it wants, `races` are [laps, endurance, weather, time of day]. `level` runs from 0, the easiest rivals there are, to 1, the best.
const STAGES := [
	{name = "CLUB", on = "kart", field = 7, level = 0.2, kits = 1, races = [[3, false], [3, false, Weather.DRY, 1], [5, false, Weather.DRY, 3]], about = "Three short races close to home. Finish in the top three overall to move up."},
	{name = "NATIONAL", on = "kart", field = 9, quali = 1, level = 0.4, kits = 2, races = [[5, false, Weather.DRY, 1], [5, false, Weather.CHANGING], [12, true, Weather.DRY, 2], [5, false, Weather.WET], [8, false, Weather.DRY, 4]], about = "Five races, and a long one with a pit stop. The same rivals, only quicker."},
	{name = "STREET SERIES", on = "street", field = 11, quali = 3, level = 0.8, kits = 2, races = [[5, false, Weather.DRY, 1], [8, false, Weather.DRY, 3], [12, true, Weather.DRY, 4]], about = "City streets with a wall on both sides, and the last race at night. Win this one and you are the champion."},
]

## What you can win. None of it makes the kart quicker. `top`: a place in the top three of that stage, `win`: first in it, `cup`: a championship of your own.
const PRIZES := [
	{kind = "plate", i = 1, name = "white number plates", by = "top", stage = 0}, {kind = "livery", i = 12, name = "midnight and lime paint", by = "win", stage = 0},
	{kind = "helmet", i = 1, name = "a chrome helmet", by = "top", stage = 1}, {kind = "livery", i = 13, name = "candy red and silver paint", by = "win", stage = 1},
	{kind = "plate", i = 2, name = "black number plates", by = "top", stage = 2}, {kind = "livery", i = 14, name = "gold and black paint", by = "win", stage = 2}, {kind = "helmet", i = 2, name = "a gold helmet", by = "win", stage = 2},
	{kind = "plate", i = 3, name = "red number plates", by = "cup", stage = 0},
]

## Who they are, the same people in every season: number, colours, pattern, how much quicker or slower than the level, how hard they defend, how calm they stay, and how they talk.
const PEOPLE := {
	"Dizzy Lindqvist": {number = 22, livery = 6, style = 4, talent = -0.006, guard = 0.3, calm = 0.2, hi = "New here? Follow me. Actually, don't. I spin a lot.", sore = "I was facing the right way until you came along. I'll be looking for you.", even = "There. Now we've both seen the track backwards.", lost = "You were ahead of me? I thought I'd lapped you.", won = "I finished! In front of you! Facing forwards!", sorry = "Was that you I hit? Everything was going round."},
	"Marge Overtaker": {number = 1, livery = 9, style = 0, talent = 0.016, guard = 0.8, calm = 0.9, hi = "I've buried faster drivers than you. In the results, I mean.", sore = "I keep a little list. Congratulations, you're on it.", even = "Crossed you off my list. Lovely.", lost = "Enjoy it. I don't lose twice to the same person.", won = "Nothing personal, dear. You were in the way.", sorry = "Consider that a formal introduction."},
	"Slick Ricky": {number = 69, livery = 5, style = 2, talent = 0.008, guard = 0.5, calm = 0.4, hi = "Take a photo now. Later I'll be too quick for it.", sore = "You scratched the paint. Nobody scratches the paint.", even = "Your kart looks better with that dent. You're welcome.", lost = "I let you by. The light was better behind you.", won = "Did you get my good side? You had a long look at it.", sorry = "My mirrors are for my hair, not for you."},
	"Nonna Turbo": {number = 48, livery = 0, style = 3, talent = 0.012, guard = 0.6, calm = 0.8, hi = "You're too thin to race. Eat something first.", sore = "At my table you'd get no dessert. On the track you get worse.", even = "Good. Now we're friends again. Have a biscuit.", lost = "Very good! Now let an old lady win the next one.", won = "Forty years I've raced here. Forty!", sorry = "I tapped you with love."},
	"Bruno Brakes": {number = 88, livery = 3, style = 1, talent = 0.002, guard = 0.9, calm = 0.6, hi = "I brake late. If you brake early, we'll meet.", sore = "You hit me while I was braking. I'm ALWAYS braking. Watch yourself.", even = "That was me not braking. On purpose.", lost = "I braked for a duck. You didn't even see the duck.", won = "The secret is the middle pedal. There isn't one.", sorry = "I braked. Just not soon enough."},
	"Two-Stroke Tina": {number = 125, livery = 2, style = 0, talent = 0.006, guard = 0.4, calm = 0.3, hi = "Can't hear you! What? Good luck!", sore = "I heard that hit over my own engine. So will you, when I come back.", even = "Loud and clear? Good.", lost = "She was running rich. The engine, not me.", won = "Smell that? That's second place behind me.", sorry = "What? Did I hit something? CAN'T HEAR YOU!"},
	"Wide Load Walt": {number = 40, livery = 8, style = 4, talent = -0.004, guard = 1.0, calm = 0.7, hi = "There's room to pass me. Somewhere. Probably outside the fence.", sore = "You came through where there was no gap. Next time I'll be even wider.", even = "I only leaned on you a little.", lost = "You found a gap? I'll have that fixed.", won = "Nice view of my bumper, was it?", sorry = "I didn't hit you. You were standing where I am."},
	"Apex Annie": {number = 12, livery = 10, style = 2, talent = 0.014, guard = 0.4, calm = 0.9, hi = "You turn in too early. I haven't even seen you drive. Everyone does.", sore = "That was my apex. I'm coming to collect it.", even = "Corner returned to its owner.", lost = "Clean lap, that. Annoyingly clean.", won = "Slow in, fast out. Write it down.", sorry = "You were on my line. The line was here first."},
	"Colin Kerb": {number = 33, livery = 11, style = 3, talent = 0.0, guard = 0.5, calm = 0.5, hi = "Use the kerbs. All of the kerbs. Bits of the grass, too.", sore = "You put me on the grass. I like the kerb, not the grass. I'll remember that.", even = "Did that rattle your teeth? Mine have been loose for years.", lost = "I left some time on the kerbs. And a wheel nut.", won = "It isn't track limits if nobody saw.", sorry = "I bounced. You were where I bounced to."},
	"Late Lena": {number = 59, livery = 7, style = 1, talent = 0.004, guard = 0.3, calm = 0.6, hi = "Sorry, did it start? I've only just got here.", sore = "I'm always late. My revenge will be too. But it's coming.", even = "Told you I'd get round to it.", lost = "I'd have had you with one more lap. It's always one more lap.", won = "On time for once. How does it feel?", sorry = "Sorry! I left that far too late."},
	"Gravel Gus": {number = 77, livery = 1, style = 4, talent = -0.008, guard = 0.6, calm = 0.4, hi = "I know every stone beside this track. Met them all.", sore = "You sent me off, and I've still got half the field in my boots. My turn next.", even = "How's the grass? I left it warm for you.", lost = "Shortest route is through the gravel. Turns out it isn't.", won = "Stayed on the track the whole race. I might frame it.", sorry = "I was off, then I was on, then there was you."},
	"Hairpin Hana": {number = 5, livery = 4, style = 2, talent = 0.010, guard = 0.7, calm = 0.8, hi = "I'll see you at the hairpin. Briefly.", sore = "Every track has a slow corner. That's where I'll be waiting.", even = "Slow corner. As promised.", lost = "Fine. But I was quicker where it's tight.", won = "You left the door open. I even said thank you.", sorry = "The door was open. Well, it is now."},
}

var cup := {}               ## The championship that is on, or empty
var career := {stage = 0, best = 0, won = [], top = [], cups = 0, minds = {}, series = {}}      ## best: the furthest stage that is open
var last_cup := {rounds = 3, laps = 3, kind = 0, cars = 7, level = 0.2, sky = 0, hour = 5, quali = 0}       ## What you picked last time
var on := {}                ## The one of them being raced now
var _opened := []           ## What the campaign had open and won before this race
var _was := {}              ## It as it was before this race, so that counting the same race again changes nothing

## What to save, and that again from a save.
func kept() -> Dictionary: return {cup = cup, career = career, last_cup = last_cup}
func take(it: Dictionary) -> void:
	if it.get("cup") is Dictionary and _fine(it.cup): cup = it.cup
	if it.get("career") is Dictionary: career.merge(it.career, true); if not _fine(career.series): career.series = {}
	if it.get("last_cup") is Dictionary: last_cup.merge(it.last_cup, true)

## A season from an older version, or with a driver who is gone, starts again instead of breaking.
static func _fine(s: Dictionary) -> bool: return s.is_empty() or (s.has_all(["rounds", "field", "results", "minds", "kits", "harm"]) and s.field.all(func(n: String) -> bool: return PEOPLE.has(n)))

func save() -> void: changed.emit()

## Where you are in it, for the list of earlier saves: the one that is on, or "".
func where() -> String:
	for s: Dictionary in [on, career.series, cup]: if s and not over(s): return "%s, race %d of %d" % [str(s.name).capitalize(), round_of(s) + 1, s.rounds.size()]
	return ""

# --- putting one together

static var rains := true          ## Whether it may rain in a season
static func tracks(kind := "") -> Array: return Track.ALL.keys().filter(func(id: String) -> bool: return Track.here(id) and (kind == "" or (id in Track.STREET) == (kind == "street")))
static func open(stage: int) -> bool: return not tracks(STAGES[stage].on).is_empty()

## `list` is the races: [laps, endurance, weather, time of day]. The tracks take turns.
static func make(name: String, list: Array, on_tracks: Array, field: Array, level: float, kits: int, minds := {}, quali := 0) -> Dictionary:
	var rounds := []; for i in list.size(): rounds.append({track = on_tracks[i % on_tracks.size()], laps = list[i][0], long = list[i][1], sky = list[i][2] if list[i].size() > 2 else Weather.DRY, hour = list[i][3] if list[i].size() > 3 else 0, seed = randi() % 100000})
	return {name = name, rounds = rounds, field = field, level = level, levels = Race.LEVELS.size(), kits = kits, quali = quali, start = {}, minds = minds.duplicate(true), harm = {}, dents = [], results = [], said = {}}

func start_cup() -> void:
	var o := last_cup; var list := []
	for i in int(o.rounds): var long: bool = o.kind == 1 or (o.kind == 2 and i % 3 == 2); list.append([maxi(int(o.laps), 5) if long else int(o.laps), long, [Weather.DRY, [Weather.DRY, Weather.CHANGING, Weather.DRY, Weather.WET][i % 4], Weather.WET][clampi(int(o.sky), 0, 2)], int(o.hour) if int(o.hour) < Weather.HOURS.size() else 4 if i == int(o.rounds) - 1 else [1, 0, 3, 2][i % 4]])      # Mixed ends at night
	var names := PEOPLE.keys(); names.shuffle(); cup = make("CHAMPIONSHIP", list, tracks(), names.slice(0, int(o.cars)), float(o.level), 1 + int(o.rounds) / 4, {}, [0, 1, 3][clampi(int(o.quali), 0, 2)]); cup.said = _greeting(cup); save()

## Who has raced you before stays in the field, those you fight with first.
func start_stage(stage: int) -> void:
	var s: Dictionary = STAGES[stage]; var names := PEOPLE.keys(); names.shuffle(); var main_ones := rivals(career.minds); names.sort_custom(func(a: String, b: String) -> bool: return _rank(a, main_ones) < _rank(b, main_ones)); var minds: Dictionary = career.minds.duplicate(true)
	for n: String in minds: minds[n].sore = float(minds[n].sore) * 0.7
	var list: Array = s.races.duplicate(); var where := tracks(s.on); while list.size() < where.size(): list.push_front([5, false])      # Every city gets its race
	if s.on == "street": var size := where.size(); where = range(list.size()).map(func(i: int) -> String: return where[(list.size() - 1 - i) % size])      # The first city is where it ends
	career.stage = stage; career.series = make(s.name, list, where, names.slice(0, s.field), s.level, s.kits, minds, s.get("quali", 0)); career.series.stage = stage; career.series.said = _greeting(career.series); save()

func _rank(n: String, main_ones: Array) -> int: return main_ones.find(n) if n in main_ones else (10 if career.minds.has(n) else 20)

## Which of the six kinds of rivals. A season begun when there were three keeps what they were.
static func how_fast(s: Dictionary) -> int: return roundi(float(s.level) * (int(s.levels) - 1)) if s.has("levels") else [1, 2, 4][clampi(roundi(float(s.level) * 2.0), 0, 2)]
static func round_of(s: Dictionary) -> int: return s.results.size()
static func over(s: Dictionary) -> bool: return round_of(s) >= s.rounds.size()
static func next(s: Dictionary) -> Dictionary: return s.rounds[mini(round_of(s), s.rounds.size() - 1)]

## How many parts of qualifying still come before the next race. Once it is driven its order stays, also for starting the race again or another day.
static func quali_left(s: Dictionary) -> int: return 0 if qualified(s) else int(s.get("quali", 0))
static func qualified(s: Dictionary) -> bool: var q: Dictionary = s.get("start", {}); return not q.is_empty() and int(q.round) == round_of(s) and q.order.size() == s.field.size() + 1
func qualify(s: Dictionary, order: Array) -> void: s.start = {round = round_of(s), order = order}; save()

## The order of the qualifying, if there is one. Without it the first race has you in the middle, with karts to catch and to hold off, and after that the table is turned round: whoever leads it starts last.
static func grid(s: Dictionary) -> Array:
	var list: Array
	if qualified(s): return s.start.order.duplicate()
	if s.results.is_empty(): list = s.field.duplicate(); list.insert(list.size() / 2 + 1 if list.size() > 1 else list.size(), "")
	else: list = table(s).map(func(e: Dictionary) -> String: return e.name); list.reverse()
	return list

## Everybody's colours: their own, unless you drive in them.
static func colours(s: Dictionary, mine: int) -> Dictionary:
	var out := {}; var free := range(12).filter(func(i: int) -> bool: return i != mine and not s.field.any(func(n: String) -> bool: return PEOPLE[n].livery == i))
	for n: String in s.field: out[n] = PEOPLE[n].livery if PEOPLE[n].livery != mine or free.is_empty() else free[0]
	return out

# --- a race of it

## Everybody drives as they do, and what is bent on my kart is still bent. For the qualifying too.
func equip(s: Dictionary, race: Race) -> void:
	for r in race.racers:
		if PEOPLE.has(r.name) and r != race.me: var p: Dictionary = PEOPLE[r.name]; r.talent = p.talent; r.guard = p.guard; r.calm = p.calm
	if not race.damage: return
	var sim := race.me.sim
	for k: String in s.harm: sim.set(k, float(s.harm[k]))
	for d: Array in s.dents: sim.dents.append(Vector4(d[0], d[1], d[2], d[3]))

## Before the lights: everyone on the grid is who they are, and remembers. `s` is the season, and the race has its racers already.
func begin(s: Dictionary, race: Race) -> void:
	equip(s, race); on = s; _was = s.duplicate(true); _opened = [career.best, career.won.duplicate(), career.top.duplicate(), career.cups]
	var angry: Array = s.minds.keys().filter(func(n: String) -> bool: return float(s.minds[n].sore) > 0.1); angry.sort_custom(func(a: String, b: String) -> bool: return s.minds[a].sore > s.minds[b].sore)
	for r in race.racers:
		if r.name in angry and r != race.me: race.temper.remember(r, race.me, minf(s.minds[r.name].sore, 9.0 if angry.find(r.name) < 2 else Temper.SORE - 0.05))      # Two at once is plenty

func racing() -> bool: return not on.is_empty()
func scored() -> bool: return racing() and on.results.size() > _was.results.size()
func leave() -> void: on = {}; _was = {}

## The order they finished in. Who is still out there gets the time they would have needed.
static func finish(race: Race) -> Array[Racer]:
	var list := race.racers.duplicate(); var t := {}
	for r: Racer in list: t[r] = (r.time if r.finished and not r.out else race.time + maxf(race.laps * race.track.length - r.done, 0.0) / 17.0) + r.penalty + (40 if race.long and r.stops == 0 and not r.finished else 0)
	list.sort_custom(func(a: Racer, b: Racer) -> bool: return t[a] < t[b]); return list

## Counts the race. It may be called as often as you like: when you finish, and again when the others are home too. True when something changed.
func score(race: Race) -> bool:
	if not racing(): return false
	var before := JSON.stringify(on); var list := finish(race); var id := func(r: Racer) -> String: return "" if r == race.me else r.name
	var best: Racer = null; for r in list: if r.best_lap > 0.0 and (best == null or r.best_lap < best.best_lap): best = r
	on.results = _was.results.duplicate(true); on.results.append({order = list.map(id), fast = id.call(best) if best else "-"})
	on.minds = _was.minds.duplicate(true); var mine := list.find(race.me); var gap := {}
	for r in list:
		if r == race.me: continue
		var m: Dictionary = on.minds.get_or_add(r.name, {sore = 0.0, heat = 0.0, met = 0, ahead = 0}); var b: Dictionary = race.temper.book.get(r.name, {hurt = 0.0, hits = 0, by = 0, paid = 0}); var close := absi(list.find(r) - mine) == 1
		var sore: float = float(m.sore) * (0.85 if spite(r.name) > 0.6 else 0.6) * (0.25 if b.paid > 0 else 1.0) + minf(b.hurt, 1.2) * (0.25 if b.paid > 0 else 0.8)
		m.sore = snappedf(clampf(sore, 0.0, 1.4) if sore > 0.15 else 0.0, 0.01); m.heat = snappedf(float(m.heat) * 0.8 + minf(b.hits + b.by + b.paid * 2, 6) * 0.5 + (1.0 if close else 0.0), 0.01); m.met = int(m.met) + 1; m.ahead = int(m.ahead) + int(list.find(r) > mine); gap[r.name] = [b, close, list.find(r) > mine]
	on.said = _speaks(on, gap)
	var sim := race.me.sim; on.harm = {}; on.dents = []
	if race.damage:
		for k: String in PARTS: var v := minf(float(sim.get(k)) * 0.85, 0.45); if v > 0.08: on.harm[k] = snappedf(v, 0.01)      # The mechanics do what they can without new parts
		for d in sim.dents: on.dents.append([snappedf(d.x, 0.01), snappedf(d.y, 0.01), snappedf(d.z, 0.001), snappedf(d.w, 0.01)])
	career.best = _opened[0]; career.won = _opened[1].duplicate(); career.top = _opened[2].duplicate(); career.cups = _opened[3]; on.prizes = []; var had := prizes()
	if is_same(on, career.series): _promote()
	elif over(on) and place(on) == 1: career.cups = int(career.cups) + 1
	for i in prizes(): if i not in had: on.prizes.append(i)
	var changed := JSON.stringify(on) != before
	if changed: save()
	return changed

static func spite(name: String) -> float: return fposmod(hash(name) / 1009.0, 1.0)      # As in Temper
static func broken(s: Dictionary) -> bool: return not s.harm.is_empty()
func repair(s: Dictionary) -> void: if s.kits > 0 and broken(s): s.kits -= 1; s.harm = {}; s.dents = []; save()

func _promote() -> void:
	var s: Dictionary = career.series; career.minds.merge(s.minds, true)
	if not over(s): return
	var st := int(s.stage)
	if place(s) <= UP: career.best = maxi(int(career.best), mini(st + 1, STAGES.size() - 1))
	if place(s) <= UP and not _has(career.top, st): career.top.append(st)
	if place(s) == 1 and not _has(career.won, st): career.won.append(st)

static func _has(list: Array, st: int) -> bool: return list.any(func(x: Variant) -> bool: return int(x) == st)

## What has been won so far, as places in PRIZES.
func prizes() -> Array: return range(PRIZES.size()).filter(func(i: int) -> bool: var p: Dictionary = PRIZES[i]; return int(career.cups) > 0 if p.by == "cup" else _has(career.top if p.by == "top" else career.won, p.stage))
## The ones of one kind that you may use, as their numbers there. 0 is always free.
func yours(kind: String) -> Array: return [0] + prizes().map(func(i: int) -> Dictionary: return PRIZES[i]).filter(func(p: Dictionary) -> bool: return p.kind == kind).map(func(p: Dictionary) -> int: return p.i)

# --- what it adds up to

static func points(result: Dictionary, name: String) -> int:
	var i: int = result.order.find(name); return 0 if i < 0 else (POINTS[i] if i < POINTS.size() else 0) + (FASTEST if result.fast == name else 0)

## The table, best first: {name, points, wins, last}. Equal points go to who won more, and then to who was ahead in the last race.
static func table(s: Dictionary) -> Array:
	var out := []
	for n: String in s.field + [""]:
		var e := {name = n, points = 0, wins = 0, last = 0, at = 99}
		for q: Dictionary in s.results: e.last = points(q, n); e.points += e.last; e.wins += int(q.order[0] == n); e.at = q.order.find(n)
		out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.points > b.points if a.points != b.points else (a.wins > b.wins if a.wins != b.wins else a.at < b.at)); return out

static func place(s: Dictionary) -> int: return table(s).find_custom(func(e: Dictionary) -> bool: return e.name == "") + 1

## Can still be passed by nobody, whatever happens in the races that are left.
static func settled(s: Dictionary) -> bool:
	var t := table(s); return over(s) or (t.size() > 1 and t[0].points - t[1].points > (s.rounds.size() - round_of(s)) * (POINTS[0] + FASTEST))

## The two you fight with most, once there was something to fight about.
static func rivals(minds: Dictionary) -> Array:
	var list := minds.keys().filter(func(n: String) -> bool: return float(minds[n].heat) >= 1.5); list.sort_custom(func(a: String, b: String) -> bool: return minds[a].heat > minds[b].heat); return list.slice(0, 2)

static func angry(s: Dictionary) -> Array: return s.field.filter(func(n: String) -> bool: return s.minds.has(n) and float(s.minds[n].sore) >= Temper.SORE)

# --- what they say

func _greeting(s: Dictionary) -> Dictionary:
	var old := angry(s); var mates := rivals(s.minds).filter(func(n: String) -> bool: return n in s.field)
	if old: return {name = old[0], line = PEOPLE[old[0]].sore}
	var n: String = mates[0] if mates else s.field.pick_random(); return {name = n, line = PEOPLE[n].hi}

## One of them has something to say after a race: whoever had the most to do with you.
static func _speaks(s: Dictionary, gap: Dictionary) -> Dictionary:
	var best := ""; var most := 0.0; var what := ""; var mates := rivals(s.minds)
	for n: String in gap:
		var b: Dictionary = gap[n][0]; var v := 0.0; var w := "lost" if gap[n][2] else "won"
		if b.paid > 0: v = 5.0; w = "even"
		elif float(s.minds[n].sore) >= Temper.SORE: v = 4.0 + float(s.minds[n].sore); w = "sore"
		elif b.by > 0 and b.by >= b.hits: v = 2.0; w = "sorry"
		elif gap[n][1]: v = 1.0
		if v > 0.0 and n in mates: v += 0.7
		if v > most: most = v; best = n; what = w
	return {name = best, line = PEOPLE[best][what]} if best else {}
