class_name Lineup
extends Node
## Everyone who is in your room: their own karts and drivers in rows behind its page, with their names over their heads, and a short list on it.

var main: Node
var _karts := {}             ## Player to {view, sim, tag, look, at, track}. Yours has no view: it is the one that always stands there
var _said := ""              ## What the page shows now
var _wide := 0.0             ## How many rows the camera has made room for

## One for each person, in the order in which everybody sees them. After the qualifying that is the order on the grid.
func people() -> Array:
	var net: Net = main.net; var all := net.here().duplicate(); var line: Array = net.dl.shared.line if net.lined_up() else []
	if line: all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return posmod(line.find(a.id), 1000) < posmod(line.find(b.id), 1000))      # Who came since is last
	var grid := []
	for p: Dictionary in all:
		var e := net._entry(p, grid); e.me = bool(p.isMe); e.said = _state(net, p, line); grid.append(e)
	return grid

func _state(net: Net, p: Dictionary, line: Array) -> String:
	var s: Array[String] = []; var at := line.find(p.id)
	if at >= 0: s.append("P%d" % (at + 1))
	if p.isHost and not net.open_to_all: s.append("Host")
	if p.get("away", false): s.append("Away")
	elif not p.has("look"): s.append("Joining")
	elif not net.can_race(p): s.append("Loading")
	return ", ".join(s)

## The list, for the page of the room.
func cards(menu: Menu) -> void:
	var all := people(); _said = str(all); menu.head("PLAYERS  %d/%d" % [all.size(), Net.SEATS]); menu.lineup(all)

# --- the karts

func clear() -> void:
	if _all.is_empty() and _karts.is_empty(): return
	if _karts: main.show_kart.colour(main.opt.livery, main.opt.style, main.opt.number); main.show_kart.trophies(main.opt.helmet, main.opt.plate)
	_all = []; _look_in = 0.0
	for id: String in _karts: _drop(id)
	_karts.clear(); _said = ""; _wide = 0.0; _side = 0.0

func _drop(id: String) -> void:
	if _karts[id].view: _karts[id].view.queue_free()
	_karts[id].tag.queue_free()

## Every frame while the page of the room is open. One new kart at a time, so that a full room does not hold up the picture.
var _all: Array = []
var _look_in := 0.0
var _turn := 0
func stand(delta: float) -> void:
	_look_in -= delta; _turn += 1
	if _look_in <= 0.0:
		_look_in = 0.25; _all = people()
		if _said != str(_all): main._net_changed()      # Somebody chose other colours, or has the track now
	var made := false; var k := 0; var ids := _all.map(func(e: Dictionary) -> String: return e.id)
	for id: String in _karts.keys(): if id not in ids: _drop(id); _karts.erase(id)
	for e: Dictionary in _all:
		var look := [e.livery, e.style, e.number, e.helmet, e.plate]
		if not _karts.has(e.id):
			if made: continue
			made = not e.me; var v: KartView = null
			if not e.me: v = KartView.new(); add_child(v); v.setup(e.livery, e.style, e.number)
			_karts[e.id] = {view = v, sim = null, tag = _tag(), look = [], at = -1, track = null}
		var it: Dictionary = _karts[e.id]; var v: KartView = it.view if it.view else main.show_kart
		if it.look != look: it.look = look; v.colour(e.livery, e.style, e.number); v.trophies(e.helmet, e.plate); it.tag.get_theme_stylebox("normal").border_color = Hud._seen(KartView.LIVERIES[e.livery][0])      # Two never look the same, so yours may have other colours here
		it.tag.text = e.name + ("  (%s)" % e.said.to_lower() if e.said in ["Away", "Joining", "Loading"] else "")
		if e.me: it.at = -1; continue
		k += 1
		if it.at != k or it.track != main.track: it.at = k; it.track = main.track; it.sim = _sim(k); v.update(it.sim, 0.016, NEXT[main.picture.level > 1])
		elif (_turn + k) % 2 == 0: v.update(it.sim, delta * 2.0, maxf(v.position.distance_to(main.cam.global_position), 0.0 if k <= WHOLE[main.picture.level > 1] else KartView.NEAR + 1.0))      # They only sit there: each on every second picture, and few with all their parts
	_side = lerpf(_side, -0.4 if _karts.size() == 2 else 0.0, 1.0 - exp(-delta * 3.0)); _wide = lerpf(_wide, _far(_karts.size()), 1.0 - exp(-delta * 3.0))

const WHOLE := {true: 3, false: 2}      ## How many of the others are drawn with every part: on the finer levels, and on the others
const NEXT := {true: 0.0, false: 9.0}
const ROWS := [1, 2, 3, 4, 3, 4, 3]     ## You alone in front, then as many as fit beside each other
## Where somebody stands: how far to the right, and behind you.
static func spot(k: int) -> Vector2:
	var row := 0
	while k >= ROWS[row]: k -= ROWS[row]; row += 1
	return Vector2(((ROWS[row] - 1) * 0.5 - k) * (2.7 if row == 1 else 1.75), row * 2.0)      # The first two so far out that you don't hide them. From the right, where the page leaves the most room

func _sim(k: int) -> KartSim:
	var t: Track = main.track; var s := KartSim.new(); s.track = t; var q := spot(k); var at := t.length - 12.0 - q.y; s.reset(t.place(at, t.at(t.lane, at) + q.x), t.heading(at)); s.held = true
	for i in 40: s.advance(1.0 / 60, 4)
	return s

## How many rows there are to see, up to three and a bit: the camera goes back and up for them.
static func _far(n: int) -> float: return 0.0 if n < 2 else minf(spot(n - 1).y / 2.0, 3.0 + spot(n - 1).y * 0.05)
func out() -> float: return _wide * 1.1
func high() -> float: return _wide * 0.72
func middle() -> Vector3: return main.show_sim.basis.z * (_wide * 0.75) + main.show_sim.basis.x * _side

var _side := 0.0             ## With one other person the two of you are the middle

func _tag() -> Label:
	var l := Label.new(); var b := StyleBoxFlat.new(); b.bg_color = Color(Hud.GLASS, 0.72); b.set_corner_radius_all(4); b.border_width_left = 4; b.content_margin_left = 10.0; b.content_margin_right = 7.0; b.content_margin_top = 1.0; b.content_margin_bottom = 1.0
	l.add_theme_stylebox_override("normal", b); l.add_theme_color_override("font_color", Hud.WHITE); l.add_theme_font_override("font", main.menu._bold); main._ui.add_child(l); return l

## The names over their heads, where the page leaves room. One that would lie over a nearer one goes above it.
func names() -> void:
	var cam: Camera3D = main.cam; var seen: Vector2 = main.menu.size; var up := seen.y > seen.x; var room := Rect2(0, 0, seen.x, main.menu._view.position.y) if up else Rect2(main.menu._view.end.x + 12.0, 0, seen.x - main.menu._view.end.x - 14.0, seen.y); var taken: Array[Rect2] = []
	var title := Rect2(main.menu._head.position, Vector2(main.menu._head.size.x * 0.45, 41.0 * main.menu._u)); taken.append(title)
	for i: Menu.Item in main.menu._dock: if not up: taken.append(i.rect)
	var all := _karts.values(); all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	for it: Dictionary in all:
		var v: KartView = it.view if it.view else main.show_kart; var p := v.global_position + Vector3(0, 0.92, 0); var l: Label = it.tag; l.visible = not cam.is_position_behind(p)
		if not l.visible: continue
		var px := int(clampf(21.0 - p.distance_to(cam.global_position) * 0.8, 11.0, 17.0) * main.menu._u); if l.get_theme_font_size("font_size") != px: l.add_theme_font_size_override("font_size", px)
		var q := Picture.on_screen(cam, p); var z := l.get_minimum_size(); var box := Rect2(q - Vector2(z.x * 0.5, z.y), z)
		if box.intersects(title) and title.end.y - box.position.y < z.y * 2.2: box.position.y = title.end.y + 1.0
		for i in 2: if taken.any(func(o: Rect2) -> bool: return o.intersects(box)): box.position.y -= z.y + 2.0      # Somebody stands right in front of them
		l.size = z; l.position = box.position; if not room.encloses(box) or taken.any(func(o: Rect2) -> bool: return o.intersects(box)): l.visible = false
		else: taken.append(box)
