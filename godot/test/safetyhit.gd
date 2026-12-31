extends SceneTree
## godot --headless -s test/safetyhit.gd -- [ram|stand|top|field] [races] [first]: the safety kart is solid. Runs into it on purpose, stands in its way, stands where it comes out, and lets computer karts race with it. TRACK, GEARS=1, KARTS and SKY=2 for rain change the race. Prints FAIL for what isn't as it should be.
const DT := 1.0 / 60
var r: Race
var bad := 0
var hits := []
func check(ok: bool, what: String) -> void: print("  ", "ok    " if ok else "FAIL  ", what); bad += int(not ok)
func _init() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	r = Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); r.gears = OS.get_environment("GEARS") == "1"
	r.hit.connect(func(p: Vector3, h: float, k: int, _m: bool) -> void: if k == 4 and not r.guide.gone() and p.distance_to(r.guide.car.sim.pos) < 1.12: hits.append([h, r.time - r.safety_in if r.safety_in > 0.0 else -99.0]))
	for n: String in (["ram", "stand", "top", "field"] if o.is_empty() else [o[0]]): print(n.to_upper()); call(n)
	print("DONE ", "with %d FAIL" % bad if bad else "ok"); quit()

func begin(n: int, s: int, karts := maxi(int(OS.get_environment("KARTS")), 8)) -> void:
	seed(s); r.clear(); hits.clear(); r.laps = 5; r.level = 2 + n % 3; r.me = null; r.safety = true
	for i in karts: r.add(Racer.COMPUTER, Race.NAMES[i], i + 3, i, i)
	r.me = r.racers[3]; r.sky = int(OS.get_environment("SKY")); r.seed_ = s; r.line_up(); r.go()
func until(stop: Callable, secs := 120.0) -> void:
	for f in int(secs * 60):
		if stop.call(): return
		r.step(DT)
func out(s := 3) -> void: begin(0, s); until(func() -> bool: return r.order[0].lap >= 1 and r.time > 30.0); if r.safety_from == 0.0: r.guide.call_out()
func put(q: Racer, s: float, lat: float, v: float) -> void:
	q.sim.reset(r.track.place(s, lat), r.track.heading(s)); q.sim.vel = q.sim.forward() * v; q.sim.axle = v / KartSim.RADIUS_R; q.sim.settle(); q.s = fposmod(s, r.track.length); q.lat = lat; q.sim.limit = 0.0; q.ghost = 0.0; q.pit = Racer.TRACK; q.sim.held = false
## Drives straight at it, `fast` m/s faster.
func ram(q := 0) -> void:
	for fast: float in [1.0, 5.0, 12.0]:
		out(); until(func() -> bool: return r.guide.on and not r.guide.car.sim.held and r.guide.car.sim.speed() > 8.0); var c := r.guide.car; var me := r.me; me.ai = null; me.who = Racer.ME; var was := me.penalty; hits.clear()
		var v := c.sim.speed(); var way := c.sim.forward(); var from := minf(2.4 + fast, 5.0); put(me, c.s - from, c.lat, v + fast); me.sim.vel = way * (v + fast); me.sim.pos = c.sim.pos - way * from; me.sim.basis = c.sim.basis; me.fresh_hit = 0.0; var near := 9.0; var ahead := -9.0; var off := 0.0; var kick := 0.0; var stuck := 0.0
		for f in 60 * 6:
			var v0 := c.sim.vel; if f < 90: AiDriver.new(me.sim).steer_to(c.sim.pos + c.sim.forward() * 0.5, DT); me.sim.throttle = 1.0; me.sim.brake = 0.0; me.sim.vel = me.sim.vel.normalized() * maxf(me.sim.speed(), c.sim.speed() + (fast if hits.is_empty() else 0.0))
			else: me.sim.throttle = 0.0; me.sim.brake = 0.5
			r.step(DT); var d := me.sim.pos - c.sim.pos; near = minf(near, d.length()); if absf(d.dot(c.sim.basis.x)) < 0.8: ahead = maxf(ahead, d.dot(c.sim.forward()))
			off = maxf(off, absf(c.lat - r.track.at(r.track.line, c.s) - c.ai.offset)); kick = maxf(kick, (c.sim.vel - v0).length()); stuck = maxf(stuck, c.stuck)
		print("  %4.1f m/s faster: hits %s" % [fast, hits.slice(0, 4).map(func(h: Array) -> float: return snappedf(h[0], 0.1))]); check(near < 2.3 and near > 1.0 and ahead < 0.0, "touched it, never got through: %.2f m at the nearest" % near)
		check(me.penalty - was == (5 if hits.any(func(h: Array) -> bool: return h[0] >= Safety.FAULT) else 0), "+%d seconds" % (me.penalty - was)); check(off < 2.0 and stuck < 1.0 and c.sim.speed() > 5.0, "it goes on: kicked by %.1f m/s, %.1f m off its way" % [kick, off])

## I stand across the road in front of it.
func stand() -> void:
	for lat: float in [0.0, 1.0, -1.0]:
		out(5); until(func() -> bool: return r.guide.on and not r.guide.car.sim.held and r.guide.car.sim.speed() > 10.0); var c := r.guide.car; var me := r.me; me.ai = null; me.who = Racer.ME; hits.clear(); var was := me.penalty; var s := c.s + 45.0; put(me, s, r.track.at(r.track.line, s) + lat, 0.0); var secs := 0.0
		for f in 60 * 15: me.sim.brake = 1.0; me.sim.throttle = 0.0; r.step(DT); secs += DT; if r.guide._on(s, c.s) > 6.0 and r.guide._on(s, c.s) < 60.0: break
		check(secs < 9.0 and hits.is_empty() and me.penalty == was, "standing %.0f m off the line: it is past after %.1f s, hits %s, +%d" % [lat, secs, hits, me.penalty - was])

## It comes out right on top of me.
func top() -> void:
	begin(0, 4); until(func() -> bool: return r.order[0].lap >= 1 and r.time > 30.0); r.safety_from = r.time + 0.05; r.safety_at = fposmod(r.guide.leader().s + 150.0, r.track.length); var me := r.me; me.ai = null; me.who = Racer.ME; var t := r.track; var s := r.safety_at; var line := t.at(t.line, s); var l := t.at(t.half_l, s) - 0.9; var e := -t.at(t.half_r, s) + 0.9; put(me, s, l if l - line > line - e else e, 0.0); var at := me.sim.pos; var most := 0.0; hits.clear()
	for f in 60 * 3: me.sim.throttle = 0.0; me.sim.brake = 1.0; r.step(DT); most = maxf(most, me.sim.speed() if f > 30 else 0.0)
	check(not r.guide.gone() and r.guide.car.sim.pos.distance_to(at) < 1.0 and hits.is_empty() and me.sim.pos.distance_to(at) < 0.3 and me.penalty == 0, "nothing happens: moved %.2f m, at most %.1f m/s" % [me.sim.pos.distance_to(at), most])
	until(func() -> bool: return r.guide._on(s, r.guide.car.s) > 20.0 and r.guide._on(s, r.guide.car.s) < 90.0, 40.0); check(r.guide.car.s != s and me.penalty == 0, "and it drives off")

func field() -> void:
	var o := OS.get_cmdline_user_args(); var many := int(o[1]) if o.size() > 1 else 3; var first := int(o[2]) if o.size() > 2 else 0; var all := []; var hard := 0; var fines := 0; var came := 0; var stuck := 0
	for n in range(first, first + many):
		begin(n, 100 + n); var c: Racer = null; var asked := false
		for q in r.racers: q.fails_at = 0.0
		for f in 60 * 200:
			r.step(DT); c = r.guide.car
			if not asked and r.time > 28.0 + n % 7 * 4.0 and r.order[0].lap >= 1: asked = true; r.guide.call_out()
			if OS.get_environment("TRACE") and r.safety_in > 0.0 and r.time > r.safety_in and f % 15 == 0: print("  %+.1f car s %.0f lat %.1f v %.0f, road %.1f to %.1f, line %.1f | " % [r.time - r.safety_in, c.s, c.lat, c.sim.speed(), -r.track.at(r.track.half_r, c.s), r.track.at(r.track.half_l, c.s), r.track.at(r.track.line, c.s)], " ".join(r.order.map(func(q: Racer) -> String: return "%.0f/%.1f/%.0f" % [fposmod(q.s - c.s + 500.0, r.track.length) - 500.0, q.lat, q.sim.speed()])))
			if c.stuck > 2.95: stuck += 1
			if r.safety_in > 0.0 and r.guide.gone(): break
		came += int(r.safety_from > 0.0); hard += hits.filter(func(h: Array) -> bool: return h[0] > 2.0).size(); all += hits.map(func(h: Array) -> String: return "%.1f at %+.0f s" % h); fines += r.racers.reduce(func(x: int, q: Racer) -> int: return x + int(r.guide._fined.has(q)), 0)
	print("  came out %d times in %d races, touches (time from green): %s" % [came, many, all]); check(hard == 0 and fines == 0 and stuck == 0, "computer karts keep off it: %d hits over 2 m/s, %d penalties, stuck %d times" % [hard, fines, stuck])
