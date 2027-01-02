class_name KartSim
extends RefCounted
## A direct-drive 125 cc kart as it works in real life. There is no suspension: the tyres are the only springs, and the steel frame twists.
## Turning the wheel pushes the inside front tyre down (caster and scrub), the frame carries that to the back, and the inside rear tyre lifts.
## That matters because both rear wheels sit on one solid axle, so a kart only turns well with the inside rear off the ground.
## Sources for the numbers are in docs/physics.md. Order of wheels: front left, front right, rear left, rear right.

const FL := 0
const FR := 1
const RL := 2
const RR := 3
const G := 9.81
const A := 0.593          ## Middle of mass to the front axle (57% of the weight on the rear)
const B := 0.447          ## and to the rear axle
const RADIUS_F := 0.127   ## 10 inch front tyres
const RADIUS_R := 0.1395  ## 11 inch rear tyres
const KF := 95000.0       ## How stiff a front tyre and its hub are together, N/m. The tyre alone is about 150,000
const KR := 120000.0      ## The rear tyre alone is about 200,000
const CAPACITY := 8.5     ## Litres of fuel
const DROPS := 0.35       ## Of the engine's pull with an empty tank: enough to crawl to the pits
const RPM_MAX := 15900.0
const CLUTCH := 9300.0     ## Where the clutch stops slipping
const RPM := [0.0, 2000.0, 4000.0, 6000.0, 8000.0, 9000.0, 10000.0, 11000.0, 11750.0, 13000.0, 14000.0, 15000.0, 15900.0, 17000.0]
## The kart with gears: a 125 cc engine with six of them, 48 hp, and brakes on the front wheels too
const TEETH := [33.0 / 13.0, 29.0 / 16.0, 27.0 / 18.0, 26.0 / 21.0, 31.0 / 29.0, 29.0 / 31.0]
const PRIMARY := 70.0 / 18.0
const FINAL := 25.0 / 19.0   ## The chain: a long one, so that every gear lasts
const RPM_G := [0.0, 3000.0, 6000.0, 8000.0, 9500.0, 10500.0, 11500.0, 12500.0, 13500.0, 14200.0, 14800.0, 15400.0]
const NM_G := [6.0, 8.0, 11.0, 15.5, 20.5, 24.0, 26.6, 26.8, 25.0, 21.5, 14.0, 0.0]
const LIMIT_G := 14700.0
const UP_AT := 13900.0      ## Where the gears change up by themselves
const SHIFT := 0.06         ## Seconds without power while the next gear goes in
const NM := [6.0, 8.0, 10.5, 13.8, 18.2, 20.4, 20.6, 19.7, 18.6, 15.6, 12.9, 9.8, 6.4, 0.0]

var track: Track
# What the mechanic can change
var pressure_f := 0.62    ## Cold, in bar
var pressure_r := 0.62
var sprocket := 78        ## Teeth on the axle, against 11 on the engine
var width_f := 1.00       ## Middle of tyre to middle of tyre
var width_r := 1.185
var caster := 14.0
var driver_mass := 75.0

# The kart with gears
var gears := false
var gear := 1             ## 1 to 6. The kart without gears stays in 1
var by_itself := true     ## The gears change without you
var shifting := 0.0       ## Seconds until the next gear is in
var _spun := 0.0
var _braked := 0.0
var _low := 0.0           ## Until it may go down again after going up
var _wait := 0.0          ## Until it may change by itself again

# Where it is and how it moves
var pos := Vector3.ZERO
var basis := Basis.IDENTITY
var vel := Vector3.ZERO
var spin := Vector3.ZERO  ## In the world's axes
var axle := 0.0           ## The solid rear axle, rad/s
var wheel_l := 0.0
var wheel_r := 0.0
var twist := 0.0          ## How far the front of the frame is twisted against the back, rad
var twist_speed := 0.0
var rpm := 1800.0
# What the driver does
var steer := 0.0          ## -1 right to 1 left
var throttle := 0.0
var brake := 0.0
var held := false         ## Held on the grid or in the pit box
var limit := 0.0          ## Limiter, m/s: behind the safety kart. 0 is off
var _lets := 1.0          ## How much of the gas the limiter lets through
var _shuts := false
var _opens := 0.0
var _dips := 1.0
# What everyone can see
var load := PackedFloat32Array([400, 400, 500, 500])
var slip := PackedFloat32Array([0, 0, 0, 0])      ## 1 is the most grip, above it slides
var ground := PackedInt32Array([1, 1, 1, 1])
var temp := PackedFloat32Array([45, 45, 45, 45])
var wear := PackedFloat32Array([0, 0, 0, 0])      ## 0 new to 1 gone
var squash := PackedFloat32Array([0, 0, 0, 0])
var fuel := 6.0
var angle := 0.0          ## Of the front wheels, rad
var g_force := Vector3.ZERO  ## In the kart's axes
var kick := 0.0           ## What comes back through the steering wheel
var shake := 0.0          ## How rough it is, for the camera and the sound
var kerb := 0.0
var at := 0               ## Nearest point of the track
var hang := 0.0           ## 0 to 1: the driver throws the back out on purpose, and holds it there with the steering
var hang_way := 1.0       ## 1 to the left, -1 to the right
var backing := false      ## A kart has no reverse: you push it back with your hands on the wheels
var tow := 0.0            ## 0 to 1, behind another kart
# Damage, 0 fine to 1 broken
var bumper := 0.0         ## The front fairing. From 0.5 it hangs down, and that costs 5 seconds
var pod_l := 0.0          ## The side pods and the rear bumper: loose from LOOSE, and off from OFF, like the front one
var pod_r := 0.0
var tail := 0.0
var steering := 0.0       ## Bent track rod or stub axle: pulls to a side
var steering_side := 1.0
var bent_axle := 0.0
var dents: Array[Vector4] = []     ## Where the bodywork was struck, only to look at: across, along, how deep in metres, which way it buckled
var frame := 0.0          ## A bent frame no longer lifts the inside wheel
var engine := 0.0
var puncture := PackedFloat32Array([0, 0, 0, 0])   ## 1 when the tyre has burst
var strain := PackedFloat32Array([0, 0, 0, 0])     ## How close it is to bursting: above WARN it flaps, at 1 it goes. Never by chance
var cut := [false, false, false, false]            ## A hard knock from the side: this one lasts about a lap if you nurse it, and a third of that if you push
var push_ := 1.0           ## How hard it has been driven over the last seconds: 1 at the pace of a good driver on this track, 0 when you take it easy
var bursts := true        ## Off with the damage setting
const WARN := 0.6
const HOT := 101.5         ## Degrees from which a tyre is shown as hot. It stays that way while you push: see _tyres()
const LOOSE := 0.5         ## Bodywork damaged more than this hangs and flaps, and works itself free with speed and kerbs
const OFF := 0.97          ## and from here it is gone
var wear_rate := 1.0
var thirst := 1.0         ## How fast the fuel goes, next to a real kart
var weather: Weather      ## Rain. Nothing here, or a dry one, is the dry road
var wets := false         ## Tyres with grooves, for the rain
var water := 0.0          ## Under the wheels, for the spray and the sound
var grip := 1.0           ## Of the whole track: it rubbers in
var calm := 0.0           ## The steering help: an unseen hand that keeps the kart from turning faster than the wheel asks. 0 is the bare kart
var goal := NAN           ## How fast the player wants it to turn, rad/s, when the steering help is on. Nothing for computer drivers, who steer by the wheel alone
var bite := 20.0          ## The most the four tyres together could push sideways right now, m/s²
var _slip_x := 0.0
var _slip_y := PackedFloat32Array([0, 0, 0, 0])
var _press := PackedFloat32Array([400, 400, 500, 500])   ## The load the rubber has settled into
var _phase := 0.0
var _last_vel := Vector3.ZERO

func mass() -> float: return (96.0 if gears else 84.0) + driver_mass + fuel * 0.75
func speed() -> float: return vel.length()
func forward() -> Vector3: return -basis.z
func ratio() -> float: return sprocket / 11.0 if not gears else in_gear(gear)
func in_gear(g: int) -> float: return PRIMARY * TEETH[g - 1] * (sprocket / 78.0) * FINAL
func most_revs() -> float: return LIMIT_G if gears else RPM_MAX

## One gear up or down. A gear that would burst the engine does not go in.
func shift(way: int) -> bool:
	var to := gear + way
	if not gears or held or to < 1 or to > 6 or shifting > 0.0: return false
	if way < 0 and speed() / RADIUS_R * in_gear(to) * 9.5493 > 14900.0: return false
	gear = to; shifting = SHIFT; return true

## The right gear for this speed, for when something else moved the kart. Between the two speeds it stays in the gear it is in, or the pit limit would have it go back and forth.
const ROLL_UP := 12600.0
const ROLL_DOWN := 10800.0      ## In the lower gear
func settle() -> void:
	if not gears: return
	shifting = 0.0; var turn := speed() / RADIUS_R * 9.5493
	while gear < 6 and turn * in_gear(gear) > ROLL_UP: gear += 1
	while gear > 1 and turn * in_gear(gear - 1) < ROLL_DOWN: gear -= 1

## The slowest that the road ahead lets you go, within this many seconds.
func _slowest(secs: float) -> float:
	var v := speed(); var here := track.locate(pos, at).x; var pace := track.pace(true); var least := 99.0
	for k in 6: least = minf(least, track.at(pace, here + v * secs * (k + 1) / 6.0))
	return least

## While braking: is this gear too high to pull out of the corner that comes?
func too_high() -> bool: return gear > 1 and minf(_slowest(1.6), speed()) / RADIUS_R * 9.5493 * in_gear(gear) < (8500.0 if gear > 2 else 6200.0)      # First is for the start

## Is there road enough for the next gear, or does a corner come first?
func worth() -> bool: return _slowest(1.5) >= speed() * 0.96

## A good hand on the lever. Up near the top of the revs, but not for the last metres before a corner, where a driver lets the engine sing. Down in one row while braking, to the gear
## that pulls out of this corner, and no lower: every gear covers a wide piece of the speed, so you are in one for a while. Never back and forth.
func _pick(delta: float) -> void:
	_wait -= delta; _low -= delta; _braked = _braked + delta if brake > 0.2 else 0.0
	if _wait > 0.0 or shifting > 0.0 or held: return
	var turn := vel.dot(-basis.z) / RADIUS_R * 9.5493; var now := turn * in_gear(gear)
	_spun = _spun + delta if rpm > LIMIT_G - 250.0 else 0.0      # Wheels that only spin for a moment are no reason for the next gear
	if gear < 6 and throttle > 0.3 and brake < 0.1 and (now > UP_AT or _spun > 0.30 and turn * in_gear(gear + 1) > 8000.0):
		if not worth(): _wait = 0.05
		elif shift(1): _wait = 0.14; _low = 0.8
	elif gear > 1 and turn * in_gear(gear - 1) < 12800.0:
		var low := now < (8300.0 if gear > 2 else 6200.0) and (_low <= 0.0 or brake > 0.3)
		if not low and _braked > 0.26: low = too_high()      # First the foot, then the hand
		if low and shift(-1): _wait = 0.13
static func height() -> float: return 0.235
const TIPS := 0.10         ## From this lean to the road on, about 6 degrees, the kart is up on two wheels. A kerb alone gives 2
const LEANS_OUT := 12.0    ## How much the driver, leaning out against it, slows it down, 1/s
const SAG := 0.028         ## How far a burst tyre drops the kart

func reset(p: Vector3, heading: float) -> void:
	basis = Basis(Vector3.UP, heading); pos = p + Vector3(0, height() + 0.002, 0); vel = Vector3.ZERO; spin = Vector3.ZERO
	axle = 0.0; wheel_l = 0.0; wheel_r = 0.0; twist = 0.0; twist_speed = 0.0; rpm = 1800.0; _last_vel = Vector3.ZERO; _slip_x = 0.0; gear = 1; shifting = 0.0; _wait = 0.0
	for i in 4: _slip_y[i] = 0.0; slip[i] = 0.0
	at = track.nearest(pos.x, pos.z)

## The revs you hear and see. In the physics the clutch lets the engine sit where it pulls hardest until the kart has caught up, which would be one flat note all the way to 65 km/h.
## Here they climb with the kart from the first metre, with the gas on top, and meet the real ones where the clutch closes.
func revs() -> float:
	var turning := maxf(axle, 0.0) * ratio() * 9.5493
	if turning >= CLUTCH or gear > 1: return rpm
	var x := turning / CLUTCH; var driven := maxf(lerpf(lerpf(1900.0, CLUTCH, x), lerpf(4300.0, CLUTCH, x), gas()), 1800.0)
	return driven if not held else lerpf(lerpf(1800.0, 5600.0, clampf((rpm - 1800.0) / (CLUTCH - 1800.0), 0.0, 1.0)), driven, smoothstep(0.5, 6.0, vel.length()))      # The pits roll it with the same engine: no leap where they let go of it

## The gas that reaches the engine: yours, and what the limiter leaves of it.
func gas() -> float: return throttle * _lets if limit > 0.0 else throttle

## A limiter that cuts at one exact speed would hold the engine on one note. This one does what a foot does: off the gas at the limit, roll until it is a little slower, and squeeze it on again. Never twice the same.
func _limits(delta: float) -> void:
	if limit <= 0.0: _lets = 1.0; _shuts = false; return
	var v := speed()
	if not _shuts and v > limit - 0.1: _shuts = true; _opens = 0.4; _dips = 0.5 + 0.9 * fposmod(_phase * 0.37, 1.0)
	elif _shuts and v < limit - _dips: _shuts = false
	if not _shuts: _opens = minf(_opens + delta * 0.5, 1.0)      # More and more, for a hill
	_lets = move_toward(_lets, 0.0 if _shuts else (_opens if v > limit - 2.5 else 1.0), delta * 5.0)

func torque(r: float) -> float:
	if gears:
		for i in range(1, RPM_G.size()):
			if r < RPM_G[i]: return lerpf(NM_G[i - 1], NM_G[i], (r - RPM_G[i - 1]) / (RPM_G[i] - RPM_G[i - 1]))
		return -6.0
	for i in range(1, RPM.size()):
		if r < RPM[i]: return lerpf(NM[i - 1], NM[i], (r - RPM[i - 1]) / (RPM[i] - RPM[i - 1]))
	return -4.0

## Rubber at the wrong temperature has less grip: cold it slides, above 100 degrees it goes greasy.
static func heat_grip(t: float) -> float:
	if t < 82.0: return 1.0 - 0.20 * pow((82.0 - t) / 62.0, 1.4)
	if t < 97.0: return 1.0
	return maxf(1.0 - 0.0052 * (t - 97.0), 0.72)

static func wear_grip(w: float) -> float: return 1.0 - 0.07 * w - (0.30 * (w - 0.85) / 0.15 if w > 0.85 else 0.0)

func hot_pressure(i: int) -> float: return (pressure_f if i < 2 else pressure_r) * (1.0 + (temp[i] - 20.0) * 0.0068) * (1.0 - puncture[i])

func _pressure_grip(i: int) -> float:
	var d := hot_pressure(i) - 0.92; return clampf(1.0 - d * d * 0.55, 0.55, 1.0)

## What heat, wear and pressure leave of the grip changes over seconds. For a computer driver it is worked out fifteen times a second, for a player every time.
var _tick := randi() & 3
var _soft := PackedFloat32Array([1, 1, 1, 1])
var _heat := PackedFloat32Array([0, 0, 0, 0])
var _slid := PackedFloat32Array([0, 0, 0, 0])       ## The part of that from a tyre that lost its grip
var _since := 0.0
var _rough := PackedFloat32Array([0, 0, 0, 0])      ## What the ground scrapes off each tyre, on top of sliding

## Moves the kart on by `delta`, in `steps` parts. The tyres are stiff, so it takes at least 120 steps a second.
func advance(delta: float, steps: int) -> void:
	if gears:
		shifting = maxf(shifting - delta, 0.0)
		if by_itself: _pick(delta)
		elif gear > 1 and speed() < 1.2: gear = 1      # Nobody has to start in fifth
	_limits(delta); var fed := gas()
	var dt := delta / steps; var m := mass(); var inv_m := 1.0 / m
	at = track.nearest(pos.x, pos.z, at)
	var here := track.locate(pos, at); var road := here.y
	var on_road: bool = absf(road) < 7.5 
	var bumps := 0.00022 if on_road else 0.008
	# Grip that changes slowly: worked out once
	var mu := PackedFloat32Array([0, 0, 0, 0]); var pull := 0.0; kerb = 0.0
	var right := basis.x; var ahead := -basis.z; var hf := width_f * 0.5; var hr := width_r * 0.5
	var kl := 0.0; var kr_ := 0.0; var wl := 9.0; var wr := 9.0
	if on_road: kl = track.kerb_l[at]; kr_ = track.kerb_r[at]; wl = track.half_l[at]; wr = track.half_r[at]
	var side_lat := right.dot(track.lefts[at]); var fwd_lat := ahead.dot(track.lefts[at])
	var rainy := wets or (weather != null and not weather.dry()); water = 0.0
	_rough.fill(0.0)
	_tick += 1; if not by_itself or _tick & 3 == 0 or wets: for i in 4: _soft[i] = heat_grip(temp[i] + (30.0 if wets else 0.0)) * wear_grip(wear[i]) * _pressure_grip(i)
	for i in 4:
		var ox := (-hf if i == 0 else hf) if i < 2 else (-hr if i == 2 else hr); var oz := A if i < 2 else -B
		var w := pos + right * ox + ahead * oz; var g := track.surface(w.x, w.z); ground[i] = g
		var s := 1.0; var lat_ := here.y + ox * side_lat + oz * fwd_lat; var edge := maxf(lat_ - wl, -lat_ - wr)
		match g:
			Track.ASPHALT: s = grip * (1.0 if absf(here.y + ox * side_lat + oz * fwd_lat - track.line[at]) < 1.8 else 0.955)
			Track.KERB: s = (0.96 if edge < 0.5 else 0.88) * grip; kerb = maxf(kerb, 0.4); _rough[i] = 0.5 if edge < 0.5 else 4.0
			Track.PAVED: s = 0.88
			Track.WATER: s = 0.2; pull += 260.0
			_: s = 0.42; pull += 62.0; _rough[i] = 3.0
		if rainy:
			var rubber := absf(lat_ - track.line[at]) < 1.8; var film := 0.0; var dryness := 1.0 if weather == null else weather.here(rubber, wets) / (1.0 if rubber else 0.955)
			if weather: film = weather.line if rubber else weather.film
			match g:
				Track.ASPHALT:
					var deep := weather.pool(w.x, w.z) if weather else 0.0; s *= dryness * (1.0 - deep * (0.20 if wets else 0.45) * clampf((vel.length() - 8.0) / 12.0, 0.0, 1.0)); pull += deep * 60.0; film = maxf(film, deep)
				Track.KERB: s *= dryness * (1.0 - 0.22 * film)      # Wet paint
				Track.PAVED: s *= Weather.grip(film, wets)
				_: s *= 1.0 - 0.30 * film; pull += 40.0 * film
			water = maxf(water, film)
		mu[i] = (1.98 if i < 2 else 2.30) * s * _soft[i] * (1.0 if i < 2 else 1.0 - 0.24 * hang)
	var up := track.normal(pos.x, pos.z)
	if gears and absf(basis.x.y) > 0.05: var edge := 1.0 - clampf((absf(basis.x.y) - 0.05) * 3.0, 0.0, 0.5); for i in 4: mu[i] *= edge      # A tyre on its edge holds less, so it comes down again instead of rolling over
	# The kart without gears may go over, but slowly enough to catch: up on two wheels the tyres hold less, and less still once you steer to the side it falls to
	var tips := basis.x.dot(up); var tipping := not gears and absf(tips) > TIPS
	if tipping:
		var back := clampf(steer * signf(tips) * 4.0 + 0.5, 0.0, 1.0); var edge := 1.0 - clampf((absf(tips) - TIPS) * (1.0 + 2.0 * back), 0.0, 0.4 + 0.3 * back)
		for i in 4: mu[i] *= edge
	_shed(delta); mu[0] *= _nose_grip; mu[1] *= _nose_grip; pull += _scrape
	var lock := 0.40 + 0.02 * (caster - 14.0) * 0.0
	var aim := steer * lock + steering * steering_side * 0.05 + _drags
	var jack := 0.128 * sin(deg_to_rad(caster)) * (1.0 - 0.75 * frame)
	var flap := 0.0; for i in 4: flap = maxf(flap, clampf((strain[i] - WARN) / (1.0 - WARN), 0.0, 1.0) * 0.7 + puncture[i])
	if flap > 0.0: aim += (sin(_phase) * 0.0022 * (0.4 + flap) + (puncture[0] - puncture[1]) * 0.026) * minf(vel.length() / 10.0, 1.0)     # A tyre that is coming apart shakes the wheel
	var frame_k := 10000.0 * (1.0 - 0.35 * frame); var frame_c := 230.0; var frame_i := 1.5
	var r := ratio(); var i_axle := 0.135 + 0.00095 * r * r
	var brake_force := brake * 420.0 if not backing else 0.0
	var front_brake := minf(brake * 1.15, 1.0) * 720.0 if gears and not backing else 0.0      # N on each front wheel
	var most := most_revs(); var drag := 0.36 * (1.0 - 0.45 * tow)
	var ground_l := track.land(pos.x, pos.z)
	# Fuel, and an engine that is damaged or empty
	var power := (1.0 - 0.6 * engine) * (1.0 if fuel > 0.0 else DROPS)
	var sf := KF * (0.72 + 0.28 * hot_pressure(0) / 0.92); var sr := KR * (0.72 + 0.28 * hot_pressure(2) / 0.92)
	var heat := PackedFloat32Array([0, 0, 0, 0]); var slid := PackedFloat32Array([0, 0, 0, 0]); var rough := 0.0; var kick_sum := 0.0; var axle_torque := 0.0
	var iv := Vector3(1.0 / 15.0, 1.0 / 19.0, 1.0 / 9.5)   # 1 / inertia: pitch, yaw, roll
	# How easily each corner of the kart moves up when pushed
	var give := PackedFloat32Array([0, 0, 0, 0])
	for i in 4: var h2 := hf if i < 2 else hr; var l2 := A if i < 2 else B; give[i] = inv_m + h2 * h2 * iv.z + l2 * l2 * iv.x
	for _s in steps:
		angle += clampf(aim - angle, -7.0 * dt, 7.0 * dt)
		right = basis.x; ahead = -basis.z; var top := basis.y
		var force := Vector3(0, -G * m, 0); var turn := Vector3.ZERO
		var v2 := vel.length(); force -= vel * (drag * v2)
		if v2 > 0.05: force -= vel * (minf(26.0 + pull, m * v2 / dt * 0.25) / v2)
		var sn := sin(angle); var moment := 0.0; var long_rear := 0.0; var stiff := 0.0
		for i in 4:
			var front := i < 2; var leftside := (i & 1) == 0
			var half := hf if front else hr; var ox := -half if leftside else half; var oz := A if front else -B
			var radius := RADIUS_F if front else RADIUS_R
			# The hub: the frame's twist and the steering move the front ones up and down
			var oy := -height() + radius
			if front: oy += (twist * half - jack * sn) * (1.0 if leftside else -1.0)
			var arm := right * ox + ahead * oz + top * oy
			var hub := pos + arm
			# The road under it, with kerbs and roughness
			var h := track.land(hub.x, hub.z)
			var g := ground[i]
			if on_road:
				var lat := road + ox * side_lat + oz * fwd_lat
				var over := lat - wl if kl > 0.4 and lat > 0.0 else (-lat - wr if kr_ > 0.4 and lat < 0.0 else -1.0)
				if over > 0.0 and over < Track.KERB_WIDTH:
					var along := here.x + oz + v2 * dt * _s
					h += Track.kerb_height(over) + absf(sin(along * 7.0)) * minf(over * 5.0, 1.0) * (0.0040 if over < 0.5 else 0.0060)
					kerb = maxf(kerb, 0.55 if over < 0.5 else 1.0)
			var b := bumps if g == Track.ASPHALT else (0.004 if g == Track.PAVED or g == Track.KERB else 0.011)
			var f1 := hub.x * 5.1 + hub.z * 3.7; var f2 := hub.x * 13.7 - hub.z * 17.3
			h += b * (sin(f1 + 2.0 * sin(hub.z * 1.3)) + 0.5 * sin(f2))
			if not front and bent_axle > 0.0: h += bent_axle * 0.006 * sin(_phase + (0.0 if leftside else PI))
			var deep := h + radius - SAG * puncture[i] - hub.y; squash[i] = maxf(deep, 0.0)
			if deep <= 0.0: load[i] = 0.0; _press[i] *= 0.9; _slip_y[i] *= 0.9; slip[i] = 0.0; continue
			var v := vel + spin.cross(arm - top * radius)
			# Worked out for the end of the step, not the start: the kart is so light and the tyres so stiff that it would hop by itself otherwise
			var k := sf if front else sr; var c := 2700.0 if front else 3300.0; var rise := v.y + (up.x * v.x + up.z * v.z) / up.y     # Up from the road, which may climb or drop itself
			var fz := (minf(k * deep, 9000.0) - (c + k * dt) * rise) / (1.0 + (c + k * dt) * dt * give[i])
			if fz <= 0.0: load[i] = 0.0; continue
			load[i] = fz; rough += absf(rise)
			# Along and across the tyre, on the ground
			var a := angle * (1.0 + (0.16 if (angle > 0.0) == leftside else -0.10)) if front else 0.0
			var dir := ahead * cos(a) - right * sin(a) if front else ahead
			dir = (dir - up * dir.dot(up)).normalized(); var across := dir.cross(up)
			var vx := v.dot(dir); var vy := v.dot(across); var base := maxf(absf(vx), 1.6)
			# The tyre needs a few centimetres of rolling before it pushes sideways
			_slip_y[i] += (vy / base - _slip_y[i]) * minf(base * dt / (0.11 if front else 0.13), 1.0)
			var sy := _slip_y[i] / 0.125 if front else _slip_y[i] / 0.115
			var sx := 0.0; var omega := 0.0
			if not front: omega = axle; sx = clampf((omega * radius - vx) / maxf(base, 3.0), -2.0, 2.0) / 0.11
			var rho := sqrt(sx * sx + sy * sy); slip[i] = rho
			_press[i] += (fz - _press[i]) * minf(dt * 90.0, 1.0); var fp := minf(_press[i], fz * 1.6)
			var peak := mu[i] * fp * (1.0 - 0.055 * clampf((fp - 500.0) / 500.0, -1.0, 3.0))
			# Rises to the most grip at 1, then drops off slowly
			var grab := peak * (rho * (1.55 - 0.55 * rho * rho) if rho < 1.0 else maxf(1.0 - 0.07 * (rho - 1.0), 0.80))
			var fx := 0.0; var fy := 0.0
			if rho > 0.0001: fx = grab * sx / rho; fy = -grab * sy / rho
			if front:
				fx = -minf(fz * 0.018, absf(vx) * 200.0) * signf(vx)
				if front_brake > 0.0: var bites := minf(minf(front_brake, peak * 0.82), absf(vx) * 400.0); fy *= sqrt(1.0 - pow(bites / maxf(peak, 1.0), 2.0)); fx -= bites * signf(vx)      # What stops the kart is not there to turn it
			else:
				long_rear += fx * radius
				stiff += peak * 1.55 * radius * radius / (0.11 * maxf(base, 3.0)) if rho < 1.0 else 0.0
			if puncture[i] > 0.5: fx -= minf(fz * 0.16, absf(vx) * 150.0) * signf(vx)     # The bare rim drags, and pulls the kart to that side
			force += up * fz + dir * fx + across * fy
			turn += (arm - top * radius).cross(up * fz + dir * fx + across * fy)
			if front: moment += fz * half * (1.0 if leftside else -1.0); kick_sum += fy * 0.018 + fx * ox * 0.1
			var rubs := (absf(fy * vy) + absf(fx * (omega * radius - vx) if not front else 0.0)) * dt; heat[i] += rubs
			if rho > 1.0: slid[i] += rubs * minf((rho - 1.0) * 2.0, 1.0)
		# The frame: twists with what the front wheels carry, and springs back
		twist_speed += (moment - frame_k * twist - frame_c * twist_speed) / frame_i * dt
		twist = clampf(twist + twist_speed * dt, -0.09, 0.09)
		# Engine, clutch and brake all work on the one axle
		var want := torque(rpm) * fed * power - (1.0 - fed) * (0.6 + rpm * 0.00016)
		if rpm > most: want = -3.0
		if shifting > 0.0: want = 0.0
		if limit > 0.0 and v2 > limit: want = minf(want, -2.0)
		var turning := axle * r * 9.5493
		var drive := 0.0
		# A dry centrifugal clutch: out of slow corners and off the line it slips and holds the engine where it pulls hardest
		var hold := lerpf(1800.0, CLUTCH if gear == 1 else 5200.0, minf(fed * 1.15, 1.0))
		if turning > hold and turning > 3600.0: rpm = turning; drive = want * r * 0.92
		else:
			rpm = lerpf(rpm, maxf(turning, hold), minf(dt * 11.0, 1.0))
			drive = maxf(want, 0.0) * r * 1.15 * clampf((rpm - 2600.0) / 2400.0, 0.0, 1.0) if fed > 0.02 else (want * r * 0.92 if turning > 3600.0 else 0.0)
		var stop := brake_force * 0.62
		axle_torque = drive - long_rear
		axle += axle_torque * dt / (i_axle + stiff * dt)
		var slow := stop * dt / (i_axle + stiff * dt); axle = 0.0 if absf(axle) < slow else axle - slow * signf(axle)
		if backing: axle = move_toward(axle, -1.9 / RADIUS_R, 40.0 * dt)
		_phase += axle * dt
		vel += force * (inv_m * dt)
		# Turn in the kart's own axes, where the inertia is
		var local := Vector3(turn.dot(right), turn.dot(top), turn.dot(-ahead)) * iv
		spin += (right * local.x + top * local.y - ahead * local.z) * dt; spin *= 1.0 - 0.25 * dt
		if tipping: spin -= ahead * (spin.dot(ahead) * LEANS_OUT * dt)
		if calm > 0.0 and v2 > 1.5 and up.y > 0.5 and not is_nan(goal) and hang <= 0.0: spin.y += clampf((goal - spin.y) * 22.0, -60.0, 60.0) * calm * dt
		elif calm > 0.0 and v2 > 3.0 and up.y > 0.5:
			var ask := clampf(tan(angle) / (A + B) * v2 / (1.0 + v2 * v2 * 0.0016), -23.0 / v2, 23.0 / v2); 
			if hang > 0.0:     # Turns in further, until the back hangs out as far as a good driver can hold it
				var out := atan2(vel.dot(right), maxf(vel.dot(ahead), 1.0)) * hang_way; ask = lerpf(ask, hang_way * clampf(17.0 / v2 + (0.33 - out) * 7.0, 0.0, 3.6), minf(hang * 1.3, 1.0))
			spin.y += clampf((ask - spin.y) * 16.0, -34.0, 34.0) * (1.6 if hang > 0.0 else 1.0) * calm * dt
		if held: vel.x = 0.0; vel.z = 0.0; spin.y = 0.0; axle = minf(axle, 0.0) if false else 0.0
		pos += vel * dt
		var w := spin.length()
		if w > 0.0001: basis = Basis(spin / w, w * dt) * basis
		road += vel.dot(track.lefts[at]) * dt
	basis = basis.orthonormalized(); var hold_ := 0.0; for i in 4: hold_ += mu[i] * load[i]
	bite = lerpf(bite, clampf(hold_ * inv_m, 2.0, 26.0), minf(delta * 8.0, 1.0))
	# The floor tray and the frame touch down on kerbs and when it tips
	_belly(delta, m)
	wheel_l = vel.dot(ahead) / RADIUS_F; wheel_r = wheel_l
	var acc := (vel - _last_vel) / delta; _last_vel = vel
	g_force = g_force.lerp(Vector3(acc.dot(basis.x), acc.dot(basis.y), acc.dot(-basis.z)) / G, 0.35)
	kick = lerpf(kick, kick_sum / steps, 0.4)
	shake = lerpf(shake, rough / steps * 0.25 + kerb * 0.3 * minf(vel.length() * 0.1, 1.0) + bent_axle * 0.5, 0.3)
	for i in 4: _heat[i] += heat[i]; _slid[i] += slid[i]
	_since += delta; if not by_itself or _tick & 3 == 1: _tyres(_since, _heat); _heat.fill(0.0); _slid.fill(0.0); _since = 0.0
	if fuel > 0.0: fuel = maxf(fuel - delta * (0.0002 + fed * rpm / 15900.0 * (0.00245 if not gears else 0.0036)) * thirst, 0.0)

func _belly(delta: float, m: float) -> void:
	var tilt := basis.y.y
	if tilt > 0.97 and kerb == 0.0 and pos.y - track.land(pos.x, pos.z) > height() - 0.06: return
	for c: Vector3 in [Vector3(-0.5, -0.19, -0.35), Vector3(0.5, -0.19, -0.35), Vector3(-0.55, -0.19, 0.4), Vector3(0.55, -0.19, 0.4), Vector3(-0.35, 0.5, 0.15), Vector3(0.35, 0.5, 0.15)]:
		var arm := basis * c; var p := pos + arm; var deep := track.land(p.x, p.z) - p.y
		if deep <= 0.0: continue
		var v := vel + spin.cross(arm); var j := Vector3.UP * clampf(deep * 3.0 / delta * 0.2 - v.y, 0.0, 4.0) * m * 0.22
		var flat := Vector3(v.x, 0, v.z); if flat.length() > 0.1: j -= flat.normalized() * minf(j.y * 0.4, flat.length() * m * 0.1)
		push(j, p)

## An impulse at a place in the world, such as a hit.
func push(j: Vector3, p: Vector3) -> void:
	vel += j / mass(); var t := (p - pos).cross(j)
	var l := Vector3(t.dot(basis.x) / 15.0, t.dot(basis.y) / 19.0, t.dot(basis.z) / 9.5)
	spin += basis * l

## What the air and the water take off a tyre, degrees a second.
func _cooling(i: int, v: float) -> float: return (temp[i] - 27.0) * (0.0085 + v * 0.00135) * (1.0 + 1.4 * water)

## In the pits the kart rolls along a line without its physics, but the tyres still cool.
func cool(delta: float) -> void: for i in 4: temp[i] -= _cooling(i, vel.length()) * delta
func hottest() -> float: return maxf(maxf(temp[0], temp[1]), maxf(temp[2], temp[3]))
func hot() -> bool: return hottest() > HOT

const HELD := 0.03         ## A hot tyre at full pace keeps this part of its cooling,
const EASED := 0.35        ## and this much when you take it easy
## A tyre that is hot right through sheds hardly any heat while it works as hard as before, so it stays hot until you ease off. Boiling ones do come down to about 108.
func _tyres(delta: float, heat: PackedFloat32Array) -> void:
	var v := vel.length(); push_ = lerpf(push_, smoothstep(0.78, 0.95, v / maxf(track.pace(gears)[at], 1.0)), 1.0 - exp(-delta / 3.0)); var keeps := lerpf(EASED, HELD, push_)
	for i in 4:
		var low := clampf(1.0 + (0.92 - hot_pressure(i)) * 0.9, 0.7, 1.5)   # A soft tyre bends more, and gets hotter
		var gain := heat[i] * (0.0060 if i < 2 else 0.0021) * low + v * load[i] * 0.0000062 * low * delta
		gain *= 1.0 - 0.55 * (smoothstep(78.0, 96.0, temp[i]) - smoothstep(99.0, 104.0, temp[i]))      # Gripping alone warms a tyre up and does not cook it. But one that slid until it was hot stays hot from gripping
		if _slid[i] > 0.0: gain += _slid[i] * (0.0030 if i < 2 else 0.0036) * low * (1.0 - smoothstep(102.0, 114.0, temp[i]))      # Rubber that slides gets hot faster than rubber that grips
		var cool := _cooling(i, v) * delta
		if wets: gain *= 1.0 + 0.25 * (1.0 - water)      # Soft blocks of rubber, which only the water keeps cool
		if cool > gain: cool = gain + (cool - gain) * lerpf(1.0, keeps, smoothstep(100.0, 105.0, temp[i]) * (1.0 - smoothstep(106.0, 116.0, temp[i])))
		temp[i] = clampf(temp[i] + gain - cool, 20.0, 160.0)
		var hot := 1.0 + maxf(temp[i] - 96.0, 0.0) * 0.08
		wear[i] = minf(wear[i] + heat[i] * 0.00000021 * hot * wear_rate * (2.0 if ground[i] == Track.PAVED else 1.0) * (1.0 + 1.5 * (1.0 - water) if wets else 1.0 - 0.6 * water) + _rough[i] * v * delta * 0.00001 * hot * maxf(wear_rate, 4.0), 1.0)
		if bursts and puncture[i] == 0.0: _strain(i, v, delta)

## A tyre goes when it stays bald for too long, when it is boiled by sliding (sooner if it is worn), or after a hard knock. Let it cool and it holds.
func _strain(i: int, v: float, delta: float) -> void:
	var more := 0.0
	if wear[i] > 0.97: more += v / 25.0 / 26.0
	if temp[i] > 118.0: more += (temp[i] - 118.0) / 20.0 * (0.35 + wear[i]) / 10.0
	if cut[i]: more += lerpf(0.0032, 0.022, push_) * minf(v / 5.0, 1.0)
	if more == 0.0: more = -0.03
	strain[i] = clampf(strain[i] + more * delta, 0.0, 1.0)
	if strain[i] >= 1.0: blow(i)

## The bang: the corner drops onto the rim and the kart lurches to that side.
func blow(i: int) -> void:
	puncture[i] = 1.0; strain[i] = 0.0; cut[i] = false; var hard := minf(vel.length() / 18.0, 1.2); var way := 1.0 if i & 1 == 0 else -1.0
	spin.y += way * (0.55 if i < 2 else 0.35) * hard; spin -= basis.z * way * 0.5 * hard

## Loose bodywork works itself free: slowly at speed, quicker over kerbs. What drags along or is missing costs grip in front, speed, and a straight line.
var _nose_grip := 1.0
var _scrape := 0.0      ## N
var _drags := 0.0       ## Turn of the front wheels, rad
func _shed(delta: float) -> void:
	_nose_grip = 1.0; _scrape = 0.0; _drags = 0.0
	if maxf(maxf(bumper, tail), maxf(pod_l, pod_r)) <= LOOSE: return
	var v := vel.length(); var more := delta * (v / 20.0) * (0.011 + 0.10 * kerb * kerb); var fast := minf(v / 20.0, 1.3)
	if bumper >= OFF: _nose_grip = 0.90; _scrape += 12.0 * fast * fast
	elif bumper > LOOSE: bumper = minf(bumper + more, 1.0); _nose_grip = 0.95; _scrape += 38.0; _drags += sin(_phase * 0.31) * 0.0016 * minf(v / 10.0, 1.0)
	if tail > LOOSE and tail < OFF: tail = minf(tail + more * 0.8, 1.0); _scrape += 24.0
	if pod_l > LOOSE: _drags += 0.0035 if pod_l < OFF else 0.0; _scrape += 24.0 if pod_l < OFF else 6.0 * fast * fast; if pod_l < OFF: pod_l = minf(pod_l + more * 0.8, 1.0)
	if pod_r > LOOSE: _drags -= 0.0035 if pod_r < OFF else 0.0; _scrape += 24.0 if pod_r < OFF else 6.0 * fast * fast; if pod_r < OFF: pod_r = minf(pod_r + more * 0.8, 1.0)

## What a hit does. `side` is where it came from in the kart's axes, `hard` the change of speed in m/s.
func hurt(side: Vector3, hard: float) -> void:
	if hard < 1.2: return
	dent(side, hard)
	var d := (hard - 1.2) * 0.085
	if side.z < -0.6: steering = minf(steering + d * (0.55 if bumper < OFF else 0.95), 1.0) if hard > (3.5 if bumper < OFF else 2.2) else steering; bumper = minf(bumper + d * 1.5, 1.0)      # With nothing left in front, the next knock goes straight into the steering
	elif side.z > 0.6: tail = minf(tail + d * 1.4, 1.0); bent_axle = minf(bent_axle + d * 0.45, 1.0) if hard > 4.0 else bent_axle
	else:
		if side.x < 0.0: pod_l = minf(pod_l + d * 1.4, 1.0)
		else: pod_r = minf(pod_r + d * 1.4, 1.0)
		if hard > 2.6: steering = minf(steering + d * 0.6, 1.0); bent_axle = minf(bent_axle + d * 0.4, 1.0)
		if side.x > 0.0 and hard > 5.0: engine = minf(engine + d * 0.5, 1.0)   # The engine is on the right
	if hard > 6.0: frame = minf(frame + d * 0.5, 1.0)
	if randf() < 0.5: steering_side = -signf(side.x) if side.x != 0.0 else 1.0
	if bursts and hard > 6.0 and absf(side.x) > absf(side.z) * 0.6:
		var i := (0 if side.x < 0.0 else 1) + (0 if side.z < 0.0 else 2)
		if puncture[i] == 0.0: cut[i] = true; strain[i] = 1.0 if hard > 10.0 else maxf(strain[i], WARN + 0.02)

func dent(side: Vector3, hard: float) -> void:
	var out := Vector2(side.x, side.z).normalized(); if hard < 1.6 or out == Vector2.ZERO: return
	var at_ := out * minf(0.66 / maxf(absf(out.x), 0.001), 0.92 / maxf(absf(out.y), 0.001)); if absf(at_.x) > 0.6: at_.y = clampf(at_.y, -0.36, 0.36)     # Between the wheels sits a pod, before and behind them a bumper
	var deep := minf((hard - 1.0) * 0.017, 0.085)
	for i in dents.size():
		if Vector2(dents[i].x, dents[i].y).distance_to(at_) < 0.24: dents[i].z = minf(dents[i].z + deep * 0.5, 0.11); return
	dents.append(Vector4(at_.x, at_.y, deep, randf() * TAU))
	if dents.size() > 6:
		var least := 0
		for i in dents.size(): if dents[i].z < dents[least].z: least = i
		dents.remove_at(least)

func repair() -> void:
	dents.clear()
	bumper = 0.0; pod_l = 0.0; pod_r = 0.0; tail = 0.0; steering = 0.0; bent_axle = 0.0; frame = 0.0; engine = 0.0
	for i in 4: puncture[i] = 0.0; strain[i] = 0.0; cut[i] = false

func new_tyres() -> void:
	for i in 4: new_tyre(i)

func new_tyre(i: int) -> void: wear[i] = 0.0; temp[i] = 42.0; puncture[i] = 0.0; strain[i] = 0.0; cut[i] = false

# --- far away

## Whether nobody could tell the short way from the whole one now: it rolls upright on the road, in one piece.
func can_glide() -> bool:
	if held or hang > 0.0 or puncture[0] + puncture[1] + puncture[2] + puncture[3] > 0.0 or basis.y.y < 0.95 or maxf(maxf(strain[0], strain[1]), maxf(strain[2], strain[3])) > WARN: return false
	var f := vel.dot(-basis.z); if f < 7.0 or absf(vel.dot(basis.x)) > f * 0.13 or absf(vel.y) > 2.0: return false
	var lat := track.locate(pos, at).y; return lat < track.half_l[at] - 0.45 and -lat < track.half_r[at] - 0.45

var _light_t := 0.0
var _light_heat := PackedFloat32Array([0, 0, 0, 0])
## The short way for a kart that nobody is near: the same engine, brakes, weight, grip and tyres, but the kart as one piece instead of four wheels on a frame. It costs about an eighth.
func glide(delta: float) -> void:
	_shed(delta)
	if gears:
		shifting = maxf(shifting - delta, 0.0)
		_pick(delta)
	at = track.nearest(pos.x, pos.z, at); var m := mass(); var up := track.normal(pos.x, pos.z); var ahead := (-basis.z).slide(up).normalized(); var right := ahead.cross(up); var v := maxf(vel.dot(ahead), 0.0); var r := ratio()
	angle += clampf(steer * 0.40 + steering * steering_side * 0.05 + _drags - angle, -7.0 * delta, 7.0 * delta)
	var wet := 1.0; water = 0.0      # Rain takes as much here as it does from four wheels
	if wets or (weather != null and not weather.dry()): var rubber := absf(track.locate(pos, at).y - track.line[at]) < 1.8; wet = weather.here(rubber, wets) if weather else 1.0; water = (weather.line if rubber else weather.film) if weather else 0.0
	var hold_ := grip * wet * heat_grip((temp[2] + temp[3]) * 0.5 + (30.0 if wets else 0.0)) * wear_grip((wear[2] + wear[3]) * 0.5) * _pressure_grip(2) * G; var side := hold_ * 2.12 * _nose_grip
	var ask := tan(angle) / (A + B) * v / (1.0 + v * v * 0.0011); ask = clampf(ask, -side / maxf(v, 1.0), side / maxf(v, 1.0)); spin = Vector3(0, lerpf(spin.y, ask, 1.0 - exp(-16.0 * delta)), 0); var lean := v * spin.y      # m/s² to the left
	# Along the road: engine and clutch as in advance(), brakes, air, slope, and what cornering costs
	var want := (torque(rpm) * throttle * (1.0 - 0.6 * engine) * (1.0 if fuel > 0.0 else DROPS) - (1.0 - throttle) * (0.6 + rpm * 0.00016)) if rpm <= most_revs() else -3.0
	if shifting > 0.0: want = 0.0
	var turning := v / RADIUS_R * r * 9.5493; var hold := lerpf(1800.0, CLUTCH if gear == 1 else 5200.0, minf(throttle * 1.15, 1.0)); var drive := 0.0
	if turning > hold and turning > 3600.0: rpm = turning; drive = want * r * 0.92
	else: rpm = lerpf(rpm, maxf(turning, hold), minf(delta * 11.0, 1.0)); drive = maxf(want, 0.0) * r * 1.15 * clampf((rpm - 2600.0) / 2400.0, 0.0, 1.0) if throttle > 0.02 else (want * r * 0.92 if turning > 3600.0 else 0.0)
	var share := absf(lean) / maxf(side, 1.0); var most := hold_ * 1.25 * sqrt(maxf(1.0 - share * share, 0.04)) * m; var push := clampf((drive - brake * (260.0 if not gears else 400.0)) / RADIUS_R, -most, most)
	var air := 0.36 * (1.0 - 0.45 * tow) * v * v + 30.0 + _scrape + 0.0077 * m * G + m * absf(lean) * share * SCRUB
	var a := (push - air) / (m + (0.135 + 0.00095 * r * r) / (RADIUS_R * RADIUS_R)) - G * ahead.y; var was := v; v = maxf(v + a * delta, 0.0)
	var turned := Basis(up, spin.y * delta); ahead = turned * ahead; right = turned * right; up = basis.y.lerp(up, 0.35).normalized(); right = ahead.cross(up).normalized(); basis = Basis(right, up, -up.cross(right))
	var out := B * spin.y - lean / 21.0 * 0.075 * v; vel = ahead * v - right * out; pos += vel * delta; pos.y = lerpf(pos.y, track.land(pos.x, pos.z) + height() - 0.004, 0.35)
	axle = v / RADIUS_R + push / m * 0.10; wheel_l = v / RADIUS_F; wheel_r = wheel_l; _phase += axle * delta; twist *= 0.8; twist_speed = 0.0; kerb = 0.0; kick *= 0.8; shake = lerpf(shake, 0.02 * v / 20.0, 0.1); _last_vel = vel; bite = side
	g_force = g_force.lerp(Vector3(-lean, 0.0, (v - was) / delta) / G, 0.35)
	for i in 4:
		var way := 1.0 if i & 1 else -1.0; load[i] = maxf(m * G * (0.215 if i < 2 else 0.285) + way * lean * m * (0.105 if i < 2 else 0.145) - (v - was) / delta * m * 0.11 * (1.0 if i < 2 else -1.0), 0.0); _press[i] = load[i]; squash[i] = load[i] / (KF if i < 2 else KR); slip[i] = share * 0.92 + (0.35 * absf(push) / most if i > 1 else 0.0); ground[i] = Track.ASPHALT; _slip_y[i] = -lean / 21.0 * 0.07
		_light_heat[i] += (load[i] if i > 1 else m * G * 0.28) * WARMS * (share * share * 0.115 * v + (absf(push) / most * 0.03 * v if i > 1 else 0.0)) * delta
	_light_t += delta; _rough.fill(0.0)
	if _light_t > 0.06: _tyres(_light_t, _light_heat); _light_t = 0.0; _light_heat.fill(0.0)
	if fuel > 0.0: fuel = maxf(fuel - delta * (0.0002 + throttle * rpm / 15900.0 * (0.00245 if not gears else 0.0036)) * thirst, 0.0)
const SCRUB := 0.24       ## How much of the push to the side holds the kart back
const WARMS := 1.5        ## Heat and wear against the whole way, over a lap
