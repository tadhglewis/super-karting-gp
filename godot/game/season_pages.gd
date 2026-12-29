class_name SeasonPages
extends RefCounted
## The pages of the campaign and the championships, and the way from them into a race and back.

const KINDS := ["Sprints", "Endurance", "Some of both"]
const HOW_MANY := [3, 5, 8, 10]
const LAPS := [3, 5, 8, 10, 12]
const BENT := {bumper = "front bumper", pod_l = "left side pod", pod_r = "right side pod", tail = "rear bumper", steering = "steering", bent_axle = "rear axle", frame = "frame", engine = "engine"}
var main: Node
var menu: Menu:
	get: return main.menu
var all: Season:
	get: return main.season

func _init(m: Node) -> void: main = m

func _me() -> String: return main.my_name() if main.my_name() else "You"
static func _th(n: int) -> String: return "%d%s" % [n, "th" if n % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]
static func _where(r: Dictionary) -> String: return "%s, %d laps%s" % [Track.ALL[r.track], int(r.laps), " with a pit stop" if r.long else ""] + (["", ", in the morning", ", at midday", ", at sunset", ", at night"][clampi(int(r.get("hour", 0)), 0, 4)] + ["", ", and it may rain", ", in the rain"][_sky(r)])
static func _sky(r: Dictionary) -> int: return clampi(int(r.get("sky", 0)), 0, 2) if Season.rains else Weather.DRY

## Where the campaign stands. One that is on goes straight to its table.
func campaign() -> void:
	var c := all.career; if not c.series.is_empty(): table(c.series); return
	menu.show_page("season", "CAMPAIGN", "From club races to the street series, with the same rivals all the way. They remember what you do to them.")
	var top := mini(int(c.best), Season.STAGES.size() - 1); while top > 0 and not Season.open(top): top -= 1
	for i in Season.STAGES.size():
		var s: Dictionary = Season.STAGES[i]; var won: bool = c.won.any(func(x: Variant) -> bool: return int(x) == i)
		if i <= int(c.best) and Season.open(i): var b := menu.row(s.name + ("  ·  WON" if won else ""), func() -> void: all.start_stage(i); table(c.series), i == top); b.set_meta("wide", true); if i == top: menu._focus = b
		if i <= int(c.best) and Season.open(i): menu.words(s.about)
		else: menu.words("%s: %s" % [s.name.capitalize(), "opens with the first street circuit." if not Season.open(i) else "finish the %s in the top three first." % Season.STAGES[i - 1].name.capitalize()], Color(1, 1, 1, 0.5))
	_own(); menu.row("BACK", main.home); menu.focus()

func _own() -> void: menu.row("YOUR OWN CHAMPIONSHIP" if all.cup.is_empty() else "BACK TO YOUR CHAMPIONSHIP", func() -> void: if all.cup.is_empty(): cup() else: table(all.cup)).set_meta("wide", true)

## A championship you put together yourself.
func cup() -> void:
	var o := all.last_cup; var levels: Array = main.LEVELS; var at := Season.tracks().map(func(id: String) -> String: return Track.ALL[id])
	menu.show_page("cup", "CHAMPIONSHIP", "Points after every race, most points wins. " + ("All of it at %s." % at[0] if at.size() == 1 else "The tracks take turns: %s." % ", ".join(at)))
	menu.row("START", func() -> void: all.start_cup(); table(all.cup), true).set_meta("wide", true)
	menu.option("Races", HOW_MANY, maxi(HOW_MANY.find(int(o.rounds)), 0), func(i: int) -> void: o.rounds = HOW_MANY[i]; all.save()); menu.option("Laps", LAPS, maxi(LAPS.find(int(o.laps)), 0), func(i: int) -> void: o.laps = LAPS[i]; all.save())
	menu.option("Kind", KINDS, int(o.kind), func(i: int) -> void: o.kind = i; all.save()); menu.option("Other karts", range(1, Season.PEOPLE.size()), int(o.cars) - 1, func(i: int) -> void: o.cars = i + 1; all.save())
	menu.option("Qualifying", ["Off", "One part", "Three parts"], int(o.quali), func(i: int) -> void: o.quali = i; all.save())
	if Season.rains: menu.option("Weather", ["Dry", "Mixed", "Rain"], int(o.sky), func(i: int) -> void: o.sky = i; all.save())
	menu.option("Time of day", Weather.HOURS + ["Mixed"], int(o.hour), func(i: int) -> void: o.hour = i; all.save())
	menu.option("They are", levels, roundi(float(o.level) * (levels.size() - 1)), func(i: int) -> void: o.level = float(i) / (levels.size() - 1); all.save()); menu.row("BACK", campaign); menu.focus()

## Between the races: what comes next, what is bent, who has something to say, and the table.
func table(s: Dictionary) -> void:
	if Season.over(s): _end(s); return
	var next := Season.next(s); var n := Season.round_of(s) + 1
	menu.show_page("season", s.name, "Race %d of %d: %s." % [n, s.rounds.size(), _where(next)] + (" You start from P%d." % (Season.grid(s).find("") + 1) if Season.qualified(s) else (" Qualifying comes first." if Season.quali_left(s) == 1 else " Qualifying comes first, in three parts." if Season.quali_left(s) else (" The leader starts last." if n > 1 else "")))); menu.row("QUALIFYING" if Season.quali_left(s) else "RACE", func() -> void: _go(s), true).set_meta("wide", true)
	_say(s); var mad := Season.angry(s)
	if mad: menu.words("Still angry with you: %s." % " and ".join(mad))
	if Season.broken(s):
		menu.words("Damage from the last race: %s. Repair it now, or carry it into the next one." % ", ".join(s.harm.keys().map(func(k: String) -> String: return BENT[k])))
		if int(s.kits) > 0: menu.row("REPAIR IT  ·  %d SET%s OF PARTS LEFT" % [int(s.kits), "" if int(s.kits) == 1 else "S"], func() -> void: all.repair(s); table(s)).set_meta("wide", true)
		else: menu.words("You have no parts left. A pit stop in the race fixes it too.")
	if n > 1: _standings(s)
	menu.row("GIVE UP", func() -> void: _sure(s)); if is_same(s, all.career.series): _own()
	menu.row("BACK", main.home if is_same(s, all.career.series) else campaign); menu.focus()

func _say(s: Dictionary) -> void: if s.said.get("name", ""): menu.words("%s: “%s”" % [s.said.name, s.said.line], Hud.YELLOW, 23)

func _standings(s: Dictionary) -> void:
	var t := Season.table(s); var last: Dictionary = s.results[-1] if s.results else {order = [], fast = ""}
	for i in t.size(): var e: Dictionary = t[i]; menu.entry(i + 1, e.name if e.name else _me(), "+%d   %d" % [Season.points(last, e.name), e.points], e.name == "", menu._up or not menu._low)

func _sure(s: Dictionary) -> void:
	menu.show_page("season", "GIVE UP?", "The points of this season are gone. The rivals still remember you." if is_same(s, all.career.series) else "The points of this championship are gone.")
	menu.row("KEEP GOING", func() -> void: table(s), true); menu.row("GIVE UP", func() -> void: _drop(s); campaign()); menu.focus()

func _drop(s: Dictionary) -> void:
	if is_same(s, all.career.series): all.career.series = {}
	else: all.cup = {}
	all.save()

## The season is over.
func _end(s: Dictionary) -> void:
	var p := Season.place(s); var mine := is_same(s, all.career.series); var t := Season.table(s); var st := int(s.get("stage", 0)); var up: bool = mine and p <= Season.UP and st + 1 < Season.STAGES.size()
	var title := "CHAMPION!" if p == 1 else ("YOU MOVE UP" if up else "%s OVERALL" % _th(p).to_upper())
	var sub := "You win it with %d points, %d ahead of %s." % [t[0].points, t[0].points - t[1].points, t[1].name] if p == 1 else "%d points. %s wins with %d." % [t[p - 1].points, t[0].name, t[0].points]
	if mine and p > Season.UP and st + 1 < Season.STAGES.size(): sub += " The top three move up."
	menu.show_page("season", title, sub)
	if up and Season.open(st + 1): menu.row("ON TO THE " + Season.STAGES[st + 1].name, func() -> void: all.start_stage(st + 1); table(all.career.series), true).set_meta("wide", true)
	elif up: menu.words("The %s opens with the first street circuit." % Season.STAGES[st + 1].name.capitalize(), Hud.YELLOW, 24)
	var got: Array = s.get("prizes", []).map(func(i: Variant) -> String: return Season.PRIZES[int(i)].name)
	if got: menu.words("You won %s. Find %s in YOUR KART." % [" and ".join(got), "them" if got.size() > 1 or got[0].ends_with("s") else "it"], Hud.WHITE, 23)
	_say(s); _standings(s); menu.row("DRIVE IT AGAIN" if mine else "NEW CHAMPIONSHIP", func() -> void: if mine: all.start_stage(st); table(all.career.series) else: _drop(s); cup(), not up)
	menu.row("DONE", func() -> void: _drop(s); campaign()); menu.focus()

# --- into a race and back

var _coming := {}
func _go(s: Dictionary) -> void:
	if main.state != "menu": return      # Pressed twice while the track is changing
	if not await main.use_track(Season.next(s).track): menu._sub.text = "%s couldn't be downloaded. Check your connection and try again." % Track.ALL[Season.next(s).track]; return
	_coming = s; race()

## Puts everyone on the grid. Also for starting the same race again.
func race() -> void:
	var s := _coming; var next := Season.next(s); var r: Race = main.race; var o: Dictionary = main.opt; var paint := Season.colours(s, o.livery); main._trial = false; main._by_myself = true; main._beaten = false; if not "quick" in main._debug_word: Engine.max_physics_steps_per_frame = 4
	r.clear(); r.judge = true; r.practice = false; r.long = next.long; r.laps = int(next.laps); r.level = Season.how_fast(s); r.damage = o.damage; r.gears = o.gears == 1
	r.sky = _sky(next); r.seed_ = int(next.get("seed", 1)); r.hour = int(next.get("hour", 0))
	var grid := Season.grid(s).map(func(n: String) -> Dictionary: return {who = Racer.ME, name = _me(), number = o.number, livery = o.livery, style = o.style} if n == "" else {who = Racer.COMPUTER, name = n, number = Season.PEOPLE[n].number, livery = paint[n], style = Season.PEOPLE[n].style, talent = Season.PEOPLE[n].talent})
	if Season.quali_left(s):
		main.quali.start(grid, Season.quali_left(s), func(list: Array) -> void: all.qualify(s, list.map(func(g: Dictionary) -> String: return "" if g.who == Racer.ME else g.name)); race(), func() -> void: all.equip(s, r)); return
	main.put(grid)
	main._begin(false); all.begin(s, r); main.hud.tell("%s, RACE %d OF %d" % [s.name, Season.round_of(s) + 1, s.rounds.size()], "%d laps%s. Go when the red lights go out" % [r.laps, ", and you must stop once" if r.long else ""], 0, 5.5)

## Under the result of a race: what it was worth. The others may still be on their way, and going on counts them as they are.
func after() -> void:
	var s := all.on; var p := Season.place(s); var got := Season.points(s.results[-1], ""); var fast: bool = s.results[-1].fast == ""
	menu.words("%d point%s%s. You are %s overall." % [got, "" if got == 1 else "s", ", one of them for the fastest lap" if fast and got > 1 else "", _th(p)], Hud.YELLOW, 24)
	menu.row("GO ON", func() -> void: main.home(); table(s), true)
