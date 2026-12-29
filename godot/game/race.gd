class_name Race
extends Node3D
## The race: who is where, what hits what, and race control. It knows nothing of menus, keys, sound or the network: it tells them through signals.

signal said(what: String, more: Dictionary)       ## Race control speaks to me
signal hit(where: Vector3, hard: float, kind: int, mine: bool)
signal lap_done(r: Racer)
signal ended
signal lamp(on: int)                            ## Another red light came on

enum { WAITING, LIGHTS, GREEN, OVER }     ## On the grid, lights coming on, racing, done
const LAMP := 0.75       ## Seconds between the red lights
const ROW := 4.2         ## Metres between the rows of the grid
const CIRCLES := [-0.46, 0.0, 0.46]
const RADIUS := 0.60
const SOFT := [[0.22, 0.45], [0.18, 0.30], [0.34, 0.25], [0.10, 0.35]]   ## How much it bounces and rubs: tyres, plastic, concrete, fence
const NAMES := ["Dizzy Lindqvist", "Marge Overtaker", "Slick Ricky", "Nonna Turbo", "Bruno Brakes", "Two-Stroke Tina", "Wide Load Walt", "Apex Annie", "Colin Kerb", "Late Lena", "Gravel Gus", "Hairpin Hana"]

var track: Track
var world: World
var pits: PitLane
var racers: Array[Racer] = []
var me: Racer
var order: Array[Racer] = []
var phase := WAITING
var time := 0.0          ## Since the lights went out
var clock := 0.0         ## In this phase
var laps := 5
var long := false        ## Tyres and fuel run down fast, and you must stop once
var practice := false
var level := 1           ## 0 easy, 1 club, 2 fast
var damage := true
var judge := true        ## This device decides about the computer drivers and the start
var steps := 3          ## Parts of a frame for a kart someone drives here. The computer ones do with 2
var lights_at := 4.0
var flags := PackedInt32Array()
var flag_me := 0
var flag_for := 0.0
var fastest: Racer
var record := 0.0
var closing := -1.0
var help := 0.6
var shake_view := 0.0
var free_run := false
var _grid := {}
var _lamps := 0
var _flag_clock := 0.0
var _frame := 0
var _blue_told := -9.0
var _yellow_told := -9.0

func setup(t: Track, w: World) -> void:
	track = t; world = w; pits = PitLane.new(t, w.pit, w.boxes); w.pit_signs(pits); flags.resize(w.panels.size())
	for k in w.walls.size():
		var q: Array = w.walls[k]; var a := Vector2(q[0], -q[1]); var b := Vector2(q[2], -q[3]); var lo := a.min(b) - Vector2(1.6, 1.6); var hi := a.max(b) + Vector2(1.6, 1.6)
		for x in range(floori(lo.x / 6.0), floori(hi.x / 6.0) + 1): for y in range(floori(lo.y / 6.0), floori(hi.y / 6.0) + 1):
			var c := Vector2i(x, y)
			if not _grid.has(c): _grid[c] = []
			_grid[c].append([a, b, int(q[4]), float(q[5])])

func clear() -> void:
	for r in racers: r.view.queue_free()
	racers.clear(); order.clear(); me = null; phase = WAITING; time = 0.0; clock = 0.0; fastest = null; closing = -1.0; free_run = false; flag_me = 0; _yellow_told = -9.0; _blue_told = -9.0
	world.start_lights(0)

func add(who: int, name: String, number: int, livery: int, style: int, id := "") -> Racer:
	var r := Racer.new(); r.who = who; r.name = name; r.number = number; r.livery = livery; r.style = style; r.id = id; r.slot = racers.size()
	r.sim = KartSim.new(); r.sim.track = track; r.view = KartView.new(); add_child(r.view); r.view.setup(livery, style, number)
	if who == Racer.ME: me = r; r.view.with_screen()
	racers.append(r); order.append(r); return r

func remove(r: Racer) -> void:
	r.view.queue_free(); racers.erase(r); order.erase(r)

## Gives a kart to a computer driver, for instance when its player leaves.
func give_to_computer(r: Racer) -> void:
	r.who = Racer.COMPUTER; _make_ai(r)
	if phase == GREEN: r.ai.hold = false

func _make_ai(r: Racer) -> void:
	r.ai = AiDriver.new(r.sim, [0.865, 0.925, 0.972][level] + (0.018 * sin(r.slot * 2.4) - 0.0015 * r.slot)); r.ai.nerve = fposmod(r.slot * 0.37, 1.0); r.guard = fposmod(r.slot * 0.53 + 0.25, 1.0); r.calm = fposmod(r.slot * 0.71 + 0.1, 1.0)

## Puts everyone on the grid, two by two behind the start line, standing still.
func line_up() -> void:
	phase = WAITING; clock = 0.0; time = 0.0; order = racers.duplicate(); order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.slot < b.slot)
	for r in racers:
		var back := grid_back(r.slot); var side := 1.45 if r.slot % 2 == 0 else -1.45
		if practice: side = 0.0
		var s := track.length - back; r.sim.reset(track.place(s, track.at(track.lane, s) + side), track.heading(s)); r.sim.held = true; r.sim.wear_rate = rate(); r.sim.fuel = 6.0 if not long else minf(laps * 0.62 * 0.23 * rate(), 7.5)
		r.lap = 0; r.done = -back; r.s = s; r.wait = 0.0; r.react = -1.0
		if r.who == Racer.COMPUTER: _make_ai(r); r.ai.offset = side + track.at(track.lane, s) - track.at(track.line, s); r.ai.want_offset = r.ai.offset
		r.sim.new_tyres()
		for i in 4: r.sim.temp[i] = 72.0     # The formation lap warmed them up
	world.start_lights(0)

## In a long race a set of tyres lasts a bit more than half of it, however short it is.
func rate() -> float: return clampf(75.0 / maxf(laps, 1.0), 1.0, 14.0) if long else 1.0

func go() -> void:
	world.loose.tidy(); phase = LIGHTS; clock = 0.0; lights_at = LAMP * 5.0 + randf_range(0.7, 1.9); _lamps = 0
	if practice: lights_out()

## How far behind the line a place on the grid is. The front wheels stand just behind it.
static func grid_back(slot: int) -> float: return 1.9 + floorf(slot / 2.0) * ROW + (ROW * 0.5 if slot % 2 else 0.0)

## Joins a race that is already on, from the pits.
func join_late(r: Racer) -> void:
	r.sim.reset(pits.boxes[r.slot % pits.boxes.size()].origin, 0.0); r.sim.held = true; r.pit = Racer.SERVICE; r.pit_i = pits.box_at[r.slot % pits.boxes.size()]; r.service = 0.5; r.clock = 0.0; r.from_pose = pits.boxes[r.slot % pits.boxes.size()]; r.sim.wear_rate = rate(); r.s = track.locate(r.sim.pos, track.nearest(r.sim.pos.x, r.sim.pos.z)).x; r.done = r.s - track.length; r.jobs = []

func lights_out() -> void:
	if phase != LIGHTS: return
	phase = GREEN; time = 0.0; clock = 0.0; world.start_lights(0); flag_me = 1; flag_for = 4.0; said.emit("go", {})
	for r in racers:
		if r.ai: r.wait = 0.0 if r.who == Racer.REMOTE else [0.42, 0.30, 0.22][level] + 0.16 * r.ai.nerve
		else: r.sim.held = false

func step(delta: float) -> void:
	_frame += 1; clock += delta
	if phase == GREEN or phase == OVER: time += delta
	if phase == LIGHTS:
		var on := mini(int(clock / LAMP) + 1, 5)
		if on != _lamps: _lamps = on; world.start_lights(on); lamp.emit(on)
		if judge and clock > lights_at: lights_out()
	for r in racers:
		var s := r.sim
		s.bursts = damage
		if r.ghost > 0.0: r.ghost -= delta
		if r.fresh_hit > 0.0:
			r.fresh_hit -= delta
			if r.hit_by == me and me and phase == GREEN and (r.spun or (_wheels_out(r) and r.sim.speed() < 8.0)): r.hit_by = null; r.fresh_hit = 0.0; _fine(me, 5, "contact")
		if phase == WAITING or phase == LIGHTS:
			if r.ai and r.who != Racer.REMOTE: s.throttle = 0.45 + 0.35 * sin(clock * (3.0 + r.slot * 0.7) + r.slot) if phase == LIGHTS else 0.0; s.steer = 0.0; s.brake = 0.0
			s.advance(delta, steps); continue
		if r.wait > 0.0:
			r.wait -= delta
			if r.wait <= 0.0: s.held = false
		if r == me and r.react < 0.0 and s.throttle > 0.3: r.react = time
		if r.who == Racer.REMOTE: _where(r); continue
		if r.ai and r.pit == Racer.TRACK: _think(r, delta)
		_pits(r, delta)
		_tow(r)
		if not s.held: s.advance(delta, steps if r == me else 2)
		_where(r); _walls(r)
		_rules(r, delta)
		_trouble(r, delta)
	_contacts(); world.loose.step(delta, racers, track, func(at: Vector3, hard: float, mine: bool) -> void: hit.emit(at, hard, 1, mine), me); _sort()
	if _frame % 15 == 0: _panels()
	if flag_for > 0.0:
		flag_for -= delta
		if flag_for <= 0.0: flag_me = 0
	if phase == GREEN and closing >= 0.0 and judge:
		closing -= delta
		if closing <= 0.0 or racers.all(func(r: Racer) -> bool: return r.finished or r.out): _close()

func _close() -> void:
	finish_now(); ended.emit()

func finish_now() -> void:
	if phase == OVER: return
	for r in racers:
		if not r.finished: r.finished = true; r.out = true; r.time = time + (laps * track.length - r.done) / 18.0
	phase = OVER; _sort()

# --- where everyone is

func _where(r: Racer) -> void:
	var here := track.locate(r.sim.pos, r.sim.at); var s := fposmod(here.x, track.length); var d := s - r.s
	if d < -track.length * 0.5: d += track.length
	elif d > track.length * 0.5: d -= track.length
	if r.who != Racer.REMOTE and d > 45.0 and r.pit == Racer.TRACK:   # Went straight across the grass to a later part
		if not r.finished and phase == GREEN: _fine(r, 5, "cut")
	r.lat = here.y; r.s = s
	if r.who == Racer.REMOTE: return     # They count their own metres
	r.done += d
	var now := floori(r.done / track.length) + 1
	if now > r.lap and not r.finished and phase == GREEN:
		if r.lap > 0:
			var t := time - r.lap_from; r.last_lap = t
			if r.best_lap == 0.0 or t < r.best_lap: r.best_lap = t
		r.lap = now; r.lap_from = time
		if r.lap > 1:
			if record == 0.0 or r.last_lap < record: record = r.last_lap; fastest = r
			lap_done.emit(r)
		if not practice and r.lap > laps: _finish(r)
		elif r == me and r.lap > 1 and not practice:
			var left := laps - r.lap + 1
			if left == 1: said.emit("last_lap", {})
			elif left in [2, 3, 5, 10]: said.emit("to_go", {n = left})
			elif fastest == me and racers.size() > 1 and r.lap > 2: said.emit("fastest", {})

func _finish(r: Racer) -> void:
	r.finished = true; r.time = time
	if long and r.stops == 0: r.penalty += 40; if r == me: said.emit("no_stop", {n = 40})
	if r.sim.bumper >= 0.5 and laps >= 2: _fine(r, 5, "fairing")
	if closing < 0.0: closing = 40.0
	if r.ai == null: r.ai = AiDriver.new(r.sim, 0.7); r.ai.offset = r.lat - track.at(track.line, r.s); r.ai.want_offset = 0.0
	r.ai.top = 17.0
	if r == me: _sort(); flag_me = 7; flag_for = 8.0; said.emit("finish", {place = r.place, of = racers.size()})

func _sort() -> void:
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.finished != b.finished: return a.finished
		if a.finished: return a.time + a.penalty < b.time + b.penalty
		return a.done > b.done)
	for i in order.size(): order[i].place = i + 1

# --- race control

func _fine(r: Racer, seconds: int, why: String) -> void:
	if practice: return
	r.penalty += seconds
	if r == me: said.emit("penalty", {why = why, n = seconds})

func _wheels_out(r: Racer) -> bool:
	var s := r.sim; var side := absf(s.basis.x.dot(track.lefts[s.at])) * 0.5 + absf(s.basis.z.dot(track.lefts[s.at])) * 0.5
	return r.lat - side > track.half_l[s.at] or r.lat + side < -track.half_r[s.at]

func _rules(r: Racer, delta: float) -> void:
	if r.pit != Racer.TRACK or r.finished: return
	var v := r.sim.speed()
	if _wheels_out(r) and r.ghost <= 0.0:
		if r.off_for == 0.0: r.off_speed = v
		r.off_for += delta
		# Only counts when it did not cost any time: losing speed on the grass is punishment enough
		if r.off_for > 0.35 and not r.off_counted and v > track.speed[r.sim.at] * 0.82 and v > r.off_speed * 0.85 and v > 9.0 and pits.away(r.sim.pos, pits.near(r.sim.pos)) > 3.0:
			r.off_counted = true
			if r == me and not practice:
				r.strikes += 1
				if r.strikes < 3: said.emit("limits", {n = r.strikes})
				elif r.strikes == 3: flag_me = 10; flag_for = 5.0; said.emit("limits_last", {})
				else: _fine(r, 5, "limits")
	else: r.off_for = 0.0; r.off_counted = false
	# Broken enough for the black flag with the orange disc: three laps to come in
	var broken := maxf(maxf(r.sim.steering, r.sim.bent_axle), r.sim.engine)
	if damage and r == me and not practice:
		if broken > 0.55:
			if r.orange_lap < 0: r.orange_lap = r.lap; flag_me = 11; flag_for = 7.0; said.emit("orange", {})
			elif r.lap > r.orange_lap + 3: r.orange_lap = r.lap; _fine(r, 10, "orange")
	if r == me and not practice and _frame % 10 == 0:
		if long and r.stops == 0 and r.told_stop != r.lap and not r.wants_pit and laps - r.lap in [3, 1] and r.s > track.length * 0.45 and r.s < track.length * 0.48: r.told_stop = r.lap; said.emit("must_stop", {n = laps - r.lap + 1})
		if long and r.sim.wear.has(1.0) == false and maxf(r.sim.wear[2], r.sim.wear[3]) > 0.82 and not r.told_tyres: r.told_tyres = true; said.emit("tyres", {})
		if r.lap > 1 and time - _blue_told > 14.0:
			for o in racers:
				var gap := r.done - o.done + track.length
				if o != r and not o.finished and o.lap > r.lap and gap < 0.0 + track.length and fposmod(r.s - o.s, track.length) < 13.0: _blue_told = time; flag_me = 4; flag_for = 5.0; said.emit("blue", {})

# --- trouble: spins, being stuck, and the marshals who put you back

func _trouble(r: Racer, delta: float) -> void:
	if r.pit != Racer.TRACK or phase == LIGHTS: return
	var s := r.sim; var v := s.speed(); var ahead := s.forward().dot(track.heads[s.at])
	if r == me: _tyre_talk(r)
	var slide := v > 4.0 and s.vel.normalized().dot(s.forward()) < 0.5
	if slide and not r.spun: r.spun = true; if r == me and v > 8.0: said.emit("spin", {})
	elif not slide and v > 6.0 and ahead > 0.6: r.spun = false
	r.slow_for = r.slow_for + delta if v < 3.0 and time > 4.0 else 0.0
	var upset := s.basis.y.y < 0.3
	if v < 1.5 or upset: r.stuck += delta
	elif v > 4.0 and ahead > 0.0: r.stuck = 0.0
	if r.who == Racer.COMPUTER or r.finished:
		if r.stuck > 3.2: rescue(r)
	elif upset and r.stuck > 1.6: rescue(r)

## Race control tells you once that a tyre is about to go, and once that it went.
var _tyre_told := [0, 0, 0, 0]
func _tyre_talk(r: Racer) -> void:
	for i in 4:
		var now := 2 if r.sim.puncture[i] > 0.5 else (1 if r.sim.strain[i] > KartSim.WARN else (0 if r.sim.strain[i] < 0.45 else mini(_tyre_told[i], 1)))
		if now > _tyre_told[i]: said.emit("tyre_burst" if now == 2 else "tyre_warn", {tyre = i})
		_tyre_told[i] = now

## Two marshals lift the kart back on the track, facing the right way.
func rescue(r: Racer) -> void:
	if r.pit != Racer.TRACK: return
	var s := r.sim; var lat := clampf(r.lat, -track.half_r[s.at] + 0.8, track.half_l[s.at] - 0.8); s.reset(track.place(r.s, lat), track.heading(r.s)); r.stuck = 0.0; r.ghost = 2.5; r.spun = false; r.off_for = 0.0
	if r.ai: r.ai.offset = lat - track.at(track.line, r.s); r.ai.want_offset = 0.0
	if r == me: said.emit("rescue", {})

func _panels() -> void:
	var trouble: Array[float] = []
	if phase == GREEN:
		for r in racers:
			if r.slow_for > 0.6 and r.pit == Racer.TRACK and not r.finished and absf(r.lat) < 9.0: trouble.append(r.s)
	for i in flags.size():
		var s: float = world.panels[i].s; var f := 0
		if phase == LIGHTS or phase == WAITING: f = 5
		elif phase == GREEN and time < 6.0: f = 1
		elif phase == OVER or (me and me.finished): f = 7
		else:
			for q in trouble:
				if fposmod(q - s, track.length) < 110.0: f = 2 if fposmod(q - s, track.length) > 55.0 else 3
			if f == 0 and flag_me == 4: f = 4
		if f != flags[i]: flags[i] = f; world.panels[i].mat.set_shader_parameter("flag", f)
	if me and phase == GREEN and not me.finished:
		for q in trouble:
			var d := fposmod(q - me.s, track.length)
			if d > 8.0 and d < 100.0 and time - _yellow_told > 12.0: _yellow_told = time; flag_me = 2; flag_for = 4.0; said.emit("yellow", {})

# --- the pits

func _pits(r: Racer, delta: float) -> void:
	var s := r.sim
	match r.pit:
		Racer.TRACK:
			if r.finished: return
			if r.ai and r.wants_pit:
				var to_go := fposmod(pits.from - r.s, track.length)
				if to_go < 30.0 or to_go > track.length - 12.0:
					var i := pits.near(s.pos); s_drive(r, i, sqrt(PitLane.LIMIT * PitLane.LIMIT + 2.0 * 5.5 * maxf(pits.leaves - i + (to_go if to_go < 30.0 else 0.0), 0.0)), delta)
			if _frame % 4 == 0 or r.wants_pit:
				var near := pits.near(s.pos)
				if near > pits.leaves and near < pits.leaves + 40 and pits.away(s.pos, near) < 2.6 and pits.gap(s.pos) > 0.3 and s.forward().dot(pits.heads[near]) > 0.5: r.pit = Racer.LANE; r.pit_i = near; if r == me: said.emit("pit_in", {})
		Racer.LANE:
			r.pit_i = pits.near(s.pos, r.pit_i); s.limit = PitLane.LIMIT; s_drive(r, r.pit_i, PitLane.LIMIT, delta)
			var box := r.slot % pits.boxes.size()
			if r.stops_here(pits, box): r.pit = Racer.PARKING; r.clock = 0.0; r.from_pose = Transform3D(s.basis, s.pos); s.held = true
			elif r.pit_i >= pits.joins or (pits.gap(s.pos) < -0.4 and r.pit_i > pits.leaves + 45): r.pit = Racer.TRACK; s.limit = 0.0; r.wants_pit = false; if r.ai: r.ai.offset = r.lat - track.at(track.line, r.s); r.ai.want_offset = 0.0
		Racer.PARKING:
			r.clock += delta; var f := clampf(r.clock / 1.5, 0.0, 1.0); _slide(r, r.from_pose, _box_pose(r), f)
			if f >= 1.0: r.pit = Racer.SERVICE; r.clock = 0.0; _plan(r); if r == me: said.emit("service", {})
		Racer.SERVICE:
			r.clock += delta; var up := minf(minf(r.clock * 1.5, (r.service - r.clock) * 2.0), 1.0); var p := _box_pose(r); p.origin.y += 0.32 * smoothstep(0.0, 1.0, maxf(up, 0.0)); s.pos = p.origin; s.basis = p.basis; s.vel = Vector3.ZERO; s.axle = 0.0; s.wheel_l = 0.0
			if r.clock >= r.service:
				if "tyres" in r.jobs: s.new_tyres(); r.told_tyres = false
				if "repairs" in r.jobs: s.repair(); r.orange_lap = -1
				if "fuel" in r.jobs: s.fuel = minf(maxf(s.fuel, (laps - r.lap + 1.5) * 0.23 * rate()), KartSim.CAPACITY)
				if r.jobs.size() > 0: r.stops += 1
				r.pit = Racer.LEAVING; r.clock = 0.0; r.from_pose = _box_pose(r); if r == me: said.emit("pit_go", {})
		Racer.LEAVING:
			r.clock += delta; var f := clampf(r.clock / 1.3, 0.0, 1.0); var i := mini(pits.box_at[r.slot % pits.boxes.size()] + 6, pits.path.size() - 1); var goal := Transform3D(Basis.looking_at(pits.heads[i]), pits.path[i] + Vector3(0, KartSim.height(), 0)); _slide(r, r.from_pose, goal, f)
			if f >= 1.0: s.held = false; s.reset(pits.path[i], atan2(-pits.heads[i].x, -pits.heads[i].z)); s.vel = s.forward() * 6.0; s.axle = 6.0 / KartSim.RADIUS_R; r.pit = Racer.LANE; r.pit_i = i; r.wants_pit = false

func s_drive(r: Racer, i: int, speed: float, delta: float) -> void:
	if r.ai == null and r.pit != Racer.LANE: return
	var d := r.ai
	if d == null: d = AiDriver.new(r.sim, 0.9)     # The lane is narrow: it steers itself, you only brake or go
	var steer_to := pits.path[mini(i + 3 + int(r.sim.speed() * 0.22), pits.path.size() - 1)]; d.steer_to(steer_to, delta)
	if r.ai: d.speed_to(speed, delta)
	elif r.pit == Racer.LANE:
		if r.sim.speed() > speed + 0.5: r.sim.brake = clampf((r.sim.speed() - speed) * 0.25, 0.0, 0.8); r.sim.throttle = 0.0
		else: r.sim.throttle = 0.6; r.sim.brake = 0.0

func _box_pose(r: Racer) -> Transform3D:
	var b := pits.boxes[r.slot % pits.boxes.size()]; return Transform3D(b.basis, b.origin + Vector3(0, KartSim.height(), 0))

func _slide(r: Racer, a: Transform3D, b: Transform3D, f: float) -> void:
	var way := a.origin.distance_to(b.origin); var h1 := -a.basis.z * way; var h2 := -b.basis.z * way; var g := f * f * (3.0 - 2.0 * f) * 0.5 + f * 0.5; var g2 := g * g; var g3 := g2 * g
	var p := a.origin * (2 * g3 - 3 * g2 + 1) + h1 * (g3 - 2 * g2 + g) + b.origin * (-2 * g3 + 3 * g2) + h2 * (g3 - g2); var s := r.sim; var d := p - s.pos; d.y = 0.0
	s.vel = d * 60.0; s.wheel_l = d.length() * 60.0 / KartSim.RADIUS_F; s.axle = s.wheel_l * 0.9; s.pos = Vector3(p.x, track.land(p.x, p.z) + KartSim.height(), p.z); s.at = track.nearest(p.x, p.z, s.at)
	if d.length() > 0.004: s.basis = s.basis.slerp(Basis.looking_at(d.normalized()), 0.25).orthonormalized()

func _plan(r: Racer) -> void:
	var s := r.sim; r.jobs = []; var t := 1.0; var worst := maxf(maxf(s.wear[0], s.wear[1]), maxf(s.wear[2], s.wear[3])); var flat := s.puncture[0] + s.puncture[1] + s.puncture[2] + s.puncture[3] > 0.0
	if long or worst > 0.4 or flat: r.jobs.append("tyres"); t += 5.0
	var broken := s.bumper + s.steering + s.bent_axle + s.frame + s.engine
	if broken > 0.15: r.jobs.append("repairs"); t += 1.5 + broken * 1.6
	var need := (laps - r.lap + 1.5) * 0.23 * rate() - s.fuel
	if long and need > 0.1: r.jobs.append("fuel"); t += 0.8 + need * 0.5
	r.service = t; r.nuts = 0; r.saved = 0.0
	if r.who == Racer.COMPUTER: r.service -= randf_range(0.0, 2.4)

## The wheel nuts: hit the button when the marker is in the green and the stop gets shorter.
func nut(good: bool) -> void:
	if me and me.pit == Racer.SERVICE and me.nuts < 4 and "tyres" in me.jobs:
		me.nuts += 1
		if good: me.service = maxf(me.service - 0.75, me.clock + 0.2); me.saved += 0.75

# --- the computer drivers' heads

func _think(r: Racer, delta: float) -> void:
	var a := r.ai; var s := r.sim; var v := s.speed()
	if phase == GREEN and not r.finished and _frame % 6 == r.slot % 6:
		var best: Racer = null; var gap := 99.0; a.top = 99.0; var left := 9.0; var right := -9.0; var edge_l := track.at(track.half_l, r.s) - 0.75; var edge_r := -track.at(track.half_r, r.s) + 0.75
		for o in racers:
			if o == r or o.ghost > 0.0 or o.pit != Racer.TRACK: continue
			var d := fposmod(o.s - r.s + track.length * 0.5, track.length) - track.length * 0.5; var x := o.lat - r.lat
			if absf(d) < 2.3:   # Side by side: leave each other room
				if x > 0.0: left = minf(left, o.lat - (1.28 if o == r.grudge else 1.45))
				else: right = maxf(right, o.lat + (1.28 if o == r.grudge else 1.45))
			elif d > 0.0 and d < 9.0 + v * 0.4 and d < gap and absf(x) < 1.7: gap = d; best = o
		var angry := r.grudge_for > 0.0 and r.grudge != null; var last := laps - r.lap < 1; var line := track.at(track.line, r.s + 4.0); var want := 0.0
		if best:
			var close := v - best.sim.speed(); var dares := -0.6 - (0.7 if angry and best == r.grudge else 0.0) - (0.5 * a.nerve if last else 0.0)
			if close > dares or gap < 5.0:   # Go round the side with more room, the inside of the next corner if there is one
				var room_l := edge_l - best.lat; var room_r := best.lat - edge_r; var bend := track.at(track.curve, r.s + 18.0); var go_left := room_l + bend * 25.0 > room_r
				if maxf(room_l, room_r) > 1.35: want = (best.lat + 1.5 if go_left else best.lat - 1.5) - line
			elif gap > 4.0 and v > 14.0 and absf(track.at(track.curve, r.s + 10.0)) < 0.012: want = clampf(best.lat, edge_r, edge_l) - line     # Sit in the hole it makes in the air
			if absf(best.lat - r.lat) < 1.15 and gap < 2.6 + maxf(close, 0.0) * 0.9: a.top = best.sim.speed() + (gap - 2.2) * 0.8
		# Someone right behind: cover the inside of the next corner, once, and then hold that line. And sweat a bit
		var hunter: Racer = null; var back := 11.0
		for o in racers:
			if o == r or o.ghost > 0.0 or o.pit != Racer.TRACK: continue
			var d := fposmod(r.s - o.s + track.length * 0.5, track.length) - track.length * 0.5
			if d > 1.8 and d < back: back = d; hunter = o
		r.cover_for = maxf(r.cover_for - delta * 6.0, 0.0)
		if hunter:
			if back < 6.0: r.pressed += delta * 6.0
			if best == null and r.cover_for <= 0.0 and v > 12.0 and hunter.sim.speed() > v - 0.8 and absf(track.at(track.curve, r.s)) < 0.02:
				for look: float in [22.0, 34.0, 46.0]:
					var bend := track.at(track.curve, r.s + look)
					if absf(bend) > 0.035:
						r.cover_for = 2.6 + look / v; r.cover = signf(bend) * (0.5 + 1.5 * r.guard) if r.guard > 0.35 or hunter == r.grudge or last else 0.0; break
		else: r.pressed = maxf(r.pressed - delta * 3.0, 0.0)
		if r.cover_for > 0.0 and best == null and absf(track.at(track.curve, r.s + 6.0)) < 0.05: want = r.cover
		r.grudge_for = maxf(r.grudge_for - delta * 6.0, 0.0)
		var target := clampf(line + want, maxf(edge_r, right), minf(edge_l, left)) if maxf(edge_r, right) < minf(edge_l, left) else r.lat
		a.want_offset = target - line
		# Now and then somebody misjudges a corner
		r.hurry -= delta * 6.0
		if r.hurry < -35.0 - a.nerve * 40.0: r.hurry = 1.6
		if r.pressed > 5.0 + 11.0 * r.calm and absf(track.at(track.curve, r.s + 14.0)) > 0.035: r.pressed = 0.0; r.hurry = 1.8; if hunter == me: said.emit("cracked", {name = r.name})
		var flat := s.puncture[0] + s.puncture[1] + s.puncture[2] + s.puncture[3] > 0.0
		# Keeps the field together a little, so there is someone to race
		var pull := 0.0
		if me and not me.finished and level < 2: pull = clampf((me.done - r.done) / 70.0, -1.0, 1.0) * (0.040 if level == 0 else 0.026)
		a.skill = [0.865, 0.925, 0.972][level] + 0.018 * sin(r.slot * 2.4) - 0.0015 * r.slot + pull + (0.065 if r.hurry > 0.0 else 0.0) + (0.010 if angry else 0.0) + (0.006 if last else 0.0) - 0.10 * maxf(s.steering, s.bent_axle) - (0.17 if flat else 0.0)
		var tired := maxf(s.wear[2], s.wear[3])
		if r.wants_pit == false and laps - r.lap >= 1 and ((long and r.stops == 0 and (tired > 0.55 + 0.25 * a.nerve or r.lap >= laps - 1)) or s.steering > 0.6 or s.bent_axle > 0.7 or (flat and laps - r.lap >= 3)): r.wants_pit = true
	a.drive(delta)

func _tow(r: Racer) -> void:
	var best := 0.0
	if r.sim.speed() > 12.0:
		for o in racers:
			if o == r or o.pit != Racer.TRACK: continue
			var d := o.sim.pos - r.sim.pos; var f := r.sim.forward(); var ahead := d.dot(f)
			if ahead > 1.0 and ahead < 20.0: best = maxf(best, clampf(1.5 - absf(d.dot(r.sim.basis.x)) * 0.9, 0.0, 1.0) * clampf((21.0 - ahead) / 13.0, 0.0, 1.0))
	r.sim.tow = lerpf(r.sim.tow, best, 0.08)

# --- hitting things

func _walls(r: Racer) -> void:
	var s := r.sim; var list: Variant = _grid.get(Vector2i(floori(s.pos.x / 6.0), floori(s.pos.z / 6.0)))
	if list == null or r.pit != Racer.TRACK: return
	for w: Array in list:
		for c: float in CIRCLES:
			var p := s.pos + s.basis.z * c; var q := Vector2(p.x, p.z); var on := Geometry2D.get_closest_point_to_segment(q, w[0], w[1]); var d := q - on; var l := d.length(); var reach: float = RADIUS + w[3]
			if l >= reach or l < 0.0001 or s.pos.y - track.land(s.pos.x, s.pos.z) > 1.1: continue
			var n := Vector3(d.x / l, 0, d.y / l); var arm := (s.basis.z * c - n * RADIUS); arm.y = -0.02; var v := s.vel + s.spin.cross(arm); var into := -v.dot(n); s.pos += n * (reach - l) * (0.5 if w[2] == 0 else 0.9)
			if into <= 0.0: continue
			var soft: Array = SOFT[w[2]]; var rn := arm.cross(n); var m := 1.0 / (1.0 / s.mass() + rn.y * rn.y / 19.0); var j: float = into * (1.0 + soft[0]) * m; var slip := v + n * into; slip.y = 0.0; var f := Vector3.ZERO
			if slip.length() > 0.1: f = -slip.normalized() * minf(j * soft[1], slip.length() * m * 0.5)
			s.vel += (n * j + f) / s.mass(); s.spin.y += arm.cross(n * j + f).y / 19.0; s.spin.x *= 0.7; s.spin.z *= 0.7
			if into > 1.0:
				hit.emit(p - n * RADIUS, into, w[2], r == me)
				if damage: var side := s.basis.inverse() * -n; s.hurt(side, into * [0.75, 0.75, 1.0, 0.7][w[2]] * (1.0 if r == me else 0.6))

func _contacts() -> void:
	for i in racers.size():
		var a := racers[i]
		if a.pit != Racer.TRACK or a.ghost > 0.0: continue
		for k in range(i + 1, racers.size()):
			var b := racers[k]; var gap := b.sim.pos - a.sim.pos
			if gap.length_squared() > 6.3 or b.pit != Racer.TRACK or b.ghost > 0.0: continue
			var deep := 0.0; var n := Vector3.ZERO; var at := Vector3.ZERO
			for ca: float in CIRCLES: for cb: float in CIRCLES:
				var p := a.sim.pos + a.sim.basis.z * ca; var q := b.sim.pos + b.sim.basis.z * cb; var d := q - p; d.y = 0.0; var l := d.length()
				if l < RADIUS * 2.0 and RADIUS * 2.0 - l > deep and l > 0.001: deep = RADIUS * 2.0 - l; n = d / l; at = (p + q) * 0.5
			if deep <= 0.0: continue
			var fa := a.who == Racer.REMOTE; var fb := b.who == Racer.REMOTE; var share := 0.5
			if not fa: a.sim.pos -= n * deep * share
			if not fb: b.sim.pos += n * deep * share
			var ra := at - a.sim.pos; var rb := at - b.sim.pos; ra.y = 0.0; rb.y = 0.0; var v := (b.sim.vel + b.sim.spin.cross(rb)) - (a.sim.vel + a.sim.spin.cross(ra)); var into := -v.dot(n)
			if into <= 0.0: continue
			var na := ra.cross(n); var nb := rb.cross(n); var m := 1.0 / (1.0 / a.sim.mass() + 1.0 / b.sim.mass() + (na.y * na.y + nb.y * nb.y) / 26.0); var j := n * into * 1.18 * m; var slip := v + n * into; slip.y = 0.0
			if slip.length() > 0.1: j -= slip.normalized() * minf(into * m * 0.18, slip.length() * m * 0.3)
			if not fa: a.sim.vel -= j / a.sim.mass(); a.sim.spin.y -= ra.cross(j).y / 26.0
			if not fb: b.sim.vel += j / b.sim.mass(); b.sim.spin.y += rb.cross(j).y / 26.0
			if into > 0.7:
				hit.emit(at, into, 4, a == me or b == me)
				if damage:
					if not fa: a.sim.hurt(a.sim.basis.inverse() * n, into * 0.62)
					if not fb: b.sim.hurt(b.sim.basis.inverse() * -n, into * 0.62)
			# Who ran into whom: the one behind who came in faster
			if into > 2.0 and phase == GREEN:
				var behind := a if a.done < b.done else b; var front := b if behind == a else a
				if behind.sim.speed() > front.sim.speed(): front.hit_by = behind; front.fresh_hit = 1.8
				if front == me: said.emit("bumped", {})
				if front.ai and behind.sim.speed() > front.sim.speed():
					if behind == me and front.grudge_for <= 0.0: said.emit("grudge", {name = front.name})
					front.grudge = behind; front.grudge_for = 30.0
