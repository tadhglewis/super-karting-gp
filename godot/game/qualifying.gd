class_name Qualifying
extends RefCounted
## Who starts where. One part, or three where the slowest drop out after each. Takes a grid as a list, drives for it, and hands the list on in the new order.

var main: Node
var grid: Array = []      ## Everybody, as {who, name, number, livery, style}
var _in: Array = []       ## Who is still driving for it
var _out: Array = []      ## Who isn't any more, best first
var _then: Callable       ## Gets the new order
var _ready_: Callable     ## Called when a part has everyone in place, for whoever wants to change something about them
var _laps := 3
var _long := false
var _part := 0
var _parts := 1

func _init(m: Node) -> void: main = m

## The settings of the race itself have to be on Race already. They come back before `then` is called.
func start(list: Array, parts: int, then: Callable, in_place := Callable()) -> void:
	grid = list.duplicate(); _in = grid.duplicate(); _out = []; _then = then; _ready_ = in_place; _laps = main.race.laps; _long = main.race.long; _parts = parts if list.size() > 3 else 1; _part = 1; _run()

func again() -> void: _run()

## How many go on after this part: about a third drops out each time.
func _stay() -> int:
	var drop := maxi(roundi(grid.size() * 0.3), 1); return maxi(grid.size() - drop * _part, 2) if _part < _parts else _in.size()

func _run() -> void:
	var r: Race = main.race; r.clear(); r.session = _part; r.parts = _parts; r.stay = _stay(); r.laps = 999; r.long = false
	var list := _in.duplicate(); list.shuffle(); list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.who == Racer.ME and b.who != Racer.ME)      # You go first, on a clear track
	main.put(list); main._begin(false); if _ready_.is_valid(): _ready_.call()

func _entry(r: Racer) -> Dictionary: return r.get_meta("entry")

## The page after a part. It is made again every second while others are still driving.
func page() -> void:
	var race: Race = main.race; var menu: Menu = main.menu; var me := race.me; var last := _part == _parts; var safe := me.place <= race.stay; var over := race.phase == Race.OVER; var after := race.after_me(); var open := after > 0 and (last or safe and me.place + after > race.stay)
	var title := ("POLE POSITION!" if me.place == 1 else "P%d ON THE GRID" % me.place) if last else ("THROUGH TO PART %d" % (_part + 1) if safe else "OUT IN PART %d" % _part)
	if open: title = "P%d SO FAR" % me.place
	var says := "" if last else ("The best %d go on." % race.stay if safe else "You start from P%d." % me.place if after == 0 else "You start from P%d or lower." % me.place)
	if me.best_lap == 0.0: says = "You have no lap that counts. " + says
	menu.show_page("result", title, says.strip_edges())
	menu.table(race)
	if not over: menu.words("%d driver%s still on a lap can beat your time." % [after, "" if after == 1 else "s"] if open else "Some are still on a lap.", Hud.YELLOW, 18.0)
	if last or not safe: menu.act("TO THE GRID", _finish, true)
	elif open: menu.act("SEE WHO GOES ON", _settle, true)
	else: menu.act("PART %d" % (_part + 1), _next, true); menu.act("STRAIGHT TO THE GRID", _finish)
	menu.act("MENU", main._out); menu.focus()

func _cut() -> Array:
	var race: Race = main.race
	if race.phase != Race.OVER: race.guess_times(); race.phase = Race.OVER
	return race.order.map(_entry)

## For who doesn't want to wait to hear if it was enough.
func _settle() -> void: _cut(); page()

func _next() -> void:
	var now := _cut(); var stay: int = main.race.stay
	_out = now.slice(stay) + _out; _in = now.slice(0, stay); _part += 1; _run()

## To the race. Parts that were not driven are left as the last one ended, a little shaken up for those you didn't race against.
func _finish() -> void:
	var race: Race = main.race; var now := _cut(); var me := now.find_custom(func(g: Dictionary) -> bool: return g.who == Racer.ME)
	if _part < _parts and me >= race.stay:
		for i in range(1, race.stay): if randf() < 0.35: var a: Dictionary = now[i]; now[i] = now[i - 1]; now[i - 1] = a
	var order := now + _out; race.clear(); race.laps = _laps; race.long = _long; _then.call(order)
