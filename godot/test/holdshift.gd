extends SceneTree
## godot --headless -s test/holdshift.gd: wherever something else decides how fast you go, does the driver's hand still pull the lever for every gear? Through the pits and out again, with gears that change by themselves and with your own, in the line behind the safety kart, and after the finish.
## A pull belongs to a gear when it comes at most half a second after it. Also: no gear goes in and out again within half a second in the pits. ROWS=1 prints every change.
const LATE := 0.5
var bad := 0
var t: Track
var w: World
var due: Array = []      ## Gears that still wait for the hand: when, which way
var lags: Array = []
var left := 0            ## Gears without a pull
var idle := 0            ## Pulls without a gear
var flips := 0
var _gear := 0
var _clicks := 0
var _way := 0
var _last := -9.0
func race_(n: int, laps: int) -> Race:
	seed(5); var r := Race.new(); root.add_child(r); r.setup(t, w); r.gears = true; r.laps = laps; r.safety = true; r.damage = false
	for i in n: r.add(Racer.COMPUTER, Race.NAMES[i], i + 3, i, i)
	r.me = r.racers[1]; r.line_up(); r.go()
	while r.phase != Race.GREEN: r.step(1.0 / 60)
	return r
func begin(k: Racer) -> void: due = []; lags = []; left = 0; idle = 0; flips = 0; _gear = k.sim.gear; _clicks = k.view.clicks; _last = -9.0
func look(k: Racer, now: float) -> void:
	var v := k.view; v.update(k.sim, 1.0 / 60)
	if k.sim.gear != _gear:
		var way := signi(k.sim.gear - _gear); flips += int(way != _way and now - _last < LATE); for i in absi(k.sim.gear - _gear): due.append(now)
		if OS.get_environment("ROWS"): print("  %6.2f s  gear %d  %4.1f km/h  %5.0f revs  pit %d  reach %.2f" % [now, k.sim.gear, k.sim.speed() * 3.6, k.sim.rpm, k.pit, v.reach])
		_gear = k.sim.gear; _way = way; _last = now
	if v.clicks != _clicks: _clicks = v.clicks; if due: lags.append(now - float(due.pop_front())) 
	else: idle += 1
	while due and now - float(due[0]) > LATE: due.pop_front(); left += 1
func judge(what: String, steady := false) -> void:
	lags.sort(); var ok := left == 0 and idle == 0 and not lags.is_empty() and not (steady and flips > 0); bad += int(not ok)
	print("%s  %s: %d gears with a pull, %d without, %d pulls for nothing, %d in and out again, at most %.0f ms after the gear" % ["ok  " if ok else "FAIL", what, lags.size(), left, idle, flips, lags[-1] * 1000.0 if lags else 0.0])
func _init() -> void: _go.call_deferred()
func _go() -> void:
	t = Track.new(OS.get_environment("TRACK")); w = World.new(); root.add_child(w); w.track = t
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	w._lights(it); _pits(false); _pits(true); _line(); _after()
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
func _pits(own: bool) -> void:
	var r := race_(3, 9); var k := r.me; var P := r.pits; var at := P.from - 40.0; k.sim.reset(t.place(at, t.at(t.line, at)), t.heading(at)); k.sim.vel = k.sim.forward() * 17.0; k.sim.axle = 17.0 / KartSim.RADIUS_R; k.sim.settle(); k.s = fposmod(at, t.length); k.wants_pit = true; var been := 0
	for i in 20: k.view.update(k.sim, 1.0 / 60)
	begin(k); var out := 0.0
	for f in 60 * 70:
		r.step(1.0 / 60); k.sim.by_itself = not own or k.pit == Racer.TRACK; look(k, f / 60.0)
		if k.pit != Racer.TRACK: been = 1
		elif been == 1: out += 1.0 / 60; if out > 6.0: break
	judge("through the pits and out again" + (", own gears" if own else ""), true); r.queue_free()
func _line() -> void:
	var r := race_(4, 9); var me := r.me
	while r.time < 26.0 or r.order[0].lap < 1: r.step(1.0 / 60)
	r.guide.call_out(); r.judge = false; me.view.update(me.sim, 1.0 / 60); begin(me)
	for f in 60 * 45: r.step(1.0 / 60); look(me, f / 60.0)
	judge("behind the safety kart"); r.queue_free()
func _after() -> void:
	var r := race_(2, 1); var k := r.me
	for f in 60 * 100: r.step(1.0 / 60); if k.finished: break
	for i in 30: k.view.update(k.sim, 1.0 / 60)
	begin(k); for f in 60 * 25: r.step(1.0 / 60); look(k, f / 60.0)
	judge("after the finish"); r.queue_free()
