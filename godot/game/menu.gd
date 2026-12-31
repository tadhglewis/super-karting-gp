class_name Menu
extends Control
## The menus, over the live picture. Everything is drawn here and every finger, mouse, key and controller comes in here, so they all behave the same:
## a finger that moves scrolls and never presses anything, only a mouse makes things light up under it, and only keys and controllers have a yellow ring.
## A page has a head (back and the title), a list that scrolls, and a dock: the buttons that must always be in reach, at the lower right, or at the bottom of an upright phone.
## Sizes are in points, times _u.

signal picked(what: String, value: Variant)
enum { KEYS, MOUSE, FINGER }
const WIDE := {home = 470.0, race = 500.0, cup = 500.0, settings = 500.0, room = 430.0, garage = 400.0, result = 580.0, help = 560.0, speed = 560.0, season = 540.0, trial = 440.0, pause = 320.0}      ## The most a page is wide, and otherwise 400
const ABOVE := {garage = 0.45, room = 0.40}      ## On an upright screen the karts are above the list on these, so that you see what you change and who is there
const GAP := 6.0
const PAD := 14.0
const SLOP := 9.0          ## How far a finger moves before it is no longer a tap
const HOLD := 0.42         ## Seconds until a held arrow goes on by itself
const CARD := Vector2(116, 92)
const FILL := Color(1, 1, 1, 0.085)
const GROUND := Color(0.02, 0.022, 0.026)
const ANGRY := Color(1.0, 0.42, 0.34)

## Something on a page.
class Item extends RefCounted:
	var menu: Menu
	var kind := ""             ## button, words, head, space, entry, lineup, rounds, goal, or one with a value: toggle, choice, slide, steps, paint, maps, cups
	var text := "":
		set(t): if t != text: text = t; if menu: menu._dirty = true
	var visible := true:
		set(on): if on != visible: visible = on; if menu: menu._dirty = true
	var sub := ""
	var run: Callable
	var main_one := false
	var docked := false
	var share := 1.0           ## Of the width of the page
	var upright := 0.0         ## The same on an upright screen, where that is something else
	var bot := false           ## Marks the name in a table
	func part_of(up: bool) -> float: return upright if up and upright > 0.0 else share
	var values: Array = []
	var at := 0
	var colour := Color.WHITE
	var size := 0.0
	var ids: Array = []        ## The tracks, or the two colours of each paint
	var rect := Rect2()        ## In the list, or on the screen for the dock
	var parts: Array[Rect2] = []      ## Where each value is, from the item's own corner
	var over := false          ## The name stands above the values, for want of room
	var slid := 0.0            ## How far the maps are pushed to the left
	var goal := NAN            ## Where an arrow, a wheel or your choice wants them
	var place := 0
	var more := ""
	func valued() -> bool: return kind in ["toggle", "choice", "slide", "steps", "paint", "maps", "cups"]
	func picks() -> bool: return visible and (kind == "button" or valued() or (kind == "rounds" and run.is_valid()))

var main: Node
var page := ""
var _title := Item.new()
var _sub := Item.new()          ## The line under the title. It can change while the page is open
var _back: Item                 ## The arrow beside the title, if there is a way back
var _items: Array[Item] = []
var _dock: Array[Item] = []
var _on: Item                   ## Where the keys are
var _hot: Item                  ## What the mouse is over
var _by := KEYS
var _dirty := true
var _up := false                ## An upright screen
var _u := 1.0
var _view := Rect2()            ## Where the list is seen
var _head := Rect2()
var _logo_at := Rect2()
var _tall := 0.0                ## How high the whole list is
var _pos := 0.0                 ## How far it is scrolled
var _goal := NAN                ## Where keys or a wheel want it
var _speed := 0.0
var _down := {}                 ## The finger or the button of the mouse: item, from, last, since, moved ("", scroll, value, maps, none), id, finger
var _trail: Array[Vector2] = [] ## Where the finger was lately: seconds, and how far along
var _repeat := 0.0
var _born := 0.0                ## When this page came
var _shown := 1.0
var _later := Callable()
var _was := {}                  ## How far pages were scrolled when you left them for a page of theirs
var _stick := Vector2i.ZERO
var _stick_for := 0.0
var _pen: CanvasItem
var _list: Control
var _bold: Font = load("res://fonts/BarlowCondensed-Bold.ttf")
var _big: Font = load("res://fonts/BarlowCondensed-ExtraBoldItalic.ttf")
var _text: Font = load("res://fonts/BarlowCondensed-SemiBold.ttf")
var _logo: Texture2D = load("res://art/logo.svg")
var _sb := StyleBoxFlat.new()
var _shade := GradientTexture2D.new()
static var _maps := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.gradient = Gradient.new(); _shade.width = 256; _shade.height = 256; _shade.gradient.offsets = PackedFloat32Array([0.0, 0.62, 0.86, 1.0])
	_shade.gradient.colors = PackedColorArray([Color(GROUND, 0.88), Color(GROUND, 0.78), Color(GROUND, 0.30), Color(GROUND, 0.0)])
	_list = Control.new(); _list.mouse_filter = Control.MOUSE_FILTER_IGNORE; _list.clip_contents = true; add_child(_list); _list.draw.connect(_draw_list)
	if _maps.is_empty() and FileAccess.file_exists("res://data/outlines.json"): _maps = JSON.parse_string(FileAccess.get_file_as_string("res://data/outlines.json"))
	if OS.has_feature("web"):
		_wheel_hear = JavaScriptBridge.create_callback(func(a: Array) -> void: wheel(Vector2(float(a[0]), float(a[1])))); JavaScriptBridge.get_interface("window").kartWheel = _wheel_hear; JavaScriptBridge.eval(WHEEL)
	resized.connect(fit)
	for i: Item in [_title, _sub]: i.menu = self
	_sub.kind = "words"; _sub.colour = Color(0.86, 0.86, 0.84); _sub.size = 16.0

# --- what a page is made of

## Starts a page. The same page again, because something on it changed, stays where it was scrolled to.
func show_page(what: String, title: String, sub := "") -> void:
	var same := visible and what == page and title == _title.text; var was := page
	if not same: _was[page] = _pos; _pos = _was.get(what, 0.0) if was in ["help", "speed"] else 0.0; _born = _now(); _shown = 0.0; _on = null; _drop()
	if main.controls.device == Controls.TOUCH: _by = FINGER
	page = what; visible = true; _title.text = title; _sub.text = sub; _sub.visible = sub != ""; _back = null; _hot = null; _goal = NAN; _speed = 0.0; _later = Callable()
	_old = _items if same else ([] as Array[Item]); _items = [_sub]; _dock = []; _dirty = true

var _old: Array[Item] = []
var slim := false            ## The page of a room is narrower for those who have nothing to choose there
func _add(kind: String, text: String) -> Item:
	var i := Item.new(); i.kind = kind; i.text = text; i.menu = self; _items.append(i); _dirty = true; return i

## A button. BACK is the arrow beside the title.
func row(text: String, run: Callable, main_one := false, sub := "", share := 1.0) -> Item:
	var i := _add("button", text); i.run = run; i.main_one = main_one; i.sub = sub; i.share = share
	if text == "BACK": _items.erase(i); _back = i
	return i

## A button that stays in reach however far you scroll.
func act(text: String, run: Callable, main_one := false) -> Item:
	var i := row(text, run, main_one); _items.erase(i); i.docked = true; _dock.append(i); return i

## Something to choose. What it looks like depends on what there is: a switch, all choices beside each other, a slider, or arrows.
func option(text: String, values: Array, now: int, change: Callable) -> Item:
	var number: bool = values.size() > 6 and (values[0] is int or (values[0] is String and values[0].left(1).is_valid_int()))
	var i := _add("toggle" if values == ["Off", "On"] else ("slide" if number and values.size() <= 20 else ("steps" if values.size() > 6 else "choice")), text)
	i.values = values.map(func(v: Variant) -> String: return str(v)); i.at = clampi(now, 0, values.size() - 1); i.run = change; return i

## Paint: a round sample of each.
func paints(text: String, names: Array, colours: Array, now: int, change: Callable) -> Item: var i := option(text, names, now, change); i.kind = "paint"; i.ids = colours; return i
## Tracks: a card with the map of each, in a row that you push sideways.
func maps(names: Array, ids: Array, now: int, change: Callable) -> Item: var i := option("Track", names, now, change); i.kind = "maps"; i.ids = ids; i.slid = -1.0; return i

func words(t: String, c := Color(0.80, 0.80, 0.78), s := 16.0) -> Item: var i := _add("words", t); i.colour = c; i.size = s; return i
func head(t: String, right := "") -> void: _add("head", t).more = right
func space(h := 6.0) -> void: _add("space", "").size = h

## One line of a table.
func entry(place: int, who: String, t: String, mine: bool) -> void: var i := _add("entry", who); i.place = place; i.more = t; i.main_one = mine

## One line of the points: what the last race gave, all of them, and whether they are angry with you.
func points(place: int, who: String, last: String, total: int, angry: bool, mine: bool) -> void: entry(place, who, str(total), mine); _items[-1].sub = last; _items[-1].over = angry

## The cups of the campaign beside each other, to look at one: {name, said, state}, and state is won, top, on, open or locked.
func cups(them: Array, now: int, change: Callable) -> Item: var i := option("Cup", them.map(func(e: Dictionary) -> String: return e.name), now, change); i.kind = "cups"; i.ids = them; return i
## The races of a season as cards with their maps: {track, said, state}, and state is done, next or later. The next one has a ring, and pressing it is the same as the button that starts it: `run`. The others are only to look at.
func rounds(them: Array, run := Callable()) -> void: var i := _add("rounds", ""); i.ids = them; i.run = run; i.at = them.find_custom(func(e: Dictionary) -> bool: return e.state == "next"); i.values = them.map(func(e: Dictionary) -> String: return Track.ALL[e.track])
## What a place in the table brings, with a tick once you have it.
func goal(place: String, t: String, got: bool) -> void: var i := _add("goal", t); i.sub = place; i.main_one = got

## The people in the room: the number and colours of their kart, their name, and what they are doing. people is what Lineup makes.
func lineup(people: Array) -> void: var i := _add("lineup", ""); i.ids = people; i.values = people.map(func(e: Dictionary) -> String: return e.name)

## Results. In a race whoever is still out there stands where they will end up.
func table(race: Race) -> void:
	var list := race.order if race.session else race.homecoming(); var home := list.find_custom(func(r: Racer) -> bool: return r.finished and not r.out)
	for i in list.size():
		var r := list[i]; var t := lap_of(race, i) if race.session else "did not finish" if r.out else "still racing" if not r.finished else (Hud.clock(r.time + r.penalty) if i == home else "+%.2f" % (r.time + r.penalty - list[home].time - list[home].penalty))
		if r.penalty > 0 and not r.out: t += "  (+%ds)" % r.penalty
		entry(i + 1, r.name, t, r == race.me); _items[-1].bot = r.bot()

## In qualifying: the best lap, or how much slower than the first.
func lap_of(race: Race, i: int) -> String:
	var b := race.order[i].best_lap; var t := "no time" if b == 0.0 else (Hud.clock(b) if i == 0 else "+%.3f" % (b - race.order[0].best_lap)); return t if race.session == race.parts or i < race.stay or not (race.order[i].finished or race.phase == Race.OVER) else t + "  OUT"

## How much of the width the page takes, 0 to 1.
func covers() -> float: return clampf(_view.end.x / maxf(size.x, 1.0), 0.0, 1.0)

## The middle of what an upright page leaves free between its list and its dock, from 0 at the top to 1.
func below() -> float: return clampf((_view.position.y + _items[-1].rect.end.y + _view.end.y) * 0.5 / maxf(size.y, 1.0), 0.6, 0.8) if _items else 0.7

## For tests in a browser: what is on the page and where, in points of the screen.
func tell() -> Dictionary:
	var it := func(i: Item) -> Dictionary:
		var r := i.rect; if not (i.docked or i == _back): r.position += _view.position - Vector2(0, _pos)
		return {text = i.text, kind = i.kind, value = i.values[i.at] if i.values else "", slid = roundf(i.slid / Hud.pt), x = roundf(r.position.x / Hud.pt), y = roundf(r.position.y / Hud.pt), w = roundf(r.size.x / Hud.pt), h = roundf(r.size.y / Hud.pt)}
	return {title = _title.text, focus = _on.text if _on else "", by = _by, hot = _hot.text if _hot else "", pos = roundf(_pos / Hud.pt), most = roundf(_most() / Hud.pt), view = [_view.position.x / Hud.pt, _view.position.y / Hud.pt, _view.size.x / Hud.pt, _view.size.y / Hud.pt], items = _all().map(it)}

## The page is complete. Keys start at `at`, or at what you most likely want.
func focus(at: Item = null) -> void:
	for i in _items:      # The same page again: the maps stay where they were pushed to
		if i.kind == "maps": for o in _old: if o.kind == "maps" and o.at == i.at: i.slid = o.slid; i.goal = o.goal
	_old = []
	if at: _on = at
	elif _on: var all := _all(); var same := all.filter(func(i: Item) -> bool: return i.text == _on.text and i.kind == _on.kind); _on = same[0] if same else null
	if _on == null: var all := _all(); var first := all.filter(func(i: Item) -> bool: return i.main_one); _on = first[0] if first else (all[0] if all else null)
	fit()
	if at == null and _shown == 0.0 and page != "season": for i in _items: if i.kind == "entry" and i.main_one: _show(i)      # Your own line in a long table

func find(text: String) -> Item:
	for i in _all(): if i.text.begins_with(text): return i
	return null
func press(i: Item) -> void:
	if i.kind in ["button", "rounds"]: main.sound.shot("click", 0.6); i.run.call()
	else: _change(i, posmod(i.at + 1, i.values.size()))

## Whether a finger is on the page or it still rolls. Whoever wants to build the page again then waits: `then` is called when it has come to rest.
func busy(then: Callable) -> bool:
	if _down.is_empty() and absf(_speed) < 1.0: return false
	_later = then; return true

## Everything that keys can reach, from top to bottom.
func _all() -> Array[Item]:
	var all: Array[Item] = _items.filter(func(i: Item) -> bool: return i.picks()); all.append_array(_dock.filter(func(i: Item) -> bool: return not i.main_one)); all.append_array(_dock.filter(func(i: Item) -> bool: return i.main_one))
	if _back: all.append(_back)
	return all

static func _now() -> float: return Time.get_ticks_msec() / 1000.0

# --- where everything goes

func fit() -> void:
	if _list == null or main == null: return
	var touch: bool = main.controls != null and main.controls.device == Controls.TOUCH
	_u = (Hud.pt * (1.0 if Hud.small else 1.14) if touch else maxf(1.32, 0.95 * Hud.pt)) * Hud.words; _lay()

func _lay() -> void:
	_dirty = false; var z := size; if z.x < 1.0 or z.y < 1.0: return
	var touch: bool = main.controls != null and main.controls.device == Controls.TOUCH; var e := Hud.safe; var m := (16.0 if touch else 26.0) * _u; _up = z.y > z.x
	var l := e.x + m; var r := z.x - e.z - m; var low := z.y - maxf(e.w, m if not touch else 12.0 * _u); var most: float = (340.0 if slim and page == "room" else WIDE.get(page, 400.0)) * _u; var w := r - l; var side := 0.0
	var top := e.y + (62.0 * Hud.pt if touch else m) if _up else e.y + (10.0 if touch else 22.0) * _u      # Upright, the button of Devs Listened and the camera are above
	if _up: w = minf(w, 600.0 * _u); l = (z.x + e.x - e.z - w) * 0.5
	else:
		if _dock: side = clampf(w * 0.29, 168.0 * _u, 250.0 * _u); w = minf(most, w - side - 18.0 * _u)
		else: w = minf(most, w if page in ["help", "speed"] else maxf(w * 0.64, 300.0 * _u))
	# The head
	_logo_at = Rect2()
	if page == "home":
		var h := minf((104.0 if _up else (46.0 if Hud.small and touch else 76.0)) * _u, w * 0.86 * _logo.get_height() / _logo.get_width()); _logo_at = Rect2(l, top, h * _logo.get_width() / _logo.get_height(), h); _head = Rect2(l, top, w, h + 8.0 * _u)
	else: _head = Rect2(l, top, w, 50.0 * _u)
	if _back: _back.rect = Rect2(l, top + 1.0 * _u, 44.0 * _u, 44.0 * _u)
	# The dock: the main button lowest, where a thumb is
	var end := z.y; var mains := _dock.filter(func(i: Item) -> bool: return i.main_one); var rest := _dock.filter(func(i: Item) -> bool: return not i.main_one); var y := low
	for i: Item in mains: var h := 56.0 * _u; y -= h; i.rect = Rect2(l if _up else r - side, y, w if _up else side, h); y -= GAP * _u
	if _up and rest:
		var h := 46.0 * _u; y -= h; var each := (w - GAP * _u * (rest.size() - 1)) / rest.size()
		for k in rest.size(): rest[k].rect = Rect2(l + k * (each + GAP * _u), y, each, h)
	elif not _up:
		rest.reverse()
		for i: Item in rest: var h := 46.0 * _u; y -= h; i.rect = Rect2(r - side, y, side, h); y -= GAP * _u
	if _up and _dock: end = (y if rest else y + GAP * _u) - 8.0 * _u
	# The list
	var from := _head.end.y; if _up and page in ABOVE: from = maxf(from, z.y * ABOVE[page])
	_view = Rect2(l, from, w, maxf(end - from, 1.0)); y = 2.0 * _u; var line: Array[Item] = []; var sum := 0.0; var seen := _items.filter(func(i: Item) -> bool: return i.visible); var k := 0
	while k < seen.size():
		var i: Item = seen[k]
		if i.kind == "entry":      # A table goes in two halves when it would not fit under each other
			var n := 0; while k + n < seen.size() and seen[k + n].kind == "entry": n += 1
			var h := 30.0 * _u; var two: bool = not _up and w > (380.0 if i.sub == "" else 500.0) * _u and n > 4 and n * h > _view.size.y - y - 20.0 * _u; var half := ceili(n * 0.5) if two else n; var each := (w - GAP * _u) * 0.5 if two else w
			var fits := (_view.size.y - y - 6.0 * _u) / half; if two and fits < h and fits >= 24.0 * _u: h = fits      # A little closer together, so that nobody is cut off
			for q in n: seen[k + q].rect = Rect2(l * 0.0 + (each + GAP * _u if q >= half else 0.0), y + (q % half) * h, each, h - 2.0 * _u)
			y += half * h + GAP * _u; k += n; continue
		line.append(i); sum += i.part_of(_up); k += 1
		if sum > 0.99 or k == seen.size() or seen[k].part_of(_up) + sum > 1.01:
			var h := 0.0; var x := 0.0; var room := w - GAP * _u * (line.size() - 1)
			for q in line: h = maxf(h, _high(q, room * q.part_of(_up)))
			for q in line: q.rect = Rect2(x, y, room * q.part_of(_up), h); x += room * q.part_of(_up) + GAP * _u
			y += h + GAP * _u; line = []; sum = 0.0
	_tall = y - GAP * _u + ((8.0 * _u) if _up and _dock else z.y - low); _list.position = _view.position; _list.size = _view.size; if _down.is_empty(): _pos = clampf(_pos, 0.0, _most())
	queue_redraw(); _list.queue_redraw()

## On a phone on its side, other pages than the first only have room for a second line on the main button.
func _subs(i: Item) -> bool: return i.main_one or _up or not Hud.small or page == "home"
func _most() -> float: return maxf(_tall - _view.size.y, 0.0)
func _wide_(f: Font, t: String, s: float) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * _u)).x
func _longest(i: Item, s: float) -> float: return i.values.reduce(func(a: float, v: String) -> float: return maxf(a, _wide_(_bold, v, s)), 0.0)

## How high something is in this width. Also finds the places of its values.
func _high(i: Item, w: float) -> float:
	var u := _u; var pad := PAD * u; i.parts.clear(); var name_ := _wide_(_text, i.text, 18.0) + pad * 2.0
	match i.kind:
		"button": return (62.0 if i.main_one else 56.0) * u if i.sub and _subs(i) else (54.0 if i.main_one else 46.0) * u
		"words": return _text.get_multiline_string_size(i.text, HORIZONTAL_ALIGNMENT_LEFT, w, int(i.size * u)).y + 4.0 * u
		"head": return 34.0 * u
		"space": return i.size * u
		"toggle": i.parts.append(Rect2(w - 50.0 * u - pad, 11.0 * u, 50.0 * u, 26.0 * u)); return 48.0 * u
		"choice":
			var each: Array[float] = []; var all := 0.0
			for v: String in i.values: each.append(maxf(_wide_(_bold, v, 17.0) + 20.0 * u, 44.0 * u)); all += each[-1]
			i.over = name_ + all + 4.0 * u > w; var room := w - 8.0 * u
			if all > room:      # Too long for this screen: smaller letters
				for k in each.size(): each[k] *= room / all
				all = room
			var x := w - all - 4.0 * u; var y := 4.0 * u
			if i.over: var k := room / all; x = 4.0 * u; y = 32.0 * u; for q in each.size(): each[q] *= k
			for q in each: i.parts.append(Rect2(x, y, q, 40.0 * u)); x += q
			return 76.0 * u if i.over else 48.0 * u
		"slide":
			var v := _longest(i, 18.0) + pad; i.over = name_ + v + 150.0 * u > w; var x := maxf(name_, w * 0.36); i.parts.append(Rect2(x, 0.0, w - x - v - 12.0 * u, 48.0 * u) if not i.over else Rect2(pad + 4.0 * u, 26.0 * u, w - 2.0 * pad - 8.0 * u, 42.0 * u)); return 68.0 * u if i.over else 48.0 * u
		"steps":
			var v := minf(_longest(i, 18.0) + 10.0 * u, w - 100.0 * u); i.over = name_ + v + 96.0 * u > w; var y := 2.0 * u if not i.over else 28.0 * u; var x := w - v - 92.0 * u if not i.over else 4.0 * u
			i.parts.append(Rect2(x, y, 44.0 * u, 44.0 * u)); i.parts.append(Rect2(w - 48.0 * u, y, 44.0 * u, 44.0 * u)); return 76.0 * u if i.over else 48.0 * u
		"paint":
			var many := maxi(floori((w - pad) / (46.0 * u)), 1); var each := (w - pad) / many
			for k in i.values.size(): i.parts.append(Rect2(pad * 0.5 + (k % many) * each, 34.0 * u + (k / many) * 46.0 * u, each, 46.0 * u))
			return 38.0 * u + ceilf(float(i.values.size()) / many) * 46.0 * u
		"cups":
			var each := (w + GAP * u) / i.values.size(); for k in i.values.size(): i.parts.append(Rect2(k * each, 0.0, each - GAP * u, 58.0 * u))
			return 58.0 * u
		"rounds":
			var n := i.ids.size(); var many := mini(maxi(floori((w + GAP * u) / (98.0 * u)), 2), n); if n > many: many = ceili(float(n) / ceili(float(n) / many))      # The lines are as even as they can be
			var each := (w + GAP * u) / many; for k in n: i.parts.append(Rect2((k % many) * each, (k / many) * (90.0 + GAP) * u, each - GAP * u, 90.0 * u))
			return ceilf(float(n) / many) * (90.0 + GAP) * u - GAP * u
		"goal": return maxf(_text.get_multiline_string_size(i.text, HORIZONTAL_ALIGNMENT_LEFT, w - 66.0 * u, int(16.0 * u)).y + 8.0 * u, 30.0 * u)
		"lineup":
			var many := clampi(floori((w + GAP * u) / (148.0 * u)), 1, 4); var each := (w + GAP * u) / many
			for k in i.ids.size(): i.parts.append(Rect2((k % many) * each, (k / many) * 38.0 * u, each - GAP * u, 34.0 * u))
			return ceilf(float(i.ids.size()) / many) * 38.0 * u
		"maps":
			# As wide as leaves half a card at the edge, which says that there are more
			var c := CARD * u; var n := i.values.size(); c.x = maxf((w + GAP * u) / n, c.x + GAP * u) - GAP * u if n * (c.x + GAP * u) <= w + GAP * u else w / (maxf(floorf(w / (c.x + GAP * u) - 0.5), 1.0) + 0.5) - GAP * u
			for k in i.values.size(): i.parts.append(Rect2(k * (c.x + GAP * u), 0.0, c.x, c.y))
			if i.slid < 0.0: i.slid = i.parts[i.at].get_center().x - w * 0.5
			i.slid = clampf(i.slid, 0.0, maxf(i.parts[-1].end.x - w, 0.0)); return c.y
	return 0.0

# --- fingers, mouse, keys and controllers

func _input(e: InputEvent) -> void:
	if not visible or main.state in ["loading", "moving"]: _drop(); return
	if _dirty: _lay()
	if e is InputEventScreenTouch:
		_by = FINGER; _hot = null
		if e.pressed and _down.is_empty(): _begin(e.position, e.index, true)
		elif not e.pressed and _down.get("finger", false) and _down.id == e.index: _end(e.position, e.canceled)
	elif e is InputEventScreenDrag:
		if _down.get("finger", false) and _down.id == e.index: _drag(e.position)
	elif e is InputEventMouse:
		get_viewport().set_input_as_handled()
		if e.device == InputEvent.DEVICE_ID_EMULATION: return      # That was the finger again
		if e is InputEventMouseMotion:
			if e.relative == Vector2.ZERO: return
			_by = MOUSE; if _down.is_empty(): _hover(e.position)
			elif not _down.finger: _drag(e.position)
		elif e is InputEventMouseButton:
			_by = MOUSE; var push: Vector2 = {MOUSE_BUTTON_WHEEL_UP: Vector2.UP, MOUSE_BUTTON_WHEEL_DOWN: Vector2.DOWN, MOUSE_BUTTON_WHEEL_LEFT: Vector2.LEFT, MOUSE_BUTTON_WHEEL_RIGHT: Vector2.RIGHT}.get(e.button_index, Vector2.ZERO)
			if e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed and _down.is_empty(): _begin(e.position, 0, false)
				elif not e.pressed and not _down.get("finger", true): _end(e.position, false); _hover(e.position)
			elif push and e.pressed and _wheel_hear == null: _at_mouse = e.position; wheel(push * (e.factor if e.factor > 0.0 else 1.0) * 100.0)
		_paint()
	elif e is InputEventKey or e is InputEventJoypadButton:
		var pad := e is InputEventJoypadButton; if pad: main.controls.pad = e.device
		if not e.pressed: return
		main.controls._use(Controls.PAD if pad else Controls.KEYS); if _dirty: _lay()
		var go := ""; var once: bool = pad or not e.echo
		if e.is_action_pressed("ui_cancel"): go = "back"
		elif e.is_action_pressed("ui_accept") and once: go = "press"
		elif not pad:
			match e.keycode:
				KEY_UP: _step(Vector2i.UP)
				KEY_DOWN: _step(Vector2i.DOWN)
				KEY_LEFT: _step(Vector2i.LEFT)
				KEY_RIGHT: _step(Vector2i.RIGHT)
				KEY_TAB: _next(-1 if e.shift_pressed else 1)
				KEY_PAGEUP: _roll(-0.8 * _view.size.y)
				KEY_PAGEDOWN: _roll(0.8 * _view.size.y)
				KEY_HOME: _roll(-_tall)
				KEY_END: _roll(_tall)
				_: return
		else: return      # The cross of a controller is read in _process, so that it can repeat
		get_viewport().set_input_as_handled(); if not _down.is_empty(): _drop()
		_by = KEYS; _hot = null
		if go == "back": _leave()
		elif go == "press" and _on: press(_on)
		_paint()

func _leave() -> void:
	if _back: main.sound.shot("click", 0.6); _back.run.call()
	else: picked.emit("back", page)

func _paint() -> void: queue_redraw(); _list.queue_redraw()
func _drop() -> void: _down = {}; _trail.clear()

## What is at this place on the screen.
func _what(p: Vector2) -> Item:
	if _back and _back.rect.grow(9.0 * _u).has_point(p): return _back
	for i in _dock: if i.rect.grow(GAP * 0.5 * _u).has_point(p): return i
	if not _view.has_point(p): return null
	var q := p - _view.position + Vector2(0, _pos)
	for i in _items: if i.picks() and i.rect.grow(GAP * 0.5 * _u).has_point(q): return i
	return null

func _hover(p: Vector2) -> void: _hot = _what(p); _at_mouse = p; if _hot: _on = _hot      # Keys go on from there
var _at_mouse := Vector2.ZERO

## Godot's web export turns a sideways wheel round, and forgets it as soon as there is any up or down in it, which a trackpad always has. So the page tells the menu itself, in points.
const WHEEL := "addEventListener('wheel',(e)=>{if(e.ctrlKey||e.target.tagName!=='CANVAS')return;e.preventDefault();const k=[1,33,innerHeight][e.deltaMode];let x=e.deltaX*k,y=e.deltaY*k;if(e.shiftKey&&!x){x=y;y=0}window.kartWheel(x,y)},{capture:true,passive:false})"
var _wheel_hear: JavaScriptObject
var _wheel := {last = -9.0, sum = Vector2.ZERO, way = "", turns = 0}

## A wheel, or two fingers on a trackpad. One push goes one way, sideways over the maps or up and down, until it ends or clearly turns, because fingers never go quite straight.
func wheel(d: Vector2) -> void:
	if not visible or main.state in ["loading", "moving"] or not _down.is_empty() or d == Vector2.ZERO: return
	if _dirty: _lay()
	_by = MOUSE; _speed = 0.0; var i := _what(_at_mouse); var maps: bool = i != null and i.kind == "maps"
	if _now() - _wheel.last > 0.15: _wheel.sum = Vector2.ZERO; _wheel.way = ""; _wheel.turns = 0
	_wheel.last = _now()
	if _wheel.way == "":
		_wheel.sum += d; d = _wheel.sum; if d.length() < 6.0: return
		_wheel.way = "across" if maps and absf(d.x) > absf(d.y) else "down"
	else:
		var other: float = absf(d.y) - 2.0 * absf(d.x) if _wheel.way == "across" else absf(d.x) - 2.0 * absf(d.y); _wheel.turns = _wheel.turns + 1 if other > 2.0 else 0
		if _wheel.turns > 3: _wheel.turns = 0; _wheel.way = "across" if _wheel.way == "down" and maps else "down"
	# A trackpad moves things at once, the big steps of a wheel are smoothed
	if _wheel.way == "across":
		if not maps: return
		var x := d.x * Hud.pt
		if absf(d.x) >= 60.0 or not is_nan(i.goal): i.goal = clampf((i.slid if is_nan(i.goal) else i.goal) + x, 0.0, _far(i))
		else: i.slid = clampf(i.slid + x, 0.0, _far(i))
	else:
		var y := d.y * Hud.pt
		if absf(d.y) >= 60.0 or not is_nan(_goal): _goal = clampf((_pos if is_nan(_goal) else _goal) + y, 0.0, _most())
		else: _pos = clampf(_pos + y, 0.0, _most())
	_hot = _what(_at_mouse); _paint()

## How far the maps can be pushed.
func _far(i: Item) -> float: return maxf(i.parts[-1].end.x - i.rect.size.x, 0.0)
## The arrow at the left (-1) or right (1) end of the maps that is at x, 0 for none. Only for a mouse, and only where there are more.
func _end_at(i: Item, x: float) -> int:
	if i.kind != "maps" or main.controls.device == Controls.TOUCH: return 0
	var to := i.slid if is_nan(i.goal) else i.goal; var wide := 38.0 * _u
	if x < wide and to > 1.0: return -1
	return 1 if x > i.rect.size.x - wide and to < _far(i) - 1.0 else 0
## Pushes the maps on by as many as can be seen whole.
func _push(i: Item, way: int) -> void:
	var each := i.parts[0].size.x + GAP * _u; var step := maxf(floorf((i.rect.size.x + GAP * _u) / each), 1.0); var now := i.slid if is_nan(i.goal) else i.goal
	i.goal = clampf((roundf(now / each) + way * step) * each, 0.0, _far(i)); main.sound.shot("click", 0.35, 1.2); _paint()

## A place on the screen, from the corner of an item.
func _inside(i: Item, p: Vector2) -> Vector2: return p - i.rect.position - (Vector2.ZERO if i.docked or i == _back else _view.position - Vector2(0, _pos))
## Which of its values is there, -1 for none.
func _part(i: Item, p: Vector2) -> int:
	var q := _inside(i, p); if i.kind == "maps": q.x += i.slid
	for k in i.parts.size(): if i.parts[k].grow_individual(0, 6.0 * _u, 0, 6.0 * _u).has_point(q): return k
	return -1

## `id` tells fingers apart and can be any number: an iPhone also counts below zero.
func _begin(p: Vector2, id: int, finger: bool) -> void:
	if finger and _now() - _born < 0.2: return      # The second half of a double tap was meant for the page before
	var rolling := absf(_speed) > 60.0 * _u; _speed = 0.0; _goal = NAN; var i := _what(p); if i and i.kind == "maps": i.goal = NAN
	if rolling and not (i and (i.docked or i == _back)): i = null      # A finger that stops a rolling page presses nothing
	_down = {item = i, from = p, last = p, since = _now(), moved = "", id = id, finger = finger, part = _part(i, p) if i and (i.valued() or i.kind == "rounds") else -1, end = _end_at(i, _inside(i, p).x) if i and not finger else 0}; _trail = [Vector2(_now(), p.y)]; _repeat = 0.0
	if not finger and i and i.kind == "slide" and _down.part == 0: _down.moved = "value"; _slide(i, p)      # A mouse takes hold of a slider at once
	_paint()

func _drag(p: Vector2) -> void:
	var way: Vector2 = p - _down.from; var i: Item = _down.item; var step: Vector2 = p - _down.last; _down.last = p
	if _down.moved == "" and way.length() > SLOP * _u:
		var across := absf(way.x) > absf(way.y)
		if across and i and i.kind == "slide" and _down.part == 0: _down.moved = "value"
		elif across and i and i.kind == "maps": _down.moved = "maps"
		elif _down.finger: _down.moved = "scroll" if not across and _view.has_point(_down.from) else "none"
		if _down.moved: step = Vector2.ZERO      # Starts here, so that nothing jumps
	match _down.moved:
		"value": _slide(i, p)
		"maps": i.slid = clampf(i.slid - step.x, 0.0, _far(i)); _trail.append(Vector2(_now(), p.x))
		"scroll": var out := _pos < 0.0 or _pos > _most() or _most() == 0.0; _pos -= step.y * (0.35 if out else 1.0); _trail.append(Vector2(_now(), p.y))
	while _trail.size() > 2 and _now() - _trail[0].x > 0.09: _trail.pop_front()
	_paint()

func _end(p: Vector2, cancelled: bool) -> void:
	var d := _down; var i: Item = d.item; _down = {}
	if d.moved == "scroll" and not cancelled and _trail.size() > 1 and _now() - _trail[-1].x < 0.06: _speed = clampf(-(_trail[-1].y - _trail[0].y) / maxf(_trail[-1].x - _trail[0].x, 0.008), -3600.0 * _u, 3600.0 * _u); if _most() == 0.0: _speed = 0.0
	_trail.clear(); _paint()
	if cancelled or d.moved != "" or i == null or _repeat > 0.0 or (not d.finger and _what(p) != i): return      # A finger has not moved. What lies under it may have: the first touch on a computer makes everything as big as a finger needs
	_on = i
	if i.kind == "button": press(i); return
	if d.end:
		if _end_at(i, _inside(i, p).x) == d.end: _push(i, d.end)
		return
	var k := _part(i, p) if not d.finger else d.part as int; if k != d.part and i.kind != "toggle": return
	match i.kind:
		"toggle": press(i)
		"rounds": if k == i.at: press(i)
		"steps": if k >= 0: _change(i, posmod(i.at + (1 if k == 1 else -1), i.values.size()))
		"slide": if k == 0: _slide(i, p)
		_: if k >= 0: _change(i, k)

func _slide(i: Item, p: Vector2) -> void:
	var t := i.parts[0]; _change(i, clampi(roundi((_inside(i, p).x - t.position.x) / maxf(t.size.x, 1.0) * (i.values.size() - 1)), 0, i.values.size() - 1))

func _change(i: Item, to: int) -> void:
	if to == i.at: return
	i.at = to; main.sound.shot("click", 0.45, 1.2); _bring(i); _paint(); i.run.call(to)

## Pushes the maps until the one you picked is all there.
func _bring(i: Item) -> void:
	if i.kind == "maps" and i.parts: var c := i.parts[i.at]; var edge := 30.0 * _u; var now := i.slid if is_nan(i.goal) else i.goal; i.goal = clampf(clampf(now, c.end.x + edge - i.rect.size.x, c.position.x - edge), 0.0, _far(i))

## Scrolls until this one can be seen.
func _show(i: Item) -> void:
	if i == null or i.docked or i == _back: return
	var edge := 26.0 * _u; var now := _pos if is_nan(_goal) else _goal; var to := now
	if i.rect.end.y + edge > now + _view.size.y: to = i.rect.end.y + edge - _view.size.y
	if i.rect.position.y - edge < to: to = i.rect.position.y - edge
	if to != now: _goal = clampf(to, 0.0, _most())

func _roll(by: float) -> void: _goal = clampf((_pos if is_nan(_goal) else _goal) + by, 0.0, _most())
func _next(d: int) -> void: var all := _all(); if all: _on = all[posmod(all.find(_on) + d, all.size())]; _show(_on)

func _step(d: Vector2i) -> void:
	_by = KEYS; _hot = null; var all := _all(); if all.is_empty() or _on == null: _roll(d.y * 90.0 * _u); return
	var list := _items.filter(func(i: Item) -> bool: return i.picks()); var here := _on.rect.get_center(); var in_list := _on in list
	if d.x != 0:
		if _on.valued(): _change(_on, clampi(_on.at + d.x, 0, _on.values.size() - 1) if _on.kind == "slide" else posmod(_on.at + d.x, _on.values.size())); return
		var beside := (list if in_list else _dock).filter(func(i: Item) -> bool: return absf(i.rect.get_center().y - here.y) < 6.0 * _u and signf(i.rect.get_center().x - here.x) == d.x); beside.sort_custom(func(a: Item, b: Item) -> bool: return absf(a.rect.get_center().x - here.x) < absf(b.rect.get_center().x - here.x))
		if beside: _on = beside[0]
		elif in_list and d.x > 0 and _dock and not _up: _on = all.filter(func(i: Item) -> bool: return i.docked)[-1]
		elif _on.docked and d.x < 0 and list and not _up: _on = list.reduce(func(a: Item, b: Item) -> Item: return a if absf(a.rect.position.y - _pos) < absf(b.rect.position.y - _pos) else b)
		_show(_on); return
	if list.is_empty() and _most() > 0.0 and (_dock.size() < 2 or _on == _back): _roll(d.y * 90.0 * _u); return      # Only words to read
	if in_list:      # The nearest one in the next line
		var next := list.filter(func(i: Item) -> bool: return (i.rect.get_center().y - here.y) * d.y > 6.0 * _u)
		if next: next.sort_custom(func(a: Item, b: Item) -> bool: var ya := absf(a.rect.get_center().y - here.y); var yb := absf(b.rect.get_center().y - here.y); return ya < yb if absf(ya - yb) > 6.0 * _u else absf(a.rect.get_center().x - here.x) < absf(b.rect.get_center().x - here.x)); _on = next[0]; _show(_on); return
		_on = all[posmod(all.find(list[-1]) + 1, all.size())] if d.y > 0 else all[-1]
	elif list and d.y > 0 and (_on == _back or _on == all.filter(func(i: Item) -> bool: return i.docked)[-1]): _on = list[0]      # The arrow back is above the first row, and Esc or B does the same
	else: _on = all[posmod(all.find(_on) + d.y, all.size())]
	_show(_on)

## The cross and the left stick of a controller, which repeat when you hold them. The right stick scrolls.
func _pad(delta: float) -> void:
	var c: Controls = main.controls; if c.pad < 0 or c.device != Controls.PAD: return
	var d := Vector2i(int(Input.is_joy_button_pressed(c.pad, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(c.pad, JOY_BUTTON_DPAD_LEFT)), int(Input.is_joy_button_pressed(c.pad, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(c.pad, JOY_BUTTON_DPAD_UP)))
	var s := Vector2(Input.get_joy_axis(c.pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(c.pad, JOY_AXIS_LEFT_Y)); if d == Vector2i.ZERO and s.length() > (0.55 if _stick == Vector2i.ZERO else 0.4): d = Vector2i(int(signf(s.x)), 0) if absf(s.x) > absf(s.y) else Vector2i(0, int(signf(s.y)))
	if d.x != 0 and d.y != 0: d.x = 0
	var look := Input.get_joy_axis(c.pad, JOY_AXIS_RIGHT_Y); if absf(look) > 0.25: _roll(look * delta * 700.0 * _u)
	var new := d != _stick; _stick = d
	if d == Vector2i.ZERO: return
	if new: _stick_for = HOLD
	else:
		_stick_for -= delta; if _stick_for > 0.0: return
		_stick_for = 0.11
	_step(d); _paint()

func _process(delta: float) -> void:
	if not visible: _stick = Vector2i(9, 9); return      # A cross still held from the race does nothing until it is let go
	if not main.state in ["loading", "moving"]: _pad(delta)
	if _dirty: _lay()
	var was := _pos
	if not _down.is_empty():
		var i: Item = _down.item; if i and i.kind == "steps" and _down.moved == "" and _down.part >= 0 and _now() - _down.since > HOLD:
			_repeat += delta; var each := 0.12 if _now() - _down.since < 1.8 else 0.045
			if _repeat > each: _repeat = 0.001; _change(i, posmod(i.at + (1 if _down.part == 1 else -1), i.values.size()))
		if _now() - _down.since < 0.3: _paint()      # The mark of a finger comes a moment later
	elif not is_nan(_goal):
		_pos = lerpf(_pos, _goal, 1.0 - exp(-delta * 18.0)); if absf(_pos - _goal) < 0.5: _pos = _goal; _goal = NAN
	else:
		_pos += _speed * delta; _speed *= exp(-delta * 2.6)
		if absf(_speed) < 12.0 * _u: _speed = 0.0
		if _pos < 0.0 or _pos > _most(): _speed *= exp(-delta * 22.0); var edge := clampf(_pos, 0.0, _most()); _pos = lerpf(_pos, edge, 1.0 - exp(-delta * 13.0)); if absf(_pos - edge) < 0.5: _pos = edge
	for i in _items: if i.kind == "maps" and not is_nan(i.goal) and i.parts:
		i.goal = minf(i.goal, _far(i)); i.slid = lerpf(i.slid, i.goal, 1.0 - exp(-delta * 16.0)); _paint()
		if absf(i.slid - i.goal) < 0.5: i.slid = i.goal; i.goal = NAN
	if _shown < 1.0: _shown = minf(_shown + delta * 7.0, 1.0); _paint()
	if _pos != was: if _by == MOUSE: _hot = _what(_at_mouse)
	if _pos != was or _speed != 0.0: _paint()
	if _later.is_valid() and _down.is_empty() and absf(_speed) < 1.0: var f := _later; _later = Callable(); f.call()

# --- the picture of it

func _box(r: Rect2, c: Color, corner := 7.0) -> void: _sb.draw_center = true; _sb.set_border_width_all(0); _sb.bg_color = c; _sb.set_corner_radius_all(int(corner * _u)); _pen.draw_style_box(_sb, r)
func _ring(r: Rect2, c: Color, corner := 7.0) -> void: _sb.draw_center = false; _sb.border_color = c; _sb.set_border_width_all(maxi(int(2.4 * _u), 2)); _sb.set_corner_radius_all(int(corner * _u)); _pen.draw_style_box(_sb, r)
## Writes one line whose middle is at y, smaller if it doesn't fit. `align`: 0 from x on, 1 around it, 2 up to it.
func _put(f: Font, x: float, y: float, t: String, s: float, c: Color, align := 0, room := INF) -> void:
	var px := int(s * _u); var w := f.get_string_size(t, 0, -1, px).x
	if w > room: px = maxi(int(px * room / w), int(9.0 * _u)); w = f.get_string_size(t, 0, -1, px).x
	_pen.draw_string(f, Vector2(x - w * align * 0.5, y + (f.get_ascent(px) - f.get_descent(px)) * 0.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
## The mark for a bot, from x on.
func _bot(x: float, y: float) -> void: _box(Rect2(x, y - 8.0 * _u, 28.0 * _u, 16.0 * _u), Color(1, 1, 1, 0.16), 3.0); _put(_bold, x + 14.0 * _u, y, "BOT", 12.0, Color(Hud.WHITE, 0.85), 1)
func _arrow(p: Vector2, d: float, c: Color, s := 6.0) -> void: _pen.draw_polyline(PackedVector2Array([p + Vector2(-d * s * 0.5, -s) * _u, p + Vector2(d * s * 0.5, 0) * _u, p + Vector2(-d * s * 0.5, s) * _u]), c, 2.8 * _u, true)

## How much something is lit: 1 for the mouse, 2 for a finger or a button that is down.
func _lit(i: Item) -> int:
	if _down.get("item") == i and _down.moved == "" and (not _down.finger or _now() - _down.since > 0.07): return 2
	return 1 if _by == MOUSE and _hot == i else 0

func _draw() -> void:
	_pen = self; var z := size; var g := _shade
	if _up: g.fill_to = Vector2(0, 1); var far := _view.position.y + _tall - _pos + 110.0 * _u; draw_texture_rect(g, Rect2(0, 0, z.x, clampf(far, z.y * 0.35, z.y * 1.8) if page not in ABOVE else z.y * (0.3 if page == "garage" else 0.2)), false)
	else: g.fill_to = Vector2(1, 0); draw_texture_rect(g, Rect2(0, 0, _view.end.x * 1.34, z.y), false)
	if _up and page in ABOVE: _box(Rect2(0, _view.position.y - 8.0 * _u, z.x, z.y), Color(GROUND, 0.88), 14.0)
	if _up and _dock and _tall > _view.size.y: draw_rect(Rect2(0, _view.end.y, z.x, z.y - _view.end.y), Color(GROUND, 0.55))
	if _logo_at.has_area(): draw_texture_rect(_logo, _logo_at, false)
	else:
		var x := _head.position.x
		if _back: _box(_back.rect, [Color(1, 1, 1, 0.13), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0.38)][_lit(_back)], 22.0); _arrow(_back.rect.get_center() - Vector2(1.5 * _u, 0), -1.0, Hud.WHITE, 7.5); if _by == KEYS and _on == _back: _ring(_back.rect.grow(3.0 * _u), Hud.YELLOW, 25.0)
		if _back: x += 56.0 * _u
		_put(_big, x, _head.position.y + 23.0 * _u, _title.text, 36.0, Hud.YELLOW, 0, minf(_head.end.x - x, INF if _up else maxf(z.x * 0.5 - 60.0 * _u - x, 150.0 * _u)))
	for i in _dock: _button(i, i.rect)
	if _most() > 0.0:      # How far down you are
		var h := _view.size.y - 16.0 * _u; var part := maxf(h * _view.size.y / _tall, 28.0 * _u); var x := _view.end.x + 5.0 * _u; var y := _view.position.y + 4.0 * _u + (h - part) * clampf(_pos / _most(), 0.0, 1.0)
		_box(Rect2(x, y, 3.0 * _u, part), Color(1, 1, 1, 0.55 if not _down.is_empty() or _speed != 0.0 else 0.26), 1.5)

func _draw_list() -> void:
	_pen = _list; _list.draw_set_transform(Vector2(0, -_pos + (1.0 - _shown) * (1.0 - _shown) * 14.0 * _u)); _list.modulate.a = 0.25 + 0.75 * _shown
	for i in _items:
		if not i.visible or i.rect.end.y < _pos - 30.0 or i.rect.position.y > _pos + _view.size.y + 30.0: continue
		var r := i.rect; var u := _u
		match i.kind:
			"button": _button(i, r)
			"words": var px := int(i.size * u); _list.draw_multiline_string(_text, r.position + Vector2(0, _text.get_ascent(px)), i.text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, px, -1, i.colour)
			"head": _put(_bold, r.position.x + 2.0 * u, r.position.y + 21.0 * u, i.text, 15.0, Hud.YELLOW); if i.more: _put(_text, r.end.x - 10.0 * u, r.position.y + 21.0 * u, i.more, 14.0, Color(Hud.WHITE, 0.66), 2)
			"entry":
				var ink := Hud.INK if i.main_one else Hud.WHITE; _box(r, Hud.YELLOW if i.main_one else Color(0.13, 0.15, 0.17, 0.92), 4.0); var y := r.get_center().y; var t := _wide_(_text, i.more, 16.0)
				_put(_big, r.position.x + 20.0 * u, y, str(i.place), 19.0, ink, 1); var room := r.size.x - t - 58.0 * u
				if i.sub: room = r.size.x - 126.0 * u; _put(_text, r.end.x - 52.0 * u, y, i.sub, 15.0, Color(ink, 0.66), 2)      # Points of the last race, then all of them
				if i.bot: room -= 36.0 * u; _bot(r.position.x + 46.0 * u + minf(_wide_(_text, i.text, 17.0), room), y); ink = Color(ink, 0.72)
				if i.over: room -= 46.0 * u; _put(_bold, r.position.x + 46.0 * u + minf(_wide_(_text, i.text, 17.0), room), y, "ANGRY", 13.0, ANGRY)
				_put(_text, r.position.x + 40.0 * u, y, i.text, 17.0, ink, 0, room); _put(_text if i.sub == "" else _bold, r.end.x - 10.0 * u, y, i.more, 16.0, ink, 2)
			"cups": _cups(i)
			"rounds": _rounds(i)
			"goal":
				var chip := Rect2(r.position + Vector2(0, 3.0 * u), Vector2(54, 24) * u); _box(chip, Color(Hud.YELLOW, 0.9) if i.main_one else Color(1, 1, 1, 0.14), 5.0); var px := int(16.0 * u)
				if i.main_one: _tick(chip.get_center(), Hud.INK)
				else: _put(_bold, chip.get_center().x, chip.get_center().y, i.sub, 14.0, Hud.WHITE, 1, 48.0 * u)
				_list.draw_multiline_string(_text, r.position + Vector2(66.0 * u, 4.0 * u + _text.get_ascent(px)), i.text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 66.0 * u, px, -1, Color(0.80, 0.80, 0.78))
			"maps": _cards(i)
			"lineup": _people(i)
			"space": pass
			_: _valued(i)
	_list.draw_set_transform(Vector2.ZERO); _pen = self

func _button(i: Item, r: Rect2) -> void:
	var lit := _lit(i); var here := _by == KEYS and _on == i; var u := _u; var ink := Hud.INK if i.main_one else Hud.WHITE; if lit == 2: r = r.grow(-1.5 * u)
	if i.main_one: _box(r, Hud.YELLOW.lightened([0.0, 0.18, 0.4][lit]))
	else:
		if i.docked: _box(r, Color(GROUND, 0.72))
		_box(r, Color(1, 1, 1, [0.085, 0.19, 0.32][lit] if not i.docked else [0.13, 0.24, 0.36][lit]))
	var x := r.position.x + PAD * u; var room := r.size.x - 2.0 * PAD * u; var y := r.get_center().y; var middle := i.docked
	if i.sub and _subs(i): _put(_bold, x, y - 9.0 * u, i.text, 25.0 if i.main_one else 20.0, ink, 0, room); _put(_text, x, y + (14.0 if i.main_one else 12.0) * u, i.sub, 14.0, Color(ink, 0.78), 0, room)
	elif middle: _put(_bold, r.get_center().x, y, i.text, 23.0 if i.main_one else 18.0, ink, 1, room)
	else: _put(_bold, x, y, i.text, 23.0 if i.main_one else 20.0, ink, 0, room)
	if here: _ring(r.grow(2.0 * u), Hud.WHITE if i.main_one else Hud.YELLOW, 9.0)

## A row with something to choose.
func _valued(i: Item) -> void:
	var u := _u; var r := i.rect; var o := r.position; var lit := _lit(i); _box(r, Color(1, 1, 1, 0.13) if lit == 1 or (lit == 2 and i.kind == "toggle") else FILL); var line := 24.0 * u if not (i.over or i.kind == "paint") else 17.0 * u; var pad := PAD * u
	var left := r.size.x - pad * 2.0; if i.kind in ["choice", "steps", "slide"] and not i.over: left = i.parts[0].position.x - pad
	elif i.kind == "toggle": left -= 60.0 * u
	_put(_text, o.x + pad, o.y + line, i.text, 18.0, Hud.WHITE, 0, left)
	match i.kind:
		"toggle": var t := Rect2(o + i.parts[0].position, i.parts[0].size); var on := i.at == 1; _box(t, Hud.YELLOW if on else Color(1, 1, 1, 0.20), 13.0); _list.draw_circle(Vector2(t.end.x - 13.0 * u if on else t.position.x + 13.0 * u, t.get_center().y), 10.0 * u, Hud.INK if on else Hud.WHITE, true, -1.0, true)
		"choice":
			var all := Rect2(o + i.parts[0].position, i.parts[-1].end - i.parts[0].position); _box(all, Color(0, 0, 0, 0.30), 6.0); var over: int = _part(i, _at_mouse) if lit == 1 else (_down.part if lit == 2 else -1)
			for k in i.parts.size():
				var p := Rect2(o + i.parts[k].position, i.parts[k].size); var on := k == i.at; if on: _box(p.grow(-2.0 * u), Hud.YELLOW, 5.0)
				elif k == over: _box(p.grow(-2.0 * u), Color(1, 1, 1, 0.16 if lit == 1 else 0.3), 5.0)
				_put(_bold, p.get_center().x, p.get_center().y, i.values[k], 17.0, Hud.INK if on else Color(Hud.WHITE, 0.86), 1, p.size.x - 10.0 * u)
		"slide":
			var t := Rect2(o + i.parts[0].position, i.parts[0].size); var y := t.get_center().y; var x := t.position.x + t.size.x * i.at / maxf(i.values.size() - 1, 1); _box(Rect2(t.position.x, y - 3.0 * u, t.size.x, 6.0 * u), Color(1, 1, 1, 0.22), 3.0); _box(Rect2(t.position.x, y - 3.0 * u, x - t.position.x, 6.0 * u), Hud.YELLOW, 3.0)
			_list.draw_circle(Vector2(x, y), (11.0 if _down.get("item") != i or _down.moved != "value" else 14.0) * u, Hud.WHITE, true, -1.0, true); _put(_bold, r.end.x - pad, o.y + line, i.values[i.at], 18.0, Hud.WHITE, 2)
		"steps":
			for k in 2: var p := Rect2(o + i.parts[k].position, i.parts[k].size).grow(-2.0 * u); var down: bool = lit == 2 and _down.part == k; _box(p, Color(1, 1, 1, 0.36 if down else (0.24 if lit == 1 and _part(i, _at_mouse) == k else 0.13)), 6.0); _arrow(p.get_center(), -1.0 if k == 0 else 1.0, Hud.WHITE)
			var a := i.parts[0].end.x; var b := i.parts[1].position.x; _put(_bold, o.x + (a + b) * 0.5, o.y + i.parts[0].get_center().y, i.values[i.at], 18.0, Hud.WHITE, 1, b - a - 6.0 * u)
		"paint":
			_put(_bold, r.end.x - pad, o.y + line, i.values[i.at], 17.0, Hud.WHITE, 2, r.size.x * 0.6)
			for k in i.parts.size():
				var c := o + i.parts[k].get_center(); var two: Array = i.ids[k]; if k == i.at: _list.draw_circle(c, 20.5 * u, Hud.YELLOW, true, -1.0, true); _list.draw_circle(c, 17.8 * u, GROUND, true, -1.0, true)
				_list.draw_circle(c, 15.5 * u, two[0], true, -1.0, true); var half := PackedVector2Array(); for q in 17: half.append(c + Vector2.from_angle(-PI * 0.25 + PI * q / 16.0) * 15.5 * u)
				_list.draw_colored_polygon(half, two[1]); _list.draw_arc(c, 15.5 * u, 0, TAU, 32, Color(1, 1, 1, 0.35), 1.0 * u, true)
	if _by == KEYS and _on == i: _ring(r.grow(1.0 * u), Hud.YELLOW)

func _people(i: Item) -> void:
	var u := _u
	for k in i.parts.size():
		var r := Rect2(i.rect.position + i.parts[k].position, i.parts[k].size); var e: Dictionary = i.ids[k]; var c: Array = KartView.LIVERIES[e.livery]; var plate := Rect2(r.position + Vector2(5, 5) * u, Vector2(28, 24) * u); var x := plate.end.x + 8.0 * u; var y := r.get_center().y
		_box(r, Color(1, 1, 1, 0.20) if e.me else FILL, 6.0); _box(plate, c[0], 4.0); _box(Rect2(plate.position + Vector2(0, 20) * u, Vector2(28, 4) * u), c[1], 1.5); _put(_big, plate.get_center().x, plate.position.y + 10.5 * u, str(e.number), 16.0, Hud.INK if c[0].get_luminance() > 0.42 else Hud.WHITE, 1, 26.0 * u)
		var said: float = _wide_(_text, e.said, 12.5) + 8.0 * u if e.said else 0.0; if said: _put(_text, r.end.x - 8.0 * u, y, e.said, 12.5, Color(Hud.WHITE, 0.66), 2)
		_put(_bold, x, y, e.name, 16.0, Hud.YELLOW if e.me else Hud.WHITE, 0, r.end.x - 8.0 * u - x - said)

## The outline of a track, as large as fits.
func _map(id: String, room: Rect2, c: Color, thick: float) -> void:
	var it: Dictionary = _maps.get(id, {}); if it.is_empty(): return
	var q: Array = it.points; var lo := Vector2(it.box[0], it.box[1]); var far := Vector2(it.box[2], it.box[3]) - lo; var s := minf(room.size.x / far.x, room.size.y / far.y); var from := room.get_center() - far * s * 0.5; var way := PackedVector2Array()
	for n in range(0, q.size(), 2): way.append(from + (Vector2(q[n], q[n + 1]) - lo) * s)
	way.append(way[0]); _list.draw_polyline(way, c, thick * _u, true)

func _tick(p: Vector2, c: Color) -> void: _pen.draw_polyline(PackedVector2Array([p + Vector2(-5.5, 0) * _u, p + Vector2(-1.5, 4.5) * _u, p + Vector2(6, -4.5) * _u]), c, 2.8 * _u, true)
func _lock(p: Vector2, c: Color) -> void: _pen.draw_arc(p + Vector2(0, -1.5) * _u, 3.6 * _u, PI, TAU, 12, c, 1.8 * _u, true); _box(Rect2(p + Vector2(-5.5, -1.0) * _u, Vector2(11, 8) * _u), c, 1.8)
func _trophy(p: Vector2, c: Color) -> void:
	_pen.draw_arc(p + Vector2(0, -3.5) * _u, 6.0 * _u, 0.0, PI, 14, c, 1.6 * _u, true); _pen.draw_colored_polygon(PackedVector2Array([p + Vector2(-4.6, -6.5) * _u, p + Vector2(4.6, -6.5) * _u, p + Vector2(3.6, 0) * _u, p + Vector2(1.2, 2.4) * _u, p + Vector2(-1.2, 2.4) * _u, p + Vector2(-3.6, 0) * _u]), c)
	_box(Rect2(p + Vector2(-1, 2) * _u, Vector2(2, 3.5) * _u), c, 0.0); _box(Rect2(p + Vector2(-4, 5) * _u, Vector2(8, 2) * _u), c, 0.8)

func _cups(i: Item) -> void:
	var u := _u; var lit := _lit(i); var over: int = _part(i, _at_mouse) if lit == 1 else (_down.part if lit == 2 else -1)
	for k in i.parts.size():
		var p := Rect2(i.rect.position + i.parts[k].position, i.parts[k].size); var e: Dictionary = i.ids[k]; var on := k == i.at; var shut: bool = e.state == "locked"; var x := p.position.x + 11.0 * u; var icon := Vector2(p.end.x - 16.0 * u, p.position.y + 39.0 * u); var room := p.size.x - 22.0 * u
		_box(p, Color(1, 1, 1, 0.20 if on else ([0.085, 0.16, 0.30][lit] if k == over else 0.085))); var ink := Color(Hud.WHITE, 0.55 if shut else 1.0)
		_put(_bold, x, p.position.y + 19.0 * u, e.name, 18.0, ink, 0, room); _put(_text, x, p.position.y + 40.0 * u, e.said, 14.0, Hud.YELLOW if e.state in ["on", "won"] else Color(ink, ink.a * 0.8), 0, room - (18.0 * u if e.state in ["won", "top", "locked"] else 0.0))
		match e.state:
			"locked": _lock(icon, ink)
			"top": _tick(icon, Hud.WHITE)
			"won": _trophy(icon, Hud.YELLOW)
		if on: _ring(p, Hud.YELLOW)
		if on and _by == KEYS and _on == i: _ring(p.grow(-4.0 * u), Hud.WHITE, 4.0)

func _rounds(i: Item) -> void:
	var u := _u; var lit := _lit(i); var over: int = _part(i, _at_mouse) if lit == 1 else (_down.part if lit == 2 else -1)
	for k in i.parts.size():
		var p := Rect2(i.rect.position + i.parts[k].position, i.parts[k].size); var e: Dictionary = i.ids[k]; var now: bool = e.state == "next"; var c := Color(Hud.WHITE, 1.0 if now else (0.5 if e.state == "done" else 0.8)); _box(p, Color(1, 1, 1, [0.20, 0.28, 0.38][lit if k == over else 0] if now else 0.06))
		_map(e.track, Rect2(p.position + Vector2(26, 9) * u, Vector2(p.size.x - 52.0 * u, 36.0 * u)), Hud.YELLOW if now else c, 2.0)
		_put(_bold, p.get_center().x, p.position.y + 58.0 * u, Track.ALL[e.track], 15.0, c, 1, p.size.x - 10.0 * u); _put(_bold if e.state == "done" else _text, p.get_center().x, p.position.y + 76.0 * u, e.said, 13.5, Hud.YELLOW if e.state == "done" else Color(c, c.a * 0.8), 1, p.size.x - 10.0 * u)
		_put(_big, p.position.x + 11.0 * u, p.position.y + 13.0 * u, str(k + 1), 15.0, Hud.YELLOW if now else Color(c, c.a * 0.7), 1)
		if now: _ring(p, Hud.YELLOW)
		if now and _by == KEYS and _on == i: _ring(p.grow(-4.0 * u), Hud.WHITE, 4.0)

func _cards(i: Item) -> void:
	var u := _u; var o := i.rect.position; var lit := _lit(i); var over: int = _part(i, _at_mouse) if lit == 1 else (_down.part if lit == 2 else -1); var end := _end_at(i, _inside(i, _at_mouse).x) if lit else 0
	if end: over = -1
	for k in i.parts.size():
		var p := i.parts[k]; p.position += o - Vector2(i.slid, 0); if p.end.x < 0.0 or p.position.x > i.rect.size.x: continue
		var on := k == i.at; _box(p, Color(1, 1, 1, 0.20 if on else ([0.085, 0.16, 0.30][lit] if k == over else 0.085))); var room := Rect2(p.position + Vector2(12, 9) * u, p.size - Vector2(24, 40) * u); _map(i.ids[k], room, Hud.YELLOW if on else Color(1, 1, 1, 0.78), 2.4)
		_put(_bold, p.get_center().x, p.end.y - 16.0 * u, i.values[k], 16.0, Hud.WHITE if on else Color(Hud.WHITE, 0.86), 1, p.size.x - 12.0 * u)
		if on: _ring(p, Hud.YELLOW)
		if on and _by == KEYS and _on == i: _ring(p.grow(-4.0 * u), Hud.WHITE, 4.0)
	if main.controls.device == Controls.TOUCH: return
	for way: int in [-1, 1]:      # Arrows for a mouse, where there are more
		var x := 19.0 * u if way < 0 else i.rect.size.x - 19.0 * u; if _end_at(i, x) != way: continue
		var c := o + Vector2(x, i.rect.size.y * 0.5); _list.draw_circle(c, 16.0 * u, Color(GROUND, 0.9), true, -1.0, true); _list.draw_circle(c, 16.0 * u, Color(1, 1, 1, [0.16, 0.34, 0.5][lit] if end == way else 0.16), true, -1.0, true); _arrow(c, way, Hud.WHITE)
