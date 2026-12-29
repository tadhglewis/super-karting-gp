class_name AiDriver
extends RefCounted
## Drives a KartSim along the racing line with the same controls a player has: no extra grip and no cheating with speed.

var sim: KartSim
var track: Track
var skill := 0.96          ## Of the speed the line allows
var nerve := 0.5           ## How soon it tries to pass
var offset := 0.0          ## Metres off the racing line, to pass or to leave room
var want_offset := 0.0
var hold := false          ## Keep to a lane and a speed: rolling start, slow procedure, pit
var hold_lat := 0.0
var hold_speed := 0.0
var top := 99.0
var care := 1.0            ## How much of the grip in the rain it trusts
var _wobble := randf() * 100.0
var _i := 0.0

func _init(s: KartSim, k := 0.96) -> void: sim = s; track = s.track; skill = k; s.by_itself = true

func drive(delta: float) -> void:
	var v := sim.speed(); var here := track.locate(sim.pos, sim.at); _wobble += delta
	var g := 1.0; var sky := sim.weather
	if sky != null and (sim.wets or not sky.dry()):      # What the tyres hold in this weather
		g = sky.here(true, sim.wets) * care
		if sim.wets: g *= KartSim.heat_grip(maxf(maxf(sim.temp[0], sim.temp[1]) + 30.0, 90.0))      # They boil on a dry road
		else: g *= 1.0 - 0.10 * sky.line
	offset = move_toward(offset, want_offset, delta * 2.2)
	var far := 2.1 + v * 0.24; var s := here.x + far
	var lat := hold_lat if hold else clampf(track.at(track.line, s) + offset, -track.at(track.half_r, s) + 0.75, track.at(track.half_l, s) - 0.75)
	var goal := track.place(s, lat); steer_to(goal, delta)
	var want := hold_speed
	if not hold:
		want = 99.0; var pace := track.pace(sim.gears)
		for d: float in [1.0, 4.0]:
			var side := absf(offset) * (0.012 if not sim.gears else 0.022)
			want = minf(want, (track.at(pace, here.x + d + v * 0.05) if g >= 0.999 else sky.speed(here.x + d + v * 0.05, g)) * (skill - side + 0.008 * sin(_wobble * 0.7)))
		want = minf(want, top)
	speed_to(want, delta)

func steer_to(goal: Vector3, _delta: float) -> void:
	var d := goal - sim.pos; var x := d.dot(sim.basis.x); var z := d.dot(-sim.basis.z); var l2 := x * x + z * z
	var bend := -2.0 * x / maxf(l2, 0.5)
	# What the front wheels need for that bend, plus catching a slide
	var v := sim.speed(); var yaw := sim.spin.y; var want_yaw := bend * v
	var a := atan(bend * (KartSim.A + KartSim.B)) * (1.0 + v * v * 0.0011) + (want_yaw - yaw) * 0.045
	var slide := atan2(sim.vel.dot(sim.basis.x), maxf(sim.vel.dot(-sim.basis.z), 2.0)); a -= slide * 0.55 if absf(slide) > 0.10 else 0.0
	sim.steer = clampf(a / 0.40, -1.0, 1.0)

func speed_to(want: float, delta: float) -> void:
	var v := sim.speed(); var e := want - v
	_i = clampf(_i + e * delta * 0.3, -0.2, 0.4)
	var rear := maxf(sim.slip[2], sim.slip[3])
	sim.throttle = clampf(0.35 + e * 0.7 + _i, 0.0, 1.0) if e > -0.6 else 0.0
	if v < 9.0 and e > 4.0: sim.throttle = 1.0      # Off the line everything goes down
	elif rear > 1.25 and v < 20.0: sim.throttle *= clampf(1.9 - rear * 0.7, 0.25, 1.0)
	sim.brake = clampf(-(e + 0.5) * 0.42, 0.0, 0.85) if e < -0.5 else 0.0
	if rear > 1.1 and sim.brake > 0.0: sim.brake *= clampf(2.0 - rear * 0.9, 0.2, 1.0)
