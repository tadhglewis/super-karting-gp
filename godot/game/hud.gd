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
var _map := Minimap.new()
var _was := 0          ## The place a moment ago, to show a change
var _pulse := 0.0
var _up := true
var _sb := StyleBoxFlat.new()

func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _over.show_behind_parent = true; _over.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_over); _map.show_behind_parent = true; add_child(_map)

func tell(text: String, sub := "", kind := 0, secs := 3.6) -> void: note = text; note_sub = sub; note_kind = kind; note_for = secs

var _odd := false
var _hangs := false      ## The sign over the way into the pits is in view
func _process(delta: float) -> void:
	note_for -= delta; said_for -= delta; big_for -= delta
	_odd = not _odd
	if not visible: return
	if _marker() or _odd or _hangs: queue_redraw()      # Every other picture is enough, and it is a third of what the game itself has to do for one. Not for a sign that hangs in the world: it would lag behind
	_over.visible = race != null and race.me != null and race.phase not in [Race.LIGHTS, Race.OVER] and not race.me.finished
	if _over.visible: _name_them(delta)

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

## Everything sits on one grid: 18 from the edge, dark glass, white words, yellow only for you. The middle of the top is for the round button of Devs Listened, which ends 59 points down. On a touchscreen it goes by points, keeps out of the notch, and only shows your kart when something is wrong with it.
func _draw() -> void:
	if race == null or race.me == null: return
	var me := race.me; var touch := controls.device == Controls.TOUCH; var k := pt * (0.78 if small else 1.05) if touch else 1.0; _o = Vector2(safe.x, safe.y) if touch else Vector2.ZERO; _k = k; _c = pt / k; draw_set_transform(_o, 0.0, Vector2(k, k)); var z := (size - _o - (Vector2(safe.z, safe.w) if touch else Vector2.ZERO)) / k; var m := 18.0; var up := touch and z.y > z.x; var map := map_size() * _c if touch else Vector2(168, 150); var busy := in_box(me); _taken = _covered; _covered = []
	_top(m, me, up); _stack = (66.0 if not up else 130.0) * _c
	_now_and_then("names", not race.practice and z.y > 420 and not (touch and busy and not up), _names, [m, m + 62, touch])
	_covered.append(Rect2(0, 0, 300, 140 if touch else 206)); _covered.append(Rect2(z.x - map.x - m, m, map.x, map.y))
	if race.phase != Race.OVER: _behind(k, z, me, up); _to_pits(z, k, me)
	_map.race = race; _map.ghost = ghost; _map.put(Rect2(z.x - map.x - m, m, map.x, map.y), _o, k, pit_wanted(me))
	if race.weather and not race.weather.dry(): _sky(Rect2(z.x - map.x - m - 60, m, 54, 50) if not touch else Rect2(m + 212, m + 62, 54, 50), me)      # On a touch screen the buttons are beside the map
	_now_and_then("kart", not touch or (race.long or _trouble(me.sim)) and not (up and note_for > 0.0 and not busy), _kart, [Vector2(z.x - m - 44, z.y - 78), me, false] if not touch else [Vector2(z.x - m - 44, m + map.y + 84) if not up else Vector2(m + 46, m + (207 if not race.practice else 119)), me, up])
	if not inside and not busy and not me.finished: _speed(Vector2(z.x * 0.5 - (34.0 if up and me.sim.gears else 0.0), z.y - (26.0 if not up else 116.0 * _c)), me)
	_messages(z, me, touch, up)
	if busy: _in_box(z, me, touch, up)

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
	for i in 4: if s.wear[i] > 0.58 or s.temp[i] > KartSim.HOT or s.puncture[i] > 0.5 or s.strain[i] > KartSim.WARN: return true
	return false

## What the rest of it covered in the last picture. No name goes there.
var _covered: Array[Rect2] = []
var _taken: Array[Rect2] = []

## Place, lap and time in one line.
func _top(m: float, me: Racer, up := false) -> void:
	var x := m; var h := 50.0; var parts := []; var t := maxf(race.time - me.lap_from, 0.0) if race.phase == Race.GREEN and me.lap > 0 else 0.0
	parts.append(["LAP", str(maxi(me.lap, 1)) if race.practice else "%d/%d" % [clampi(me.lap, 1, race.laps), race.laps], 58.0]); if not up or race.practice: parts.append(["TIME", (clock(t) if t > 0.0 else "0:00.000"), 98.0])
	if race.session: var left := race.until - race.time if race.phase != Race.WAITING else race.quali_time(); parts = [["PART", "%d/%d" % [race.session, race.parts], 48.0]] if race.parts > 1 else []; parts.append_array([["ENDS IN" if left > 0.0 else "LAST LAP", "%d:%02d" % [maxf(left, 0.0) / 60, int(maxf(left, 0.0)) % 60], 78.0]]); if not up: parts.append(["TIME", (clock(t) if t > 0.0 else "0:00.000"), 98.0])
	if race.timed() and me.foul and me.lap > 0 and not me.finished:      # Until the line, so that nobody hears it only there
		if up and race.session: parts.pop_back()      # Upright there is no room for both
		var gone := parts.find_custom(func(q: Array) -> bool: return q[0] == "TIME"); if gone >= 0: parts.remove_at(gone)
		parts.append(["WON'T COUNT", (clock(t) if t > 0.0 else "0:00.000"), 98.0])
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
		_put(_text, Vector2(x + 7, m + 19), q[0], 13, SOFT); _count(_bold, Vector2(x + 7, m + 41), q[1], 24, Color(1.0, 0.42, 0.34) if q[0] == "PENALTY" or (q[0] == "GHOST" and ghost.gap > 0.0) or q[0] == "WON'T COUNT" else (Color(0.38, 0.90, 0.48) if q[0] == "GHOST" else WHITE)); x += q[2]

## The mark for a bot, in an online race. p is its upper left corner.
func _bot(p: Vector2, a: float) -> void: _box(Rect2(p, Vector2(25, 15)), Color(1, 1, 1, 0.18 * a), 3); _put(_bold, p + Vector2(12.5, 12), "BOT", 12, Color(WHITE, 0.85 * a), 1)
func _names(x: float, y: float, touch: bool) -> void:
	var list := race.order; var at := list.find(race.me); var show := mini(list.size(), 3 if touch else 5); var from := clampi(at - show / 2, 0, maxi(list.size() - show, 0)); var row := 24.0; var wide := 238.0 if list.any(func(r: Racer) -> bool: return r.bot()) else 206.0
	_box(Rect2(x, y, wide, show * row + 6), Color(GLASS, 0.66 if touch else 0.52))
	for i in range(from, from + show):
		var r := list[i]; var mine := r == race.me; var ry := y + 3 + (i - from) * row
		if mine: _pen.draw_rect(Rect2(x, ry, wide, row), Color(1, 1, 1, 0.13)); _pen.draw_rect(Rect2(x, ry, 3, row), YELLOW)
		var bot := r.bot(); var c := WHITE if mine else Color(WHITE, 0.66 if bot else (0.96 if wide > 206.0 else 0.82)); _put(_bold, Vector2(x + 21, ry + 18), str(i + 1), 17, c if mine else SOFT, 1); _pen.draw_rect(Rect2(x + 34, ry + 6, 3, 12), _seen(KartView.LIVERIES[r.livery % KartView.LIVERIES.size()][0])); var to := x + 50 + _put(_bold if mine else _text, Vector2(x + 44, ry + 18), r.name.left(17), 17, c); if bot: _bot(Vector2(to, ry + 5), 1.0)
		var g := ""
		if race.session < race.parts and race.session and i >= race.stay: _pen.draw_rect(Rect2(x, ry, wide, row), Color(RED, 0.20))      # Who would drop out now
		if race.session: g = "" if r.best_lap == 0.0 else (clock(r.best_lap) if i == 0 else "+%.2f" % (r.best_lap - list[0].best_lap))
		elif r.pit != Racer.TRACK: g = "PIT"
		elif r.finished: g = "OUT" if r.out else "FIN"
		elif not mine and race.phase == Race.GREEN:      # How far from you: what you have to catch, or who is catching you
			var d := r.done - race.me.done; g = "%+d L" % int(-d / race.track.length) if absf(d) > race.track.length else "%+.1f" % (-d / maxf(race.me.sim.speed() * 0.5 + 9.0, 9.0))
		_count(_text, Vector2(x + wide - 8, ry + 18), g, 16, SOFT, 2)

const PIT := Color(0.16, 0.52, 1.0)
## Whether there is something the pits could do for me.
func pit_wanted(r: Racer) -> bool:
	if race.practice and not r.sim.puncture.has(1.0) or r.finished: return false
	var s := r.sim; return s.puncture.has(1.0) or r.orange_lap >= 0 or maxf(maxf(s.steering, s.bent_axle), maxf(s.engine, s.bumper)) > 0.5 or (race.long and r.stops == 0 and race.laps - r.lap <= 3) or r.told_tyres or r.told_fuel

## The way into the pits: a sign that hangs over the entry and says how far, only while you need it.
func _to_pits(z: Vector2, k: float, me: Racer) -> void:
	_hangs = false; if me.pit != Racer.TRACK or not pit_wanted(me): return
	var cam: Camera3D = race.world.eye.get_camera_3d(); var way := fposmod(race.pits.from - me.s, race.track.length); if way > race.track.length - 25.0: way = 0.0
	var gate := race.pits.path[mini(race.pits.leaves + 4, race.pits.path.size() - 1)] + Vector3(0, 0.9, 0); var p := _on(cam, gate); var behind := cam.is_position_behind(gate); var here := not behind and Rect2(Vector2(60, 90), z - Vector2(120, 260)).has_point(p)
	var words := "PITS %d m" % (roundi(way / 10.0) * 10) if way > 15.0 else "PITS, NOW"; var w := _bold.get_string_size(words, 0, -1, 24).x + 58.0; var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	_hangs = here and way <= 160.0; if not _hangs: p = Vector2(z.x * 0.5, _stack + 40.0); _stack += 44.0
	var r := Rect2(p - Vector2(w * 0.5, 40), Vector2(w, 34)); _box(r, Color(PIT.darkened(0.35), 0.92), 6); draw_rect(Rect2(r.position + Vector2(6, 5), Vector2(24, 24)), WHITE); _put(_head, r.position + Vector2(18, 26), "P", 26, PIT.darkened(0.3), 1); _put(_bold, r.position + Vector2(40, 26), words, 24, WHITE)
	if _hangs: draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -4), p + Vector2(9, -4), p + Vector2(0, 8)]), Color(PIT, beat))
	elif way < 120.0: var c := r.position + Vector2(-20, 17); draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(6, -10), c + Vector2(6, 10)]), Color(PIT, beat))

## Who that is in front of you. Every name has a sheet of its own, which moves with its kart in every picture and is only drawn again when it looks different.
## Drawn with the rest, in every other picture, a name lagged behind its kart, and its letters jumped from one whole pixel to the next.
var _over := Control.new()
var _tags: Array[Dictionary] = []      ## One for each racer: on: its sheet; look: what is drawn on it; size: of its letters; free: whether it shows; held: how long it should have been the other way; since: how long it is as it is; near: from how far it shows; fresh: just came into view; fade: 0 to 1
func _name_them(delta: float) -> void:
	var me := race.me; var cam: Camera3D = race.world.eye.get_camera_3d(); var list := []; var taken := _taken.duplicate(); var eye := cam.global_position; var ahead := -cam.global_basis.z
	while _tags.size() < race.racers.size():
		var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _over.add_child(c); var t := {on = c, look = [], size = 0, free = false, held = 0.0, since = 0.0, near = 4.4, fresh = true, fade = 0.0}; _tags.append(t)
		c.draw.connect(func() -> void: if t.look: _pen = c; _tag.callv(t.look); _pen = self)
	for i in _tags.size():
		var t := _tags[i]; t.on.visible = false; if i >= race.racers.size() or race.racers[i] == me: continue
		var r := race.racers[i]; var far := r.view.global_position.distance_to(eye)
		if far < 36.0 and (r.view.global_position - eye).dot(ahead) > 0.0: list.append([far * (0.75 if t.free else 1.0), i])      # Of two that are about as far, the one that has its name on keeps it
		else: t.fade = 0.0; t.free = false; t.fresh = true
	list.sort()
	for q: Array in list:
		var r := race.racers[q[1]]; var t := _tags[q[1]]; var p := r.view.global_position; p.y += lerpf(0.72, 1.02, clampf((p.distance_to(eye) - 2.5) / 5.0, 0.0, 1.0)); var d := p.distance_to(eye); var m := race.temper.threat(r, me); t.near = move_toward(t.near, 4.4 if m == 0 else 1.6, delta * 8.0); var near: float = t.near      # Who has a score to settle keeps their name on when they are right beside you
		if d < near or d > 34.0 or cam.is_position_behind(p): continue
		var at := _on(cam, p); var exact := clampf(19.0 - d * 0.22, 12.0, 18.0); if absf(exact - t.size) > 0.7: t.size = roundi(exact)
		var w := _tag_wide(r.name, r.bot(), t.size); var box := Rect2(at + Vector2(-w * 0.5 - 13, -t.size - 3), Vector2(w + 20, t.size + 7)).grow(-4.0 if t.free else 8.0)
		var room := not taken.any(func(o: Rect2) -> bool: return o.intersects(box))      # The nearest one is the one that counts
		# Karts in a pack pass over each other all the time. A name goes only if that lasts, stays for a moment once it is there, and comes back after it has had room for a while, or it would blink
		t.held = t.held + delta if room != t.free else 0.0; t.since += delta
		if t.fresh or (t.held > 0.25 and t.since > 0.8 if t.free else t.held > 0.7): t.free = room; t.held = 0.0; t.since = 0.0; t.fresh = false
		if t.free: taken.append(box)
		t.fade = move_toward(t.fade, float(t.free), delta * 7.0); if t.fade == 0.0: continue
		var c: Control = t.on; c.visible = true; c.position = _o + at * _k; c.scale = Vector2.ONE * (_k * exact / t.size); c.modulate.a = clampf((34.0 - d) / 8.0, 0.0, 1.0) * clampf((d - near) / 1.2, 0.0, 1.0) * 0.92 * t.fade
		var look := [r.name, r.bot(), t.size, r.livery, m, race.temper.anger(r, me) if m > 0 else 0.0]
		if look != t.look or m == 2: t.look = look; c.queue_redraw()
func _tag_wide(n: String, bot: bool, size_: int) -> float: return _bold.get_string_size(n, 0, -1, size_).x + (30.0 if bot else 0.0)
func _tag(n: String, bot: bool, size_: int, livery: int, m: int, anger: float) -> void:
	var w := _tag_wide(n, bot, size_); _box(Rect2(-w * 0.5 - 13, -size_ - 3, w + 20, size_ + 7), Color(GLASS, 0.50), 4); _pen.draw_rect(Rect2(-w * 0.5 - 8, -size_ + 1, 4, size_ - 1), _seen(KartView.LIVERIES[livery % KartView.LIVERIES.size()][0])); _put(_bold, Vector2(-w * 0.5 + 1, 0), n, size_, WHITE); if bot: _bot(Vector2(w * 0.5 - 23, -size_ * 0.36 - 7.5), 1.0)
	# Who has a score to settle carries a red mark, which beats when they are on their way
	if m > 0: var c := Vector2(-w * 0.5 - 22, -size_ * 0.36); var b := 1.0 if m == 1 else 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.018); _pen.draw_circle(c, 7.5 if m == 1 else 7.5 + 2.0 * b, Color(0.90, 0.09, 0.05, 0.8 if m == 1 else b)); _put(_bold, c + Vector2(0, 5), "!", 15, WHITE, 1); _pen.draw_arc(c, 10.5, -PI / 2, -PI / 2 + TAU * maxf(anger, 0.04), 20, Color(1.0, 0.42, 0.30), 2.2, true)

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
	var busy := in_box(me) and touch; var y := _stack + (180.0 if busy and not up else 0.0); var on := race.phase == Race.LIGHTS; var mid := z.x * 0.5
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
		_covered.append(Rect2(mid - w * 0.5, y, w, h)); _box(_covered[-1], Color(GLASS, GLASS.a * a)); draw_rect(Rect2(mid - w * 0.5, y + h - 3, w, 3), Color(tone, a)); _put(_head, Vector2(mid, y + 29), note, 28, Color(WHITE, a), 1)
		if note_sub: _put(_text, Vector2(mid, y + 51), note_sub, 18, Color(WHITE, 0.78 * a), 1)
		y = under + (h + 8.0 if up else 0.0); if touch and not up and mid + w * 0.5 > z.x * 0.5 - _text.get_string_size(said, 0, -1, 19).x * 0.5 - 30.0: y = maxf(y, 172.0 + h + 8.0)
	mid = z.x * 0.5
	if big_for > 0.0:      # Under the flag, and what is said goes under it
		var a := clampf(big_for * 3.0, 0, 1); var s := 104; var w := _head.get_string_size(big, 0, -1, s).x; var low := maxf(z.y * 0.38, y + 88.0); draw_string_outline(_head, Vector2(mid - w * 0.5, low), big, 0, -1, s, 10, Color(INK, a * 0.55)); _put(_head, Vector2(mid, low), big, s, Color(WHITE, a), 1)
		y = low + 18.0; _covered.append(Rect2(mid - w * 0.5, low - 80.0, w, 90))
	if said_for > 0.0:
		var a := clampf(said_for * 4.0, 0, 1); var w := _text.get_string_size(said, 0, -1, 19).x + 48; var by := y if touch else (z.y - 118.0 if not inside else z.y - 44.0); _covered.append(Rect2(mid - w * 0.5, by, w, 30)); _box(_covered[-1], Color(GLASS, GLASS.a * a), 15)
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


## Turning into its box, or in it.
static func in_box(r: Racer) -> bool: return r.pit == Racer.SERVICE or r.pit == Racer.PARKING

const PART := {steering = "steering", bent_axle = "axle", engine = "engine", bumper = "nose", frame = "frame", tail = "rear bumper", pod_l = "side pod", pod_r = "side pod"}
const WHEEL := ["front left", "front right", "rear left", "rear right"]

## What the box does to this kart, one line each: what, why, and the steps that do it.
static func plan(r: Racer) -> Array:
	var list := []; var all := r.fresh.size() == 4
	if "tyres" in r.jobs: list.append(["4 NEW TYRES" if all else ("NEW TYRE" if r.fresh.size() == 1 else "%d NEW TYRES" % r.fresh.size()), {stop = "", worn = "worn out", wet = "for the rain", dry = "for a dry road", burst = WHEEL[r.fresh[0]] if r.fresh.size() == 1 else "burst"}.get(r.why, ""), "wheel"])
	if "repairs" in r.jobs:
		var parts := []; for p: String in r.broken: if PART[p] not in parts: parts.append(PART[p])
		list.append(["REPAIRS", ", ".join(PackedStringArray(parts)) if parts.size() < 3 else "%s and more" % parts[0], "repair"])
	if "fuel" in r.jobs: list.append(["FUEL", "to the finish", "fuel"])
	return list

## The same in a sentence, on the way in.
static func plan_words(r: Racer) -> String:
	if r.jobs.is_empty(): return "Nothing needs fixing" if not r.came_hot else "Nothing to fix. Hot tyres cool down"
	var it := PackedStringArray(); for q: Array in plan(r): it.append(str(q[0]).to_lower())
	var last := it[-1]; it.remove_at(it.size() - 1); var words := last if it.is_empty() else ", ".join(it) + " and " + last
	return words.left(1).to_upper() + words.substr(1) + ("" if "tyres" in r.jobs else ". Your tyres are fine" if not r.came_hot else ". Hot tyres cool down")

## In the box: how long it still takes, what is done and what is still to do, and under it the bar. For a wheel that is the green to hit, for the rest how far it is.
func _in_box(z: Vector2, me: Racer, touch: bool, up: bool) -> void:
	var now := me.step_now(Race.since()) if me.pit == Racer.SERVICE else Vector2.ZERO; var at := int(now.x); var q: Dictionary = me.steps[at] if at < me.steps.size() else {what = "gap"}; var what: String = q.what
	var rows := plan(me); var works := not rows.is_empty(); if "tyres" not in me.jobs: rows.append(["", "Your tyres are fine, they stay on" if not me.came_hot else "Hot tyres cool by themselves", ""] if works else ["NOTHING TO FIX", "" if not me.came_hot else "hot tyres cool down", ""])
	var w := 420.0 if not touch else 300.0; var top := maxf(rows.size() * 24.0, 46.0) + 24.0; var h := top + (74.0 if works else 0.0)
	var c := Vector2(z.x * 0.5, z.y * 0.34 - 84.0 if not touch else (z.y * 0.5 - 84.0 if up else 66.0 * _c)); var l := c.x - w * 0.5; var r := c.x + w * 0.5
	_covered.append(Rect2(l - 20, c.y, w + 40, h)); _box(_covered[-1], Color(GLASS, 0.8)); _put(_head, Vector2(l, c.y + top * 0.5 + 16), "%.1f" % maxf(me.service - (me.clock if me.pit == Racer.SERVICE else 0.0), 0.0), 44, YELLOW)
	var y := c.y + top * 0.5 - rows.size() * 12.0 + 18.0
	for row: Array in rows:
		var x := r; var left := me.steps.slice(at).any(func(o: Dictionary) -> bool: return o.what == row[2])
		if row[2]: _mark(Vector2(r - 8, y - 6), 1 if what == row[2] else (0 if left else 2)); x -= 26.0
		if row[1]: x -= _text.get_string_size(row[1], 0, -1, 18).x; _put(_text, Vector2(x, y), row[1], 18, SOFT); x -= 9.0
		_put(_bold, Vector2(x, y), row[0], 20, WHITE, 2); y += 24.0
	if not works: return
	y = c.y + top; var bar := Rect2(l, y, w, 30); _bar = bar; var wheels := me.steps.filter(func(o: Dictionary) -> bool: return o.what == "wheel"); var hint := ""; var tone := WHITE
	if what == "wheel":
		var hit := _hit(q, now.y)
		draw_rect(bar, [Color(1, 1, 1, 0.18), Color(GREEN, 0.45), Color(RED, 0.45)][hit]); draw_rect(Rect2(l + w * (q.green - Race.GREEN_HALF), y, w * Race.GREEN_HALF * 2.0, 30), Color(GREEN, 1.0 if hit < 2 else 0.35))
		hint = ["%s in the green" % (controls.hint("tap") if not touch else "Tap"), "Got it!", "Missed"][hit]
		tone = [WHITE, GREEN, SOFT][hit]
	else:
		var all := 0.0; var gone := 0.0
		for i in me.steps.size(): if me.steps[i].what == what: all += me.steps[i].long; gone += me.steps[i].long if i < at else (now.y if i == at else 0.0)
		var full := what in ["down", "gap"]; draw_rect(bar, Color(1, 1, 1, 0.18)); draw_rect(Rect2(l, y, w * (1.0 if full else (0.0 if what == "up" else gone / all)), 30), GREEN if full else YELLOW)
		hint = {up = "Into your box" if me.pit == Racer.PARKING else ("Get ready" if wheels else "Up you go"), repair = "Fixing the " + PART.get(q.get("which", ""), "bodywork"), fuel = "Filling up", down = "Ready to go", gap = "Letting the others past"}[what]
	if at > 0 and at < me.steps.size() and now.y < 0.5 and me.steps[at - 1].get("hit") == 1 and q.get("hit", 0) == 0: hint = "Got it!"; tone = GREEN      # Long enough to read
	_put(_text, Vector2(l, y + 60), hint, 21, tone)
	if wheels.size() < 2 or at == 0 or at > wheels.size() + int(now.y < 0.5): return      # Only while there are wheels to count
	for i in wheels.size(): var o: Dictionary = wheels[i]; var past: bool = o.get("on", false) or o.hit > 0; _mark(Vector2(r - 9 - (wheels.size() - 1 - i) * 26, y + 53), (2 if o.hit == 1 else 3) if past else (1 if is_same(o, q) else 0), 9.0)

## The marker on the bar moves in every picture, so it is a sheet of its own that is drawn once and then only moved. Says whether the bar under it has to be new.
var _bar := Rect2()
var _hand: Control
var _bar_was := Vector2i(-1, 0)
func _marker() -> bool:
	var me := race.me if race else null; var now := me.step_now(Race.since()) if me and me.pit == Racer.SERVICE else Vector2(-1, 0); var at := int(now.x); var on: bool = at >= 0 and at < me.steps.size() and me.steps[at].what == "wheel"
	if _hand == null: _hand = Control.new(); _hand.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_hand); _hand.draw.connect(func() -> void: _hand.draw_rect(Rect2(0, -6, 6, 42), WHITE))
	_hand.visible = on
	if on: var q := me.steps[at]; _hand.scale = Vector2(_k, _k); _hand.position = _o + _k * (_bar.position + Vector2((_bar.size.x - 6.0) * float(q.get("at", minf(now.y / Race.SWEEP, 1.0))), 0))
	var is_ := Vector2i(at, _hit(me.steps[at], now.y) if on else 0); var new := is_ != _bar_was; _bar_was = is_; return new

## How a wheel goes: 0 nobody hit it yet, 1 in the green, 2 beside it or too late.
static func _hit(q: Dictionary, secs: float) -> int: return q.hit if q.has("at") or secs < Race.SWEEP else 2

## Still to do, busy with it, done, and done without a hit.
func _mark(p: Vector2, how: int, r := 8.0) -> void:
	draw_circle(p, r, [Color(1, 1, 1, 0.22), YELLOW, GREEN, Color(1, 1, 1, 0.55)][how], true, -1.0, true)
	if how >= 2: draw_polyline(PackedVector2Array([p + Vector2(-0.45, 0.02) * r, p + Vector2(-0.12, 0.36) * r, p + Vector2(0.46, -0.34) * r]), INK, 2.4, true)
