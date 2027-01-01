class_name Race
extends Node3D
## The race: who is where, what hits what, and race control. It knows nothing of menus, keys, sound or the network: it tells them through signals.

signal said(what: String, more: Dictionary)       ## Race control speaks to me
signal hit(where: Vector3, hard: float, kind: int, mine: bool)
signal lap_done(r: Racer)
signal ended
signal lamp(on: int)                            ## Another red light came on

enum { WAITING, LIGHTS, GREEN, OVER }     ## On the grid, lights coming on, racing, done
const STOP := 23.0       ## Seconds that a stop for tyres costs, with the way in and out (test/sky.gd measures it)
const LAMP := 0.75       ## Seconds between the red lights
const ROW := 4.2         ## Metres between the rows of the grid
const CIRCLES := [-0.46, -0.17, 0.12]      ## Against walls a kart is three circles in a row. Its nose is 1.0 m in front of the middle and its bumper 0.72 m behind it
const RADIUS := 0.60
const SOFT := [[0.22, 0.45], [0.18, 0.30], [0.34, 0.25], [0.10, 0.35]]   ## How much it bounces and rubs: tyres, plastic, concrete, fence
const LIMP := 12.0       ## m/s, for a computer driver whose front end is broken
const WAIT := 40.0        ## Seconds for the others to finish, after the first one did
const NAMES := ["Dizzy Lindqvist", "Marge Overtaker", "Slick Ricky", "Nonna Turbo", "No-Brakes Bruno", "Two-Stroke Tina", "Wide Load Walt", "Professor Annie", "Colin Kerb", "Late Lena", "Gravel Gus", "Hana Okabe",
	"Fiona Flint", "Larry Locke", "Uma Strand", "Barry Patch", "Clive Pemberton", "Drift Doris", "Pit Lane Pete", "Greta Holm", "Sideways Sid", "Vera Veloce", "Theo Swift", "Bea Bexley",
	"Kai Kingsley", "Slipstream Sue", "Monty Marbles", "Rosa Delgado", "Oily Olaf", "Penny Farthing", "Chad Sterling", "Tyre Wall Tess"]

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
var gears := false       ## Everyone drives the kart with six gears
var long := false        ## Tyres and fuel run down fast, and you must stop once. In a sprint both last, and the pits are for what broke
var practice := false
var session := 0         ## The part of the qualifying that is on, 1 to `parts`. 0 in a race. Everybody drives timed laps, and the best one counts
var parts := 1
var until := 0.0         ## Seconds: who crosses the line after this is done
var stay := 0            ## How many go on to the next part
var level := 2           ## Of LEVELS
const LEVELS := ["Rookie", "Easy", "Club", "Quick", "Fast", "Alien"]
const SKILL := [0.815, 0.865, 0.925, 0.950, 0.972, 0.994]      ## How much of the speed of a corner they dare
var _shunt := -9.0       ## When I was last fined for pushing
var ease := 0.0           ## Taken off that, for a race a little easier than its level
const REACT := [0.42, 0.34, 0.24, 0.20, 0.16, 0.11]            ## Seconds they sleep at the start
const HELP := [0.045, 0.038, 0.026, 0.012, 0.0, 0.0]            ## How much more or less they dare to keep the race together, see _script()
const EASY := [0.058, 0.057, 0.054, 0.030, 0.0, 0.0]            ## The same for a good bot that is too far ahead
const CAREFUL := [0.75, 0.85, 1.0, 1.15, 1.35, 1.7]            ## How much longer it takes until they get a corner wrong
const SEEN := 14.0       ## Metres from a player within which a computer kart has the whole physics
var whole := 7           ## How many can have it at once. A phone has less to give
var damage := true
var safety := true      ## A safety kart may come out. The judge decides these three, see safety.gd:
var safety_from := 0.0  ## Race time at which it came out, 0 when it has not
var safety_at := 0.0    ## Metres along the lap where it waited
var safety_in := 0.0    ## Race time at which the race is on again, 0 until that is known
var judge := true        ## This device decides about the computer drivers and the start
var steps := 3          ## Parts of a frame for a kart someone drives here. The computer ones do with 2
var lights_at := 4.0
var weather := Weather.new()
var sky := Weather.DRY   ## Which kind of weather, and the number that says how it goes. Everyone in a room has the same
var seed_ := 0
var hour := 0            ## Time of day, one of Weather.HOURS
var flags := PackedInt32Array()
var flag_me := 0
var flag_for := 0.0
var fastest: Racer
var record := 0.0
var closing := -1.0
var missing := false      ## Someone just lost their connection, and may have finished meanwhile
var help := 0.6
var shake_view := 0.0
var free_run := false
var touched := Callable()  ## A kart of ours touched one that is driven elsewhere: ours, theirs, the impulse theirs got, where, and how far it is pushed. It says how much of that counts
var _grid := {}
var _lamps := 0
var _flag_clock := 0.0
var _frame := 0
var _blue_told := -9.0
var _yellow_told := -9.0
var _contacts_felt := 0.0      ## m/s my kart got from other karts, for tests
var temper := Temper.new(self)
var guide := Safety.new(self)

func setup(t: Track, w: World) -> void:
	track = t; world = w; _grid.clear(); flags.clear(); pits = PitLane.new(t, w.pit, w.boxes); w.pit_signs(pits); flags.resize(w.panels.size())
	for b in pits.boxes:      # The signal, the wheels and the fuel beside every box
		for o: Array in [[1.50, -1.92, 0.24], [1.47, 1.02, 0.17], [1.47, -1.22, 0.16]]: var at := b * Vector3(o[0], 0, o[1]); w.walls.append([at.x - 0.05, -at.z, at.x + 0.05, -at.z, 2, o[2]])
	for k in w.walls.size():
		var q: Array = w.walls[k]; var a := Vector2(q[0], -q[1]); var b := Vector2(q[2], -q[3]); var lo := a.min(b) - Vector2(1.6, 1.6); var hi := a.max(b) + Vector2(1.6, 1.6)
		for x in range(floori(lo.x / 6.0), floori(hi.x / 6.0) + 1): for y in range(floori(lo.y / 6.0), floori(hi.y / 6.0) + 1):
			var c := Vector2i(x, y)
			if not _grid.has(c): _grid[c] = []
			_grid[c].append([a, b, int(q[4]), float(q[5])])

func clear() -> void:
	for r in racers: r.view.queue_free()
	racers.clear(); _row.clear(); order.clear(); temper.clear(); guide.clear(); me = null; phase = WAITING; time = 0.0; clock = 0.0; fastest = null; closing = -1.0; missing = false; free_run = false; touched = Callable(); flag_me = 0; session = 0; parts = 1; _yellow_told = -9.0; _blue_told = -9.0; _shunt = -9.0
	world.start_lights(0)

func add(who: int, name: String, number: int, livery: int, style: int, id := "") -> Racer:
	var r := Racer.new(); r.who = who; r.name = name; r.number = number; r.livery = livery; r.style = style; r.id = id; r.slot = racers.size()
	r.sim = KartSim.new(); r.sim.track = track; r.sim.gears = gears; r.view = KartView.new(); add_child(r.view); r.view.setup(livery, style, number)
	if who == Racer.ME: me = r; r.view.with_screen()
	racers.append(r); order.append(r); return r

## Its player left a race without computer drivers.
func retire(r: Racer) -> void: r.out = true; r.ghost = 1e9; r.view.visible = false; r.sim.vel = Vector3.ZERO; r.who = Racer.REMOTE; r.ai = null

func remove(r: Racer) -> void:
	r.view.queue_free(); racers.erase(r); _row.clear(); order.erase(r)

static func bot(r: Racer) -> bool: return r.who == Racer.COMPUTER or r.bot()

## The person a bot is measured by. With friends there can be several: the good bots go with the first of them and the bad ones with the last.
func rival(r: Racer) -> Racer:
	var them: Array[Racer] = []
	for o in order: if o != r and not bot(o) and not o.finished and not o.out: them.append(o)
	return null if them.is_empty() else them[roundi(r.rank * (them.size() - 1))]

## A good race has a shape: someone who gets away and can be caught, a fight in the middle, and stragglers. Each bot has a place in that, some metres ahead of you or behind you, and dares a little more or less when it is far
## from there. Never so much that a bad driver gets quick. In the last part nobody is helped any more: what you have won by then is yours. The quickest levels go without all this.
func _script(r: Racer) -> float:
	if HELP[level] == 0.0 or session: return 0.0
	var them := rival(r); if them == null: return 0.0
	var gone := clampf(them.done / (laps * track.length), 0.0, 1.0); var off := Craft.aim(r.rank, gone, track.length) - (r.done - them.done); var pull := clampf(off / (70.0 if off > 0.0 else 45.0), -1.0, 1.0)
	return (lerpf(EASY[level], HELP[level] * 0.7, r.rank) if pull < 0.0 else HELP[level]) * pull * (1.0 if pull < 0.0 else (1.0 - 0.6 * r.rank) * (1.0 - smoothstep(0.75, 0.92, gone)))

## Gives a kart to a computer driver, for instance when its player leaves.
func give_to_computer(r: Racer) -> void:
	r.who = Racer.COMPUTER; _make_ai(r)
	if r.pit in [Racer.LANE, Racer.PARKING, Racer.LEAVING] and r.way.is_empty(): join_late_from(r)      # Only their own browser knew the way it was taking in there
	if phase == GREEN: r.ai.hold = false

func skill_of(r: Racer) -> float: return SKILL[level] - ease + r.talent

func _make_ai(r: Racer) -> void:
	var c := r.craft; var a := AiDriver.new(r.sim, skill_of(r)); r.ai = a
	a.nerve = c.get("nerve", 0.5); a.tight = c.get("tight", 0.0); a.fast = c.get("fast", 0.0); a.late = c.get("late", 0.0); a.steady = c.get("steady", 0.8); a.care = 1.0 + c.get("wet", 0.0); r.fumbles_in = _calm_for(r) * randf_range(0.5, 1.2); r.hunch = 1.0 + (1.2 * fposmod(sin(seed_ * 0.61 + r.slot * 2.3) * 437.5, 1.0) - 0.7) * (1.2 - a.steady)

## About how many seconds a bot goes between two mistakes.
func _calm_for(r: Racer) -> float: return lerpf(24.0, 130.0, r.ai.steady) * CAREFUL[level]

## Puts everyone on the grid, two by two behind the start line, standing still.
func line_up() -> void:
	phase = WAITING; clock = 0.0; time = 0.0; order = racers.duplicate(); order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.slot < b.slot)
	Craft.cast(racers.filter(bot), track, seed_)
	for r in racers:
		var back := grid_back(r.slot); var side := 1.45 if r.slot % 2 == 0 else -1.45
		if practice: back = run_up(); side = track.at(track.line, -back) - track.at(track.lane, -back)
		elif session: back = run_up() + r.slot * minf((track.length - 60.0) / maxf(racers.size(), 1.0), 110.0); side = track.at(track.line, -back) - track.at(track.lane, -back)      # Spread out, so that everyone has a clear lap
		var s := fposmod(-back, track.length); r.sim.reset(track.place(s, track.at(track.lane, s) + side), track.heading(s)); r.sim.held = true; _wearing(r); r.sim.fuel = 6.0 if not long else laps * 0.7 * litres()
		r.lap = 0; r.done = -back; r.s = s; r.wait = 0.0; r.react = -1.0
		if r.who == Racer.COMPUTER: _make_ai(r); r.ai.offset = side + track.at(track.lane, s) - track.at(track.line, s); r.ai.want_offset = r.ai.offset
		r.sim.new_tyres(); r.set_at = 0.0; r.told_tyres = false; r.told_fuel = false
		for i in 4: r.sim.temp[i] = 72.0     # The formation lap warmed them up
	world.start_lights(0); begin_weather(); guide.ready()

## Rain comes from the race's settings and its clock alone. Everybody starts on the right tyres.
func begin_weather() -> void:
	_sky_told = {}; weather.begin(track, Weather.DRY if practice else sky, seed_, minf(laps, 30.0) * 58.0 * track.lap)
	for r in racers: r.sim.weather = weather; r.sim.wets = weather.pick(0.0); if r.sim.wets: for i in 4: r.sim.temp[i] = 45.0

## A timed lap begins at full speed: you start before the last corner, where the track is straight.
func run_up() -> float:
	var best := 200.0; var least := 9.0
	for d in range(150, 280, 10):
		var bend := 0.0; for k in 6: bend += absf(track.at(track.curve, -d - 5.0 + k * 5.0))
		if bend < least: least = bend; best = d
	return best

## Picks the computer karts that no player is near enough to, or only behind seven others. The short way moves those, which is as quick over a lap: test/glide.gd compares them.
func _choose() -> void:
	if me == null: return
	for r in racers: r.seen = false
	for p in racers:
		if p != me and (p.who == Racer.COMPUTER or p.out): continue
		var by := []
		for r in racers:
			if r == p or r.who != Racer.COMPUTER: continue
			var x := r.sim.pos.x - p.sim.pos.x; var z := r.sim.pos.z - p.sim.pos.z; var d := (x * x + z * z) * (1.0 if r.short else 0.6)
			if d < SEEN * SEEN: by.append([d, r.slot, r])
		if by.size() > whole: by.sort(); by.resize(whole)
		for q: Array in by: q[2].seen = true

func _alone(r: Racer, delta: float) -> bool:
	if r.whole_for > 0.0: r.whole_for -= delta; r.short = false; return false
	r.short = not r.seen and r != me and r.who == Racer.COMPUTER and r.pit == Racer.TRACK and me != null; return r.short and r.sim.can_glide()

## Nobody races for places: only lap times count.
func timed() -> bool: return practice or session > 0

## In a long race a set of tyres is worn out near the end of it, however short it is, and sooner when you slide. The tank holds enough for all of it, but starts with 70%. test/wear.gd measures both.
func rate() -> float: return clampf(125.0 / (maxf(laps, 1.0) * (1.3 if gears else 1.0)), 1.0, 25.0) if long else 1.0
func thirst() -> float: return maxf(7.4 / (maxf(laps, 1.0) * _real_litres()), 1.0) if long else 1.0
## What one lap takes, within an eighth on every track.
func litres() -> float: return _real_litres() * thirst()
func _real_litres() -> float: return track.length * (0.000059 if not gears else 0.000076)
func _wearing(r: Racer) -> void: r.sim.wear_rate = rate(); r.sim.thirst = thirst()

## Laps still to go, and whether the tyres on the kart get there as they are wearing: past 0.85 they let go.
func laps_left(r: Racer) -> float: return maxf(laps - r.done / track.length, 0.0)
func tyres_last(r: Racer) -> bool:
	var w: float = Array(r.sim.wear).max(); return w * (1.0 + laps_left(r) / maxf((r.done - r.set_at) / track.length, 0.5)) < 0.85
func fuel_lasts(r: Racer) -> bool: return r.sim.fuel > laps_left(r) * litres()

func go() -> void:
	world.loose.tidy(); phase = LIGHTS; clock = 0.0; lights_at = LAMP * 5.0 + randf_range(0.7, 1.9); _lamps = 0
	if timed(): lights_out(); until = quali_time()

## How long the others get once the first one is done. In the qualifying a whole lap can be left.
func patience() -> float: return maxf(WAIT, 80.0 * track.lap) if session else WAIT
func quali_time() -> float: return 58.0 * track.lap * 1.75

## How far behind the line a place on the grid is. The front wheels stand just behind it.
static func grid_back(slot: int) -> float: return 1.9 + floorf(slot / 2.0) * ROW + (ROW * 0.5 if slot % 2 else 0.0)

## Joins a race that is already on, from the pits.
## Someone left while their kart was in the pit lane: it goes on from its box, with the laps it has.
func join_late_from(r: Racer) -> void: var done := r.done; join_late(r); r.done = maxf(done, r.done)

func join_late(r: Racer) -> void:
	r.sim.reset(pits.boxes[r.slot % pits.boxes.size()].origin, 0.0); r.sim.held = true; r.pit = Racer.SERVICE; r.pit_i = pits.box_at[r.slot % pits.boxes.size()]; r.service = 0.5; r.clock = 0.0; r.from_pose = _box_pose(r); _wearing(r); r.fresh = []; r.s = track.locate(r.sim.pos, track.nearest(r.sim.pos.x, r.sim.pos.z)).x; r.done = r.s - track.length; r.jobs = []; r.steps = []

func lights_out() -> void:
	if phase != LIGHTS: return
	phase = GREEN; time = 0.0; clock = 0.0; world.start_lights(0); flag_me = 1; flag_for = 4.0; said.emit("go", {})
	if judge and damage and laps >= 3 and not timed():
		var them := racers.filter(func(r: Racer) -> bool: return r.who == Racer.COMPUTER)
		if them.size() > 2 and randf() < 0.45: them.pick_random().fails_at = track.length * randf_range(0.7, laps - 1.9)
	for r in racers:
		if r.ai: r.wait = 0.0 if r.who == Racer.REMOTE else (0.03 + 0.07 * r.ai.nerve if me and r.slot < me.slot else REACT[level] + 0.22 * (1.0 - float(r.craft.get("start", 0.5))))     # Who starts ahead of you is never in the way
		else: r.sim.held = false

func step(delta: float) -> void:
	_frame += 1; clock += delta; if _frame % 5 == 0: _choose()
	if phase == GREEN or phase == OVER: time += delta
	weather.at(time)
	if phase == LIGHTS:
		var on := mini(int(clock / LAMP) + 1, 5)
		if on != _lamps: _lamps = on; world.start_lights(on); lamp.emit(on)
		if judge and clock > lights_at: lights_out()
	guide.step(delta)
	for r in racers:
		var s := r.sim
		s.bursts = damage
		if r.ghost > 0.0: r.ghost -= delta
		if r.fresh_hit > 0.0:
			r.fresh_hit -= delta
			if r.hit_by == me and me and phase == GREEN and (r.spun or (_wheels_out(r) and r.sim.speed() < 8.0)):
				r.hit_by = null; r.fresh_hit = 0.0
				if time - _shunt > 3.0: _shunt = time; _fine(me, 5, "contact")      # One for each shunt, however many it takes out
		if phase == WAITING or phase == LIGHTS:
			if r.ai and r.who != Racer.REMOTE: s.throttle = (0.45 + 0.35 * sin(clock * (3.0 + r.slot * 0.7) + r.slot) if _lamps < 5 else 1.0) if phase == LIGHTS else 0.0; s.steer = 0.0; s.brake = 0.0
			s.advance(delta, steps); continue
		if r.wait > 0.0:
			r.wait -= delta
			if r.wait <= 0.0: s.held = false
		if r == me and r.react < 0.0 and s.throttle > 0.3: r.react = time
		if r.who == Racer.REMOTE: _where(r); continue
		if r.ai and r.pit == Racer.TRACK: _think(r, delta); _bad_luck(r)
		if r.dead_for > 0.0 and r.pit == Racer.TRACK: _dead(r, delta)
		_pits(r, delta)
		_tow(r)
		if r.ai and r.who == Racer.COMPUTER and r.pit == Racer.TRACK and (not r.short or _odd(r)) and (s.steering > 0.05 or s.puncture[0] + s.puncture[1] > 0.0):      # A bent track rod or a burst front tyre pulls to one side, and they lean against it
			var off := clampf(r.lat - track.at(track.line, r.s) - r.ai.offset, -1.5, 1.5) if not r.wants_pit else 0.0; r.trim = clampf(r.trim + off * delta * 0.4, -0.35, 0.35); s.steer = clampf(s.steer - s.steering * s.steering_side * 0.10 - r.trim - off * 0.08, -1.0, 1.0)
		if not s.held:
			if r.freed < EASE: r.freed += delta; s.throttle = minf(s.throttle, lerpf(minf(r.feet.x, 0.4), 1.0, r.freed / EASE))      # Your foot takes over from theirs, not all at once
			if _alone(r, delta): s.glide(delta)
			else: s.advance(delta, steps if r == me or s.speed() < 9.0 and time < 8.0 and (me == null or absi(r.slot - me.slot) < 5) else 2)
		_where(r); _walls(r)
		_rules(r, delta)
		_trouble(r, delta)
	_contacts(); world.loose.step(delta, racers, track, func(at: Vector3, hard: float, mine: bool) -> void: hit.emit(at, hard, 1, mine), me); _sort()
	if _frame % 15 == 0: _panels(); _sky_talk()
	if flag_for > 0.0:
		flag_for -= delta
		if flag_for <= 0.0: flag_me = 0
	if phase == GREEN and closing >= 0.0 and judge:
		closing -= delta
		if closing <= 0.0 or not missing and racers.all(func(r: Racer) -> bool: return r.finished or r.out): _close()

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
	# Another part of the track is nearer than its own: that counts for nothing, and who stays there is put back where they left. Going wide next to one never moves anyone along the lap
	if r.who != Racer.REMOTE and absf(d) > 45.0 and r.pit == Racer.TRACK and phase == GREEN and not r.finished:
		r.astray += 1.0 / 60.0
		if r.astray > (0.9 if r.sim.ground[2] == Track.ASPHALT else 2.5): rescue(r, "cut")
		return
	# Far out, and not beside the pits either: there is nothing to race there
	if r.who != Racer.REMOTE and r.pit == Racer.TRACK and phase == GREEN and not r.finished and absf(here.y) > 24.0 and pits.away(r.sim.pos, pits.near(r.sim.pos)) > 16.0:
		r.astray += 1.0 / 60.0
		if r.astray > 1.5: rescue(r, "cut"); return
	else: r.astray = 0.0
	r.lat = here.y; r.s = s
	if r.who == Racer.REMOTE: return     # They count their own metres
	r.done += d
	var now := floori(r.done / track.length) + 1
	if now > r.lap and not r.finished and phase == GREEN:
		var line := time - clampf((r.done - (now - 1) * track.length) / maxf(r.sim.speed(), 1.0), 0.0, 1.0 / 60.0)      # When it crossed the line, which is somewhere between this step and the last
		var half := r.half; r.half = false
		if r.lap > 0 and not half:
			var t := line - r.lap_from; r.last_lap = t; r.last_foul = r.foul; r.last_why = r.foul_why
			if (r.best_lap == 0.0 or t < r.best_lap) and not (timed() and r.foul): r.best_lap = t
		r.foul = false; r.foul_why = ""; r.lap = now; r.lap_from = line
		if r.lap > 1 and not half:
			if (record == 0.0 or r.last_lap < record) and not (timed() and r.last_foul): record = r.last_lap; fastest = r
			lap_done.emit(r)
		if session and time >= until: _stop(r)
		elif not timed() and r.lap > laps: _finish(r)
		elif session and r == me and r.lap > 1 and not half and fastest == me and not r.last_foul: said.emit("fastest", {})
		elif r == me and r.lap > 1 and not timed():
			var left := laps - r.lap + 1
			if left == 1: said.emit("last_lap", {})
			elif left in [2, 3, 5, 10]: said.emit("to_go", {n = left})
			elif fastest == me and racers.size() > 1 and r.lap > 2: said.emit("fastest", {})

func _finish(r: Racer) -> void:
	r.finished = true; r.time = r.lap_from
	if long and r.stops == 0: r.penalty += 40; if r == me: said.emit("no_stop", {n = 40})
	if r.sim.bumper >= 0.5 and laps >= 2: _fine(r, 5, "fairing")
	if closing < 0.0: closing = WAIT
	if r.ai == null: r.ai = AiDriver.new(r.sim); r.ai.offset = r.lat - track.at(track.line, r.s); r.ai.want_offset = 0.0
	r.ai.go_home(_limps(r))
	if r == me: _sort(); flag_me = 7; flag_for = 8.0; said.emit("finish", {place = homecoming().find(r) + 1, of = racers.size()})

## The most a kart can do on its way home: no more than a limp with a burst tyre or a broken front end.
func _limps(r: Racer) -> float: var s := r.sim; return LIMP if s.puncture[0] + s.puncture[1] + s.puncture[2] + s.puncture[3] > 0.0 or s.steering > 0.7 else 99.0

## The end of the qualifying for this kart: it rolls home beside the line.
func _stop(r: Racer) -> void:
	r.finished = true; r.time = r.lap_from
	if closing < 0.0: closing = patience()
	if r.ai == null: r.ai = AiDriver.new(r.sim); r.ai.offset = r.lat - track.at(track.line, r.s)
	r.ai.want_offset = 2.2 if track.at(track.line, r.s) < 0.0 else -2.2; r.ai.go_home(_limps(r))
	if r == me: _sort(); flag_me = 7; flag_for = 8.0; said.emit("timed_out", {place = me.place, of = racers.size()})

## Who could still go past me in the qualifying, now that I have stopped.
func after_me() -> int:
	return 0 if phase == OVER else racers.filter(func(r: Racer) -> bool: return r.place > me.place and not (r.finished or r.out or r.foul)).size()

## For whoever is still on a lap when you don't want to wait: the time that lap was going to be.
func guess_times() -> void:
	for r in racers:
		if r.finished or r.lap < 1 or r.foul: continue
		var gone := track.gone_by(r.done - (r.lap - 1) * track.length, gears); var pace := r.best_lap if r.best_lap > 0.0 else record * 1.02; var t := time - r.lap_from + (1.0 - gone) * pace
		if gone > 0.15 and pace > 0.0 and (r.best_lap == 0.0 or t < r.best_lap): r.best_lap = t
	_sort()

## When someone is home, penalties and all. Who is still out there gets the time they will need at the pace of their best lap.
func home_at(r: Racer) -> float:
	if r.out: return INF
	if r.finished: return r.time + r.penalty
	return time + maxf(laps * track.length - r.done, 0.0) * (r.best_lap / track.length if r.best_lap > 0.0 else 1.0 / 18.0) + r.penalty + (40 if long and r.stops == 0 else 0)

## Everybody in the order they will have once all are home.
func homecoming() -> Array[Racer]:
	var at := {}; for r in racers: at[r] = home_at(r)
	var list := order.duplicate(); list.sort_custom(func(a: Racer, b: Racer) -> bool: return at[a] < at[b] if at[a] != at[b] else order.find(a) < order.find(b)); return list

func _sort() -> void:
	if session: order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.best_lap < b.best_lap if a.best_lap > 0.0 and b.best_lap > 0.0 else (a.best_lap > b.best_lap if a.best_lap + b.best_lap > 0.0 else a.done > b.done))
	else: order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.out != b.out: return b.out
		if a.finished != b.finished: return a.finished
		if a.finished: return a.time + a.penalty < b.time + b.penalty
		return a.done - a.place * 0.35 > b.done - b.place * 0.35)      # You are past when your nose is clearly in front, so that places don't flicker between two karts side by side
	for i in order.size(): order[i].place = i + 1

# --- race control

func _fine(r: Racer, seconds: int, why: String) -> void:
	if timed(): return
	r.penalty += seconds
	if r == me: said.emit("penalty", {why = why, n = seconds})

## All four, and the whole of each tyre: one that is still on the edge, with the rest on the kerb, is on the track.
func _wheels_out(r: Racer) -> bool:
	var s := r.sim; var x := absf(s.basis.x.dot(track.lefts[s.at])); var z := -s.basis.z.dot(track.lefts[s.at]); var f := x * s.width_f * 0.5 + TYRE; var b := x * s.width_r * 0.5 + TYRE
	return r.lat + minf(z * KartSim.A - f, -z * KartSim.B - b) > track.half_l[s.at] or r.lat + maxf(z * KartSim.A + f, -z * KartSim.B + b) < -track.half_r[s.at]
const TYRE := 0.07      ## Half as wide as a tyre

## This lap can't be a best one any more.
func spoil(r: Racer, why: String) -> void:
	if not r.foul: r.foul_why = why
	r.foul = true

func _rules(r: Racer, delta: float) -> void:
	if r.pit != Racer.TRACK or r.finished: return
	var v := r.sim.speed()
	if _wheels_out(r) and r.ghost <= 0.0:
		if r.off_for == 0.0: r.off_speed = v
		r.off_for += delta
		# Only counts when it did not cost any time: losing speed on the grass is punishment enough
		if r.off_for > 0.35 and not r.off_counted and v > track.pace(gears)[r.sim.at] * 0.82 and v > r.off_speed * 0.85 and v > 9.0 and pits.away(r.sim.pos, pits.near(r.sim.pos)) > 3.0:
			r.off_counted = true; spoil(r, "limits")
			if r == me and timed(): said.emit("foul", {})
			if r == me and not timed():
				r.strikes += 1
				if r.strikes < 3: said.emit("limits", {n = r.strikes})
				elif r.strikes == 3: flag_me = 10; flag_for = 5.0; said.emit("limits_last", {})
				else: _fine(r, 5, "limits")
	else: r.off_for = 0.0; r.off_counted = false
	# Broken enough for the black flag with the orange disc: three laps to come in
	var broken := maxf(maxf(r.sim.steering, r.sim.bent_axle), r.sim.engine)
	if damage and r == me and not timed():
		if broken > 0.55:
			if r.orange_lap < 0: r.orange_lap = r.lap; flag_me = 11; flag_for = 7.0; said.emit("orange", {})
			elif r.lap > r.orange_lap + 3: r.orange_lap = r.lap; _fine(r, 10, "orange")
	if r == me and not timed() and _frame % 10 == 0:
		if long and r.stops == 0 and r.told_stop != r.lap and not r.wants_pit and laps - r.lap in [3, 1] and r.s > track.length * 0.45 and r.s < track.length * 0.48: r.told_stop = r.lap; said.emit("must_stop", {n = laps - r.lap + 1})
		if not r.told_tyres and not r.wants_pit and r.sim.wear.has(1.0) == false and maxf(r.sim.wear[2], r.sim.wear[3]) > 0.75 and laps_left(r) > 1.0 and not tyres_last(r): r.told_tyres = true; said.emit("tyres", {})
		elif long and not r.told_fuel and not r.wants_pit and r.sim.fuel < 1.5 * litres() and not fuel_lasts(r): r.told_fuel = true; said.emit("fuel", {})
		if r.lap > 1 and time - _blue_told > 14.0 and not guide.on:
			for o in racers:
				var gap := r.done - o.done + track.length
				if o != r and not o.finished and o.lap > r.lap and gap < 0.0 + track.length and fposmod(r.s - o.s, track.length) < 13.0: _blue_told = time; flag_me = 4; flag_for = 5.0; said.emit("blue", {})

# --- trouble: spins, being stuck, and the marshals who put you back

func _trouble(r: Racer, delta: float) -> void:
	if r.pit != Racer.TRACK or phase == LIGHTS: return
	if r == me and r.fresh_hit > 0.0 and r.hit_by and r.hit_by.who == Racer.COMPUTER and (r.spun or (_wheels_out(r) and r.sim.speed() < 8.0)): var bully := r.hit_by; r.hit_by = null; r.fresh_hit = 0.0; _fine(bully, 5, "contact"); said.emit("justice", {name = bully.name, n = 5})      # The rule counts for them as well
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

## Race control tells you once that a tyre is about to go, and once that it went. And that they are hot, once until they have cooled.
var _tyre_told := [0, 0, 0, 0]
var _hot_told := false
func _tyre_talk(r: Racer) -> void:
	if r.sim.hottest() < 92.0: _hot_told = false
	elif r.sim.hottest() > KartSim.HOT + 2.0 and not _hot_told: _hot_told = true; said.emit("tyre_hot", {})
	for i in 4:
		var now := 2 if r.sim.puncture[i] > 0.5 else (1 if r.sim.strain[i] > KartSim.WARN else (0 if r.sim.strain[i] < 0.45 else mini(_tyre_told[i], 1)))
		if now > _tyre_told[i]: said.emit("tyre_burst" if now == 2 else "tyre_warn", {tyre = i})
		_tyre_told[i] = now

## Two marshals lift the kart back on the track, facing the right way.
func rescue(r: Racer, why := "rescue") -> void:
	if r.pit != Racer.TRACK: return
	spoil(r, why); var s := r.sim; var i := int(r.s / track.step) % track.half_l.size(); var lat := clampf(r.lat, -track.half_r[i] + 0.8, track.half_l[i] - 0.8); r.astray = 0.0; s.reset(track.place(r.s, lat), track.heading(r.s)); r.stuck = 0.0; r.ghost = 2.5; r.spun = false; r.off_for = 0.0
	if r.ai: r.ai.offset = lat - track.at(track.line, r.s); r.ai.want_offset = 0.0
	if r == me: said.emit(why, {})

func _panels() -> void:
	var trouble: Array[float] = []
	if phase == GREEN:
		for r in racers:
			if r.slow_for > 0.6 and r.pit == Racer.TRACK and not r.finished and absf(r.lat) < 9.0: trouble.append(r.s)
	for i in flags.size():
		var s: float = world.panels[i].s; var f := 0
		if phase == LIGHTS or phase == WAITING: f = 5
		elif phase == GREEN and (time < 6.0 or (safety_in > 0.0 and time > safety_in and time < safety_in + 6.0)): f = 1
		elif guide.on: f = 3
		elif phase == OVER or (me and me.finished): f = 7
		else:
			for q in trouble:
				if fposmod(q - s, track.length) < 110.0: f = 2 if fposmod(q - s, track.length) > 55.0 else 3
			if f == 0 and flag_me == 4: f = 4
		if f != flags[i]: flags[i] = f; world.panels[i].mat.set_shader_parameter("flag", f)
	if me and phase == GREEN and not me.finished and not guide.on:
		for q in trouble:
			var d := fposmod(q - me.s, track.length)
			if d > 8.0 and d < 100.0 and time - _yellow_told > 12.0: _yellow_told = time; flag_me = 2; flag_for = 4.0; said.emit("yellow", {})

## What the engineer sees in the sky and on the road. Each of these is said once, until it changes back.
var _sky_told := {}
func _sky_talk() -> void:
	if weather.dry() or me == null or me.finished or phase != GREEN or me.pit != Racer.TRACK: return
	var soon := weather.soon(time)
	if soon >= 0.0 and soon < 40.0 and not _sky_told.has("soon"): _sky_told = {soon = true}; said.emit("rain_soon", {n = roundi(soon / 5.0) * 5})
	if weather.rain > 0.10 and not _sky_told.has("rain") and time > 2.0: _sky_told.rain = true; if _sky_told.has("soon"): said.emit("rain", {})
	if weather.rain < 0.05 and _sky_told.has("rain") and weather.film > 0.3: _sky_told = {}; if time > 6.0: said.emit("rain_over", {})
	var key := "slicks" if me.sim.wets else "wets"
	var secs := _to_box(me).x      # Said a few corners before the pits, when the clouds show what it will be like in the box. Sooner, a short shower could be over by then
	if not me.wants_pit and not _sky_told.has(key) and time > 8.0 and secs < 25.0 and secs > 15.0 and laps - me.lap >= 1 and _sky_stop(me, 0.2): _sky_told[key] = true; said.emit(key, {})

# --- the pits

## Until it would stand in the box: seconds, and the laps that are left from there.
func _to_box(r: Racer) -> Vector2:
	var way := 0.0 if r.pit != Racer.TRACK else fposmod(pits.from - r.s, track.length) / track.length; return Vector2(way * 58.0 * track.lap + 12.0, maxf(laps_left(r) - way, 0.0))

## Seconds that the other kind of tyre would win from the box on. Drivers and the crew go by the same number, so nobody comes in for tyres that they then don't get.
func _sky_gain(r: Racer) -> float: var b := _to_box(r); return weather.gain(r.sim.wets, time, b.y, b.x)

## Whether the other kind of tyre is worth a stop. The one stop of a long race has to be made anyway.
func _sky_stop(r: Racer, nerve: float) -> bool: var b := _to_box(r); return weather.swap(r.sim.wets, time, b.y, 8.0 if long and r.stops == 0 else (STOP + 3.0) * r.hunch, nerve, b.x)

func _pits(r: Racer, delta: float) -> void:
	var s := r.sim; if r.pit != Racer.TRACK: s.cool(delta)
	match r.pit:
		Racer.TRACK:
			if r.finished: return
			if r.ai and r.wants_pit:
				var to_go := fposmod(pits.from - r.s, track.length)
				if to_go > track.length * 0.5: to_go -= track.length      # Already beside it
				if to_go < pits.leaves + 25.0 and to_go > -30.0:
					var i := pits.near(s.pos) if to_go < pits.leaves else 0
					if to_go > pits.leaves + 5.0:      # Along the track until the lane begins: straight for its first point would cut across the grass
						var s0 := r.s + to_go - pits.leaves; r.ai.want_offset = track.locate(pits.path[0], track.nearest(pits.path[0].x, pits.path[0].z)).y - track.at(track.line, s0); r.ai.speed_to(minf(sqrt(17.0 * 17.0 + 2.0 * 5.5 * to_go), minf(LIMP if r.ai.top <= LIMP else 99.0, _queue_in(r, to_go))), delta)
					elif i < pits.leaves + 45: s_drive(r, i, minf(sqrt(17.0 * 17.0 + 2.0 * 5.5 * maxf(to_go, 0.0)), _queue_in(r, to_go)), delta)
			var out_by := r.lat - track.half_l[s.at] if r.lat > 0.0 else -r.lat - track.half_r[s.at]
			if out_by < 0.2: r.in_pits = 0.0      # On the track, so not in the pits
			elif _frame % 4 == 0 or r.wants_pit:
				var near := pits.near(s.pos)
				if near > pits.leaves and near < pits.leaves + 40 and pits.away(s.pos, near) < 3.2 and pits.gap(s.pos) > 0.3 and s.forward().dot(pits.heads[near]) > 0.5: _enter(r, near, _pick_box(r, near), delta)
				elif phase == GREEN: _late(r, near, delta * (4.0 if not r.wants_pit else 1.0))
		# From here to the end of the way out it rolls along one line with one plan for its speed, so nothing jumps and nothing trembles
		Racer.LANE, Racer.PARKING, Racer.LEAVING:
			var way := pits.out if r.pit_out else pits.path; var ends := pits.out_joins if r.pit_out else pits.joins; r.pit_i = pits.near(s.pos, r.pit_i if r.pit != Racer.LEAVING else -1, way); var left := r.way.size() * PitLane.STEP - r.way_at
			var v := r.way_max[mini(int(r.way_at / PitLane.STEP), r.way_max.size() - 1)]
			if is_equal_approx(v, PitLane.LIMIT): v += 0.50 * sin(time * 2.3 + r.slot) + 0.25 * sin(time * 3.7 + r.slot * 2.0)      # A foot that holds the limit, now a little over and now a little under it. Just as quick in all, and the engine doesn't stay on one note
			var hard := 6.5
			if r.pit != Racer.PARKING:
				var q := _queue(r); if q < v: v = q; hard = 13.0      # Someone stops right ahead: on the brake with all it has
			if r.pit == Racer.LANE and not r.pit_out: v = minf(v, _wait_for_box(r, delta))
			if r.pit == Racer.LANE and r.pit_out and _busy(r, ends): v = minf(v, sqrt(2.0 * 3.0 * maxf(ends - 7.0 - r.pit_i, 0.0)) if r.pit_i < ends - 5 else 5.0)
			var was := r.way_v; r.way_v = move_toward(r.way_v, v, (hard if v < r.way_v else 3.6) * delta); var push := (r.way_v - was) / delta
			# The driver's own feet: gas to pick up speed and a little to hold it, off it and on the brake to slow down. Whatever you press yourself, they do not listen
			var gas := clampf(0.26 * minf(r.way_v / 4.0, 1.0) + push * 0.20, 0.0, 0.9) if push > -0.6 else 0.0; var stop := clampf(-push * 0.15 - 0.08, 0.0, 0.85)
			r.feet = Vector2(move_toward(r.feet.x, gas, delta * 4.5), move_toward(r.feet.y, stop, delta * 4.5)); s.throttle = r.feet.x; s.brake = r.feet.y; s.limit = 0.0; _roll(r, delta); _rev(r, delta); s.shake = lerpf(s.shake, 0.06 * minf(r.way_v / 10.0, 1.0), 0.1); s.kerb = 0.0
			match r.pit:
				Racer.LANE when not r.pit_out: if left < r.way_box: r.pit = Racer.PARKING
				Racer.PARKING:
					if left < 0.12: r.from_pose = Transform3D(s.basis, s.pos); r.pit = Racer.SERVICE; r.clock = 0.0; r.steps_done = 0; _plan(r)
				Racer.LEAVING: if r.way_at > r.way_box: r.pit = Racer.LANE; r.clock = 0.0; r.wants_pit = false
				Racer.LANE: if left < 0.8 or r.pit_i >= ends + 20 or (r.pit_i > ends and pits.gap(s.pos) < -1.1): _hand_back(r)
		Racer.SERVICE:
			var goes := r.service - r.clock; var blip := 0.75 if (goes < 1.05 and goes > 0.80) or (goes < 0.55 and goes > 0.28) else 0.0      # Waits on the brake, and blips the engine twice before it is let go
			r.feet = Vector2(move_toward(r.feet.x, blip, delta * 7.0), move_toward(r.feet.y, 0.55 if goes > 0.15 else 0.0, delta * 4.5)); s.throttle = r.feet.x; s.brake = r.feet.y; s.rpm = 1800.0; _rev(r, delta)
			r.clock += delta; var up := minf(minf(r.clock, r.service - r.clock) / LIFT, 1.0); var p := r.from_pose; p.origin.y += 0.32 * smoothstep(0.0, 1.0, maxf(up, 0.0)); s.pos = p.origin; s.basis = p.basis; s.vel = Vector3.ZERO; s.axle = 0.0; s.wheel_l = 0.0
			var now := r.step_now()
			for k in r.steps.size():
				var q := r.steps[k]; if k > now.x: break
				var done := k < now.x; var first := done and k >= r.steps_done
				match q.what:
					"wheel": if (done or now.y > q.long - ON) and not q.has("on"): q.on = true; s.wets = r.next_wets; s.new_tyre(q.which)
					"repair": if first: s.dents.clear(); if q.which: s.set(q.which, 0.0)
					"fuel": s.fuel = lerpf(q.from, q.to, 1.0 if done else now.y / q.long)
				if first: r.steps_done = k + 1; if r == me: said.emit("pit_step", {what = q.what})
			if r.clock >= r.service and not _in_the_way(r):
				if "tyres" in r.jobs: 
					s.wets = r.next_wets; for i in r.fresh: s.new_tyre(i)
					if r.fresh.size() == 4: r.set_at = r.done; r.told_tyres = false
				if "repairs" in r.jobs: s.repair(); r.orange_lap = -1; r.broke_by = null
				if "fuel" in r.jobs: s.fuel = _tank(r); r.told_fuel = false
				if r.jobs.size() > 0: r.stops += 1      # In a long race the first stop always has a job, so it counts
				r.pit = Racer.LEAVING; r.clock = 0.0; r.served = true; r.pit_out = true; s.pos = r.from_pose.origin; _way_out(r); if r == me: said.emit("pit_go", {})

## Into the lane: from here the kart steers itself.
func _enter(r: Racer, near: int, box: int, delta: float) -> void:
	spoil(r, "pits"); r.feet = Vector2(r.sim.throttle, r.sim.brake); r.pit = Racer.LANE; r.pit_from = _frame; r.pit_i = near; r.pit_out = false; r.served = false; r.in_pits = 0.0; r.box = box; _way_to_box(r); _roll(r, delta); _came_in(r)

## Its own box when that is free. With more karts than boxes: the first free one on the way, or else the one with the fewest karts on their way to it. The boxes of players come last.
func _pick_box(r: Racer, near: int) -> int:
	var own := r.slot % pits.boxes.size(); if pits.starts[own] > near + 4 and _load_of(own, r) == 0: return own
	var pick := -1; var least := 99.0
	for k in pits.boxes.size():
		if pits.starts[k] <= near + 4: continue
		var n := _load_of(k, r) + (0.5 if racers.any(func(o: Racer) -> bool: return o != r and o.who != Racer.COMPUTER and o.slot % pits.boxes.size() == k) else 0.0) - (0.1 if k == own else 0.0)
		if n < least: least = n; pick = k
	return pick if pick >= 0 else own

## How many karts are in a box, or on their way to it.
func _load_of(k: int, but: Racer) -> float:
	var n := 0.0; var at := pits.boxes[k].origin
	for o in racers:
		if o == but or o.pit == Racer.TRACK: continue
		if (box_of(o) == k and o.pit != Racer.LEAVING and not o.pit_out) or (absf(o.sim.pos.x - at.x) < 2.2 and absf(o.sim.pos.z - at.z) < 2.2): n += 1.0
	return n

## Someone else is in the box, or was before you in the lane: wait in front of it, or take another one that has become free.
func _wait_for_box(r: Racer, delta: float) -> float:
	var k := box_of(r); var to_go := pits.starts[k] - 4 - r.pit_i; if to_go > 45 or to_go < -1: return 99.0
	var full := false
	for o in racers:
		if o == r or o.pit == Racer.TRACK: continue
		var there := pits.boxes[k].origin.distance_squared_to(o.sim.pos) < 4.0
		if there or (box_of(o) == k and not o.pit_out and (o.pit in [Racer.PARKING, Racer.SERVICE] or (o.pit == Racer.LANE and o.pit_i > r.pit_i))): full = true; break
	if not full: return 99.0
	if _frame % 20 == r.slot % 20:
		var other := _pick_box(r, r.pit_i + 3); if other != k and _load_of(other, r) == 0.0: var v := r.way_v; r.box = other; _way_to_box(r); r.way_v = v; return 99.0
	return sqrt(2.0 * 3.0 * maxf(to_go, 0.0))

func box_of(r: Racer) -> int: return r.box % pits.boxes.size() if r.box >= 0 else r.slot % pits.boxes.size()

## Someone who gets to the pits another way than by the way in: across the grass, past a barrier, from anywhere. They are stopped at a box like everyone else.
## Nobody is taken in for running a little wide where the lane lies close to the track.
func _late(r: Racer, near: int, delta: float) -> void:
	var s := r.sim; var last := pits.starts[-1]; var close := near < pits.leaves + 84; var far := pits.away(s.pos, near)
	if near > last: var k := pits.near(s.pos, -1, pits.out); far = minf(far, Vector2(pits.out[k].x - s.pos.x, pits.out[k].z - s.pos.z).length())
	var inside := near >= pits.leaves + 40 and near < pits.box_at[-1] + 60 and pits.gap(s.pos) > (0.8 if close else 4.0) and far < (2.4 if close else 8.0); var way := s.forward().dot(pits.heads[near])
	if not inside: r.in_pits = 0.0; return
	r.in_pits += delta
	if near + int(far * 1.6) < last and way > (0.80 if close else 0.10) and r.in_pits > (0.45 if close else 0.12):
		var own := r.slot % pits.boxes.size(); var pick := own; var need := near + int(far * 1.6)
		if pits.starts[own] <= need:      # Past your own box: the next one that is free
			pick = -1
			for k in pits.boxes.size():
				if pits.starts[k] > need and (pick < 0 or _taken(pick, r)): pick = k
		_enter(r, near, pick, delta)
	elif not close and r.in_pits > (4.0 if s.speed() < 2.0 else 1.6) and r.ghost <= 0.0: r.in_pits = 0.0; rescue(r, "cut")      # Against the traffic, or past every box

func _taken(k: int, but: Racer) -> bool: return racers.any(func(o: Racer) -> bool: return o != but and o.pit in [Racer.LANE, Racer.PARKING, Racer.SERVICE] and not o.pit_out and box_of(o) == k)

const PARK := 5.0        ## m/s into the box

static func _flat(p: Vector3) -> Vector2: return Vector2(p.x, p.z)

## One line from where the kart is, down the lane and into its box.
func _way_to_box(r: Racer) -> void:
	var s := r.sim; var box := pits.way_in(box_of(r)); var w := PackedVector2Array(); var stop := pits.near(Vector3(box[0].x, 0, box[0].y)) - 3
	for i in range(maxi(r.pit_i - 4, 0), stop): w.append(_flat(pits.path[i]))
	w.append_array(box); w = _smooth(PitLane.even(w), 12, box.size() - 20); r.way_box = box.size() * PitLane.STEP
	# It begins right where the kart is and points its way, and is on the line after fifteen metres
	var a := _flat(PitLane.axle_of(s.pos, s.basis)); var i0 := 0; for i in mini(w.size() - 160, 90): if w[i].distance_squared_to(a) < w[i0].distance_squared_to(a): i0 = i
	w = w.slice(i0); var f := (w[4] - w[0]).normalized(); var side := Vector2(-f.y, f.x); var e := (a - w[0]).dot(side); var fw := _flat(s.forward()); var lean := clampf(fw.dot(side) / maxf(fw.dot(f), 0.3), -0.5, 0.5); var n := mini(150, w.size() - 20)
	for i in n: var t := float(i) / n; w[i] += side * (e * (1.0 + 2.0 * t) + lean * n * PitLane.STEP * t) * (1.0 - t) * (1.0 - t)
	r.way = PitLane.even(w); r.way_at = maxf((a - w[0]).dot(f), 0.0); r.way_v = maxf(s.speed(), 4.0); s.held = true; _pace(r, 0.0, r.way_box, pits.leaves + 22 - r.pit_i, 0)

## Out of the box, along the second lane and back to the track.
func _way_out(r: Racer) -> void:
	var w := PackedVector2Array([_flat(PitLane.axle_of(r.from_pose.origin, r.from_pose.basis))]); var out := pits.way_out(box_of(r)); w.append_array(out.slice(2)); r.way_box = w.size() * PitLane.STEP
	var e := w[-1]; for i in range(pits.near(Vector3(e.x, 0, e.y), -1, pits.out) + 2, pits.out.size()): w.append(_flat(pits.out[i]))
	r.way = _smooth(PitLane.even(w), 12, 0, 25); r.way_at = 0.0; r.way_v = 0.0; r.sim.held = true; _pace(r, 24.0, 0.0, 0, pits.out.size() - pits.out_joins + 6)

## Rounds off a line that has a point at every STEP, but not its last `keep` and first `hold` points.
static func _smooth(w: PackedVector2Array, wide: int, keep: int, hold := 0) -> PackedVector2Array:
	for turn in 2:
		var sum := PackedVector2Array([Vector2.ZERO]); for p in w: sum.append(sum[-1] + p)
		for i in range(1, w.size() - 1): var k := mini(mini(wide, i - hold), w.size() - 1 - maxi(keep, 0) - i); if k > 0: w[i] = (sum[i + k + 1] - sum[i - k]) / (2 * k + 1)
	return w

## How fast each point of the line can be taken, with room to slow down for what comes. `slow`: metres left at which it is in its box, `free` and `off`: metres at the start and the end without the limit.
func _pace(r: Racer, last: float, slow: float, free: float, off: float) -> void:
	var w := r.way; var n := w.size(); r.way_max.resize(n)
	for i in n:
		var a := (w[mini(i + 8, n - 1)] - w[mini(i, n - 9)]).angle(); var b := (w[maxi(i, 8)] - w[maxi(i - 8, 0)]).angle(); var bend := absf(angle_difference(a, b)) / 0.8; var x := i * PitLane.STEP; var left := (n - i) * PitLane.STEP
		r.way_max[i] = minf(sqrt((14.0 if left < off else 7.0) / maxf(bend, 0.005)), PARK if left < slow else 24.0 if x < free or left < off else PitLane.LIMIT)
	r.way_max[n - 1] = last
	for i in range(n - 2, -1, -1): r.way_max[i] = maxf(minf(r.way_max[i], sqrt(r.way_max[i + 1] * r.way_max[i + 1] + 2.0 * 3.6 * PitLane.STEP)), 0.25)

## The player, or the computer driver, steers again.
const EASE := 0.8        ## Seconds
func _hand_back(r: Racer) -> void:
	var s := r.sim; var p := s.pos; var f := s.forward(); var turned := s.steer; var lie := s.basis; var gear := s.gear; s.held = false; s.reset(Vector3(p.x, track.land(p.x, p.z), p.z), atan2(-f.x, -f.z)); s.steer = turned; s.gear = gear; s.basis = lie; s.pos.y = track.land(p.x, p.z) + KartSim.height() - 0.004; s.vel = s.forward() * r.way_v; s.settle(); s.pos -= s.vel / 60.0; s.axle = r.way_v / KartSim.RADIUS_R; s.wheel_l = r.way_v / KartSim.RADIUS_F; s.wheel_r = s.wheel_l; s.rpm = maxf(s.axle * 60.0 / TAU * s.ratio(), 1800.0)
	r.pit = Racer.TRACK; r.freed = 0.0; r.box = -1; s.limit = 0.0; r.wants_pit = false; r.pit_out = false; r.served = false; if r == me: said.emit("pit_out", {})
	if r.ai: r.ai.offset = r.lat - track.at(track.line, r.s); r.ai.want_offset = 0.0

## Rolls the kart along its line: the rear axle stays on it, the front wheels point where it bends, so nothing slides.
## The engine in the pits: what the wheels ask for, or higher when the gas is on and the clutch slips.
func _rev(r: Racer, delta: float) -> void:
	var up := lerpf(1800.0, KartSim.CLUTCH, clampf(r.feet.x * 0.85, 0.0, 1.0)); r.rev = move_toward(r.rev, up, delta * (26000.0 if up > r.rev else 9000.0)); r.sim.rpm = maxf(r.sim.rpm, r.rev)

func _roll(r: Racer, delta: float) -> void:
	var s := r.sim; r.way_at += r.way_v * delta; var w := r.way; var x := clampf(r.way_at / PitLane.STEP, 0.0, w.size() - 1.001); var i := int(x); var p := w[i].lerp(w[i + 1], x - i)
	var a := w[maxi(i - 3, 0)]; var b := w[mini(i + 4, w.size() - 1)]; var c := w[mini(i + 11, w.size() - 1)]; var d := (b - a).normalized(); var ahead := (c - b).normalized() if c != b else d
	var bend := -d.angle_to(ahead) / (PitLane.STEP * 7.0) if i + 11 < w.size() else s.steer * 0.4; var angle := atan(bend * (KartSim.A + KartSim.B)); s.angle = lerpf(s.angle, angle, minf(delta * 12.0, 1.0)); s.steer = clampf(s.angle / 0.40, -1.0, 1.0)
	var fwd := Vector3(d.x, 0, d.y); var c3 := Vector3(p.x, 0, p.y) + fwd * KartSim.B; var up := track.normal(c3.x, c3.z); fwd = (fwd - up * fwd.dot(up)).normalized(); c3.y = lerpf(s.pos.y + s.vel.y * delta, track.land(c3.x, c3.z) + KartSim.height(), 0.25)
	var was := s.vel; s.basis = Basis(fwd.cross(up), up, -fwd).orthonormalized(); s.pos = c3; s.vel = fwd * r.way_v; var gear := s.gear; var rest := s.shifting - delta; s.settle(); s.shifting = KartSim.SHIFT if s.gear != gear else maxf(rest, 0.0); s.axle = r.way_v / KartSim.RADIUS_R; s.wheel_l = r.way_v / KartSim.RADIUS_F; s.wheel_r = s.wheel_l; s.rpm = maxf(s.axle * 60.0 / TAU * s.ratio(), 1800.0); s.at = track.nearest(c3.x, c3.z, s.at)
	var g := (s.vel - was) / maxf(delta, 0.001) / 9.81; s.g_force = s.g_force.lerp(Vector3(g.dot(s.basis.x), 0.0, g.dot(fwd)), 0.2)

## How fast to go behind a kart that is right ahead in the lane.
func _queue(r: Racer) -> float:
	var v := 99.0; var f := r.sim.forward()
	for o in racers:
		if o == r or o.pit == Racer.TRACK or o.pit == Racer.SERVICE: continue
		var d := o.sim.pos - r.sim.pos; var on := d.dot(f)
		if o.pit == Racer.LANE and r.pit == Racer.LANE and o.pit_out == r.pit_out: on = o.pit_i - r.pit_i      # The lane bends
		elif absf(d.dot(r.sim.basis.x)) > 1.6: continue
		if absf(on) <= 0.3 and o.pit == r.pit and o.pit_from < r.pit_from: v = 0.0      # Two in one place: who came first goes first
		if on > 0.3 and on < 45.0: v = minf(v, sqrt(pow(o.sim.speed(), 2.0) + 2.0 * 4.5 * maxf(on - 4.0, 0.0)) * clampf((on - 1.9) / 1.6, 0.0, 1.0))
	return v

## The same before the way in: no faster than there is room to stop behind the last one who went in.
func _queue_in(r: Racer, to_go: float) -> float:
	var v := 99.0
	for o in racers:
		if o == r or o.pit_out or (o.pit != Racer.LANE and o.pit != Racer.PARKING): continue
		var on := o.pit_i - pits.leaves + to_go
		if on > 0.0 and on < 60.0: v = minf(v, sqrt(pow(o.sim.speed(), 2.0) + 2.0 * 4.5 * maxf(on - 5.0, 0.0)))
	return maxf(v, 3.0)

## Someone is coming along the second lane, so stay in the box a moment.
func _in_the_way(r: Racer) -> bool:
	var i := pits.near(_box_pose(r).origin, -1, pits.out)
	for o in racers:
		if o != r and ((o.pit == Racer.LANE and o.pit_out and o.pit_i > i - 16 and o.pit_i < i + 8) or (o.pit == Racer.LEAVING and box_of(o) < box_of(r))): return true
	return false

## A kart on the track is about to come past the end of the pits. Waits seven seconds at most.
func _busy(r: Racer, ends: int) -> bool:
	if r.pit_i < ends - 32 or r.pit_i > ends - 3 or r.clock > 7.0: return false
	var s_out := pits._s(pits.out[ends])
	for o in racers:
		if o.pit != Racer.TRACK or o.finished: continue
		var back := fposmod(s_out + 6.0 - o.s, track.length); var mine := (ends - r.pit_i) / maxf(r.sim.speed(), 3.0); var v := o.sim.speed()
		if back < 70.0 and v > 6.0 and back / v < mine + 2.2 and back / v > mine - 1.4: r.clock += 1.0 / 60; return true
	return false

func s_drive(r: Racer, i: int, speed: float, delta: float) -> void:
	if r.ai == null and r.pit != Racer.LANE: return
	var d := r.ai
	if d == null: d = AiDriver.new(r.sim, 0.9)     # The lane is narrow: it steers itself, you only brake or go
	var way := pits.out if r.pit_out else pits.path; var steer_to := way[mini(i + 3 + int(r.sim.speed() * 0.22), way.size() - 1)]; d.steer_to(steer_to, delta)
	if r.ai: d.speed_to(speed if r.sim.puncture[0] + r.sim.puncture[1] == 0.0 and r.sim.steering < 0.7 else minf(speed, LIMP), delta)
	elif r.pit == Racer.LANE:
		if r.sim.speed() > speed + 0.5: r.sim.brake = clampf((r.sim.speed() - speed) * 0.25, 0.0, 0.8); r.sim.throttle = 0.0
		else: r.sim.throttle = 0.6; r.sim.brake = 0.0

func _box_pose(r: Racer) -> Transform3D:
	var b := pits.boxes[box_of(r)]; return Transform3D(b.basis, b.origin + Vector3(0, KartSim.height(), 0))

## What the box does, decided when the kart stands in it: only what the kart needs. Tyres stay on unless they burst, are wrong for the weather or won't last to the end.
## The one stop of a long race always brings a new set and fuel, because that is what it is for.
const LIFT := 0.5        ## Seconds up, and down again
const WHEEL := 1.3       ## For one wheel, when nobody hits the green
const SWEEP := 1.0       ## The marker's way along the bar
const GREEN_HALF := 0.115      ## Half the green, as a part of the bar
const FIRST := 0.64      ## The first green is never earlier than this: it only shows when the lift is up, and you have to see it first
const ON := 0.16         ## The last bit of a wheel: the new one goes on
const PARTS := ["steering", "bent_axle", "engine", "bumper", "frame", "tail", "pod_l", "pod_r"]
func _plan(r: Racer) -> void:
	var s := r.sim; r.jobs = []; r.fresh = []; r.broken = []; r.why = ""; r.steps = [{what = "up", which = "", long = LIFT}]; r.saved = 0.0
	if r.next_wets != s.wets: r.why = "wet" if r.next_wets else "dry"
	elif long and r.stops == 0: r.why = "stop"
	elif not tyres_last(r): r.why = "worn"
	for i in 4:
		if r.why: r.fresh.append(i)
		elif s.puncture[i] > 0.5 or s.cut[i] or s.strain[i] > KartSim.WARN: r.fresh.append(i)
	if r.fresh: r.jobs.append("tyres")
	for i in r.fresh: r.steps.append({what = "wheel", which = i, long = WHEEL if r.who != Racer.COMPUTER else WHEEL - randf_range(0.1, 0.6), green = lerpf(0.50 if i != r.fresh[0] else FIRST, 0.76, fposmod(sin(r.pit_from * 0.37 + i * 4.1) * 437.5, 1.0)), hit = 0})
	if r.fresh and not r.why: r.why = "burst"
	var hurt := s.bumper + (s.pod_l + s.pod_r + s.tail) * 0.5 + s.steering + s.bent_axle + s.frame + s.engine
	if hurt > 0.15:
		r.jobs.append("repairs"); var long_ := 1.5 + hurt * 1.6; var all := 0.0
		for p: String in PARTS: if s.get(p) > 0.08: r.broken.append(p)
		r.broken.sort_custom(func(a: String, b: String) -> bool: return s.get(a) > s.get(b))
		for p in r.broken: all += s.get(p)
		for p in r.broken: r.steps.append({what = "repair", which = p, long = long_ * s.get(p) / all})
		if r.broken.is_empty(): r.steps.append({what = "repair", which = "", long = long_})
	var need := _tank(r) - s.fuel
	if long and (need > 0.1 or r.stops == 0): r.jobs.append("fuel"); r.steps.append({what = "fuel", which = "", long = clampf(0.5 + need * 0.35, 0.5, 2.5), from = s.fuel, to = _tank(r)})
	r.steps.append({what = "down", which = "", long = LIFT}); r.service = 0.0; for q in r.steps: r.service += q.long

## The fuel it leaves with: to the end, and a bit for whoever is heavy on the gas.
func _tank(r: Racer) -> float: return minf(maxf(r.sim.fuel, laps_left(r) * litres() * 1.2), KartSim.CAPACITY)

## Seconds since the last step of the race. A picture is hardly ever drawn right at one.
static func since() -> float: return Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second

## The marker crosses the bar once for each new wheel. A tap in the green and the wheel goes on at once: 1. Beside it: 2, and it takes its time. 0 when there is nothing to hit.
func tap() -> int:
	if me == null or me.pit != Racer.SERVICE: return 0
	var now := me.step_now(since()); if now.x >= me.steps.size(): return 0      # Where the marker was in the picture you saw
	var q := me.steps[int(now.x)]; if q.what != "wheel" or q.hit != 0 or now.y < 0.12 or now.y > SWEEP: return 0
	q.at = now.y / SWEEP; q.hit = 1 if absf(q.at - q.green) < GREEN_HALF else 2
	if q.hit == 1: var less: float = q.long - now.y - ON; q.long -= less; me.service -= less; me.saved += less
	return q.hit

# --- the computer drivers' heads

func _think(r: Racer, delta: float) -> void:
	var a := r.ai; var s := r.sim; var v := s.speed()
	var every := 6 if r.short and r != me else 3      # Far from everybody it makes up its mind ten times a second, near you twenty
	if phase == GREEN and not r.finished and _frame % every == r.slot % every:
		var best: Racer = null; var gap := 99.0; a.top = 99.0; a.even = false; var left := 9.0; var right := -9.0; var hunter: Racer = null; var back := 11.0; var edge_l := track.at(track.half_l, r.s) - 0.75; var edge_r := -track.at(track.half_r, r.s) + 0.75
		var aside := 1.45 if not gears else 1.80
		var mood := temper.think(r, delta * every); var foe: Racer = temper.mind(r).at if temper._minds.has(r) else null
		var s0 := r.s; var round_ := track.length
		for o in racers if guide.gone() else racers + ([guide.car] as Array[Racer]):
			var d := o.s - s0; if d > round_ * 0.5: d -= round_
			elif d < -round_ * 0.5: d += round_
			if d < -11.0 or d > 60.0 or o == r or o.ghost > 0.0 or o.pit != Racer.TRACK: continue
			if d < -1.8 and -d < back and o != guide.car: back = -d; hunter = o
			var x := o.lat - r.lat
			if absf(d) < 2.7:   # Side by side: leave each other room
				if x > 0.0: left = minf(left, o.lat - (mood.room if o == foe else aside))
				else: right = maxf(right, o.lat + (mood.room if o == foe else aside))
			elif d > 0.0 and d < 9.0 + v * 0.4 + maxf(v - o.sim.speed(), 0.0) * 0.9 and d < gap and absf(x) < 1.7: gap = d; best = o
		var angry := foe != null; var last := laps - r.lap < 1; var line := track.at(track.line, r.s + 4.0); var want := 0.0
		a.swerve = false; var tick := delta * every; r.rest = maxf(r.rest - tick, 0.0); r.side_for += tick
		if best != r.after: r.after = best; r.itch = 0.0; r.side = 0.0
		if best:
			r.itch += tick if gap < 10.0 else 0.0
			var close := v - best.sim.speed(); var slow := best.spun or best.sim.speed() < 7.0 or best == guide.car; var person := best.who != Racer.COMPUTER; var room := (0.7 if person and best != foe else 0.0) + (1.0 if gears else 0.0)      # You brake when you like, so they keep a little more off your bumper
			a.swerve = slow
			# Who has the nerve goes for it at once. Others sit there for a while first, and look for a better place
			var brave := slow or (angry and best == foe) or (r.rest <= 0.0 and (r.itch > lerpf(5.0, 0.4, a.nerve) * (0.3 if last else 1.0) or close > 1.6)); var bend := track.at(track.curve, r.s + 18.0); var go := 0.0
			if brave and (close > (-0.9 - 0.5 * a.nerve if last or best == foe else -0.6) or gap < 5.0):      # Round the side with more room, the inside of the next corner if there is one. And then it sticks to that side
				var room_l := edge_l - best.lat; var room_r := best.lat - edge_r; var mine := room_l if r.side > 0.0 else room_r
				if r.side == 0.0 or mine < 1.35 or r.side_for > 2.5 and absf(bend) > 0.03: var was := r.side; r.side = 1.0 if room_l + bend * 25.0 > room_r else -1.0; if was != r.side: r.side_for = 0.0
				if maxf(room_l, room_r) > 1.35: go = r.side; want = best.lat + 1.5 * r.side - line
			if go == 0.0 and gap > 4.0 and v > 14.0 and absf(track.at(track.curve, r.s + 10.0)) < 0.012: want = clampf(best.lat, edge_r, edge_l) - line     # Sit in the hole it makes in the air
			if go != 0.0 and gap < 9.0 and bend * go > 0.03: mood.brave += 0.012 * a.nerve      # Down the inside on the brakes
			if r.itch > 9.0 + 5.0 * a.nerve and not slow and best != foe: r.itch = 0.0; r.rest = randf_range(3.0, 7.0) * (1.4 - a.nerve); r.side = 0.0      # It does not work here. Get some air, and come again
			var off := room + (1.1 * (1.0 - a.nerve) if not brave else 0.0) + (3.5 if r.rest > 0.0 and not last else 0.0)      # How much air it leaves
			if absf(best.lat - r.lat) < 1.38 and gap < 2.6 + off + maxf(close, 0.0) * (0.9 + room * 0.5 + maxf(close - 8.0, 0.0) * 0.045) * (1.0 + 0.8 * weather.line): a.top = best.sim.speed() + maxf((gap - 2.2 - off) * 0.8, -2.0 if gap > 3.0 + room else -9.0) + (mood.top if best == foe else 0.0)
		# Someone right behind: cover the inside of the next corner, once, and then hold that line. And sweat a bit
		r.cover_for = maxf(r.cover_for - delta * every, 0.0)
		if hunter:
			if back < 6.0: r.pressed += delta * every
			if best == null and r.cover_for <= 0.0 and v > 12.0 and hunter.sim.speed() > v - 0.8 and absf(track.at(track.curve, r.s)) < 0.02:
				for look: float in [22.0, 34.0, 46.0]:
					var bend := track.at(track.curve, r.s + look)
					if absf(bend) > 0.035:
						r.cover_for = 2.6 + look / v; r.cover = signf(bend) * (0.5 + 1.5 * r.guard) if r.guard > 0.35 or hunter == foe or last else 0.0; break
		else: r.pressed = maxf(r.pressed - delta * every * 0.5, 0.0)
		if r.cover_for > 0.0 and best == null and absf(track.at(track.curve, r.s + 6.0)) < 0.05: want = r.cover
		if not is_nan(mood.side): want = mood.side; r.cover_for = 0.0
		if guide.on: want = want if best and best.sim.speed() < 5.0 else 0.0; r.cover_for = 0.0; r.pressed = 0.0; a.top = minf(guide.cap(r), 99.0); a.even = guide._on(r.s, guide.car.s) > 50.0      # In line behind the safety kart, and straight to it
		a.left = maxf(left, edge_r) if left < 9.0 else 99.0; a.right = minf(right, edge_l) if right > -9.0 else -99.0      # Pushed to the edge it stays on the road
		var target := clampf(line + want, maxf(edge_r, right), minf(edge_l, left)) if maxf(edge_r, right) < minf(edge_l, left) else r.lat
		a.want_offset = move_toward(a.want_offset, target - line, delta * every * (6.0 if left < 9.0 or right > -9.0 else 3.6))      # Nobody changes their mind faster than a kart can go
		# Now and then somebody gets a corner wrong, sooner with someone on their bumper
		r.fumbles_in -= tick * (1.7 if r.pressed > 2.0 else 1.0); var turn := track.at(track.curve, r.s + 14.0)
		if absf(turn) > 0.035 and not guide.on and time > 6.0:
			if r.pressed > 5.0 + 11.0 * r.calm: r.pressed = 0.0; a.fumble(AiDriver.LATE, 0.45, -signf(turn)); if hunter == me and randf() < 0.4: said.emit("cracked", {name = r.name})
			elif r.fumbles_in <= 0.0: r.fumbles_in = _calm_for(r) * randf_range(0.6, 1.4); a.fumble(randi_range(1, 4), randf() * lerpf(1.0, 0.4, a.steady), -signf(turn))
		var flat := s.puncture[0] + s.puncture[1] + s.puncture[2] + s.puncture[3] > 0.0
		a.skill = skill_of(r) + _script(r) + mood.brave + (0.006 if last else 0.0) - 0.10 * maxf(s.steering, s.bent_axle) - (0.17 if flat else 0.0) - 0.12 * smoothstep(KartSim.HOT, 105.0, s.hottest())      # Hot tyres only cool when you ease off
		if s.puncture[0] + s.puncture[1] > 0.0 or s.steering > 0.7: a.top = minf(a.top, LIMP)
		var tired := maxf(s.wear[2], s.wear[3])
		if not r.wants_pit: r.for_sky = false
		elif r.for_sky and fposmod(pits.from - r.s, track.length) > pits.leaves + 40.0 and _sky_gain(r) < 6.0: r.wants_pit = false; r.for_sky = false      # The weather turned again on the way: stay out
		if r.wants_pit == false and laps - r.lap >= 1 and ((long and r.stops == 0 and (tired > 0.40 + 0.25 * a.nerve or s.fuel < 1.4 * litres() or r.lap >= laps - 1 or (racers.size() > pits.boxes.size() and r.lap >= 1 + int(fposmod(r.slot * 0.618, 1.0) * (laps - 1))))) or maxf(maxf(s.steering, s.bent_axle), maxf(s.engine, s.bumper * 0.75)) > 0.34 + 0.16 * r.calm or flat or s.cut.has(true)): r.wants_pit = true
		if guide.on and long and r.stops == 0 and laps - r.lap >= 1 and tired > 0.25 and r.slot % 2 == 0: r.wants_pit = true      # A stop costs less while the others go slowly
		if not r.wants_pit and not weather.dry() and laps - r.lap >= 1 and _sky_stop(r, a.nerve): r.wants_pit = true; r.for_sky = true
	if not r.short: a.drive(delta)
	elif _odd(r): a.drive(delta * 2.0)      # Far away, thirty times a second is plenty

func _odd(r: Racer) -> bool: return (_frame + r.slot) & 1 == 1

func _tow(r: Racer) -> void:
	if r != me and _frame % 4 != r.slot % 4: return
	var best := 0.0
	if r.sim.speed() > 12.0:
		for o in racers:
			if o == r or o.pit != Racer.TRACK: continue
			var d := o.sim.pos - r.sim.pos; if absf(d.x) > 20.0 or absf(d.z) > 20.0: continue
			var f := r.sim.forward(); var ahead := d.dot(f)
			if ahead > 1.0 and ahead < 20.0: best = maxf(best, clampf(1.5 - absf(d.dot(r.sim.basis.x)) * 0.9, 0.0, 1.0) * clampf((21.0 - ahead) / 13.0, 0.0, 1.0))
	r.sim.tow = lerpf(r.sim.tow, best, 0.08 if r == me else 0.284)

# --- hitting things

func _walls(r: Racer) -> void:
	if r.pit == Racer.TRACK: bounce(r.sim, r)

## Keeps a kart out of the walls. Without `r` it's only a guess of where one goes, and nothing breaks or makes a sound.
func bounce(s: KartSim, r: Racer = null) -> void:
	var list: Variant = _grid.get(Vector2i(floori(s.pos.x / 6.0), floori(s.pos.z / 6.0)))
	if list == null: return
	for w: Array in list:
		for c: float in CIRCLES:
			var p := s.pos + s.basis.z * c; var q := Vector2(p.x, p.z); var on := Geometry2D.get_closest_point_to_segment(q, w[0], w[1]); var d := q - on; var l := d.length(); var reach: float = RADIUS + w[3]
			if l >= reach or l < 0.0001 or s.pos.y - track.land(s.pos.x, s.pos.z) > 1.1: continue
			if r: r.whole_for = maxf(r.whole_for, 2.0)
			var n := Vector3(d.x / l, 0, d.y / l); var arm := (s.basis.z * c - n * RADIUS); arm.y = -0.02; var v := s.vel + s.spin.cross(arm); var into := -v.dot(n); s.pos += n * (reach - l) * (0.5 if w[2] == 0 else 0.9)
			if into <= 0.0: continue
			var soft: Array = SOFT[w[2]]; var rn := arm.cross(n); var m := 1.0 / (1.0 / s.mass() + rn.y * rn.y / 19.0); var j: float = into * (1.0 + soft[0]) * m; var slip := v + n * into; slip.y = 0.0; var f := Vector3.ZERO
			if slip.length() > 0.1: f = -slip.normalized() * minf(j * soft[1], slip.length() * m * 0.5)
			s.vel += (n * j + f) / s.mass(); s.spin.y += arm.cross(n * j + f).y / 19.0; s.spin.x *= 0.7; s.spin.z *= 0.7
			if r and into > 1.0:
				hit.emit(p - n * RADIUS, into, w[2], r == me)
				if damage: var side := s.basis.inverse() * -n; s.hurt(side, into * [0.75, 0.75, 1.0, 0.7][w[2]] * (1.0 if r == me else 0.6))

## A kart that is hit hard enough has something bent or cracked afterwards. The computer drivers do not shrug that off either: they limp, smoke and come in.
func _breaks(r: Racer, by: Racer, hard: float) -> void:
	if r.who != Racer.COMPUTER or hard < 3.4: return
	var s := r.sim; var much := (hard - 2.6) * 0.13; var side := absf((by.sim.pos - r.sim.pos).normalized().dot(s.basis.x)) > 0.6; r.broke_by = by
	if side: s.steering = minf(s.steering + much, 0.9)
	elif randf() < 0.5: s.bent_axle = minf(s.bent_axle + much, 0.9)
	else: s.engine = minf(s.engine + much, 0.85)

## Now and then a kart breaks all by itself, never in the first or the last lap.
func _bad_luck(r: Racer) -> void:
	if r.fails_at <= 0.0 or r.done < r.fails_at: return
	r.fails_at = 0.0
	if guide.car and safety_from == 0.0 and randf() < 0.6: r.dead_for = 9.0; return      # The engine dies, it rolls out and stands there: a job for the safety kart
	if randf() < 0.5: r.sim.engine = maxf(r.sim.engine, 0.62)
	else: var i := randi_range(2, 3); r.sim.blow(i)

func _dead(r: Racer, delta: float) -> void:
	var s := r.sim; s.throttle = 0.0; r.wants_pit = false; r.stuck = 0.0
	if s.speed() > 1.0: s.brake = 0.05; return
	s.brake = 0.6; r.dead_for -= delta
	if r.dead_for <= 0.0: r.dead_for = 0.0; s.engine = maxf(s.engine, 0.62); rescue(r)      # The marshals push it on its way, and it limps to the pits

func _came_in(r: Racer) -> void:
	r.came_hot = r.sim.hot(); r.next_wets = r.sim.wets != (_sky_gain(r) > 0.0)
	if r == me: _plan(r); said.emit("pit_in", {})
	else: _tell_pits(r)

## Why a computer driver comes in, for whoever races them.
func _tell_pits(r: Racer) -> void:
	if me == null or me.finished or r.who == Racer.REMOTE: return
	var s := r.sim; var why := "tyre" if s.puncture[0] + s.puncture[1] + s.puncture[2] + s.puncture[3] > 0.0 else ("engine" if s.engine > 0.3 else ("steering" if s.steering > 0.3 else ("axle" if s.bent_axle > 0.3 else ("bumper" if s.bumper > 0.5 else ("stop" if long and r.stops == 0 else "swap")))))
	if why in ["stop", "swap"] and absf(r.done - me.done) > 90.0: return
	said.emit("rival_pits", {name = r.name, why = why, mine = r.broke_by == me and why not in ["stop", "swap", "tyre"]})

var _row: Array[Racer] = []
func _contacts() -> void:
	var xs := PackedFloat32Array(); var zs := PackedFloat32Array(); var n_ := racers.size()
	# From west to east, so that each kart only looks at the few next to it. They hardly change places from one step to the next, so putting them in order costs little
	if _row.size() != n_: _row = racers.duplicate()
	for i in n_:
		var r := _row[i]; var x := r.sim.pos.x; var k := i; xs.append(x); zs.append(r.sim.pos.z)
		while k > 0 and xs[k - 1] > x: xs[k] = xs[k - 1]; zs[k] = zs[k - 1]; _row[k] = _row[k - 1]; k -= 1
		if k < i: xs[k] = x; zs[k] = r.sim.pos.z; _row[k] = r
	for i in n_:
		var a := _row[i]; var ax := xs[i]; var az := zs[i]
		if a.pit != Racer.TRACK or a.ghost > 0.0: continue
		for k in range(i + 1, n_):
			if xs[k] - ax > 2.6: break
			if absf(zs[k] - az) > 2.6: continue
			var b := _row[k]
			if b.pit == Racer.TRACK and b.ghost <= 0.0: _meet(a, b)
	for r in racers: if guide.touches(r): _meet(r, guide.car)

## Is this one of the few karts that my own could touch in the next moment?
func near(r: Racer) -> bool:
	if me == null or phase != GREEN or r.pit != Racer.TRACK or r.finished or r.sim.pos.distance_squared_to(me.sim.pos) > 100.0: return false
	var closer := 0; var d := r.sim.pos.distance_squared_to(me.sim.pos)
	for o in racers: if o != me and o != r and o.who == Racer.REMOTE and o.sim.pos.distance_squared_to(me.sim.pos) < d: closer += 1
	return closer < 3

## A kart from above, as you see it: the nose, the front wheels, the pods, the rear wheels and the bumper. x is to the right and y to the back, all the way round. Two karts touch where these touch, so there's never air between them when they do.
const OUTLINE := [Vector2(-0.34, -1.0), Vector2(0.34, -1.0), Vector2(0.52, -0.88), Vector2(0.60, -0.40), Vector2(0.69, 0.25), Vector2(0.69, 0.62), Vector2(0.60, 0.716), Vector2(-0.60, 0.716), Vector2(-0.69, 0.62), Vector2(-0.69, 0.25), Vector2(-0.60, -0.40), Vector2(-0.52, -0.88)]
static var _faces: Array[Vector3] = []      # Of the outline: which way each side faces, and how far out it is

## How deep two karts are in each other, which way from the first to the second, and where they touch. Empty if they don't.
## `back` is where the back of a kart points.
static func overlap(at_a: Vector3, back_a: Vector3, at_b: Vector3, back_b: Vector3) -> Array:
	if _faces.is_empty(): for i in OUTLINE.size(): var e: Vector2 = OUTLINE[(i + 1) % OUTLINE.size()] - OUTLINE[i]; var o := Vector2(e.y, -e.x).normalized(); _faces.append(Vector3(o.x, o.y, o.dot(OUTLINE[i])))
	var za := Vector2(back_a.x, back_a.z).normalized(); var zb := Vector2(back_b.x, back_b.z).normalized(); var gap := Vector2(at_b.x - at_a.x, at_b.z - at_a.z)
	# Seen from the one, where the other is and how it's turned, and the other way round. Between two such shapes there's always air along a side of one of them, if there's any at all
	var least := INF; var n := Vector2.ZERO
	for k in 2:
		var z := za if k == 0 else zb; var z2 := zb if k == 0 else za; var g := gap if k == 0 else -gap; var x := Vector2(z.y, -z.x); var x2 := Vector2(z2.y, -z2.x)
		g = Vector2(g.dot(x), g.dot(z)); var px := Vector2(x2.dot(x), x2.dot(z)); var pz := Vector2(z2.dot(x), z2.dot(z))
		for f in _faces:
			var o := Vector2(f.x, f.y); var far := f.z - g.dot(o)
			if far > least + 1.2: continue      # It can't be the shallowest
			var ox := px.dot(o); var oz := pz.dot(o); var low := INF
			for q: Vector2 in OUTLINE: low = minf(low, q.x * ox + q.y * oz)
			if far - low <= 0.0: return []
			if far - low < least: least = far - low; n = (x * f.x + z * f.y) * (1.0 if k == 0 else -1.0)
	# The stretch where both are: between the corners that are about as far in
	var t := n.orthogonal(); var from := -INF; var till := INF; var depth := 0.0
	for k in 2:
		var z := za if k == 0 else zb; var x := Vector2(z.y, -z.x); var s := 1.0 if k == 0 else -1.0; var g := Vector2.ZERO if k == 0 else gap; var nx := x.dot(n) * s; var nz := z.dot(n) * s; var top := -INF
		for q: Vector2 in OUTLINE: top = maxf(top, q.x * nx + q.y * nz)
		var a := INF; var b := -INF
		for q: Vector2 in OUTLINE: if q.x * nx + q.y * nz > top - least - 0.04: var u := (g + x * q.x + z * q.y).dot(t); a = minf(a, u); b = maxf(b, u)
		from = maxf(from, a); till = minf(till, b); depth += (top * s + g.dot(n)) * 0.5
	var c := n * depth + t * (from + till) * 0.5
	return [least, Vector3(n.x, 0, n.y), Vector3(at_a.x + c.x, (at_a.y + at_b.y) * 0.5, at_a.z + c.y)]

## Two karts, and whether they touch. `b` can be the safety kart, which is heavier and gives way to nobody.
func _meet(a: Racer, b: Racer) -> void:
	var gap := b.sim.pos - a.sim.pos
	if gap.length_squared() > 4.6: return
	var in_ := overlap(a.sim.pos, a.sim.basis.z, b.sim.pos, b.sim.basis.z); if in_.is_empty(): return
	var deep: float = in_[0]; var n: Vector3 = in_[1]; var at: Vector3 = in_[2]
	a.whole_for = maxf(a.whole_for, 0.5); b.whole_for = maxf(b.whole_for, 0.5)
	var fa := a.who == Racer.REMOTE; var fb := b.who == Racer.REMOTE; var car := b == guide.car; var heavy := Safety.HEAVY if car else 1.0; var share := 1.0 if car else 0.5
	if not fa: a.sim.pos -= n * deep * share
	if not fb and not car: b.sim.pos += n * deep * share
	var ra := at - a.sim.pos; var rb := at - b.sim.pos; ra.y = 0.0; rb.y = 0.0; var v := (b.sim.vel + b.sim.spin.cross(rb)) - (a.sim.vel + a.sim.spin.cross(ra)); var into := -v.dot(n)
	if into <= 0.0: return
	var na := ra.cross(n); var nb := rb.cross(n); var m := 1.0 / (1.0 / a.sim.mass() + 1.0 / (b.sim.mass() * heavy) + (na.y * na.y + nb.y * nb.y / heavy) / 26.0); var j := n * into * lerpf(1.18, 1.40, clampf((into - 2.0) / 4.0, 0.0, 1.0)) * m;      # A hard hit bounces off more than a push, so you see them come apart
	var slip := v + n * into; slip.y = 0.0
	if slip.length() > 0.1: j -= slip.normalized() * minf(into * m * 0.18, slip.length() * m * 0.3)
	if car: guide.struck(a, into, n)
	if not fa: a.sim.vel -= j / a.sim.mass(); a.sim.spin.y -= ra.cross(j).y / 26.0
	if not fb: b.sim.vel += j / (b.sim.mass() * heavy); b.sim.spin.y += rb.cross(j).y / (26.0 * heavy)
	if fa != fb and not car and touched.is_valid(): var counts: float = touched.call(b if fa else a, a if fa else b, -j if fa else j, at, n * deep * (-share if fa else share)); into *= counts; j *= counts
	if a == me or b == me: _contacts_felt += j.length() / me.sim.mass()
	if into > 0.7:
		hit.emit(at, into, 4, a == me or b == me)
		if damage:
			if not fa: a.sim.hurt(a.sim.basis.inverse() * n, into * 0.62)
			else: a.sim.dent(a.sim.basis.inverse() * n, into * 0.62)
			if car: pass      # It always gets home
			elif not fb: b.sim.hurt(b.sim.basis.inverse() * -n, into * 0.62)
			else: b.sim.dent(b.sim.basis.inverse() * -n, into * 0.62)
	# Who ran into whom: the one behind who came in faster
	if into > 2.0 and phase == GREEN and not car:
		var behind := a if a.done < b.done else b; var front := b if behind == a else a
		if behind.sim.speed() > front.sim.speed(): front.hit_by = behind; front.fresh_hit = 1.8
		if front == me: said.emit("bumped", {})
		if behind.sim.speed() > front.sim.speed(): temper.struck(behind, front, into); if damage: _breaks(front, behind, into)
