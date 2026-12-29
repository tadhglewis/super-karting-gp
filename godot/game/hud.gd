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
var race: Race
var controls: Controls
var inside := true
var scale_up := 1.0
var gap := 0.0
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
var _lo := Vector2.ZERO
var _hi := Vector2.ZERO
var _was := 0          ## The place a moment ago, to show a change
var _pulse := 0.0
var _up := true
var _sb := StyleBoxFlat.new()

func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func tell(text: String, sub := "", kind := 0, secs := 3.6) -> void: note = text; note_sub = sub; note_kind = kind; note_for = secs

func _process(delta: float) -> void:
	note_for -= delta; said_for -= delta; big_for -= delta
	if visible: queue_redraw()

static func clock(t: float) -> String:
	if t <= 0.0: return "–:––.–––"
	return "%d:%06.3f" % [int(t) / 60, fmod(t, 60.0)]

func _box(r: Rect2, c: Color, round := 4.0) -> void: _sb.bg_color = c; _sb.set_corner_radius_all(int(round)); draw_style_box(_sb, r)
func _put(f: Font, p: Vector2, t: String, size: float, c: Color, align := 0) -> float:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x; draw_string(f, p - Vector2(w * align * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), c); return w

## Numbers that run: every digit takes the same room, so that nothing jumps about.
func _count(f: Font, p: Vector2, t: String, size: float, c: Color, align := 0) -> float:
	var d := f.get_string_size("0", 0, -1, int(size)).x; var w := 0.0; var each := PackedFloat32Array()
	for ch in t: var own := f.get_string_size(ch, 0, -1, int(size)).x; each.append(d if ch.is_valid_int() else own); w += each[-1]
	var x := p.x - w * align * 0.5
	for i in t.length(): draw_string(f, Vector2(x + (each[i] - f.get_string_size(t[i], 0, -1, int(size)).x) * 0.5, p.y), t[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), c); x += each[i]
	return w

## Everything sits on one grid: 18 from the edge, dark glass, white words, yellow only for you. On a phone it is all a third larger.
func _draw() -> void:
	if race == null or race.me == null: return
	var me := race.me; var touch := controls.device == Controls.TOUCH; var k := 1.35 if touch else 1.0; draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k)); var z := size / k; var m := 18.0
	_top(m, me)
	if not race.practice and z.y > 420: _names(m, m + 62, touch)
	_minimap(Rect2(z.x - 168 - m, m, 168, 150))
	_kart(Vector2(z.x - m - 44, z.y - 78) if not touch else Vector2(z.x - m - 214, m + 58), me)
	if not inside: _speed(Vector2(z.x * 0.5, z.y - 26), me)
	_messages(z, me, touch)
	if me.pit == Racer.SERVICE: _nuts(z, me)

## Place, lap and time in one line.
func _top(m: float, me: Racer) -> void:
	var x := m; var h := 50.0; var parts := []; var t := maxf(race.time - me.lap_from, 0.0) if race.phase == Race.GREEN else 0.0
	parts.append(["LAP", str(maxi(me.lap, 1)) if race.practice else "%d/%d" % [clampi(me.lap, 1, race.laps), race.laps], 58.0]); parts.append(["TIME", (clock(t) if t > 0.0 else "0:00.000"), 98.0])
	if me.best_lap > 0.0: parts.append(["BEST", clock(me.best_lap), 98.0])
	if me.penalty > 0: parts.append(["PENALTY", "+%ds" % me.penalty, 76.0])
	var first := 0.0 if race.practice else 92.0; var w := first + 6.0; for q: Array in parts: w += q[2]
	_box(Rect2(x, m, w, h), GLASS)
	if not race.practice:
		_pulse = move_toward(_pulse, 0.0, get_process_delta_time() * 1.4)
		if me.place != _was: _pulse = 1.0 if _was > 0 else 0.0; _up = me.place < _was; _was = me.place
		var c := WHITE.lerp(GREEN if _up else RED, _pulse); var w2 := _put(_head, Vector2(x + 13, m + 43), str(me.place), 50, c); _put(_bold, Vector2(x + 18 + w2, m + 43), "/%d" % race.racers.size(), 21, SOFT); x += first; draw_rect(Rect2(x - 6, m + 11, 1, h - 22), Color(1, 1, 1, 0.16))
	for q: Array in parts:
		_put(_text, Vector2(x + 7, m + 19), q[0], 13, SOFT); _count(_bold, Vector2(x + 7, m + 41), q[1], 24, Color(1.0, 0.42, 0.34) if q[0] == "PENALTY" else WHITE); x += q[2]

func _names(x: float, y: float, touch: bool) -> void:
	var list := race.order; var at := list.find(race.me); var show := mini(list.size(), 3 if touch else 5); var from := clampi(at - show / 2, 0, maxi(list.size() - show, 0)); var row := 24.0
	_box(Rect2(x, y, 206, show * row + 6), Color(GLASS, 0.66 if touch else 0.52))
	for i in range(from, from + show):
		var r := list[i]; var mine := r == race.me; var ry := y + 3 + (i - from) * row
		if mine: draw_rect(Rect2(x, ry, 206, row), Color(1, 1, 1, 0.13)); draw_rect(Rect2(x, ry, 3, row), YELLOW)
		var c := WHITE if mine else Color(WHITE, 0.82); _put(_bold, Vector2(x + 21, ry + 18), str(i + 1), 17, c if mine else SOFT, 1); draw_rect(Rect2(x + 34, ry + 6, 3, 12), _seen(KartView.LIVERIES[r.livery % 12][0])); _put(_bold if mine else _text, Vector2(x + 44, ry + 18), r.name.left(17), 17, c)
		var g := ""
		if r.pit != Racer.TRACK: g = "PIT"
		elif r.finished: g = "OUT" if r.out else "FIN"
		elif not mine and race.phase == Race.GREEN:      # How far from you: what you have to catch, or who is catching you
			var d := r.done - race.me.done; g = "%+d L" % int(-d / race.track.length) if absf(d) > race.track.length else "%+.1f" % (-d / maxf(race.me.sim.speed() * 0.5 + 9.0, 9.0))
		_count(_text, Vector2(x + 198, ry + 18), g, 16, SOFT, 2)

## A kart's colour, light enough for a dark ground.
static func _seen(c: Color) -> Color: return c.lightened(clampf(0.7 - c.get_luminance(), 0.08, 0.5))

func _minimap(r: Rect2) -> void:
	var t := race.track
	if _map.is_empty():
		for i in range(0, t.n, 3): _map.append(Vector2(t.points[i].x, t.points[i].z))
		_map.append(_map[0]); _lo = Vector2(1e9, 1e9); _hi = -_lo
		for p in _map: _lo = _lo.min(p); _hi = _hi.max(p)
	var k := minf(r.size.x / (_hi.x - _lo.x), r.size.y / (_hi.y - _lo.y)); var o := Vector2(r.end.x - (_hi.x - _lo.x) * k - 6, r.position.y + 8); var to := func(p: Vector3) -> Vector2: return o + (Vector2(p.x, p.z) - _lo) * k
	var line := PackedVector2Array(); for p in _map: line.append(o + (p - _lo) * k)
	var all := Rect2(o, (_hi - _lo) * k).grow(13); _box(all, Color(GLASS, 0.46), 10); draw_polyline(line, Color(0, 0, 0, 0.55), 6.5, true); draw_polyline(line, Color(0.93, 0.94, 0.95), 3.4, true)
	var d := (line[1] - line[line.size() - 2]).normalized(); var side := Vector2(-d.y, d.x) * 6.0; draw_line(line[0] - side, line[0] + side, WHITE, 2.4, true)
	for f in race.flags.size(): if race.flags[f] in [2, 3]: var i := int(float(race.world.panels[f].s)) % t.n; draw_circle(to.call(t.points[i]), 7.0, Color(YELLOW, 0.35 + 0.25 * sin(Time.get_ticks_msec() * 0.01)), true, -1.0, true)
	for r2 in race.racers:
		if r2 != race.me: var c: Color = KartView.LIVERIES[r2.livery % 12][0]; var at: Vector2 = to.call(r2.sim.pos); draw_circle(at, 6.4, Color(0.02, 0.02, 0.02, 0.95), true, -1.0, true); draw_circle(at, 4.7, _seen(c), true, -1.0, true)
	var me: Vector2 = to.call(race.me.sim.pos); var ahead := -race.me.sim.basis.z; var go := Vector2(ahead.x, ahead.z).normalized(); var out := Vector2(-go.y, go.x)      # You are an arrow that points where you point
	for q: Array in [[1.35, Color(0.02, 0.02, 0.02, 0.95)], [1.0, YELLOW]]: var u: float = q[0]; draw_colored_polygon(PackedVector2Array([me + go * 9 * u, me + (-go * 6 + out * 5.6) * u, me - go * 3 * u, me + (-go * 6 - out * 5.6) * u]), q[1])

## Your kart from above. Quiet as long as all is well. What is hot, worn or bent lights up, and says so.
func _kart(c: Vector2, me: Racer) -> void:
	var s := me.sim; var ink := Color(WHITE, 0.50); _box(Rect2(c + Vector2(-46, -57), Vector2(92, 112 if not race.long else 136)), Color(GLASS, 0.40), 12); var words := ""; var worst := 0.0; var beat := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.014)
	var hurt := func(v: float) -> Color: return ink if v < 0.08 else Color(YELLOW, 0.9).lerp(RED.lightened(0.15), clampf((v - 0.15) * 1.8, 0, 1))
	var part := func(p: Array, col: Color) -> void:
		var q := PackedVector2Array()
		for a: Array in p: q.append(c + Vector2(a[0], a[1]))
		draw_colored_polygon(q, Color(col, col.a * (0.55 if col == ink else 0.9))); q.append(q[0]); draw_polyline(q, Color(col, minf(col.a * 1.9, 1.0)), 1.2, true)
	part.call([[-13, -49], [13, -49], [22, -44], [20, -37], [7, -39], [5, -24], [-5, -24], [-7, -39], [-20, -37], [-22, -44]], hurt.call(s.bumper))      # Nose
	for d: float in [-1.0, 1.0]: part.call([[d * 12, -15], [d * 24, -13], [d * 25, 10], [d * 13, 13]], ink)      # Pods
	draw_line(c + Vector2(-21, -29), c + Vector2(21, -29), hurt.call(s.steering), 2.0, true); draw_line(c + Vector2(-23, 29), c + Vector2(23, 29), hurt.call(s.bent_axle), 2.6, true); part.call([[-23, 42], [23, 42], [21, 47], [-21, 47]], ink)
	part.call([[-8, -6], [8, -6], [10, 14], [7, 19], [-7, 19], [-10, 14]], ink); draw_arc(c + Vector2(0, -11), 6.5, 0, TAU, 24, Color(WHITE, 0.55), 1.6, true); part.call([[11, 15], [20, 15], [20, 25], [11, 25]], hurt.call(s.engine))
	for i in 4:
		var w := 9.0 if i < 2 else 12.0; var h := 19.0; var x := (-1.0 if i % 2 == 0 else 1.0) * (29.0 if i < 2 else 31.0); var p := c + Vector2(x - w * 0.5, (-29.0 if i < 2 else 29.0) - h * 0.5); var worn := clampf(s.wear[i], 0, 1); var hot := clampf((s.temp[i] - 96.0) / 22.0, 0, 1); var flat: bool = s.puncture[i] > 0.5; var bad := maxf(maxf(hot, clampf((worn - 0.45) * 1.9, 0, 1)), 1.0 if flat or s.strain[i] > KartSim.WARN else 0.0)
		var col := Color(WHITE, 0.62) if bad < 0.05 else Color(YELLOW, 0.95).lerp(RED.lightened(0.12), clampf(bad * 1.3 - 0.3, 0, 1)); if s.temp[i] < 42.0 and bad < 0.05: col = Color(0.55, 0.78, 1.0, 0.75)      # Cold
		if flat or s.strain[i] > KartSim.WARN: col.a = beat
		_box(Rect2(p, Vector2(w, h)), Color(0.02, 0.02, 0.02, 0.55), 3); var left := 0.12 if flat else 1.0 - worn; _box(Rect2(p + Vector2(0, h * (1.0 - left)), Vector2(w, h * left)), col, 3)
		if bad > worst + 0.05 and bad > 0.25: worst = bad; words = ["FRONT LEFT", "FRONT RIGHT", "REAR LEFT", "REAR RIGHT"][i] + (" FLAT" if flat else (" GOING" if s.strain[i] > KartSim.WARN else (" HOT" if hot >= (worn - 0.45) * 1.9 else " WORN")))
	for q: Array in [[s.bumper, "NOSE LOOSE"], [s.steering, "STEERING BENT"], [s.bent_axle, "AXLE BENT"], [s.engine, "ENGINE HURT"]]: if q[0] > 0.25 and q[0] > worst: worst = q[0]; words = q[1]
	if words: var w := _text.get_string_size(words, 0, -1, 15).x + 16; var at := c + Vector2(-52 - w, 6); _box(Rect2(at + Vector2(0, -16), Vector2(w, 23)), GLASS); _put(_text, at + Vector2(8, 1), words, 15, WHITE)
	if race.long: var f := s.fuel / KartSim.CAPACITY; var low := s.fuel < 0.8; draw_rect(Rect2(c + Vector2(-34, 56), Vector2(68, 3)), Color(1, 1, 1, 0.22)); draw_rect(Rect2(c + Vector2(-34, 56), Vector2(68 * f, 3)), RED if low else Color(WHITE, 0.8)); _put(_text, c + Vector2(0, 73), "%.1f L" % s.fuel, 14, WHITE if low else SOFT, 1)

func _speed(c: Vector2, me: Racer) -> void:
	var r := clampf(me.sim.rpm / KartSim.RPM_MAX, 0, 1); var w := 190.0; var red := r > 0.9
	_put(_head, c + Vector2(8, -10), "%d" % int(me.sim.speed() * 3.6), 54, WHITE, 2); _put(_text, c + Vector2(15, -11), "km/h", 17, SOFT)
	draw_rect(Rect2(c + Vector2(-w * 0.5, 0), Vector2(w, 4)), Color(0, 0, 0, 0.45)); draw_rect(Rect2(c + Vector2(-w * 0.5, 0), Vector2(w * r, 4)), RED if red else WHITE)

func _messages(z: Vector2, me: Racer, touch: bool) -> void:
	var y := 70.0 if touch else 22.0; var on := race.phase == Race.LIGHTS; var mid := z.x * 0.5
	if on:      # Small lamps that follow the big ones over the track
		var w := 5 * 17.0 + 15.0; _box(Rect2(mid - w * 0.5, y, w, 26), GLASS, 13)
		for i in 5: var c := Vector2(mid + (i - 2) * 17.0, y + 13); draw_circle(c, 5.6, Color(1.0, 0.16, 0.10) if i < race._lamps else Color(1, 1, 1, 0.16), true, -1.0, true)
		y += 34.0
	if race.flag_me > 0 and race.flag_for > 0.0: _flag(Rect2(mid - 34, y, 68, 42), race.flag_me); y += 54.0
	if note_for > 0.0 and not (on and race._lamps > 0):      # Nothing in front of the lights once they start
		var a := clampf(note_for * 4.0, 0, 1); var w := maxf(_head.get_string_size(note, 0, -1, 28).x, _text.get_string_size(note_sub, 0, -1, 18).x) + 40; var h := 40.0 + (22.0 if note_sub else 0.0); var tone: Color = [YELLOW, RED, GREEN][note_kind]
		_box(Rect2(mid - w * 0.5, y, w, h), Color(GLASS, GLASS.a * a)); draw_rect(Rect2(mid - w * 0.5, y + h - 3, w, 3), Color(tone, a)); _put(_head, Vector2(mid, y + 29), note, 28, Color(WHITE, a), 1)
		if note_sub: _put(_text, Vector2(mid, y + 51), note_sub, 18, Color(WHITE, 0.78 * a), 1)
	if big_for > 0.0: var a := clampf(big_for * 3.0, 0, 1); var s := 104; draw_string_outline(_head, Vector2(mid - _head.get_string_size(big, 0, -1, s).x * 0.5, z.y * 0.38), big, 0, -1, s, 10, Color(INK, a * 0.55)); _put(_head, Vector2(mid, z.y * 0.38), big, s, Color(WHITE, a), 1)
	if said_for > 0.0:
		var a := clampf(said_for * 4.0, 0, 1); var w := _text.get_string_size(said, 0, -1, 19).x + 48; var by := z.y - 118.0 if (not inside or touch) else z.y - 44.0; _box(Rect2(mid - w * 0.5, by, w, 30), Color(GLASS, GLASS.a * a), 15)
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

func _nuts(z: Vector2, me: Racer) -> void:
	var c := Vector2(z.x * 0.5, z.y * 0.56); var w := 420.0; _box(Rect2(c + Vector2(-w * 0.5 - 20, -84), Vector2(w + 40, 150)), Color(GLASS, 0.8)); _put(_head, c + Vector2(-w * 0.5, -44), "%.1f" % maxf(me.service - me.clock, 0.0), 44, YELLOW); _put(_text, c + Vector2(w * 0.5, -48), "  ".join(PackedStringArray(me.jobs)).to_upper(), 23, WHITE, 2)
	if "tyres" in me.jobs:
		draw_rect(Rect2(c + Vector2(-w * 0.5, -22), Vector2(w, 30)), Color(1, 1, 1, 0.18)); draw_rect(Rect2(c + Vector2(-w * 0.5 + w * 0.605, -22), Vector2(w * 0.23, 30)), GREEN); draw_rect(Rect2(c + Vector2(-w * 0.5 + w * marker(me.clock) - 3, -28), Vector2(6, 42)), WHITE)
		_put(_text, c + Vector2(-w * 0.5, 46), "%s in the green for each wheel" % controls.hint("tap"), 23, WHITE)
		for i in 4: draw_circle(c + Vector2(w * 0.5 - 12 - (3 - i) * 26, 38), 9, YELLOW if i < me.nuts else Color(1, 1, 1, 0.25))
