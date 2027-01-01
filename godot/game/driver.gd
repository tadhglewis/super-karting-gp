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
var even := false         ## Holds `top` exactly, like the safety kart, which has to be at the same place on every screen
var left := 99.0           ## Someone is right beside it, so it stays this side of here, wherever the line goes: metres to the left of the middle
var right := -99.0
var care := 1.0            ## How much of the grip in the rain it trusts
# What it is good at, from Craft: more or less of the skill in slow and in quick corners, and how late it brakes
var tight := 0.0
var fast := 0.0
var late := 0.0
var steady := 0.8          ## How close it keeps to its own line and its own pace
const HOME := 0.72        ## Of the speed the line allows, once the race is over,
const EASE := 0.08        ## and this much more or less, back and forth
enum { NONE, LATE, EARLY, WIDE, LAZY }      ## Mistakes: too fast into a corner, too careful, past the apex, slow back on the gas
const HOLDS := 13.5        ## m/s² to the side that it counts on away from the line, where nothing has been measured. With more they wash out wide, and spin
const SWING := 0.5        ## Seconds
const MOST := 1.004        ## Of the speed the line allows. Past this the tyres let go, and only a mistake goes there
var slip := NONE
var slip_for := 0.0
var slip_big := 0.0
var slip_side := 0.0
var home := false         ## The race is over for it
var swerve := false       ## Somebody stands in the way
var _shove := 0.0
var _wobble := randf() * 100.0
var _i := 0.0

func _init(s: KartSim, k := 0.96) -> void: sim = s; track = s.track; skill = k; s.by_itself = true

## After the finish: an easy lap, still quicker on the straights than in the corners, and now and then off the gas and on it again. At one speed all the way round the engine would hold one note.
func go_home(most := 99.0) -> void: home = true; top = most; left = 99.0; right = -99.0; slip = NONE

## Gets the next corner wrong. `big` is 0 to 1, `outside` which way is off the line.
func fumble(kind: int, big: float, outside: float) -> void: slip = kind; slip_big = big; slip_side = outside; slip_for = [0.0, 1.6, 1.5, 2.2, 1.9][kind]

## What it dares at a place on the track that allows `p` m/s, and `then` a little further on.
func _dares(p: float, then: float) -> float:
	var k := skill + lerpf(tight, fast, clampf((p - 13.0) / 9.0, 0.0, 1.0)) + late * clampf((p - then) / 2.0, -0.6, 1.0) + lerpf(0.016, 0.004, steady) * sin(_wobble * 0.7) + lerpf(0.010, 0.003, steady) * sin(_wobble * 0.061)      # From corner to corner, and good and bad spells
	if home: return HOME + EASE * sin(_wobble * 0.8)
	k = minf(k, MOST)
	if slip == LATE: k = minf(k + 0.045 + 0.045 * slip_big, 1.055)
	elif slip == EARLY: k -= 0.05 + 0.06 * slip_big
	return k

func drive(delta: float) -> void:
	var v := sim.speed(); var here := track.locate(sim.pos, sim.at); _wobble += delta
	var g := 1.0; var sky := sim.weather
	if sky != null and (sim.wets or not sky.dry()):      # What the tyres hold in this weather
		g = sky.here(true, sim.wets) * care
		if sim.wets: g *= KartSim.heat_grip(maxf(maxf(sim.temp[0], sim.temp[1]) + 30.0, 90.0))      # They boil on a dry road
		else: g *= 1.0 - 0.10 * sky.line
	offset = move_toward(offset, want_offset, delta * (3.4 if swerve else 2.2))
	if slip_for > 0.0: slip_for -= delta; if slip_for <= 0.0: slip = NONE
	var far := 2.1 + v * 0.24; var s := here.x + far; var stray := (1.0 - steady) * 0.35 * sin(_wobble * 0.43) + (slip_side * (0.7 + 0.8 * slip_big) if slip == WIDE else 0.0)
	var lat := hold_lat if hold else clampf(track.at(track.line, s) + offset + stray, -track.at(track.half_r, s) + 0.75, track.at(track.half_l, s) - 0.75)
	if not hold:
		var free := lat
		if left < 90.0 or right > -90.0 or absf(offset) > 0.8:      # Coming across at some speed, it starts to straighten up before it is there: next to someone, and at the edge of the road
			var across := sim.vel.dot(track.lefts[sim.at]) * SWING; var l := minf(left, track.at(track.half_l, s) - 0.75) - maxf(across, 0.0); var r := maxf(right, 0.75 - track.at(track.half_r, s)) - minf(across, 0.0); lat = clampf(lat, r, l) if r < l else (l + r) * 0.5
		_shove = move_toward(_shove, lat - free, delta * (9.0 if absf(lat - free) > absf(_shove) else 3.0)); lat = free + _shove      # And nobody throws the wheel round
	var goal := track.place(s, lat); steer_to(goal, delta)
	var want := hold_speed
	if not hold:
		want = 99.0; var pace := track.pace(sim.gears)
		for d: float in [1.0, 4.0]:
			var side := (absf(offset) if left > 90.0 and right < -90.0 else maxf(absf(offset), absf(lat - track.at(track.line, s)))) * (0.012 if not sim.gears else 0.022)
			var x := here.x + d + v * 0.05; var p := track.at(pace, x) if g >= 0.999 else sky.speed(x, g); var then := track.at(pace, x + 7.0) if g >= 0.999 else sky.speed(x + 7.0, g)
			want = minf(want, p * (_dares(p, then) - side))
		if absf(lat - track.at(track.line, s)) > 0.6 or absf(here.y - track.at(track.line, here.x)) > 0.9:      # Off the line a corner is tighter, most of all down the inside: slow enough for that, or it washes out into whoever is on the outside
			for d: float in [2.0, 8.0, 15.0, 23.0]:
				var k := track.at(track.curve, here.x + d); if absf(k) < 0.02: continue
				var bend := absf(k) / maxf(1.0 - (here.y if d < 9.0 else lat) * k, 0.3); want = minf(want, sqrt(HOLDS * g * g * skill * skill / bend + 2.0 * 5.5 * maxf(d - 3.0, 0.0)))
		if want > top: want = top - (0.0 if even else minf(top * 0.08, 1.2) * (0.5 + 0.5 * sin(_wobble * 2.8 + 1.3 * sin(_wobble * 0.7))))      # Nobody's foot holds one exact speed, and the engine would hold one note
	speed_to(want, delta)
	if slip == LAZY and slip_for < 1.0 and v > 9.0: sim.throttle = minf(sim.throttle, 0.45 - 0.35 * slip_big)

func steer_to(goal: Vector3, _delta: float) -> void:
	var d := goal - sim.pos; var x := d.dot(sim.basis.x); var z := d.dot(-sim.basis.z); var l2 := x * x + z * z
	var bend := -2.0 * x / maxf(l2, 0.5)
	# What the front wheels need for that bend, plus catching a slide
	var v := sim.speed(); var yaw := sim.spin.y; var want_yaw := bend * v
	var a := atan(bend * (KartSim.A + KartSim.B)) * (1.0 + v * v * 0.0011) + (want_yaw - yaw) * 0.045
	if z < 0.0 and v < 6.0: sim.steer = -signf(x) if x != 0.0 else 1.0; return      # Facing the wrong way after a spin: right round, and not up the hill it came down
	var slide := atan2(sim.vel.dot(sim.basis.x), maxf(sim.vel.dot(-sim.basis.z), 2.0)); a -= slide * 0.55 if absf(slide) > 0.10 else 0.0
	sim.steer = clampf(a / 0.40, -1.0, 1.0)

func speed_to(want: float, delta: float) -> void:
	var v := sim.speed(); var e := want - v
	_i = clampf(_i + e * delta * 0.3, -0.2, 0.4)
	var rear := maxf(sim.slip[2], sim.slip[3])
	sim.throttle = clampf(0.35 + e * 0.7 + _i, 0.0, 1.0) if e > -0.6 else 0.0
	if v < 9.0 and e > 4.0 and (rear < 2.5 or not sim.gears or sim.forward().dot(track.heads[sim.at]) < 0.0): sim.throttle = 1.0      # Off the line everything goes down. With gears the wheels may only spin to turn it round: on a hill they would spin on the spot, and it would stand there
	elif rear > 1.25 and v < 20.0: sim.throttle *= clampf(1.9 - rear * 0.7, 0.25, 1.0)
	sim.brake = clampf(-(e + 0.5) * 0.42, 0.0, 0.85) if e < -0.5 else 0.0
	if rear > 1.1 and sim.brake > 0.0: sim.brake *= clampf(2.0 - rear * 0.9, 0.2, 1.0)
