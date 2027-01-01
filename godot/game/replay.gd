class_name Replay
extends Node
## Watches a race again: it borrows the karts of the race, moves them the way the tape says, and films them. The race itself waits, and gets everything back afterwards.
## main.gd calls begin, take and frame, and opens it. Everything else is here, in tape.gd, replay_bar.gd and photo.gd.

enum { TV, BEHIND, HELMET, FRONT, ABOVE, AROUND }
const CAMERAS := ["TV", "Behind", "Helmet", "Front", "From above", "Around"]
const SPEEDS := [0.125, 0.25, 0.5, 1.0, 2.0, 4.0]
const SPEED_NAMES := ["⅛", "¼", "½", "1×", "2×", "4×"]
const APART := 52.0       ## Metres of track for each TV camera

var main: Node
var tape := Tape.new()
var bar: ReplayBar
var photo: Photo
var on := false
var t := 0.0              ## Seconds into the tape
var playing := true
var speed := 3
var camera := TV
var focus: Racer
# Where the camera stands that you move yourself: round the kart, against the way it points
var yaw := 0.7
var pitch := 0.22
var far := 3.6
var fov := 50.0
var lean := 0.0
var shift := Vector3.ZERO  ## What it looks at, away from the middle of the kart
var _from := ""           ## Which page to go back to
var _me: Racer
var _car_was: Array = []  ## The safety kart: its KartSim, and whether it was there
var _kept: Array = []     ## [racer, everything that the tape changes]
var _spots: Array = []    ## The TV cameras: [metres along the track, where]
var _spots_of: Track
var _spot := -1
var _aim := Vector3.ZERO
var _way := 0.0
var _hill := 0.0
var _was := 0.0
var _lamps := -1
var _flags: Variant = null
var _shake := 0.0
var _still := false       ## Nothing moves, so nothing needs to be worked out again
var _ghost_seen := false
var ago := -1.0           ## While a picture is taken: how long before `t` this is, so that the wheels stand where they were
var turned := {}          ## and how they stand at `t`
const KEEP := ["sim", "place", "pit", "jobs", "pit_out", "finished", "out", "done", "clock", "service", "lap", "penalty", "s", "lat"]

func setup(m: Node, ui: CanvasLayer) -> void:
	main = m; bar = ReplayBar.new(); bar.replay = self; bar.visible = false; ui.add_child(bar); photo = Photo.new(); photo.replay = self; add_child(photo)
	main.race.hit.connect(func(where: Vector3, hard: float, kind: int, mine: bool) -> void: if not on: tape.hit(main.race, where, hard, kind, mine))
	main.race.lamp.connect(func(n: int) -> void: tape.lamps.append([tape.count, n]))
	main.race.lap_done.connect(func(r: Racer) -> void:
		if r == main.race.me: tape.mark("lap", "Best lap, %s" % Hud.clock(r.last_lap) if r.last_lap == r.best_lap and r.lap > 2 else "Lap %d" % r.lap, r))
	main.race.said.connect(_heard)

func _heard(what: String, _more: Dictionary) -> void:
	match what:
		"spin": tape.mark("spin", "Spin", main.race.me)
		"tyre_burst": tape.mark("burst", "Blowout", main.race.me)
		"finish": tape.mark("finish", "The flag", main.race.me)

## A new race: the tape starts from nothing.
func begin() -> void: tape.clear()
func take(delta: float) -> void: tape.take(main.race, delta)
## In a room the race goes on without waiting for anyone, so there you can watch once it is over.
func ready_to_watch() -> bool: return not tape.empty() and (not main.net.on or main.race.phase == Race.OVER)

func open(from: String, picture := false) -> void:
	var race: Race = main.race; _from = from; _me = race.me; on = true; main.state = "replay"; main.menu.visible = false; main.hud.visible = false; main.controls.driving = false; main.get_viewport().gui_release_focus(); main.sound.quiet(); main.effects.dots.visible = false; Engine.time_scale = 1.0 if not "quick" in main._debug_word else Engine.time_scale
	_kept.clear()
	for r in race.racers:
		var it := {}; for k: String in KEEP: it[k] = r.get(k)
		_kept.append([r, it, r.view.visible]); r.sim = KartSim.new(); r.sim.track = race.track; r.sim.gears = race.gears; r.sim.weather = race.weather; r.jobs = [] as Array[String]
	var car: Racer = race.guide.car; if car: _car_was = [car, car.sim, car.view.visible]; car.sim = KartSim.new(); car.sim.track = race.track; car.sim.weather = race.weather; car.jobs = [] as Array[String]; car.view.visible = false
	focus = _me; _spot = -1; _lamps = -1; _flags = null; speed = 3; playing = not picture; _still = false; _ghost_seen = main.ghost.visible; main.ghost.visible = false
	if _spots_of != race.track: _spots_of = race.track; _place_cameras()
	if picture: t = tape.now(); camera = AROUND; yaw = 0.7; pitch = 0.2; far = 3.6; fov = 50.0; lean = 0.0; shift = Vector3.ZERO
	else: t = maxf((tape.green / Tape.RATE - 2.2) if tape.green >= 0 else 0.0, tape.start()); camera = TV; main.effects.clear_marks()
	_was = t; main.backfire.clear(); _hear(); bar.open()
	if picture: photo.open(true)

## Back to where it was opened from.
func close() -> void:
	if not on: return
	var there: bool = _kept.all(func(k: Array) -> bool: return k[0] in main.race.racers); _let_go(); if there: main.race.me = _me
	main.race.weather.at(main.race.time); main.race.world.air.update(0.0, main.cam); main.race.world.start_lights(0); for i in main.race.flags.size(): main.race.world.panels[i].mat.set_shader_parameter("flag", main.race.flags[i])
	for kept: Array in tape.loose.values(): kept[2].mm.set_instance_transform(kept[2].i, kept[2].t)
	main.effects.clear_marks(); main.backfire.clear(); main.ghost.visible = _ghost_seen
	for r: Racer in main.race.racers: r.set_meta("was", Transform3D(r.sim.basis, r.sim.pos)); r.view.bare_head = r == _me and main.opt.camera == 0 and _from == "pause"; r.view.update(r.sim, 0.016)
	main.cam.fov = 60.0; main.menu.visible = true; main.sound.begin(); main.sound.hush(true); main.state = "paused" if _from == "pause" else "result"
	if _from == "pause": main._pause_page()
	else: main.sound.hush(false); main._result_page()

## Something else took over, such as the next race of a room: only leave no trace.
func _let_go() -> void:
	photo.close(); on = false; bar.visible = false
	for k: Array in _kept:
		for q: String in k[1]: k[0].set(q, k[1][q])
		if is_instance_valid(k[0].view): k[0].view.visible = k[2]
	if _car_was and _car_was[0] == main.race.guide.car: _car_was[0].sim = _car_was[1]; _car_was[0].view.visible = _car_was[2]
	_car_was = []; _kept.clear(); main.effects.clear_marks(); main.race.world.air.hold(-1.0)

func _process(_delta: float) -> void: if on and main.state != "replay": _let_go()

## The same karts from the ears of another one.
func _hear() -> void: main.race.me = focus; main.sound.begin(); main.sound.hush(not playing or photo.on)

func watch(r: Racer) -> void:
	if r == focus: return
	focus = r; _spot = -1; _way = _heading(); shift = Vector3.ZERO; _hear(); _still = false
	if camera == HELMET and r.view.display == null: r.view.with_screen()

## The karts in the order they are in at this moment.
func list() -> Array[Racer]:
	var all: Array[Racer] = []; for k in tape.karts: if k.r in main.race.racers and k.first <= t * Tape.RATE: all.append(k.r)
	all.sort_custom(func(a: Racer, b: Racer) -> bool: return a.place < b.place); return all

func next_kart(d: int) -> void: var all := list(); if all: watch(all[posmod(all.find(focus) + d, all.size())])
func next_camera(d := 1) -> void: use(posmod(camera + d, CAMERAS.size()))
func use(c: int) -> void:
	camera = c; _spot = -1; _still = false; _way = _heading(); lean = 0.0; shift = Vector3.ZERO
	if c == AROUND: fov = 50.0; far = clampf(far, 2.0, 12.0)
	if c == HELMET and focus.view.display == null: focus.view.with_screen()

func play(yes: bool) -> void:
	if yes and t >= tape.now() - 0.02: seek(tape.start() if tape.green < 0 else maxf(tape.green / Tape.RATE - 2.2, tape.start()))
	playing = yes; main.sound.hush(not yes or photo.on)

func seek(to: float) -> void:
	to = clampf(to, tape.start(), tape.now())
	if to < t: main.effects.clear_marks()
	elif to > t + 0.5: main.effects._last.clear(); main.effects.wreck._seen.clear()      # What came off in what was skipped doesn't come off here
	t = to; _was = to; _still = false; main.backfire.clear()

## To the next thing worth seeing, or the one before: a little earlier, so that you see it come.
func jump(d: int) -> void:
	var best: Variant = null
	for m in tape.moments:
		var at: float = maxf(m.at - 2.5, tape.start())
		if d > 0 and at > t + 0.3 and (best == null or at < best.at - 2.5): best = m
		if d < 0 and at < t - 1.5 and (best == null or at > best.at - 2.5): best = m
	if best == null: seek(tape.start() if d < 0 else tape.now()); return
	if best.r in main.race.racers: watch(best.r)
	seek(best.at - 2.5); bar.tell(best.text)

# --- every frame

func frame(delta: float) -> void:
	var step: float = delta * SPEEDS[speed] if playing and not photo.busy else 0.0
	if step > 0.0:
		t += step
		if t >= tape.now(): t = tape.now(); play(false)
	if not photo.busy:
		pose(step); film(delta); main.race.world.air.update(step, main.cam)
		if photo.on: photo.watch(delta)
	if playing and not photo.on: _listen(delta)
	_still = not playing; bar.queue_redraw()

## Puts the whole race the way it was at `t`.
func pose(step: float) -> void:
	var race: Race = main.race; var cam: Camera3D = main.cam; var fx: Effects = main.effects
	if not _still or step > 0.0:
		var near := tan(deg_to_rad(cam.fov * 0.5)) / tan(deg_to_rad(35.0))
		var sky := race.weather; sky.at(maxf(t - tape.green / Tape.RATE, 0.0) if tape.green >= 0 else 0.0); race.world.air.hold(t)
		for k in tape.karts:
			var r: Racer = k.r; if not is_instance_valid(r.view) or (r not in race.racers and r != race.guide.car): continue
			r.view.visible = tape.put(k, t)
			if not sky.dry(): r.sim.water = sky.line if absf(r.lat - race.track.at(race.track.line, r.s)) < 1.8 else sky.film
			if ago >= 0.0 and turned.has(r): r.view.turned = turned[r].x - r.sim.wheel_l * ago; r.view.axle_turned = turned[r].y - r.sim.axle * ago
			if r.view.visible: r.view.bare_head = r == focus and camera == HELMET and not photo.on; r.view.update(r.sim, 0.0 if ago >= 0.0 else maxf(step, 0.0001 if playing else 0.1), r.sim.pos.distance_to(cam.position) * near)      # A long lens brings it near
		if race.guide.car and tape.green >= 0: var now := t - tape.green / Tape.RATE; race.guide.lamps(now, race.safety_from > 0.0 and now > race.safety_from and (race.safety_in <= 0.0 or now < race.safety_in - Safety.LAST))
		tape.put_loose(t); var lamps: int = Tape.last(tape.lamps, t); if lamps != _lamps: _lamps = lamps; race.world.start_lights(lamps); if lamps > 0 and playing: main.sound.shot("beep", 0.4, 0.8)
		var f: Variant = Tape.last(tape.flags, t); if f != null and f != _flags: _flags = f; for i in f.size(): race.world.panels[i].mat.set_shader_parameter("flag", f[i])
		race.world.star = Vector4(focus.sim.pos.x, focus.sim.pos.z, focus.sim.speed(), 0.0)
		if focus.view.display: focus.view.set_revs(focus.sim.revs()); focus.view.show_speed(focus.sim.speed() * 3.6, maxi(focus.lap, 1), maxf(step, 0.02))
	main.boxes.update(step, cam.position)
	if step <= 0.0: return
	for h in tape.hits:
		if h.at <= _was or h.at > t: continue
		var d: float = h.where.distance_to(cam.position); if d > 70.0: continue
		Effects.knock(h.where, h.hard, race.racers)
		if h.hard > 2.5: fx.sparks(h.where, h.hard, h.vel)
		if h.hard > 5.0: fx.shards(h.where, h.hard, race.racers); if camera != TV and h.where.distance_to(focus.sim.pos) < 1.5: _shake = clampf(h.hard / 10.0, 0.0, 1.0)
		if h.hard > 4.5: race.world.react(h.where, 2)
		main.sound.shot(["hit_soft", "hit_soft", "hit_hard", "hit_hard", "hit_kart"][h.kind], clampf(h.hard / 9.0, 0.08, 1.0) * clampf(1.0 - d / 45.0, 0.0, 1.0), randf_range(0.9, 1.15) * _tempo())
	_was = t; fx.update(step, race.racers, cam.position); main.backfire.update(step, race.racers, cam.position)

func _tempo() -> float: return clampf(pow(SPEEDS[speed], 0.6), 0.4, 1.6)

## The engine of the kart you watch is as loud as you are near, comes higher than it goes, and slow motion makes everything deep.
func _listen(delta: float) -> void:
	var sound: Sound = main.sound; sound.update(delta, camera == HELMET); var way: Vector3 = main.cam.position - focus.sim.pos; var d := way.length(); var loud := 0.0 if camera != TV else linear_to_db(clampf(5.0 / maxf(d, 1.0), 0.04, 1.0)); var pitch_ := _tempo()
	if camera == TV and SPEEDS[speed] <= 2.0: pitch_ *= clampf(1.0 + focus.sim.vel.dot(way / maxf(d, 0.1)) / 200.0 * clampf(d / 5.0, 0.0, 1.0), 0.8, 1.25)
	for p: AudioStreamPlayer in sound._on + sound._off: if p: p.pitch_scale *= pitch_; p.volume_db += loud
	for p: AudioStreamPlayer in sound._loops.values(): p.pitch_scale *= pitch_; p.volume_db += 0.35 * loud      # These glide to where they go, so a part of it each time comes to all of it
	for o: Array in sound._others.values(): for p: AudioStreamPlayer3D in o: p.pitch_scale *= _tempo()

# --- the cameras

func _heading() -> float: var f := focus.sim.forward(); return atan2(-f.x, -f.z)
func middle() -> Vector3: return focus.sim.pos + Vector3(0, 0.22, 0)

func film(delta: float) -> void:
	var cam: Camera3D = main.cam; var track: Track = main.track; var s := focus.sim; var p := middle(); var kart := focus.view.global_transform.basis.orthonormalized(); var real: float = delta * (SPEEDS[speed] if playing else 0.0); cam.h_offset = 0.0; cam.v_offset = 0.0; _shake *= exp(-real * 6.0)
	var fresh := _spot == -1; _way = _heading() if fresh else lerp_angle(_way, _heading(), 1.0 - exp(-real * 6.0)); var kind := camera
	if photo.on: kind = AROUND
	elif kind == TV and (focus.pit != Racer.TRACK or absf(focus.lat) > 22.0): kind = BEHIND
	match kind:
		TV:
			var i := _best_spot(focus.s); var cut := i != _spot; _spot = i; var at: Vector3 = _spots[i][1]; var to := p + s.vel * 0.05; _aim = to if cut or fresh or real == 0.0 else _aim.lerp(to, 1.0 - exp(-real * 14.0))
			var d := at.distance_to(p); var want := clampf(rad_to_deg(2.0 * atan(2.0 / d)), 9.0, 58.0); cam.fov = want if cut or fresh else lerpf(cam.fov, want, 1.0 - exp(-real * 3.5))
			var hand := Vector3(sin(t * 1.7) + 0.5 * sin(t * 3.9), 0.7 * sin(t * 2.3 + 1.0), cos(t * 1.9)) * 0.0022 * d; cam.look_at_from_position(at, _aim + hand)
		BEHIND:
			_spot = 0; var b := Basis(Vector3.UP, _way); var hill := track.climb(p, -b.z); _hill = hill if fresh else lerpf(_hill, hill, 1.0 - exp(-real * 4.0)); b = b * Track.lean(_hill); var q := p + b * Vector3(0, 0.95, 2.9); q.y = maxf(q.y, track.land(q.x, q.z) + 0.4); cam.look_at_from_position(q, p + b * Vector3(0, 0.15, -2.0)); cam.fov = 60.0
		HELMET:
			_spot = 0; cam.fov = 82.0; cam.global_transform = Transform3D(kart * Basis(Vector3.RIGHT, -0.10), focus.view.eye())
		FRONT:
			_spot = 0; cam.fov = 52.0; cam.global_transform = Transform3D(kart * Basis(Vector3.UP, PI + 0.16) * Basis(Vector3.RIGHT, -0.10), focus.view.position + kart * Vector3(-0.34, 0.60, -1.75))
		ABOVE:
			_spot = 0; var b := Basis(Vector3.UP, _way); cam.fov = 48.0; cam.look_at_from_position(p + b * Vector3(0, 13.0, 9.0), p + b * Vector3(0, 0, -2.5))
		AROUND: _spot = 0; stand(cam, p, _way)
	if _shake > 0.02 and playing: cam.rotate_object_local(Vector3.BACK, sin(t * 41.0) * 0.03 * _shake)

## The camera you move yourself.
func stand(cam: Camera3D, p: Vector3, way: float) -> void:
	var look := p + shift; var b := Basis(Vector3.UP, way + yaw) * Basis(Vector3.RIGHT, -pitch); var q := look + b * Vector3(0, 0, far); q.y = maxf(q.y, main.track.land(q.x, q.z) + 0.10)
	cam.look_at_from_position(q, look); cam.rotate_object_local(Vector3.BACK, lean); cam.fov = fov

## Takes over from whatever camera is on, from the same place if that can be.
func grab() -> void:
	if camera == AROUND: return
	var cam: Camera3D = main.cam; var d := cam.position - middle(); var was := camera; _way = _heading(); shift = Vector3.ZERO; lean = 0.0; camera = AROUND; _still = false
	if was == HELMET or d.length() < 1.2 or d.length() > 45.0: far = 3.6; fov = 50.0; yaw = 0.7; pitch = 0.2; return
	far = d.length(); fov = clampf(cam.fov, 8.0, 80.0); yaw = angle_difference(_way, atan2(d.x, d.z)); pitch = asin(clampf(d.y / far, -0.99, 0.99))

func turn(by: Vector2) -> void: grab(); yaw = wrapf(yaw - by.x, -PI, PI); pitch = clampf(pitch + by.y, -0.12, 1.5)
func walk(by: float) -> void: grab(); far = clampf(far * by, 1.1, 45.0)
func slide(by: Vector2) -> void:
	grab(); var b: Basis = main.cam.global_transform.basis; shift += (b.x * -by.x + b.y * by.y) * far * tan(deg_to_rad(fov * 0.5)) * 2.0; shift = shift.limit_length(12.0); shift.y = maxf(shift.y, -0.3)

func _best_spot(s: float) -> int:
	var L: float = main.track.length; var best := 0; var least := 1e9
	for i in _spots.size():
		var d := absf(fposmod(_spots[i][0] - 5.0 - s + L * 0.5, L) - L * 0.5); if d < least: least = d; best = i
	return best

## Stands TV cameras round the whole track: beside it where nothing is in the way, a man's height or a little more, more often on the outside of a corner.
func _place_cameras() -> void:
	var track: Track = main.track; var n := maxi(roundi(track.length / APART), 4); _spots.clear()
	for i in n:
		var middle_ := track.length * i / n; var best := -1e9; var at := Vector3.ZERO; var along := middle_
		for ds: float in [0.0, -12.0, 12.0]: for side: float in [-1.0, 1.0]: for out: float in [2.2, 3.6, 5.5]: for up: float in [1.3, 2.6]:
			var s := fposmod(middle_ + ds, track.length); var edge := track.at(track.half_l, s) if side > 0.0 else track.at(track.half_r, s); var p := track.place(s, side * (edge + out)); p.y = track.land(p.x, p.z) + up
			var k := track.nearest(p.x, p.z); var lat := track.locate(p, k).y; var room := absf(lat) - (track.half_l[k] if lat > 0.0 else track.half_r[k]); if room < 1.6: continue      # On another part of the track
			var good := 2.0 - out * 0.12 - absf(ds) * 0.03 - signf(track.at(track.curve, s)) * side * minf(absf(track.at(track.curve, s)) * 40.0, 1.0) * 0.8 + randf() * 0.5 - (0.3 if up > 2.0 else 0.0)
			for a: float in [-32.0, -20.0, -10.0, 0.0, 10.0, 20.0]:
				var to := track.place(s + a, 0.0) + Vector3(0, 0.5, 0); if _blocked(p, to): good -= 1.0
			if main.race.pits.away(p, main.race.pits.near(p)) < 2.5: good -= 3.0
			if good > best: best = good; at = p; along = s
		if best > -1e8: _spots.append([along, at])

## Whether a wall higher than the line of sight stands between. Looks only in the squares of the race's map of walls that the line crosses.
func _blocked(p: Vector3, q: Vector3) -> bool:
	var a := Vector2(p.x, p.z); var b := Vector2(q.x, q.z); var far_ := a.distance_to(b); var n := ceili(far_ / 3.0); var grid: Dictionary = main.race._grid; var was := Vector2i(99999, 0)
	for i in n + 1:
		var at := a.lerp(b, float(i) / n); var c := Vector2i(floori(at.x / 6.0), floori(at.y / 6.0)); if c == was or not grid.has(c): continue
		was = c
		for w: Array in grid[c]:
			if i == 0 and Geometry2D.get_closest_point_to_segment(a, w[0], w[1]).distance_to(a) < 0.5 + float(w[3]): return true
			var x: Variant = Geometry2D.segment_intersects_segment(a, b, w[0], w[1]); if x == null: continue
			if lerpf(p.y, q.y, a.distance_to(x) / maxf(far_, 0.01)) < main.track.land(x.x, x.y) + (1.05 if w[2] != 3 else 1.9): return true
	return false
