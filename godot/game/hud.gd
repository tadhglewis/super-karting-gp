class_name Hud
extends Control
## What you see over the picture while racing, drawn here. One typeface, dark glass, white words. Yellow is always you. Colour otherwise means that something needs you.

const YELLOW := Color(0.96, 0.73, 0.05)
const INK := Color(0.035, 0.04, 0.045)
const DARK := Color(0.035, 0.04, 0.045, 0.66)
const GLASS := Color(0.030, 0.034, 0.040, 0.58)
const SOFT := Color(0.97, 0.97, 0.95, 0.62)
const WHITE := Color(0.97, 0.97, 0.95)
const RED := Color(0.90, 0.13, 0.08)
const GREEN := Color(0.15, 0.78, 0.30)
static var pt := 1.0                  ## How many units of the picture make one point, which is about the same size on every screen
static var safe := Vector4.ZERO       ## What the notch, round corners and the home bar take at the left, top, right and bottom
static var words := 1.0               ## How much bigger the player set the text of their phone
static var small := false             ## A phone
var _k := 1.0
var _o := Vector2.ZERO
var _c := 1.0             ## Points to the units used here
var _stack := 0.0         ## Where the next thing in the middle goes
var race: Race
var controls: Controls
var inside := true
var scale_up := 1.0
var ghost: Ghost
var note := ""
var note_sub := ""
var note_for := 0.0
var note_kind := 0        ## 0 plain, 1 bad, 2 good
var said := ""
var said_for := 0.0
var big := ""
var big_for := 0.0
var watch := ""
var _bold: Font = load("res://fonts/BarlowCondensed-Bold.ttf")
var _head: Font = load("res://fonts/BarlowCondensed-ExtraBoldItalic.ttf")
var _text: Font = load("res://fonts/BarlowCondensed-SemiBold.ttf")
var _map := PackedVector2Array()
var _map_of: Track
var _lo := Vector2.ZERO
var _hi := Vector2.ZERO
var _was := 0          ## The place a moment ago, to show a change
var _pulse := 0.0
var _up := true
var _sb := StyleBoxFlat.new()

func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func tell(text: String, sub := "", kind := 0, secs := 3.6) -> void: note = text; note_sub = sub; note_kind = kind; note_for = secs

var _odd := false
func _process(delta: float) -> void:
	note_for -= delta; said_for -= delta; big_for -= delta
	_odd = not _odd
	if visible and _odd: queue_redraw()      # Every other picture is enough, and it is a third of what the game itself has to do for one

static func clock(t: float) -> String:
	if t <= 0.0: return "–:––.–––"
	return "%d:%06.3f" % [int(t) / 60, fmod(t, 60.0)]

func _box(r: Rect2, c: Color, round := 4.0) -> void: _sb.bg_color = c; _sb.set_corner_radius_all(int(round)); _pen.draw_style_box(_sb, r)
func _put(f: Font, p: Vector2, t: String, size: float, c: Color, align := 0) -> float:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x; _pen.draw_string(f, p - Vector2(w * align * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), c); return w

## Numbers that run: every digit takes the same room, so that nothing jumps about.
func _count(f: Font, p: Vector2, t: String, size: float, c: Color, align := 0) -> float:
	var d := f.get_string_size("0", 0, -1, int(size)).x; var w := 0.0; var each := PackedFloat32Array()
	for ch in t: var own := f.get_string_size(ch, 0, -1, int(size)).x; each.append(d if ch.is_valid_int() else own); w += each[-1]
	var x := p.x - w * align * 0.5
	for i in t.length(): _pen.draw_string(f, Vector2(x + (each[i] - f.get_string_size(t[i], 0, -1, int(size)).x) * 0.5, p.y), t[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), c); x += each[i]
	return w

## The map on a touchscreen, in points.
static func map_size() -> Vector2: return Vector2(88, 78) if small else Vector2(140, 125)

## Where something in the world is, in the units used here.
func _on(cam: Camera3D, p: Vector3) -> Vector2: return (Picture.on_screen(cam, p) - _o) / _k

## Everything sits on one grid: 18 from the edge, dark glass, white words, yellow only for you. On a touchscreen it goes by points, keeps out of the notch, leaves the middle of the top to the button of Devs Listened, and only shows your kart when something is wrong with it.
func _draw() -> void:
	if race == null or race.me == null: return
	var me := race.me; var touch := controls.device == Controls.TOUCH; var k := pt * (0.78 if small else 1.05) if touch else 1.0; _o = Vector2(safe.x, safe.y) if touch else Vector2.ZERO; _k = k; _c = pt / k; draw_set_transform(_o, 0.0, Vector2(k, k)); var z := (size - _o - (Vector2(safe.z, safe.w) if touch else Vector2.ZERO)) / k; var m := 18.0; var up := touch and z.y > z.x; var map := map_size() * _c if touch else Vector2(168, 150); var busy := me.pit == Racer.SERVICE
	_top(m, me, up); _stack = ((66.0 if not up else 130.0) * _c) if touch else 22.0
	_now_and_then("names", not race.practice and z.y > 420 and not (touch and busy and not up), _names, [m, m + 62, touch])
	if race.phase != Race.OVER: _tags(k, me); _behind(k, z, me, up); _to_pits(z, k, me)
	_minimap(Rect2(z.x - map.x - m, m, map.x, map.y), 13.0 if not touch else 9.0)
	if race.weather and not race.weather.dry(): _sky(Rect2(z.x - map.x - m - 60, m, 54, 50) if not touch else Rect2(m + 212, m + 62, 54, 50), me)      # On a touch screen the buttons are beside the map
	_now_and_then("kart", not touch or race.long or _trouble(me.sim), _kart, [Vector2(z.x - m - 44, z.y - 78), me, false] if not touch else [Vector2(z.x - m - 44, m + map.y + 84) if not up else Vector2(m + 46, m + (207 if not race.practice else 119)), me, up])
	if not inside and not busy: _speed(Vector2(z.x * 0.5 - (34.0 if up and me.sim.gears else 0.0), z.y - (26.0 if not up else 116.0 * _c)), me)
	_messages(z, me, touch, up)
	if busy: _nuts(z, me, touch, up)

## What does not have to be new in every picture is on a sheet of its own, drawn twelve times a second.
var _pen: CanvasItem = self
var _sheets := {}
func _now_and_then(what: String, on: bool, how: Callable, with: Array) -> void:
	if not _sheets.has(what):
		if not on: return
		var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.show_behind_parent = true; add_child(c); _sheets[what] = [c, with, _o, _k]
		c.draw.connect(func() -> void: if race and race.me: _pen = c; var it: Array = _sheets[what]; c.draw_set_transform(it[2], 0.0, Vector2(it[3], it[3])); how.callv(it[1]); _pen = self)
	var s: Array = _sheets[what]; var c_: Control = s[0]
	if c_.visible != on: c_.visible = on; s[1] = []
	if on and (Engine.get_process_frames() % 5 == _sheets.size() - 1 or s[1] != with or s[2] != _o or s[3] != _k): s[1] = with; s[2] = _o; s[3] = _k; c_.queue_redraw()
## A cloud, how hard it rains, and how wet the racing line is.
func _sky(r: Rect2, me: Racer) -> void:
	var w := race.weather; _box(r, GLASS); var c := r.position + Vector2(r.size.x * 0.5, 17); var grey := Color(WHITE, 0.92) if w.cloud > 0.6 else Color(WHITE, 0.7)
	if w.cloud < 0.6: draw_circle(c + Vector2(8, -5), 6.0, YELLOW)
	for q: Vector3 in [Vector3(-7, 1, 5), Vector3(-1, -3, 7), Vector3(7, 1, 5)]: draw_circle(c + Vector2(q.x, q.y), q.z, grey)
	draw_rect(Rect2(c + Vector2(-7, 1), Vector2(14, 5)), grey)
	for i in ceili(w.rain * 4.0): draw_line(c + Vector2(-7 + i * 4.6, 8), c + Vector2(-9 + i * 4.6, 14), Color(0.55, 0.78, 1.0), 1.8, true)
	var wet := w.line > 0.33; _put(_bold, r.position + Vector2(r.size.x * 0.5, 45), "WET" if wet else ("DAMP" if w.line > 0.08 else "DRY"), 15, Color(1.0, 0.62, 0.40) if wet != me.sim.wets and absf(w.line - 0.33) > 0.1 else WHITE, 1)      # Orange: the wrong tyres for it

## Whether the little kart has something to say.
func _trouble(s: KartSim) -> bool:
	if maxf(maxf(s.bumper, s.steering), maxf(s.bent_axle, s.engine)) > 0.25: return true
	for i in 4: if s.wear[i] > 0.58 or s.temp[i] > 101.5 or s.puncture[i] > 0.5 or s.strain[i] > KartSim.WARN: return true
	return false

## Place, lap and time in one line.
func _top(m: float, me: Racer, up := false) -> void:
	var x := m; var h := 50.0; var parts := []; var t := maxf(race.time - me.lap_from, 0.0) if race.phase == Race.GREEN and me.lap > 0 else 0.0
	parts.append(["LAP", str(maxi(me.lap, 1)) if race.practice else "%d/%d" % [clampi(me.lap, 1, race.laps), race.laps], 58.0]); if not up or race.practice: parts.append(["TIME", (clock(t) if t > 0.0 else "0:00.000"), 98.0])
	if race.session: var left := race.until - race.time; parts = [["PART", "%d/%d" % [race.session, race.parts], 48.0], ["ENDS IN" if left > 0.0 else "LAST LAP", "%d:%02d" % [maxf(left, 0.0) / 60, int(maxf(left, 0.0)) % 60], 78.0]]; if not up: parts.append(["TIME", (clock(t) if t > 0.0 else "0:00.000"), 98.0])
	if up and race.practice: parts.remove_at(0)      # Upright there is only room for one thing beside your place
	if me.best_lap > 0.0 and controls.device != Controls.TOUCH: parts.append(["BEST", clock(me.best_lap), 98.0])
	if race.practice and ghost and ghost.showing and me.lap > 0: parts.append(["GHOST", "%+.2f" % clampf(ghost.gap, -99.0, 99.0), 78.0])
	if me.penalty > 0: parts.append(["PENALTY", "+%ds" % me.penalty, 76.0])
	var first := 0.0 if race.practice else 92.0; var w := first + 6.0; for q: Array in parts: w += q[2]
	_box(Rect2(x, m, w, h), GLASS)
	if not race.practice:
		_pulse = move_toward(_pulse, 0.0, get_process_delta_time() * 1.4)
		if me.place != _was: _pulse = 1.0 if _was > 0 else 0.0; _up = me.place < _was; _was = me.place
		var c := WHITE.lerp(GREEN if _up else RED, _pulse); var w2 := _put(_head, Vector2(x + 13, m + 43), str(me.place), 50, c); _put(_bold, Vector2(x + 18 + w2, m + 43), "/%d" % race.racers.size(), 21, SOFT); x += first; draw_rect(Rect2(x - 6, m + 11, 1, h - 22), Color(1, 1, 1, 0.16))
	for q: Array in parts:
		_put(_text, Vector2(x + 7, m + 19), q[0], 13, SOFT); _count(_bold, Vector2(x + 7, m + 41), q[1], 24, Color(1.0, 0.42, 0.34) if q[0] == "PENALTY" or (q[0] == "GHOST" and ghost.gap > 0.0) or (q[0] == "TIME" and race.timed() and me.foul) else (Color(0.38, 0.90, 0.48) if q[0] == "GHOST" else WHITE)); x += q[2]

func _names(x: float, y: float, touch: bool) -> void:
	var list := race.order; var at := list.find(race.me); var show := mini(list.size(), 3 if touch else 5); var from := clampi(at - show / 2, 0, maxi(list.size() - show, 0)); var row := 24.0
	_box(Rect2(x, y, 206, show * row + 6), Color(GLASS, 0.66 if touch else 0.52))
	for i in range(from, from + show):
		var r := list[i]; var mine := r == race.me; var ry := y + 3 + (i - from) * row
		if mine: _pen.draw_rect(Rect2(x, ry, 206, row), Color(1, 1, 1, 0.13)); _pen.draw_rect(Rect2(x, ry, 3, row), YELLOW)
		var c := WHITE if mine else Color(WHITE, 0.82); _put(_bold, Vector2(x + 21, ry + 18), str(i + 1), 17, c if mine else SOFT, 1); _pen.draw_rect(Rect2(x + 34, ry + 6, 3, 12), _seen(KartView.LIVERIES[r.livery % KartView.LIVERIES.size()][0])); _put(_bold if mine else _text, Vector2(x + 44, ry + 18), r.name.left(17), 17, c)
		var g := ""
		if race.session < race.parts and race.session and i >= race.stay: _pen.draw_rect(Rect2(x, ry, 206, row), Color(RED, 0.20))      # Who would drop out now
		if race.session: g = "" if r.best_lap == 0.0 else (clock(r.best_lap) if i == 0 else "+%.2f" % (r.best_lap - list[0].best_lap))
		elif r.pit != Racer.TRACK: g = "PIT"
		elif r.finished: g = "OUT" if r.out else "FIN"
		elif not mine and race.phase == Race.GREEN:      # How far from you: what you have to catch, or who is catching you
			var d := r.done - race.me.done; g = "%+d L" % int(-d / race.track.length) if absf(d) > race.track.length else "%+.1f" % (-d / maxf(race.me.sim.speed() * 0.5 + 9.0, 9.0))
		_count(_text, Vector2(x + 198, ry + 18), g, 16, SOFT, 2)

const PIT := Color(0.16, 0.52, 1.0)
## Whether there is something the pits could do for me.
func pit_wanted(r: Racer) -> bool:
	if race.practice and not r.sim.puncture.has(1.0) or r.finished: return false
	var s := r.sim; return s.puncture.has(1.0) or r.orange_lap >= 0 or maxf(maxf(s.steering, s.bent_axle), maxf(s.engine, s.bumper)) > 0.5 or (race.long and r.stops == 0 and race.laps - r.lap <= 3) or r.told_tyres or r.told_fuel

## The way into the pits: a sign that hangs over the entry and says how far, only while you need it.
func _to_pits(z: Vector2, k: float, me: Racer) -> void:
	if me.pit != Racer.TRACK or not pit_wanted(me): return
	var cam: Camera3D = race.world.eye.get_camera_3d(); var way := fposmod(race.pits.from - me.s, race.track.length); if way > race.track.length - 25.0: way = 0.0
	var gate := race.pits.path[mini(race.pits.leaves + 4, race.pits.path.size() - 1)] + Vector3(0, 0.9, 0); var p := _on(cam, gate); var behind := cam.is_position_behind(gate); var here := not behind and Rect2(Vector2(60, 90), z - Vector2(120, 260)).has_point(p)
	var words := "PITS %d m" % (roundi(way / 10.0) * 10) if way > 15.0 else "PITS, NOW"; var w := _bold.get_string_size(words, 0, -1, 24).x + 58.0; var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	if not here or way > 160.0: p = Vector2(z.x * 0.5, _stack + 40.0); _stack += 44.0
	var r := Rect2(p - Vector2(w * 0.5, 40), Vector2(w, 34)); _box(r, Color(PIT.darkened(0.35), 0.92), 6); draw_rect(Rect2(r.position + Vector2(6, 5), Vector2(24, 24)), WHITE); _put(_head, r.position + Vector2(18, 26), "P", 26, PIT.darkened(0.3), 1); _put(_bold, r.position + Vector2(40, 26), words, 24, WHITE)
	if here and way <= 160.0: draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -4), p + Vector2(9, -4), p + Vector2(0, 8)]), Color(PIT, beat))
	elif way < 120.0: var c := r.position + Vector2(-20, 17); draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(6, -10), c + Vector2(6, 10)]), Color(PIT, beat))

## Who that is in front of you.
func _tags(k: float, me: Racer) -> void:
	if race.phase == Race.LIGHTS: return
	var cam: Camera3D = race.world.eye.get_camera_3d(); var list := []; var taken: Array[Rect2] = []; var eye := cam.global_position; var ahead := -cam.global_basis.z
	for r in race.racers:
		if r == me: continue
		var to := r.view.position - eye; var far := to.length_squared()
		if far < 1300.0 and to.dot(ahead) > 0.0: list.append([far, r.slot, r])
	list.sort()
	for q: Array in list:
		var r: Racer = q[2]
		var p := r.view.global_position; p.y += lerpf(0.72, 1.02, clampf((p.distance_to(cam.global_position) - 2.5) / 5.0, 0.0, 1.0)); var d := p.distance_to(cam.global_position); var m := race.temper.threat(r, me); var near := 4.4 if m == 0 else 1.6      # Who has a score to settle keeps their name on when they are right beside you
		if d < near or d > 34.0 or cam.is_position_behind(p): continue
		var a := clampf((34.0 - d) / 8.0, 0.0, 1.0) * clampf((d - near) / 1.2, 0.0, 1.0) * 0.92; var at := _on(cam, p); var size_ := int(clampf(19.0 - d * 0.22, 12.0, 18.0)); var n := r.name; var w := _bold.get_string_size(n, 0, -1, size_).x
		var box := Rect2(at + Vector2(-w * 0.5 - 13, -size_ - 3), Vector2(w + 20, size_ + 7))
		if taken.any(func(q: Rect2) -> bool: return q.intersects(box)): continue      # The nearest one is the one that counts
		taken.append(box); _box(box, Color(GLASS, 0.50 * a), 4); draw_rect(Rect2(at + Vector2(-w * 0.5 - 8, -size_ + 1), Vector2(4, size_ - 1)), Color(_seen(KartView.LIVERIES[r.livery % KartView.LIVERIES.size()][0]), a)); _put(_bold, at + Vector2(-w * 0.5 + 1, 0), n, size_, Color(WHITE, a))
		# Who has a score to settle carries a red mark, which beats when they are on their way
		if m > 0: var c := at + Vector2(-w * 0.5 - 22, -size_ * 0.36); var b := 1.0 if m == 1 else 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.018); draw_circle(c, 7.5 if m == 1 else 7.5 + 2.0 * b, Color(0.90, 0.09, 0.05, a * (0.8 if m == 1 else b))); _put(_bold, c + Vector2(0, 5), "!", 15, Color(WHITE, a), 1); draw_arc(c, 10.5, -PI / 2, -PI / 2 + TAU * maxf(race.temper.anger(r, me), 0.04), 20, Color(1.0, 0.42, 0.30, a), 2.2, true)

## Who is coming for you and can't be seen yet: a red arrow at the bottom, on the side they are on.
func _behind(_unused: float, z: Vector2, me: Racer, up: bool) -> void:
	var cam: Camera3D = race.world.eye.get_camera_3d()
	for r: Racer in race.racers:
		var m := race.temper.threat(r, me); if m == 0 or r.pit != Racer.TRACK: continue
		var p := r.view.global_position; var d := p.distance_to(me.view.global_position); if d > (26.0 if m == 2 else 13.0) or r.done > me.done + 1.5: continue
		var in_view := not cam.is_position_behind(p) and Rect2(30, 30, z.x - 60, z.y - 150).has_point(_on(cam, p + Vector3(0, 0.6, 0)))
		if in_view: continue
		var side := cam.global_basis.x.dot(p - cam.global_position); var beat := 0.7 if m == 1 else 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.018); var c := Vector2(clampf(z.x * 0.5 + side * z.x * 0.075, 150.0, z.x - 260.0), z.y - (116.0 if not up else 200.0 * _c)); var a := clampf((26.0 - d) / 8.0, 0.0, 1.0) * beat; var w := _bold.get_string_size(r.name, 0, -1, 15).x
		if absf(c.x - z.x * 0.5) < 150.0: c.x = z.x * 0.5 + (150.0 if side > 0.0 else -150.0)      # Not over the speed
		_box(Rect2(c + Vector2(-w * 0.5 - 24, -17), Vector2(w + 34, 25)), Color(0.72, 0.06, 0.03, 0.82 * a), 5); draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.5 - 18, -10), c + Vector2(-w * 0.5 - 6, -10), c + Vector2(-w * 0.5 - 12, 1)]), Color(WHITE, a)); _put(_bold, c + Vector2(-w * 0.5, 1), r.name, 15, Color(WHITE, a))

## A kart's colour, light enough for a dark ground.
static func _seen(c: Color) -> Color: return c.lightened(clampf(0.7 - c.get_luminance(), 0.08, 0.5))

## The map is drawn on two sheets of its own: the track once, and the karts on every second picture. With twenty of them it was the dearest thing on the screen.
var _sheet: Control
var _karts: Control
var _drawn := []
func _minimap(r: Rect2, edge := 13.0) -> void:
	if _sheet == null:
		_sheet = Control.new(); _karts = Control.new()
		for c: Control in [_sheet, _karts]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.show_behind_parent = true; add_child(c)
		_sheet.draw.connect(func() -> void: if race and race.me: _map_track(_sheet, _drawn[0], _drawn[1])); _karts.draw.connect(func() -> void: if race and race.me: _map_karts(_karts, _drawn[0]))
	var now := [r, edge, pit_wanted(race.me), _o, _k, race.flags.has(2) or race.flags.has(3), race.track]
	if now != _drawn or now[5]:
		if _drawn and _drawn[6] != race.track: _map.clear()
		_drawn = now; for c: Control in [_sheet, _karts]: c.position = _o; c.scale = Vector2(_k, _k)
		_sheet.queue_redraw()
	if Engine.get_process_frames() % 2 == 0: _karts.queue_redraw()

func _map_track(on: Control, r: Rect2, edge: float) -> void:
	var t := race.track
	if _map_of != t:
		_map_of = t; _map.clear()
		for i in range(0, t.n, 3): _map.append(Vector2(t.points[i].x, t.points[i].z))
		_map.append(_map[0]); _lo = Vector2(1e9, 1e9); _hi = -_lo
		for p in _map: _lo = _lo.min(p); _hi = _hi.max(p)
	var k := minf(r.size.x / (_hi.x - _lo.x), r.size.y / (_hi.y - _lo.y)); var o := Vector2(r.end.x - (_hi.x - _lo.x) * k - 6, r.position.y + 8); var to := func(p: Vector3) -> Vector2: return o + (Vector2(p.x, p.z) - _lo) * k
	var line := PackedVector2Array(); for p in _map: line.append(o + (p - _lo) * k)
	var all := Rect2(o, (_hi - _lo) * k).grow(edge); _sb.bg_color = Color(GLASS, 0.46); _sb.set_corner_radius_all(10); on.draw_style_box(_sb, all); on.draw_polyline(line, Color(0, 0, 0, 0.55), 6.5, true); on.draw_polyline(line, Color(0.93, 0.94, 0.95), 3.4, true)
	var way := PackedVector2Array(); for i in range(0, race.pits.path.size(), 4): way.append(to.call(race.pits.path[i]))
	on.draw_polyline(way, PIT, 3.0 if pit_wanted(race.me) else 2.0, true)
	var d := (line[1] - line[line.size() - 2]).normalized(); var side := Vector2(-d.y, d.x) * 6.0; on.draw_line(line[0] - side, line[0] + side, WHITE, 2.4, true)
	for f in race.flags.size(): if race.flags[f] in [2, 3]: var i := int(float(race.world.panels[f].s)) % t.n; on.draw_circle(to.call(t.points[i]), 7.0, Color(YELLOW, 0.35 + 0.25 * sin(Time.get_ticks_msec() * 0.01)), true, -1.0, true)

func _map_karts(on: Control, r: Rect2) -> void:
	if _map.is_empty(): return
	var t := race.track; var k := minf(r.size.x / (_hi.x - _lo.x), r.size.y / (_hi.y - _lo.y)); var o := Vector2(r.end.x - (_hi.x - _lo.x) * k - 6, r.position.y + 8); var to := func(p: Vector3) -> Vector2: return o + (Vector2(p.x, p.z) - _lo) * k
	var me: Vector2 = to.call(race.me.sim.pos); var ahead := -race.me.sim.basis.z; var go := Vector2(ahead.x, ahead.z).normalized(); var out := Vector2(-go.y, go.x)      # You are an arrow that points where you point
	var many := race.racers.size() > 12; var order := []; var near := [0, 0]
	for r2 in race.racers: if r2 != race.me and not (r2.out and not r2.finished): order.append([r2.sim.pos.distance_squared_to(race.me.sim.pos), r2.slot, r2])
	if race.guide.car and race.guide.car.view.visible: on.draw_circle(to.call(race.guide.car.sim.pos), 7.0, Color(0.98, 0.62, 0.04), true, -1.0, true); on.draw_circle(to.call(race.guide.car.sim.pos), 3.0, INK, true, -1.0, true)
	order.sort()
	for q: Array in order:
		var r2: Racer = q[2]
		var c: Color = KartView.LIVERIES[r2.livery % KartView.LIVERIES.size()][0]; var at: Vector2 = to.call(r2.sim.pos)
		if near.max() < 5 and at.distance_to(me) < 12.0 + 6.0 * near.max(): var side2 := int((r2.sim.pos - race.me.sim.pos).dot(ahead) < 0.0); at = to.call(t.place(race.me.s + (13.0 + near[side2] * 6.5) / k * (-1.0 if side2 else 1.0), 0.0)); near[side2] += 1      # Close together: lined up in front of your arrow and behind it, so that you see them all
		on.draw_circle(at, 4.6 if many else 5.8, Color(0.02, 0.02, 0.02, 0.95), true, -1.0, true); on.draw_circle(at, 3.4 if many else 4.3, _seen(c), true, -1.0, true)
	for q: Array in [[1.35, Color(0.02, 0.02, 0.02, 0.95)], [1.0, YELLOW]]: var u: float = q[0]; on.draw_colored_polygon(PackedVector2Array([me + go * 9 * u, me + (-go * 6 + out * 5.6) * u, me - go * 3 * u, me + (-go * 6 - out * 5.6) * u]), q[1])

## Your kart from above. Quiet as long as all is well. What is hot, worn or bent lights up, and says so.
func _kart(c: Vector2, me: Racer, up := false) -> void:
	var s := me.sim; var ink := Color(WHITE, 0.50); _box(Rect2(c + Vector2(-46, -57), Vector2(92, 112 if not race.long else 136)), Color(GLASS, 0.40), 12); var words := ""; var worst := 0.0; var beat := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.014)
	var hurt := func(v: float) -> Color: return ink if v < 0.08 else Color(YELLOW, 0.9).lerp(RED.lightened(0.15), clampf((v - 0.15) * 1.8, 0, 1))
	var part := func(p: Array, col: Color) -> void:
		var q := PackedVector2Array()
		for a: Array in p: q.append(c + Vector2(a[0], a[1]))
		_pen.draw_colored_polygon(q, Color(col, col.a * (0.55 if col == ink else 0.9))); q.append(q[0]); _pen.draw_polyline(q, Color(col, minf(col.a * 1.9, 1.0)), 1.2, true)
	part.call([[-13, -49], [13, -49], [22, -44], [20, -37], [7, -39], [5, -24], [-5, -24], [-7, -39], [-20, -37], [-22, -44]], hurt.call(s.bumper))      # Nose
	for d: float in [-1.0, 1.0]: part.call([[d * 12, -15], [d * 24, -13], [d * 25, 10], [d * 13, 13]], hurt.call(s.pod_l if d < 0.0 else s.pod_r))      # Pods
	_pen.draw_line(c + Vector2(-21, -29), c + Vector2(21, -29), hurt.call(s.steering), 2.0, true); _pen.draw_line(c + Vector2(-23, 29), c + Vector2(23, 29), hurt.call(s.bent_axle), 2.6, true); part.call([[-23, 42], [23, 42], [21, 47], [-21, 47]], hurt.call(s.tail))
	part.call([[-8, -6], [8, -6], [10, 14], [7, 19], [-7, 19], [-10, 14]], ink); _pen.draw_arc(c + Vector2(0, -11), 6.5, 0, TAU, 24, Color(WHITE, 0.55), 1.6, true); part.call([[11, 15], [20, 15], [20, 25], [11, 25]], hurt.call(s.engine))
	for i in 4:
		var w := 9.0 if i < 2 else 12.0; var h := 19.0; var x := (-1.0 if i % 2 == 0 else 1.0) * (29.0 if i < 2 else 31.0); var p := c + Vector2(x - w * 0.5, (-29.0 if i < 2 else 29.0) - h * 0.5); var worn := clampf(s.wear[i], 0, 1); var hot := clampf((s.temp[i] - 96.0) / 22.0, 0, 1); var flat: bool = s.puncture[i] > 0.5; var bad := maxf(maxf(hot, clampf((worn - 0.45) * 1.9, 0, 1)), 1.0 if flat or s.strain[i] > KartSim.WARN else 0.0)
		var col := Color(WHITE, 0.62) if bad < 0.05 else Color(YELLOW, 0.95).lerp(RED.lightened(0.12), clampf(bad * 1.3 - 0.3, 0, 1)); if s.temp[i] < 42.0 and bad < 0.05: col = Color(0.55, 0.78, 1.0, 0.75)      # Cold
		if flat or s.strain[i] > KartSim.WARN: col.a = beat
		_box(Rect2(p, Vector2(w, h)), Color(0.02, 0.02, 0.02, 0.55), 3); var left := 0.12 if flat else 1.0 - worn; _box(Rect2(p + Vector2(0, h * (1.0 - left)), Vector2(w, h * left)), col, 3)
		if s.wets: for j in 3: _pen.draw_line(p + Vector2(1, 6 + j * 5), p + Vector2(w - 1, 3 + j * 5), Color(0, 0, 0, 0.75), 1.3)      # Grooves
		if bad > worst + 0.05 and bad > 0.25: worst = bad; words = ["FRONT LEFT", "FRONT RIGHT", "REAR LEFT", "REAR RIGHT"][i] + (" FLAT" if flat else (" GOING" if s.strain[i] > KartSim.WARN else (" HOT" if hot >= (worn - 0.45) * 1.9 else " WORN")))
	for q: Array in [[s.bumper, "NOSE GONE" if s.bumper >= KartSim.OFF else ("NOSE LOOSE" if s.bumper > KartSim.LOOSE else "NOSE BENT")], [s.steering, "STEERING BENT"], [s.bent_axle, "AXLE BENT"], [s.engine, "ENGINE HURT"], [s.tail * 0.6, "REAR BUMPER GONE" if s.tail >= KartSim.OFF else "REAR BUMPER LOOSE"], [maxf(s.pod_l, s.pod_r) * 0.6, "SIDE POD GONE" if maxf(s.pod_l, s.pod_r) >= KartSim.OFF else "SIDE POD LOOSE"]]: if q[0] > 0.25 and q[0] > worst: worst = q[0]; words = q[1]
	if words and not (up and note_for > 0.0): var w := _text.get_string_size(words, 0, -1, 15).x + 16; var at := c + Vector2(-52 - w if not up else -46.0, 6 if not up else 76); _box(Rect2(at + Vector2(0, -16), Vector2(w, 23)), GLASS); _put(_text, at + Vector2(8, 1), words, 15, WHITE)
	if race.long: var f := s.fuel / KartSim.CAPACITY; var low := me.told_fuel; _pen.draw_rect(Rect2(c + Vector2(-34, 56), Vector2(68, 3)), Color(1, 1, 1, 0.22)); _pen.draw_rect(Rect2(c + Vector2(-34, 56), Vector2(68 * f, 3)), RED if low else Color(WHITE, 0.8)); _put(_text, c + Vector2(0, 73), "%.1f L" % s.fuel, 14, WHITE if low else SOFT, 1)

func _speed(c: Vector2, me: Racer) -> void:
	var r := clampf(me.sim.revs() / me.sim.most_revs(), 0, 1); var w := 190.0; var red := r > 0.9
	_put(_head, c + Vector2(8, -10), "%d" % int(me.sim.speed() * 3.6), 54, WHITE, 2); _put(_text, c + Vector2(15, -11), "km/h", 17, SOFT)
	if me.sim.gears:      # The gear, yellow when it is time for the next
		var now := not me.sim.by_itself and me.sim.revs() > 13300.0 and me.sim.gear < 6; _box(Rect2(c + Vector2(-w * 0.5 - 50, -44), Vector2(40, 48)), YELLOW if now else GLASS); _put(_head, c + Vector2(-w * 0.5 - 31, -7), str(me.sim.gear), 42, INK if now else WHITE, 1)
	draw_rect(Rect2(c + Vector2(-w * 0.5, 0), Vector2(w, 4)), Color(0, 0, 0, 0.45)); draw_rect(Rect2(c + Vector2(-w * 0.5, 0), Vector2(w * r, 4)), RED if red else WHITE)

func _messages(z: Vector2, me: Racer, touch: bool, up: bool) -> void:
	var busy := me.pit == Racer.SERVICE and touch; var y := _stack + (180.0 if busy and not up else 0.0); var on := race.phase == Race.LIGHTS; var mid := z.x * 0.5
	if on:      # Small lamps that follow the big ones over the track
		var w := 5 * 17.0 + 15.0; _box(Rect2(mid - w * 0.5, y, w, 26), GLASS, 13)
		for i in 5: var c := Vector2(mid + (i - 2) * 17.0, y + 13); draw_circle(c, 5.6, Color(1.0, 0.16, 0.10) if i < race._lamps else Color(1, 1, 1, 0.16), true, -1.0, true)
		y += 34.0
	if race.flag_me > 0 and race.flag_for > 0.0 and not busy:
		_flag(Rect2(mid - 34, y, 68, 42), race.flag_me); y += 54.0
	if race.guide.on and note_for <= 0.0 and not busy and not me.finished:      # As long as the safety kart is out
		var left := race.safety_in - race.time; var t := "SAFETY KART" if race.safety_in <= 0.0 else "GREEN IN %d" % maxi(ceili(left), 1); var w := _head.get_string_size(t, 0, -1, 26).x + 36; _box(Rect2(mid - w * 0.5, y, w, 36), Color(0.98, 0.62, 0.04, 0.95)); _put(_head, Vector2(mid, y + 27), t, 26, INK, 1); y += 44.0
	if note_for > 0.0 and not busy and not (on and race._lamps > 0):      # Nothing in front of the lights once they start
		var a := clampf(note_for * 4.0, 0, 1); var w := maxf(_head.get_string_size(note, 0, -1, 28).x, _text.get_string_size(note_sub, 0, -1, 18).x) + 40; var h := 40.0 + (22.0 if note_sub else 0.0); var tone: Color = [YELLOW, RED, GREEN][note_kind]
		var under := y; if touch and not up: mid = 18.0 + w * 0.5; y = 172.0      # On its side the middle is for the road and the lights
		_box(Rect2(mid - w * 0.5, y, w, h), Color(GLASS, GLASS.a * a)); draw_rect(Rect2(mid - w * 0.5, y + h - 3, w, 3), Color(tone, a)); _put(_head, Vector2(mid, y + 29), note, 28, Color(WHITE, a), 1)
		if note_sub: _put(_text, Vector2(mid, y + 51), note_sub, 18, Color(WHITE, 0.78 * a), 1)
		y = under + (h + 8.0 if up else 0.0); if touch and not up and mid + w * 0.5 > z.x * 0.5 - _text.get_string_size(said, 0, -1, 19).x * 0.5 - 30.0: y = maxf(y, 172.0 + h + 8.0)
	mid = z.x * 0.5
	if big_for > 0.0: var a := clampf(big_for * 3.0, 0, 1); var s := 104; draw_string_outline(_head, Vector2(mid - _head.get_string_size(big, 0, -1, s).x * 0.5, z.y * 0.38), big, 0, -1, s, 10, Color(INK, a * 0.55)); _put(_head, Vector2(mid, z.y * 0.38), big, s, Color(WHITE, a), 1)
	if said_for > 0.0:
		var a := clampf(said_for * 4.0, 0, 1); var w := _text.get_string_size(said, 0, -1, 19).x + 48; var by := y if touch else (z.y - 118.0 if not inside else z.y - 44.0); _box(Rect2(mid - w * 0.5, by, w, 30), Color(GLASS, GLASS.a * a), 15)
		for i in 3: var b := 4.0 + 7.0 * absf(sin(Time.get_ticks_msec() * 0.011 + i * 1.3)); draw_rect(Rect2(mid - w * 0.5 + 15 + i * 5, by + 15 - b * 0.5, 3, b), Color(YELLOW, a))      # Somebody is talking
		_put(_text, Vector2(mid - w * 0.5 + 36, by + 21), said, 19, Color(WHITE, a))
	if watch: _put(_bold, Vector2(mid, z.y - 40), watch, 26, WHITE, 1)

## A flag of cloth in the wind, one smooth sheet.
func _flag(r: Rect2, f: int) -> void:
	var t := Time.get_ticks_msec() * 0.006; var n := 24; var rows := 6; var pts := PackedVector2Array(); var cols := PackedColorArray(); var ix := PackedInt32Array(); var c := WHITE
	match f:
		1: c = GREEN
		2, 3: c = Color(1.0, 0.80, 0.08)
		4: c = Color(0.10, 0.34, 0.95)
		5: c = RED
		11: c = INK
	var wave := func(u: float, v: float) -> Vector2: return r.position + Vector2(u * r.size.x - 2.0 * u * sin(t + u * 5.0 + v), v * r.size.y + sin(t + u * 6.5 + v * 0.6) * 4.5 * u)
	for i in n:
		for k in rows:
			var q := c; if f == 7: q = INK if (i / 4 + k / 1) % 2 else WHITE
			elif f == 10: q = INK if float(k) / rows > float(i) / n else WHITE
			var b := pts.size()
			for e: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]: var u := float(i + e[0]) / n; var v := float(k + e[1]) / rows; pts.append(wave.call(u, v)); var l := 0.88 + 0.20 * cos(t + u * 6.5 + v * 0.6 + 0.6) * minf(u * 3.0, 1.0); cols.append(Color(minf(q.r * l, 1), minf(q.g * l, 1), minf(q.b * l, 1)))
			ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	draw_line(r.position + Vector2(-1.5, -3), r.position + Vector2(-1.5, r.size.y + 14), Color(0.85, 0.85, 0.85), 2.0, true); RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ix, pts, cols)
	if f == 11: draw_circle(wave.call(0.5, 0.5), 11, Color(1.0, 0.45, 0.02), true, -1.0, true)

## Where the marker is, 0 to 1, in the wheel nut game.
static func marker(clock_: float) -> float: return 0.5 + 0.5 * sin(clock_ * 4.6 - PI / 2)
static func in_green(clock_: float) -> bool: return absf(marker(clock_) - 0.72) < 0.115

const PART := {steering = "steering", bent_axle = "axle", engine = "engine", bumper = "nose", frame = "frame", tail = "rear bumper", pod_l = "side pod", pod_r = "side pod"}
const WHEEL := ["front left", "front right", "rear left", "rear right"]

## What the box does to this kart, one line each: what, and why. The first word is the job.
static func plan(r: Racer) -> Array:
	var list := []; var all := r.fresh.size() == 4
	if "tyres" in r.jobs: list.append(["4 NEW TYRES" if all else ("NEW TYRE" if r.fresh.size() == 1 else "%d NEW TYRES" % r.fresh.size()), {stop = "", worn = "worn out", wet = "for the rain", dry = "for a dry road", burst = WHEEL[r.fresh[0]] if r.fresh.size() == 1 else "burst"}.get(r.why, "")])
	if "repairs" in r.jobs:
		var parts := []; for p: String in r.broken: if PART[p] not in parts: parts.append(PART[p])
		list.append(["REPAIRS", ", ".join(PackedStringArray(parts)) if parts.size() < 3 else "%s and more" % parts[0]])
	if "fuel" in r.jobs: list.append(["FUEL", "to the finish"])
	return list

## The same in a sentence, on the way in.
static func plan_words(r: Racer) -> String:
	if r.jobs.is_empty(): return "Nothing needs fixing"
	var it := PackedStringArray(); for q: Array in plan(r): it.append(str(q[0]).to_lower())
	var last := it[-1]; it.remove_at(it.size() - 1); var words := last if it.is_empty() else ", ".join(it) + " and " + last
	return words.left(1).to_upper() + words.substr(1) + ("" if "tyres" in r.jobs else ". Your tyres are fine")

## In the box: how long it still takes, what is being done, and the wheel nuts when there are any.
func _nuts(z: Vector2, me: Racer, touch: bool, up: bool) -> void:
	var rows := plan(me); var tyres := "tyres" in me.jobs; if not tyres: rows.append(["", "Your tyres are fine, they stay on"] if rows else ["NOTHING TO FIX", ""])
	var w := 420.0 if not touch else 300.0; var top := maxf(rows.size() * 24.0, 46.0) + 24.0; var h := top + (74.0 if tyres else 0.0)
	var c := Vector2(z.x * 0.5, z.y * 0.34 - 84.0 if not touch else (z.y * 0.5 - 84.0 if up else 66.0 * _c)); var l := c.x - w * 0.5; var r := c.x + w * 0.5
	_box(Rect2(l - 20, c.y, w + 40, h), Color(GLASS, 0.8)); _put(_head, Vector2(l, c.y + top * 0.5 + 16), "%.1f" % maxf(me.service - me.clock, 0.0), 44, YELLOW)
	var y := c.y + top * 0.5 - rows.size() * 12.0 + 18.0
	for q: Array in rows:
		var x := r; if q[1]: x -= _text.get_string_size(q[1], 0, -1, 18).x; _put(_text, Vector2(x, y), q[1], 18, SOFT); x -= 9.0
		_put(_bold, Vector2(x, y), q[0], 20, WHITE, 2); y += 24.0
	if not tyres: return
	y = c.y + top; draw_rect(Rect2(l, y, w, 30), Color(1, 1, 1, 0.18)); draw_rect(Rect2(l + w * 0.605, y, w * 0.23, 30), GREEN); draw_rect(Rect2(l + w * marker(me.clock) - 3, y - 6, 6, 42), WHITE)
	var many := me.fresh.size(); var hint := "%s in the green" % (controls.hint("tap") if not touch else "Tap"); _put(_text, Vector2(l, y + 60), hint + (" for each wheel" if many > 1 and not touch else ""), 21, WHITE)
	for i in many: draw_circle(Vector2(r - 12 - (many - 1 - i) * 26, y + 53), 9, YELLOW if i < me.nuts else Color(1, 1, 1, 0.25))
