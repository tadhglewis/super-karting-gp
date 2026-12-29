class_name Hud
extends Control
## What you see over the picture while racing. All drawn here, in the look of the number plate on a kart: black on yellow.

const YELLOW := Color(0.96, 0.73, 0.05)
const INK := Color(0.035, 0.04, 0.045)
const DARK := Color(0.035, 0.04, 0.045, 0.66)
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
var _sb := StyleBoxFlat.new()

func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func tell(text: String, sub := "", kind := 0, secs := 3.6) -> void: note = text; note_sub = sub; note_kind = kind; note_for = secs

func _process(delta: float) -> void:
	note_for -= delta; said_for -= delta; big_for -= delta
	if visible: queue_redraw()

static func clock(t: float) -> String:
	if t <= 0.0: return "–:––.–––"
	return "%d:%06.3f" % [int(t) / 60, fmod(t, 60.0)]

func _box(r: Rect2, c: Color, round := 5.0) -> void: _sb.bg_color = c; _sb.set_corner_radius_all(int(round)); draw_style_box(_sb, r)
func _put(f: Font, p: Vector2, t: String, size: float, c: Color, align := 0) -> float:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x; draw_string(f, p - Vector2(w * align * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), c); return w

func _draw() -> void:
	if race == null or race.me == null: return
	var me := race.me; var z := size; var touch := controls.device == Controls.TOUCH; var m := 18.0
	if race.phase == Race.LIGHTS or (race.phase == Race.GREEN and race.time < 0.5 and not race.practice):      # The start lights again, because from the grid you sit right under the real ones
		var u := minf(z.y / 720.0, z.x / 620.0); var w5 := 5 * 74.0 * u + 16.0 * u; var at := Vector2((z.x - w5) * 0.5, z.y * 0.15); _box(Rect2(at, Vector2(w5, 88.0 * u)), Color(0.02, 0.02, 0.025, 0.88), 12)
		for i in 5:
			var c5 := at + Vector2((8.0 + 37.0 + i * 74.0) * u, 44.0 * u); var on := race.phase == Race.LIGHTS and i < race._lamps
			if on: draw_circle(c5, 35.0 * u, Color(1.0, 0.08, 0.04, 0.25))
			draw_circle(c5, 28.0 * u, Color(1.0, 0.09, 0.05) if on else Color(0.12, 0.03, 0.03)); if on: draw_circle(c5 - Vector2(7, 8) * u, 9.0 * u, Color(1, 0.75, 0.65, 0.8))
	# The place, on a number plate
	if not race.practice:
		_box(Rect2(m, m, 118, 96), YELLOW, 7); var w := _put(_head, Vector2(m + 14, m + 80), str(me.place), 88, INK); _put(_bold, Vector2(m + 20 + w, m + 80), "/%d" % race.racers.size(), 30, INK)
	var x := m + (0.0 if race.practice else 126.0); _box(Rect2(x, m, 150, 45), DARK); _put(_text, Vector2(x + 12, m + 32), "LAP", 22, Color(WHITE, 0.7)); _put(_bold, Vector2(x + 140, m + 34), (str(maxi(me.lap, 1)) if race.practice else "%d/%d" % [clampi(me.lap, 1, race.laps), race.laps]), 32, WHITE, 2)
	_box(Rect2(x, m + 51, 150, 45), DARK); var t := maxf(race.time - me.lap_from, 0.0) if race.phase == Race.GREEN else 0.0; _put(_bold, Vector2(x + 140, m + 84), clock(maxf(t, 0.001)), 30, WHITE, 2)
	if me.penalty > 0: _box(Rect2(x + 156, m, 66, 45), RED); _put(_bold, Vector2(x + 189, m + 34), "+%ds" % me.penalty, 30, WHITE, 1)
	if me.best_lap > 0.0: _put(_text, Vector2(x + 160, m + 66), "best", 19, Color(WHITE, 0.75)); _put(_bold, Vector2(x + 160, m + 90), clock(me.best_lap), 26, WHITE)
	if not race.practice and z.y > 420: _names(m, m + 112, touch)
	_minimap(Rect2(z.x - 196 - m, m, 196, 176))
	_kart(Vector2(z.x - m - 62, m + 252) if not touch else Vector2(z.x - m - 250, m + 82), me)
	if not inside: _speed(Vector2(z.x * 0.5, z.y - 30), me)
	_messages(z, me, touch)
	if me.pit == Racer.SERVICE: _nuts(z, me)

func _names(x: float, y: float, touch: bool) -> void:
	var list := race.order; var at := list.find(race.me); var show := 5 if touch else mini(list.size(), 8); var from := clampi(at - show / 2, 0, maxi(list.size() - show, 0))
	for i in range(from, mini(from + show, list.size())):
		var r := list[i]; var mine := r == race.me; var row := y + (i - from) * 29.0; _box(Rect2(x, row, 230, 26), YELLOW if mine else DARK, 4); var c := INK if mine else WHITE; _put(_bold, Vector2(x + 22, row + 20), str(i + 1), 20, c, 2); draw_rect(Rect2(x + 29, row + 5, 5, 16), KartView.LIVERIES[r.livery % 12][0]); _put(_text, Vector2(x + 41, row + 20), r.name.left(17), 19, c)
		var g := ""
		if r.pit != Racer.TRACK: g = "PIT"
		elif r.finished: g = "OUT" if r.out else "FIN"
		elif i > 0 and race.phase == Race.GREEN: var d := list[0].done - r.done; g = "+%d L" % int(d / race.track.length) if d > race.track.length else "+%.1f" % (d / maxf(r.sim.speed() * 0.5 + 9.0, 9.0))
		_put(_text, Vector2(x + 222, row + 20), g, 18, Color(c, 0.85), 2)

func _minimap(r: Rect2) -> void:
	var t := race.track
	if _map.is_empty(): for i in range(0, t.n, 6): _map.append(Vector2(t.points[i].x, t.points[i].z))
	var lo := Vector2(1e9, 1e9); var hi := -lo
	for p in _map: lo = lo.min(p); hi = hi.max(p)
	var k := minf(r.size.x / (hi.x - lo.x), r.size.y / (hi.y - lo.y)); var o := Vector2(r.end.x - (hi.x - lo.x) * k, r.position.y); var to := func(p: Vector3) -> Vector2: return o + (Vector2(p.x, p.z) - lo) * k
	var line := PackedVector2Array(); for p in _map: line.append(o + (p - lo) * k)
	line.append(line[0]); draw_polyline(line, Color(0, 0, 0, 0.55), 8.0, true); draw_polyline(line, Color(1, 1, 1, 0.92), 4.0, true)
	for f in race.flags.size(): if race.flags[f] in [2, 3]: var i := int(float(race.world.panels[f].s)) % t.n; draw_circle(to.call(t.points[i]), 6.0, YELLOW)
	for r2 in race.racers: if r2 != race.me: draw_circle(to.call(r2.sim.pos), 5.0, INK); draw_circle(to.call(r2.sim.pos), 3.8, KartView.LIVERIES[r2.livery % 12][0].lightened(0.25))
	draw_circle(to.call(race.me.sim.pos), 8.0, INK); draw_circle(to.call(race.me.sim.pos), 6.2, YELLOW)

## The state of the kart: four tyres in the colour of their heat, filled as far as they are worn, and whatever is bent.
func _kart(c: Vector2, me: Racer) -> void:
	var s := me.sim; draw_rect(Rect2(c + Vector2(-9, -40), Vector2(18, 74)), Color(WHITE, 0.35)); _box(Rect2(c + Vector2(-34, -56), Vector2(68, 13)), Color(WHITE, 0.85).lerp(RED, clampf(s.bumper * 1.6, 0, 1)), 5)
	draw_line(c + Vector2(-26, -30), c + Vector2(26, -30), Color(WHITE, 0.7).lerp(RED, clampf(s.steering * 1.6, 0, 1)), 4.0); draw_line(c + Vector2(-26, 26), c + Vector2(26, 26), Color(WHITE, 0.7).lerp(RED, clampf(s.bent_axle * 1.6, 0, 1)), 4.0); draw_rect(Rect2(c + Vector2(8, 2), Vector2(12, 16)), Color(WHITE, 0.7).lerp(RED, clampf(s.engine * 1.6, 0, 1)))
	for i in 4:
		var w := 16.0 if i < 2 else 21.0; var p := c + Vector2((-1 if i % 2 == 0 else 1) * 37.0 - w * 0.5, -44.0 if i < 2 else 10.0); var h := 30.0; var heat := s.temp[i]; var col := Color(0.25, 0.55, 0.95).lerp(GREEN, clampf((heat - 45.0) / 25.0, 0, 1)).lerp(RED, clampf((heat - 98.0) / 22.0, 0, 1)); _box(Rect2(p, Vector2(w, h)), Color(0.02, 0.02, 0.02, 0.75), 4)
		if s.strain[i] > KartSim.WARN and fmod(Time.get_ticks_msec() / 1000.0, 0.34) < 0.17: _box(Rect2(p - Vector2(3, 3), Vector2(w + 6, h + 6)), RED, 5)
		if s.puncture[i] > 0.5: draw_line(p + Vector2(1, 3), p + Vector2(w - 1, h - 3), RED, 4.0); draw_line(p + Vector2(w - 1, 3), p + Vector2(1, h - 3), RED, 4.0)
		var left := (1.0 - s.wear[i]) * (1.0 - s.puncture[i]); _box(Rect2(p + Vector2(2, 2 + (h - 4) * (1.0 - left)), Vector2(w - 4, maxf((h - 4) * left, 1.0))), col, 3)
	if race.long: draw_rect(Rect2(c + Vector2(-46, 50), Vector2(92, 9)), Color(0, 0, 0, 0.6)); draw_rect(Rect2(c + Vector2(-45, 51), Vector2(90 * s.fuel / KartSim.CAPACITY, 7)), YELLOW if s.fuel > 0.8 else RED); _put(_text, c + Vector2(0, 76), "fuel %.1f L" % s.fuel, 18, WHITE, 1)

func _speed(c: Vector2, me: Racer) -> void:
	var r := clampf(me.sim.rpm / KartSim.RPM_MAX, 0, 1); for i in 20: draw_rect(Rect2(c + Vector2(-120 + i * 12, -58), Vector2(9, 8)), (RED if i > 17 else (YELLOW if i > 13 else WHITE)) if r * 20.0 > i else Color(0, 0, 0, 0.45))
	var w := _put(_head, c + Vector2(6, 6), "%d" % int(me.sim.speed() * 3.6), 64, WHITE, 2); _put(_text, c + Vector2(14, 4), "km/h", 24, Color(WHITE, 0.8)); if w < 0: pass

func _messages(z: Vector2, me: Racer, touch: bool) -> void:
	var y := 96.0 if touch else 30.0
	if race.flag_me > 0 and race.flag_for > 0.0: _flag(Rect2(z.x * 0.5 - 62, y, 124, 78), race.flag_me); y += 88.0
	if note_for > 0.0:
		var size_ := 40.0; var w := maxf(_head.get_string_size(note, 0, -1, int(size_)).x, _text.get_string_size(note_sub, 0, -1, 23).x) + 44; var h := 54.0 + (28.0 if note_sub else 0.0); _box(Rect2(z.x * 0.5 - w * 0.5, y, w, h), [Color(DARK, 0.8), RED, Color(0.08, 0.50, 0.20, 0.95)][note_kind], 7); _put(_head, Vector2(z.x * 0.5, y + 41), note, size_, WHITE, 1)
		if note_sub: _put(_text, Vector2(z.x * 0.5, y + 69), note_sub, 23, WHITE, 1)
	if big_for > 0.0: var a := clampf(big_for * 3.0, 0, 1); draw_string_outline(_head, Vector2(z.x * 0.5 - _head.get_string_size(big, 0, -1, 130).x * 0.5, z.y * 0.40), big, 0, -1, 130, 18, Color(INK, a * 0.8)); _put(_head, Vector2(z.x * 0.5, z.y * 0.40), big, 130, Color(YELLOW, a), 1)
	if said_for > 0.0:
		var w := _text.get_string_size(said, 0, -1, 24).x + 58; var by := z.y - 118.0 if (not inside or touch) else z.y - 52.0; _box(Rect2(z.x * 0.5 - w * 0.5, by, w, 38), Color(DARK, 0.75), 19); draw_circle(Vector2(z.x * 0.5 - w * 0.5 + 21, by + 19), 6, RED); _put(_text, Vector2(z.x * 0.5 - w * 0.5 + 36, by + 27), said, 24, WHITE)
	if watch: _put(_bold, Vector2(z.x * 0.5, z.y - 40), watch, 26, WHITE, 1)

func _flag(r: Rect2, f: int) -> void:
	var t := Time.get_ticks_msec() * 0.006; var n := 12; var w := r.size.x / n
	for i in n:
		var u := float(i) / n; var y := sin(t + u * 7.0) * 5.0 * u; var shade := 0.86 + 0.14 * cos(t + u * 7.0); var c := WHITE
		match f:
			1: c = GREEN
			2, 3: c = YELLOW
			4: c = Color(0.10, 0.30, 0.92)
			5: c = RED
			10: c = WHITE
			11: c = INK
		for k in 4:
			var q := c
			if f == 7: q = INK if (i / 2 + k) % 2 else WHITE
			elif f == 10: q = INK if float(k) / 4.0 > u else WHITE
			draw_rect(Rect2(r.position + Vector2(i * w, y + k * r.size.y / 4.0), Vector2(w + 1, r.size.y / 4.0 + 1)), Color(q.r * shade, q.g * shade, q.b * shade))
	if f == 11: draw_circle(r.get_center() + Vector2(0, 2), 20, Color(1.0, 0.45, 0.02))

## Where the marker is, 0 to 1, in the wheel nut game.
static func marker(clock_: float) -> float: return 0.5 + 0.5 * sin(clock_ * 4.6 - PI / 2)
static func in_green(clock_: float) -> bool: return absf(marker(clock_) - 0.72) < 0.115

func _nuts(z: Vector2, me: Racer) -> void:
	var c := Vector2(z.x * 0.5, z.y * 0.56); var w := 420.0; _box(Rect2(c + Vector2(-w * 0.5 - 20, -84), Vector2(w + 40, 150)), Color(DARK, 0.85), 8); _put(_head, c + Vector2(-w * 0.5, -44), "%.1f" % maxf(me.service - me.clock, 0.0), 44, YELLOW); _put(_text, c + Vector2(w * 0.5, -48), "  ".join(PackedStringArray(me.jobs)).to_upper(), 23, WHITE, 2)
	if "tyres" in me.jobs:
		draw_rect(Rect2(c + Vector2(-w * 0.5, -22), Vector2(w, 30)), Color(1, 1, 1, 0.18)); draw_rect(Rect2(c + Vector2(-w * 0.5 + w * 0.605, -22), Vector2(w * 0.23, 30)), GREEN); draw_rect(Rect2(c + Vector2(-w * 0.5 + w * marker(me.clock) - 3, -28), Vector2(6, 42)), WHITE)
		_put(_text, c + Vector2(-w * 0.5, 46), "%s in the green for each wheel" % controls.hint("tap"), 23, WHITE)
		for i in 4: draw_circle(c + Vector2(w * 0.5 - 12 - (3 - i) * 26, 38), 9, YELLOW if i < me.nuts else Color(1, 1, 1, 0.25))
