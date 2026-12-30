class_name Ghost
extends Node3D
## Laps from before: writes down where a kart is four times a second, keeps the best lap of every track, shows it as a see-through kart, and turns it into a short text that a friend can race against.

const STEP := 0.25           ## Seconds between two notes
const UNIT := 0.02           ## Metres
const ANGLE := TAU / 720.0
const KEPT := "user://ghosts.json"
const VERSION := 1
const GEARS := "-gears"

## One lap that someone drove.
class Lap:
	extends RefCounted
	var track := ""
	var long := 0                  ## The length of that track in metres: another version of it is another track
	var time := 0.0
	var name := ""
	var number := 7
	var livery := 0
	var style := 0
	var x := PackedInt32Array()
	var z := PackedInt32Array()
	var yaw := PackedInt32Array()
	var along := PackedFloat32Array()  ## How far it had come at each note
	func size() -> int: return x.size()
	func gears() -> bool: return track.ends_with(GEARS)

	static func _soft(a: float, b: float, c: float, d: float, f: float) -> float: return b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a)))
	## Where it was at a moment: x, z and the way it pointed.
	func at(t: float) -> Vector3:
		var n := x.size(); var q := clampf(t / STEP, 0.0, n - 1.001); var i := int(q); var f := q - i; var j := mini(i + 1, n - 1); var k := mini(i + 2, n - 1)
		var get_ := func(v: PackedInt32Array) -> float: return _soft(v[i - 1] if i > 0 else 2 * v[0] - v[1], v[i], v[j], v[k], f)
		return Vector3(get_.call(x) * UNIT, get_.call(yaw) * ANGLE, get_.call(z) * UNIT)
	## When it was this far round the lap.
	func when(metres: float) -> float:
		var i := along.bsearch(metres)
		if i <= 0: return 0.0
		if i >= along.size(): return time
		return minf((i - 1 + (metres - along[i - 1]) / maxf(along[i] - along[i - 1], 0.01)) * STEP, time)
	func measure(t: Track) -> void:
		along.clear(); var at_ := 0; var s := 0.0
		for i in x.size():
			var p := Vector3(x[i] * UNIT, 0, z[i] * UNIT); at_ = t.nearest(p.x, p.z, at_ if i else -1); var d := fposmod(t.locate(p, at_).x - s + t.length * 0.5, t.length) - t.length * 0.5
			if i == 0: s = d; along.append(0.0); continue
			s += clampf(d, 0.0, 14.0); along.append(maxf(s, along[-1] + 0.001))

var track: Track
var gears := false               ## Which kart's laps count: the one with gears, or the one without
var lap: Lap                     ## The one that is shown, or null
var gap := 0.0                   ## Seconds that I am behind it
var showing := false
var _notes := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
var _was := [0.0, Vector3.ZERO, 0.0]      ## The step before: time, place, way
var _turns := 0.0                ## The way it points without jumps from one side of the circle to the other
var _from := -1.0
var _view: KartView
var _sim: KartSim
var _paint: ShaderMaterial
var _all := {}

func setup(t: Track) -> void:
	track = t; var f := FileAccess.open(KEPT, FileAccess.READ)
	if f: var it: Variant = JSON.parse_string(f.get_as_text()); if it is Dictionary: _all = it

## Laps are kept for each track and for each kind of kart.
static func id_of(t: Track, quick := false) -> String: return (str(t.get("id")) if t.get("id") else "mooresville") + (GEARS if quick else "")

# --- writing it down

func forget() -> void: _from = -1.0; gap = 0.0; for a: PackedInt32Array in _notes: a.clear()

## Once for every step of the race.
func note(r: Racer, now: float) -> void:
	var p := r.sim.pos; var f := r.sim.forward(); var y := atan2(-f.x, -f.z); _turns += angle_difference(_turns, y)
	if r.lap < 1 or r.finished: _from = -1.0; _was = [now, p, _turns]; return
	if r.lap_from != _from:
		_from = r.lap_from; _turns = y; _was[2] = y + angle_difference(y, _was[2]); _notes = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	while _from + _notes[0].size() * STEP <= now and _notes[0].size() < 2400:
		var k := clampf(inverse_lerp(_was[0], now, _from + _notes[0].size() * STEP), 0.0, 1.0); var q: Vector3 = (_was[1] as Vector3).lerp(p, k)
		_notes[0].append(roundi(q.x / UNIT)); _notes[1].append(roundi(q.z / UNIT)); _notes[2].append(roundi(lerpf(_was[2], _turns, k) / ANGLE))
	_was = [now, p, _turns]

## The lap that has just ended, still in the same step.
func finished(r: Racer) -> Lap:
	var n: int = _notes[0].size(); if n < 20 or _from < 0.0 or absf((n - 1) * STEP - r.last_lap) > 0.6: return null
	var l := Lap.new(); l.track = id_of(track, r.sim.gears); l.long = roundi(track.length); l.time = roundf(r.last_lap * 1000.0) / 1000.0; l.name = r.name if r.name != "You" else ""; l.number = r.number; l.livery = r.livery; l.style = r.style; l.x = _notes[0]; l.z = _notes[1]; l.yaw = _notes[2]
	while (l.x.size() - 1) * STEP < l.time + STEP: for v: PackedInt32Array in [l.x, l.z, l.yaw]: v.append(2 * v[-1] - v[-2])      # It rolls on over the line
	l.measure(track); return l

# --- the best one of each track

func best() -> Lap: return read(str(_all.get(id_of(track, gears), "")), track)

func keep(l: Lap) -> void:
	_all[l.track] = text(l); var f := FileAccess.open(KEPT, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(_all))

# --- as a text

static func _put(b: PackedByteArray, v: int) -> void:
	var u := (v << 1) ^ (v >> 63)
	while u > 127: b.append((u & 127) | 128); u >>= 7
	b.append(u)

## A lap of a minute becomes about a thousand characters that are safe in a link. It notes how each step differs from the last two, which are small numbers.
static func text(l: Lap) -> String:
	var b := PackedByteArray(); _put(b, VERSION); _put(b, l.long); _put(b, roundi(l.time * 1000.0)); _put(b, l.number); _put(b, l.livery); _put(b, l.style)
	for w: String in [l.track, l.name.left(16)]: var u := w.to_utf8_buffer(); _put(b, u.size()); b.append_array(u)
	_put(b, l.x.size())
	for v: PackedInt32Array in [l.x, l.z, l.yaw]:
		var was := 0; var step := 0
		for q in v: _put(b, q - was - step); step = q - was; was = q
	return Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").replace("=", "")

## What is in a text or a link, or null when it is not a lap of this track. It may come from anyone, so everything in it is checked.
static func read(from: String, t: Track) -> Lap: return _read(from, t) as Lap

## Which track a text or a link is a lap of, or "" when it is no lap at all.
static func track_of(from: String) -> String: var id := str(_read(from, null)); return id if Track.ALL.has(id) else ""

static func _read(from: String, t: Track) -> Variant:
	var i := from.rfind("lap="); var s := (from.substr(i + 4) if i >= 0 else from).strip_edges().replace("-", "+").replace("_", "/")
	if s.length() < 100 or s.length() > 12000 or RegEx.create_from_string("[^A-Za-z0-9+/]").search(s): return null
	while s.length() % 4: s += "="
	var b := Marshalls.base64_to_raw(s).decompress_dynamic(40000, FileAccess.COMPRESSION_DEFLATE); if b.size() < 80: return null
	var at := [0]
	var num := func() -> int:
		var u := 0; var k := 0
		while at[0] < b.size() and k < 42:
			var c := b[at[0]]; at[0] += 1; u |= (c & 127) << k; k += 7
			if c < 128: break
		return (u >> 1) ^ -(u & 1)
	var word := func(most: int) -> String:
		var n := clampi(num.call(), 0, most); var w := b.slice(at[0], at[0] + n).get_string_from_utf8(); at[0] += n; return w
	if num.call() != VERSION: return null
	var l := Lap.new(); l.long = num.call(); l.time = num.call() / 1000.0; l.number = clampi(num.call(), 0, 99); l.livery = clampi(num.call(), 0, KartView.LIVERIES.size() - 1); l.style = clampi(num.call(), 0, 4); l.track = word.call(40); l.name = str(word.call(64)).strip_edges().strip_escapes().left(16); var n: int = num.call()
	if t == null: return l.track.trim_suffix(GEARS)
	if l.track.trim_suffix(GEARS) != id_of(t) or absi(l.long - roundi(t.length)) > 1 or l.time < t.length / 45.0 or l.time > 600.0 or n < 20 or n > 2410 or absf((n - 1) * STEP - l.time) > 1.0: return null
	for v in 3:
		var was := 0; var step := 0; var all := PackedInt32Array()
		for q in n:
			step += num.call(); was += step; if absi(was) > 1000000: return null
			all.append(was)
		if v == 0: l.x = all
		elif v == 1: l.z = all
		else: l.yaw = all
	l.measure(t); return l if l.along[-1] > t.length * 0.9 else null

# --- showing it

func show_lap(l: Lap) -> void:
	lap = l; gap = 0.0; showing = false; visible = false
	if l == null: return
	if _view == null:
		_sim = KartSim.new(); _sim.track = track; _view = KartView.new(); _view.airy = true; add_child(_view); _view.setup(l.livery, l.style, l.number); _view.blob.queue_free(); _view.blob = MeshInstance3D.new(); _view.add_child(_view.blob)
		_paint = ShaderMaterial.new(); _paint.shader = load("res://shaders/ghost.gdshader"); _paint.render_priority = 4; var first := ShaderMaterial.new(); first.shader = load("res://shaders/ghost_depth.gdshader"); first.render_priority = 3; first.next_pass = _paint
		for n: Node in _view.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).material_override = first; (n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sim.track = track

## `t`: seconds since I started this lap. `metres`: how far round I am.
func update(t: float, metres: float, on: bool, me: Vector3, cam: Vector3, delta: float) -> void:
	showing = on and lap != null
	if lap == null: visible = false; return
	if showing: gap = t - lap.when(metres)
	var there := lap.at(t); var next := lap.at(t + 0.05); var p := Vector3(there.x, 0, there.z); var v := (Vector3(next.x, 0, next.z) - p) / 0.05; p.y = track.land(p.x, p.z) + KartSim.height()
	# It fades when it is on top of you, so that it never hides the track, and when its lap is over
	var near := smoothstep(1.3, 4.0, p.distance_to(me)) * smoothstep(1.0, 2.5, p.distance_to(cam)) * smoothstep(lap.time + 0.6, lap.time, t); visible = showing and near > 0.01; if not visible: return
	var s := _sim; var speed := v.length(); var after := lap.at(t + 0.3); var was := lap.at(maxf(t - 0.05, 0.0)); var push := (speed - Vector2(there.x - was.x, there.z - was.z).length() / 0.05) / 0.05; var spin := (next.y - there.y) / 0.05
	s.pos = p; s.at = track.nearest(p.x, p.z, s.at); s.basis = (Basis(Quaternion(Vector3.UP, track.normal(p.x, p.z))) * Basis(Vector3.UP, there.y)).orthonormalized(); s.vel = v; s.spin = Vector3(0, spin, 0); s.wheel_l = speed / KartSim.RADIUS_F; s.wheel_r = s.wheel_l; s.axle = speed / KartSim.RADIUS_R
	s.angle = lerpf(s.angle, clampf(atan((after.y - there.y) / 0.3 * (KartSim.A + KartSim.B) / maxf(speed, 4.0)), -0.4, 0.4), minf(delta * 8.0, 1.0)); s.steer = s.angle / 0.40; s.throttle = move_toward(s.throttle, 1.0 if push > -1.0 else 0.0, delta * 5.0); s.brake = move_toward(s.brake, 0.6 if push < -4.0 else 0.0, delta * 5.0); s.g_force = s.g_force.lerp(Vector3(-spin * speed / 9.81, 0, clampf(push, -9.0, 4.0) / 9.81), minf(delta * 6.0, 1.0))
	_view.update(s, delta, p.distance_to(cam)); _paint.set_shader_parameter("show", near)
