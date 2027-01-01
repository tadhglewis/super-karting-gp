class_name Safety
extends RefCounted
## The safety kart. When karts are stopped on the track, race control sends it out: everybody lines up behind it, nobody passes, and then the race goes on from close together.
##
## Whoever judges the race decides three numbers on Race, and everything else follows from those on every device:
## `safety_from` when it came out, `safety_at` where it waited beside the track, `safety_in` when the race is on again. That last one is known LAST seconds before.
## The engines are held back, a little more than in the pits, so you only have to steer and nobody gets a penalty for it.
## It is as solid as any kart, only heavier, so a hit shoves it a little and it drives on. Running into it is always the fault of whoever does it.

const SLOW := 15.0         ## m/s, the safety kart and whoever leads
const CATCH := 25.0        ## m/s, for the others until they are in the line
const LAST := 5.0          ## Seconds from the moment its lamps go off until the race is on again
const LEAST := 20.0        ## Seconds it stays at least, and at most
const MOST := 48.0
const GAP := 6.5           ## Metres from kart to kart
const LOOK := 60.0         ## Metres ahead that count
const HEAVY := 4.0         ## Times a kart, for whoever hits it. So it stays on its way, and at the same place on every screen
const PACE := 0.90         ## Of the speed of a corner. It has to stay ahead of them when it leaves
const ROOM := 3.4          ## Metres from the way they drive to where it stops, if there is such a place near
const FAULT := 2.0         ## m/s. Harder than this is a crash and not a touch
const FINE := 5            ## Seconds for that, and for how long the next hit still belongs to the same crash

var race: Race
var car: Racer             ## Not one of the racers: it has no place
var on := false            ## It is out, and nobody may pass
var _seen_from := 0.0
var _seen_in := 0.0
var _slow := {}            ## Racer: seconds that it has been standing on the track
var _lamps: Array[MeshInstance3D] = []
var _glows: Array[ShaderMaterial] = []
var _amber: Array[StandardMaterial3D] = []
var _gone := true
var _through := {}         ## Karts that were in the same place when it came, or when they came back themselves. Nothing touches until they are apart
var _fined := {}           ## Racer: when they last ran into it
var _side := 1.0           ## The edge it stops at in the end: 1 left, -1 right
var _stop := 0.0           ## and where along the lap
var _parked := false

func _init(r: Race) -> void: race = r

func clear() -> void:
	if car: car.view.queue_free(); car = null
	_lamps.clear(); _glows.clear(); _amber.clear(); _slow.clear(); _through.clear(); _fined.clear(); on = false; _seen_from = 0.0; _seen_in = 0.0; _gone = true
	race.safety_from = 0.0; race.safety_at = 0.0; race.safety_in = 0.0

## Built before the start, so that nothing stops when it comes.
func ready() -> void:
	if car or not race.safety or race.timed() or race.laps < 4 or race.racers.size() < 3: return
	car = Racer.new(); car.name = "Safety kart"; car.who = Racer.COMPUTER; car.slot = 90; car.pit = Racer.TRACK
	car.sim = KartSim.new(); car.sim.track = race.track; car.sim.weather = race.weather; car.sim.bursts = false
	car.ai = AiDriver.new(car.sim, PACE); car.ai.even = true; car.view = KartView.new(); race.add_child(car.view); car.view.setup(2, 0, 0)
	var v := car.view; var amber := Color(0.98, 0.50, 0.01); var ink := Color(0.02, 0.02, 0.022)
	v.paint.set_shader_parameter("one", amber); v.paint.set_shader_parameter("two", ink); v.paint.set_shader_parameter("three", ink); v.suit.set_shader_parameter("one", amber); v.suit.set_shader_parameter("two", ink); v.shell.set_shader_parameter("one", Color(0.92, 0.92, 0.90)); v.shell.set_shader_parameter("two", amber)
	_board(v); v.visible = false

## A mast behind the seat with two lamps, and a board that whoever follows can read.
func _board(v: KartView) -> void:
	var steel := World.plain(Color(0.10, 0.10, 0.11), 0.4, 0.6)
	var box := func(size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
		var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; n.mesh = b; n.position = at; n.material_override = m; v.kart.add_child(n); return n
	for x: float in [-0.17, 0.17]:
		box.call(Vector3(0.022, 0.86, 0.022), Vector3(x, 0.56, 0.60), steel)
		var lamp := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.043; c.bottom_radius = 0.055; c.height = 0.10; c.radial_segments = 14; c.rings = 1; lamp.mesh = c
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.9, 0.36, 0.02); m.roughness = 0.2; m.emission_enabled = true; m.emission = Color(1.0, 0.45, 0.03); m.emission_energy_multiplier = 0.0
		lamp.material_override = m; lamp.position = Vector3(x, 1.075, 0.60); v.kart.add_child(lamp); _lamps.append(lamp); _amber.append(m)
		var g := ShaderMaterial.new(); g.shader = load("res://shaders/glow.gdshader"); g.set_shader_parameter("tone", Color(1.0, 0.46, 0.04)); var h := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.9, 0.9); h.mesh = q; h.material_override = g; h.extra_cull_margin = 1.0; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lamp.add_child(h); _glows.append(g)
	box.call(Vector3(0.40, 0.022, 0.05), Vector3(0, 1.0, 0.60), steel)
	box.call(Vector3(0.62, 0.27, 0.018), Vector3(0, 0.82, 0.622), World.plain(Color(0.95, 0.62, 0.02), 0.5)); box.call(Vector3(0.65, 0.30, 0.012), Vector3(0, 0.82, 0.612), World.plain(Color(0.02, 0.02, 0.02), 0.5))
	for k in 2:
		var l := Label3D.new(); l.text = ["SAFETY", "KART"][k]; l.font = load("res://fonts/BarlowCondensed-Bold.ttf"); l.font_size = 72; l.pixel_size = 0.0019; l.outline_size = 0; l.modulate = Color(0.02, 0.02, 0.02); l.shaded = true; l.position = Vector3(0, 0.875 - k * 0.115, 0.633); l.alpha_cut = Label3D.ALPHA_CUT_DISCARD; v.kart.add_child(l)

# --- who decides

## Metres from a to b along the lap, 0 to a lap.
func _on(a: float, b: float) -> float: return fposmod(b - a, race.track.length)

## Nothing of it is on the track.
func gone() -> bool: return car == null or _gone

func leader() -> Racer:
	var best: Racer = null
	for r in race.racers:
		if r.finished or r.out or r.pit != Racer.TRACK or _slow.get(r, 0.0) > 2.0: continue
		if best == null or r.done > best.done: best = r
	return best

## Someone standing on the track where the others come past, or two at once: that is worth it. Not in the first lap, not near the end, and seldom.
func _judge(delta: float) -> void:
	if race.safety_from > 0.0:
		if race.safety_in > 0.0: return
		var out := race.time - race.safety_from
		if out > MOST or (out > LEAST and _together()): race.safety_in = race.time + LAST
		return
	if race.time < 25.0: return
	var many := 0; var long := 0.0
	for r in race.racers:
		var i := r.sim.at; var there := r.pit == Racer.TRACK and not r.finished and not r.out and r.sim.speed() < 3.0 and r.lat < race.track.half_l[i] + 0.4 and -r.lat < race.track.half_r[i] + 0.4
		_slow[r] = _slow.get(r, 0.0) + delta if there else 0.0
		if _slow[r] > 0.9: many += 1
		long = maxf(long, _slow[r])
	if long > 4.5 or many > 1: call_out()

func call_out() -> bool:
	var first := leader(); var fewest := race.laps - (2 if race.laps < 8 else 3)
	if car == null or race.phase != Race.GREEN or race.safety_from > 0.0 or first == null or first.lap < 1 or first.lap > fewest: return false      # Nor when there is nobody to line up
	# It waits at the edge, far enough ahead of the leader to be round a corner, and where nobody stands or is about to come past
	var at := first.s + 150.0; var most := -1.0
	for q in 7:
		var here := first.s + 150.0 + q * 35.0; var room := 60.0
		for r in race.racers: if not r.out and r.pit == Racer.TRACK: room = minf(room, minf(_on(r.s, here), _on(here, r.s) + 35.0))
		if room > most: most = room; at = here
	race.safety_at = fposmod(at, race.track.length); race.safety_from = race.time; return true

## Everybody who races is in the line behind it.
func _together() -> bool:
	var first := leader()
	if first == null or _on(first.s, car.s) > 40.0: return false
	for r in race.racers:
		if r.finished or r.out or r.pit != Racer.TRACK or _slow.get(r, 0.0) > 1.0: continue
		if race.time - race.safety_from > 28.0 and _on(r.s, car.s) > 300.0: continue      # Nobody waits for someone who is that far behind
		if _on(r.s, car.s) > 14.0 + race.racers.size() * (GAP + 4.0): return false
	return true

# --- on every device

func step(delta: float) -> void:
	if car == null or race.phase != Race.GREEN and race.phase != Race.OVER: return
	if race.judge and race.phase == Race.GREEN: _judge(delta)
	if race.safety_from > 0.0 and _seen_from != race.safety_from and race.time >= race.safety_from: _seen_from = race.safety_from; if race.safety_in <= 0.0 or race.time < race.safety_in: _comes()
	if race.safety_in > 0.0 and _seen_in != race.safety_in: _seen_in = race.safety_in; if on: race.said.emit("safety_last", {n = roundi(race.safety_in - race.time)})
	if on and (race.safety_in > 0.0 and race.time >= race.safety_in or race.phase == Race.OVER): _green()
	if _gone: return
	_drive(delta)
	if on and race._frame % 3 == 0:
		for r in race.racers: if r.who != Racer.REMOTE and r.pit == Racer.TRACK: r.sim.limit = cap(r)

func _comes() -> void:
	on = true; _gone = false; var t := race.track; var s := race.safety_at; var first := leader(); var going := false
	if first and race.time - race.safety_from > 3.0: var ahead := fposmod(first.done + 16.0, t.length); if _on(s, ahead) < t.length * 0.5: s = ahead; going = true      # A latecomer sees it where it has got to since
	var line := t.at(t.line, s); var l := t.at(t.half_l, s) - 0.9; var r := -t.at(t.half_r, s) + 0.9
	car.lat = line if going else l if l - line > line - r else r; car.sim.reset(t.place(s, car.lat), t.heading(s)); car.sim.held = not going; car.sim.wets = race.weather.pick(0.0) if race.weather else false; car.s = s; car.done = 0.0; car.ai.offset = car.lat - line; car.ai.want_offset = car.ai.offset; car.ai.hold = false; car.view.visible = true; car.stuck = 0.0; _apart()
	if going: car.sim.vel = car.sim.forward() * minf(SLOW, first.sim.speed()); car.sim.axle = car.sim.speed() / KartSim.RADIUS_R; car.sim.settle()
	car.set_meta("was", Transform3D(car.sim.basis, car.sim.pos)); race.said.emit("safety", {})

## Where it leaves the road to the others: the next place with ROOM between the edge and the way they drive, or else the one with the most.
func _park() -> void:
	var t := race.track; var best := -1.0; var v := car.sim.speed(); var from := ceilf((car.s + v * v * 0.1 + 12.0) / 5.0) * 5.0; car.ai.hold = true; _parked = false
	for k in 34:
		var s := from + k * 5.0
		for side: float in [1.0, -1.0]:
			var room := ROOM; for x: float in [-25.0, -15.0, -8.0, 0.0, 8.0]: room = minf(room, (t.at(t.half_l, s + x) - 0.8 - t.at(t.line, s + x)) if side > 0.0 else (t.at(t.half_r, s + x) - 0.8 + t.at(t.line, s + x)))
			if room > best + 0.1: best = room; _stop = fposmod(s, t.length); _side = side

## Whoever is on top of it now can't be hit until they are apart.
func _apart() -> void: for r in race.racers: _through[r] = true

## Whether this kart can touch it now. Runs every step, for each kart.
func touches(r: Racer) -> bool:
	if gone(): return false
	var d := r.sim.pos - car.sim.pos
	if absf(d.x) > 2.6 or absf(d.z) > 2.6: _through.erase(r); return false
	if r.pit != Racer.TRACK or r.ghost > 0.0 or r.out: _through[r] = true
	return not _through.has(r)

## Someone hit it. `way` points from them to it. No fault of theirs if they stood in its way, or somebody pushed them into it.
func struck(r: Racer, into: float, way: Vector3) -> void:
	if into < FAULT or race.phase != Race.GREEN or r.who == Racer.REMOTE or r.finished or r.fresh_hit > 0.0 or r.sim.vel.dot(way) <= -car.sim.vel.dot(way): return
	var again: bool = race.time - float(_fined.get(r, -99.0)) < FINE; _fined[r] = race.time
	if not again: race._fine(r, FINE, "safety")

func _green() -> void:
	on = false; _park()
	for r in race.racers: if r.who != Racer.REMOTE and r.pit == Racer.TRACK: r.sim.limit = 0.0
	if race.phase == Race.GREEN: race.flag_me = 1; race.flag_for = 4.0; race.said.emit("safety_green", {})

func _drive(delta: float) -> void:
	var s := car.sim; var a := car.ai; var t := race.track; var here := t.locate(s.pos, s.at); car.s = fposmod(here.x, t.length); car.lat = here.y; var first := leader(); var back := _on(first.s, car.s) if first else 0.0; var last := race.safety_in > 0.0
	if s.held:
		if back < 55.0 or race.time - race.safety_from > 20.0: s.held = false
		else: s.advance(delta, 2); return
	if not on:      # It stops at the edge, lets everyone past, and leaves when nobody looks
		var left := _on(car.s, _stop); if left > t.length * 0.5: left = 0.0
		var line := t.at(t.line, car.s); var edge := (t.at(t.half_l, car.s) - 0.8) * maxf(_side, 0.0) - (t.at(t.half_r, car.s) - 0.8) * maxf(-_side, 0.0)
		a.hold_lat = lerpf(edge, line, smoothstep(10.0, 55.0, left)); a.hold_speed = minf(sqrt(2.0 * 5.0 * maxf(left - 1.0, 0.0)), t.at(t.pace(s.gears), car.s + 5.0) * PACE)
		if left < 1.5: _parked = true
		if race.time - race.safety_in > 6.0 and (race.me == null or race.me.sim.pos.distance_to(s.pos) > 70.0) or race.time - race.safety_in > 25.0: _gone = true; car.view.visible = false; return
	elif last: a.want_offset = 0.0; a.top = 99.0      # Off it goes, so that the leader has a free road
	else: a.want_offset = 0.0; a.top = SLOW if back < 18.0 else (12.0 if back < 40.0 else 6.5)
	if on: _round()
	a.drive(delta)
	if s.speed() > 8.0 and s.can_glide(): s.glide(delta)
	else: s.advance(delta, 2)
	if s.speed() < 1.0 and not _parked or absf(car.lat) > 9.0: car.stuck += delta
	else: car.stuck = 0.0
	if car.stuck > 3.0: car.stuck = 0.0; s.reset(t.place(car.s, t.at(t.line, car.s)), t.heading(car.s)); a.offset = 0.0; _apart()

## It drives round whoever stands in its way, and doesn't move over onto someone next to it.
func _round() -> void:
	var a := car.ai; var t := race.track; var v := car.sim.speed(); var near := 8.0 + v * 1.3; var best: Racer = null
	for r in race.racers:
		if r.out or r.pit != Racer.TRACK: continue
		var d := _on(car.s - 2.5, r.s) - 2.5      # Counts from just behind it
		if d < 2.5 and absf(r.lat - car.lat) > 1.0 and absf(r.lat - car.lat) < 3.0: a.want_offset = a.offset
		if d < near and r.sim.speed() < maxf(v - 1.0, 4.0) and absf(r.lat - t.at(t.line, r.s)) < 1.7: near = d; best = r
	a.swerve = best != null      # Round somebody it goes quicker than round a corner, or its tail brushes them
	if best == null: return
	var l := t.at(t.half_l, best.s) - 0.75 - best.lat; var r := best.lat + t.at(t.half_r, best.s) - 0.75
	a.want_offset = best.lat + (1.7 if l > r else -1.7) - t.at(t.line, best.s); a.top = minf(a.top, 9.0 if maxf(l, r) > 1.5 else 4.0)

## As fast as this kart may go now: up to whoever is ahead of it, and no further.
func cap(r: Racer) -> float:
	var gap := LOOK; var v := 0.0; var free := true
	for o in race.racers:
		if o == r or o.pit != Racer.TRACK or o.finished or o.out or o.ghost > 0.0 or o.sim.speed() < 5.0: continue
		var d := _on(r.s, o.s)
		if d > 0.4 and d < gap: gap = d; v = o.sim.speed(); free = false
	if race.safety_in <= 0.0:
		var d := _on(r.s, car.s)
		if d < gap: gap = d; v = maxf(car.sim.speed(), 3.0); free = false
	if free: return SLOW if r == leader() or race.safety_in > 0.0 else CATCH
	var most := SLOW + 4.0 if r == leader() else CATCH
	return clampf(sqrt(v * v + 4.0 * (gap - GAP)) if gap > GAP else v - (GAP - gap) * 0.6, 3.0, most)

## Every picture. `f`: how far between two steps.
func show(delta: float, f: float, eye: Vector3) -> void:
	if car == null or not car.view.visible: return
	var was: Transform3D = car.get_meta("was", Transform3D(car.sim.basis, car.sim.pos)); car.view.update(car.sim, delta, car.sim.pos.distance_to(eye)); car.view.transform = Transform3D(Basis(was.basis.get_rotation_quaternion().slerp(car.sim.basis.get_rotation_quaternion(), f)), was.origin.lerp(car.sim.pos, f)); lamps(race.time)
func lamps(now: float, lit := on and race.safety_in <= 0.0) -> void:
	for i in 2: var b := 1.0 if lit and fposmod(now * 1.7 + i * 0.5, 1.0) < 0.42 else 0.0; _amber[i].emission_energy_multiplier = b * 5.0; _glows[i].set_shader_parameter("on", b)
