class_name SeasonPages
extends RefCounted
## The pages of the campaign and the championships, and the way from them into a race and back.

const KINDS := ["Sprints", "Endurance", "Some of both"]
const HOW_MANY := [3, 5, 8, 10]
const LAPS := [3, 5, 8, 10, 12]
var main: Node
var menu: Menu:
	get: return main.menu
var all: Season:
	get: return main.season

func _init(m: Node) -> void: main = m

func _me() -> String: return main.my_name() if main.my_name() else "You"
static func _th(n: int) -> String: return "%d%s" % [n, "th" if n % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]
static func _where(r: Dictionary) -> String: return "%d laps%s%s%s" % [int(r.laps), " with a pit stop" if r.long else "", ["", " in the morning", " at midday", " at sunset", " at night"][clampi(int(r.get("hour", 0)), 0, 4)], ["", ", and it may rain", ", in the rain"][_sky(r)]]
static func _sky(r: Dictionary) -> int: return clampi(int(r.get("sky", 0)), 0, 2) if Season.rains else Weather.DRY

# --- the way in

## The button for the campaign on the first page: its name, and where you are.
func tile() -> Array:
	var c := all.career; var s: Dictionary = c.series
	if s: return ["CAMPAIGN", "%s: the final table" % _nice(s) if Season.over(s) else "%s, race %d: %s" % [_nice(s), Season.round_of(s) + 1, Track.ALL[Season.next(s).track]]]
	if Season._has(c.won, Season.STAGES.size() - 1): return ["CAMPAIGN", "You won it. Drive any cup again"]
	return ["CAMPAIGN", "Next: the " + _nice({stage = _last_open()})] if c.top else ["CAMPAIGN", "Three cups to win"]
func own_says() -> String: return "Make your own" if all.cup.is_empty() else ("The final table" if Season.over(all.cup) else "Race %d of %d" % [Season.round_of(all.cup) + 1, all.cup.rounds.size()])
func own() -> void:
	if all.cup.is_empty(): cup()
	else: table(all.cup)

static func _nice(s: Dictionary) -> String: return Season.title(s).capitalize()
func _last_open() -> int: return mini(int(all.career.best), Season.STAGES.size() - 1)

# --- the campaign

## Opens at the cup you are in, or at the furthest one that is open.
func campaign() -> void:
	var s: Dictionary = all.career.series; if s: table(s)
	else: _cup_page(_last_open())

## One page for all of it: the three cups, the races of the one you look at, what comes next, and the points. Every cup looks the same before, between and after its races.
func _cup_page(k: int) -> void:
	var c := all.career; var stage: Dictionary = Season.STAGES[k]; var s: Dictionary = c.series if c.series and int(c.series.stage) == k else {}; var shut := k > _last_open()
	menu.show_page("season", "CAMPAIGN")
	menu.cups(range(Season.STAGES.size()).map(_cup_card), k, _cup_page)
	if s.is_empty(): menu.words(stage.about)
	_rounds(s.rounds if s else Season.races_of(k), s.results if s else [], Callable() if shut else (_go.bind(s) if s else _enter.bind(k)))
	if shut: menu.words("Finish the %s in the top three to open this one." % _nice({stage = k - 1}), Hud.YELLOW, 18.0)
	elif s: _next(s)
	else: _say(Season.hello(k)); menu.act("START THE " + stage.name, func() -> void: _enter(k), true)
	if s and s.results: _standings(s)
	menu.head("WHAT YOU WIN")
	for by: String in ["top", "win"]:
		var got: Array = Season.PRIZES.filter(func(p: Dictionary) -> bool: return p.by == by and p.stage == k).map(func(p: Dictionary) -> String: return p.name)
		if by == "top" and k + 1 < Season.STAGES.size(): got.push_front("a place in the " + _nice({stage = k + 1}))
		menu.goal("TOP 3" if by == "top" else "WIN", _list(got), Season._has(c.top if by == "top" else c.won, k))
	if s and s.results: menu.space(); menu.row("START THIS CUP AGAIN", func() -> void: _sure(k))
	menu.row("BACK", main.home); menu.focus()

func _cup_card(i: int) -> Dictionary:
	var c := all.career; var it := {name = Season.STAGES[i].name, said = "Open", state = "open"}
	if i > _last_open(): it.said = "Locked"; it.state = "locked"
	elif c.series and int(c.series.stage) == i: it.said = "Race %d of %d" % [mini(Season.round_of(c.series) + 1, c.series.rounds.size()), c.series.rounds.size()]; it.state = "on"
	elif Season._has(c.won, i): it.said = "Won"; it.state = "won"
	elif Season._has(c.top, i): it.said = "Top three"; it.state = "top"
	return it

static func _list(them: Array) -> String:
	var t: String = them[0] if them.size() == 1 else ", ".join(them.slice(0, -1)) + " and " + them[-1]; return t.left(1).to_upper() + t.substr(1)

## Starts a cup, and asks first when that throws away points of another one.
func _enter(k: int) -> void:
	if main.state != "menu": return
	var s: Dictionary = all.career.series; if s and s.results: _sure(k); return
	all.start_stage(k); _go(all.career.series)

func _sure(k: int) -> void:
	var s: Dictionary = all.career.series; var same := int(s.stage) == k
	menu.show_page("season", "START AGAIN?" if same else "START THE %s?" % Season.STAGES[k].name, "You are at race %d of %d in the %s. Its points will be gone." % [mini(Season.round_of(s) + 1, s.rounds.size()), s.rounds.size(), _nice(s)])
	menu.row("KEEP MY POINTS", func() -> void: table(s), true); menu.row("START AGAIN" if same else "START THE " + Season.STAGES[k].name, func() -> void: all.start_stage(k); table(all.career.series)); menu.row("BACK", func() -> void: table(s)); menu.focus()

# --- what a cup and a championship share

func _rounds(list: Array, results: Array, start := Callable()) -> void:
	menu.rounds(range(list.size()).map(func(i: int) -> Dictionary: return {track = list[i].track, state = "done" if i < results.size() else ("next" if i == results.size() and start.is_valid() else "later"), said = "You: " + _th(results[i].order.find("") + 1) if i < results.size() else "%d laps%s" % [int(list[i].laps), ", pit stop" if list[i].long else ""]}), start)

## Where you start, and why: it follows from the points or the qualifying, never from luck.
static func _start(s: Dictionary) -> String:
	var at := "You start %s of %d" % [_th(Season.grid(s).find("") + 1), s.field.size() + 1]
	if Season.qualified(s): return at + ", as you qualified."
	if s.results.is_empty(): return at + ", as nobody has points yet."
	return "You lead, so you start last." if Season.place(s) == 1 else at + ". The leader starts last."

## What comes next, and the button for it.
func _next(s: Dictionary) -> void:
	var next := Season.next(s); var n := Season.round_of(s) + 1; var parts := Season.quali_left(s)
	menu.head("NEXT: RACE %d OF %d, %s" % [n, s.rounds.size(), Track.ALL[next.track].to_upper()])
	menu.words("%s. %s" % [_where(next), [_start(s), "Qualifying first.", "", "Qualifying first, in three parts."][parts]]); _say(s.said)
	menu.act("START QUALIFYING" if parts else "START RACE %d" % n, func() -> void: _go(s), true)

func _say(said: Dictionary) -> void: if said.get("name", ""): menu.words("%s: “%s”" % [said.name, said.line], Hud.YELLOW, 17.0)

func _standings(s: Dictionary) -> void:
	var t := Season.table(s); var last: Dictionary = s.results[-1]; var mad := Season.angry(s); menu.head("POINTS", "Last race, total")
	for i in t.size(): var e: Dictionary = t[i]; menu.points(i + 1, e.name if e.name else _me(), "+%d" % Season.points(last, e.name), e.points, e.name in mad, e.name == "")

## A championship you put together yourself.
func cup() -> void:
	var o := all.last_cup; var levels: Array = main.LEVELS; var at := Season.tracks().map(func(id: String) -> String: return Track.ALL[id])
	menu.show_page("cup", "CHAMPIONSHIP", "Points after every race. Whoever has the most at the end wins.")
	menu.act("START", func() -> void: all.start_cup(); _go(all.cup), true)
	var tour := func() -> String: return "%s." % _list(at.slice(0, int(o.rounds))) + ("" if int(o.rounds) <= at.size() else " Then from the start again.")
	var where: Array[Menu.Item] = []
	menu.option("Races", HOW_MANY, maxi(HOW_MANY.find(int(o.rounds)), 0), func(i: int) -> void: o.rounds = HOW_MANY[i]; where[0].text = tour.call(); all.save()); where.append(menu.words(tour.call())); menu.option("Laps", LAPS, maxi(LAPS.find(int(o.laps)), 0), func(i: int) -> void: o.laps = LAPS[i]; all.save())
	menu.option("Kind", KINDS, int(o.kind), func(i: int) -> void: o.kind = i; all.save()); menu.option("Bots", range(1, Season.PEOPLE.size()), int(o.cars) - 1, func(i: int) -> void: o.cars = i + 1; all.save()); menu.option("Bot speed", levels, roundi(float(o.level) * (levels.size() - 1)), func(i: int) -> void: o.level = float(i) / (levels.size() - 1); all.save())
	menu.option("Qualifying", ["Off", "One part", "Three parts"], int(o.quali), func(i: int) -> void: o.quali = i; all.save())
	if Season.rains: menu.option("Weather", ["Dry", "Mixed", "Rain"], int(o.sky), func(i: int) -> void: o.sky = i; all.save())
	menu.option("Time of day", Weather.HOURS + ["Mixed"], int(o.hour), func(i: int) -> void: o.hour = i; all.save())
	menu.row("BACK", main.home); menu.focus()

## Where a season stands, whichever it is.
func table(s: Dictionary) -> void:
	if Season.over(s): _end(s); return
	if s.has("stage"): _cup_page(int(s.stage)); return
	menu.show_page("season", Season.title(s)); _rounds(s.rounds, s.results, _go.bind(s)); _next(s); if s.results: _standings(s)
	menu.space(); menu.row("END THIS CHAMPIONSHIP", _sure_end); menu.row("BACK", main.home); menu.focus()

func _sure_end() -> void:
	menu.show_page("season", "END IT?", "The points of this championship will be gone.")
	menu.row("KEEP GOING", own, true); menu.row("END IT", func() -> void: _drop(all.cup); cup()); menu.row("BACK", own); menu.focus()

func _drop(s: Dictionary) -> void:
	if is_same(s, all.career.series): all.career.series = {}
	else: all.cup = {}
	all.save()

## The last race of it is driven: where you ended, what you won, and the way on.
func _end(s: Dictionary) -> void:
	var p := Season.place(s); var mine := s.has("stage"); var t := Season.table(s); var st := int(s.get("stage", 0)); var more := mine and st + 1 < Season.STAGES.size(); var up := more and p <= Season.UP
	var sub := "You win the %s with %d points, %d ahead of %s." % [_nice(s), t[0].points, t[0].points - t[1].points, t[1].name] if p == 1 else "%s wins the %s with %d points. You have %d." % [t[0].name, _nice(s), t[0].points, t[p - 1].points]
	menu.show_page("season", "CHAMPION!" if p == 1 else "%s OVERALL" % _th(p).to_upper(), sub)
	if up: menu.words("You are in the %s." % _nice({stage = st + 1}), Hud.YELLOW, 20.0)
	elif more: menu.words("The top three get into the %s. Try again." % _nice({stage = st + 1}), Hud.YELLOW, 20.0)
	elif mine and p == 1: menu.words("That was the last cup. You won the campaign!", Hud.YELLOW, 20.0)
	elif mine: menu.words("Win this cup to win the campaign.", Hud.YELLOW, 20.0)
	var got: Array = s.get("prizes", []).map(func(i: Variant) -> String: return Season.PRIZES[int(i)].name)
	if got: menu.goal("NEW", _list(got), false)
	_rounds(s.rounds, s.results); _say(s.said); _standings(s)
	var again := func() -> void:
		if mine: all.start_stage(st); table(all.career.series)
		else: _drop(s); cup()
	if up or (mine and p == 1): menu.act("NEXT: " + Season.STAGES[st + 1].name if up else "DONE", func() -> void: _drop(s); _cup_page(st + 1 if up else st), true); menu.act("DRIVE IT AGAIN", again)
	else: menu.act("TRY AGAIN" if mine else "NEW CHAMPIONSHIP", again, true); menu.act("DONE", func() -> void: _drop(s); (campaign if mine else main.home).call())
	if got: menu.act("YOUR KART", func() -> void: main._garage_page(table.bind(s)))
	menu.focus()

# --- into a race and back

var _coming := {}      ## The season whose race or qualifying is being driven
func leave() -> void: _coming = {}
## Out of a race that isn't finished: back to the page it was started from, and nothing counts.
func out() -> void: var s := _coming; main.home(); if s: table(s)

func _go(s: Dictionary) -> void:
	if main.state != "menu": return      # Pressed twice while the track is changing
	if not await main.use_track(Season.next(s).track): menu._sub.text = "%s couldn't be downloaded. Check your connection and try again." % Track.ALL[Season.next(s).track]; return
	_coming = s; race()

## Puts everyone on the grid. Also for starting the same race again.
func race() -> void:
	var s := _coming; var next := Season.next(s); var r: Race = main.race; var o: Dictionary = main.opt; var paint := Season.colours(s, o.livery); main._trial = false; main._by_myself = true; main._beaten = false; if not "quick" in main._debug_word: Engine.max_physics_steps_per_frame = 4
	r.clear(); r.judge = true; r.practice = false; r.long = next.long; r.laps = int(next.laps); r.level = Season.how_fast(s); r.ease = Season.ease_of(s); r.damage = o.damage; r.gears = o.gears == 1
	r.sky = _sky(next); r.seed_ = int(next.get("seed", 1)); r.hour = int(next.get("hour", 0))
	var grid := Season.grid(s).map(func(n: String) -> Dictionary: return {who = Racer.ME, name = _me(), number = o.number, livery = o.livery, style = o.style} if n == "" else {who = Racer.COMPUTER, name = n, number = Season.PEOPLE[n].number, livery = paint[n], style = Season.PEOPLE[n].style})
	if Season.quali_left(s):
		main.quali.start(grid, Season.quali_left(s), func(list: Array) -> void: all.qualify(s, list.map(func(g: Dictionary) -> String: return "" if g.who == Racer.ME else g.name)); race()); return
	main.put(grid)
	main._begin(false); all.begin(s, r); main.hud.tell("%s, RACE %d OF %d" % [Season.title(s), Season.round_of(s) + 1, s.rounds.size()], "%d laps%s. Go when the red lights go out" % [r.laps, ", and you must stop once" if r.long else ""], 0, 5.5)

## Under the result of a race: what it was worth. The others may still be on their way, and going on counts them as they are.
func after() -> void:
	var s := all.on; var p := Season.place(s); var got := Season.points(s.results[-1], ""); var fast: bool = s.results[-1].fast == ""
	menu.words("%d point%s%s. %s overall." % [got, "" if got == 1 else "s", ", 1 for the fastest lap" if fast and got > 1 else "", _th(p)], Hud.YELLOW, 18.0)
	menu.act("CONTINUE", func() -> void: main.home(); table(s), true)
