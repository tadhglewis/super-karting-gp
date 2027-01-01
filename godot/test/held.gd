extends SceneTree
## godot --headless -s test/held.gd: wherever something else decides how fast you go, does the engine still rise and fall? Behind the safety kart with the gas held down, through the pits, a bot in that line, and a kart that limps home, with and without gears. ROWS=1 prints every quarter second.
var bad := 0
var t: Track
var w: World
func race_(gears: bool, n: int) -> Race:
	seed(5); var r := Race.new(); root.add_child(r); r.setup(t, w); r.gears = gears; r.laps = 9; r.safety = true; r.damage = false
	for i in n: r.add(Racer.COMPUTER, Race.NAMES[i], i + 3, i, i)
	r.me = r.racers[1]; r.line_up(); r.go()
	while r.phase != Race.GREEN: r.step(1.0 / 60)
	return r
## `most`: seconds that one note may last, `wide`: how far the high notes are above the low ones
func judge(what: String, gears: bool, notes: Array, most := 2.0, wide := 1.05) -> void:
	var note := 0.0; var held := 0; var longest := 0
	for v: float in notes:
		if absf(v - note) > note * 0.015: note = v; held = 0
		held += 1; longest = maxi(longest, held)
	var q := notes.duplicate(); q.sort(); var low: float = q[q.size() / 10]; var high: float = q[q.size() * 9 / 10]; var ok := longest < most * 60 and high / low > wide; bad += int(not ok)
	print("%s  %s, %s gears: %.0f s, revs mostly %.0f to %.0f (x%.2f), one note for at most %.1f s" % ["ok  " if ok else "FAIL", what, "with" if gears else "no", notes.size() / 60.0, low, high, high / low, longest / 60.0])
func row(f: int, k: Racer) -> void: if OS.get_environment("ROWS") and f % 15 == 0: print("  %5.1f s  %4.1f km/h  gas %.2f  gear %d  %5.0f revs  limit %.1f" % [f / 60.0, k.sim.speed() * 3.6, k.sim.throttle, k.sim.gear, k.sim.revs(), k.sim.limit * 3.6])
func _init() -> void:
	t = Track.new(OS.get_environment("TRACK")); w = World.new(); root.add_child(w); w.track = t
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	w._lights(it)
	for gears: bool in [false, true]: _line(gears); _pits(gears); _limp(gears)
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
## In the line behind the safety kart: a computer steers me, but it knows nothing of the line: it stays on the gas, like you do
func _line(gears: bool) -> void:
	var r := race_(gears, 4); var me := r.me; var mine := []; var bot := []; var out := 0.0; var apart := []; var hits := [0]
	r.hit.connect(func(_p: Vector3, h: float, _k: int, _m: bool) -> void: if r.guide.on and h > 1.0: hits[0] += 1)
	while r.time < 26.0 or r.order[0].lap < 1: r.step(1.0 / 60)
	r.guide.call_out(); r.judge = false; var you := me.ai; me.ai = null; me.who = Racer.ME
	for f in 60 * 50:      # Nobody calls it in, so the line stays
		you.drive(1.0 / 60); if r.guide.on and me.sim.limit > 0.0 and me.sim.speed() > me.sim.limit + 1.5: me.sim.throttle = 0.0; me.sim.brake = 0.35      # The limiter doesn't brake: you do, when you come up to the line
		r.step(1.0 / 60)
		out = r.time - r.safety_from
		if out > 16.0: mine.append(me.sim.revs()); row(f, me); var b: Racer = r.order.filter(func(q: Racer) -> bool: return q != me)[1]; bot.append(b.sim.revs()); apart.append(fposmod(r.guide.car.s - r.guide.leader().s, t.length))
	judge("me behind the safety kart", gears, mine); judge("a bot in the line", gears, bot, 3.0, 1.03)
	apart.sort(); print("      out for %.0f s, %d hits, the first one %.0f to %.0f m behind it" % [out, hits[0], apart[0], apart[-1]]); r.queue_free()
func _pits(gears: bool) -> void:
	var r := race_(gears, 3); var k := r.me; var P := r.pits; var at := P.from - 40.0; k.sim.reset(t.place(at, t.at(t.line, at)), t.heading(at)); k.sim.vel = k.sim.forward() * 17.0; k.sim.axle = 17.0 / KartSim.RADIUS_R; k.sim.settle(); k.s = fposmod(at, t.length); k.wants_pit = true
	var notes := []; var secs := 0.0; var fastest := 0.0; var been := false
	for f in 60 * 60:
		if k.pit != Racer.TRACK: been = true; secs += 1.0 / 60
		elif been: break
		r.step(1.0 / 60)
		if k.pit in [Racer.LANE, Racer.LEAVING]: notes.append(k.sim.revs()); fastest = maxf(fastest, k.sim.speed() if k.way_max[mini(int(k.way_at / PitLane.STEP), k.way_max.size() - 1)] <= PitLane.LIMIT else 0.0); row(f, k)
	judge("through the pit lane", gears, notes); print("      %.1f s in the pits, %.1f km/h at most in the slow part" % [secs, fastest * 3.6]); r.queue_free()
func _limp(gears: bool) -> void:
	var r := race_(gears, 2); var k := r.me; while r.time < 15.0: r.step(1.0 / 60)
	var you := k.ai; k.ai = null; you.top = 11.0; var notes := []
	for f in 60 * 20: you.drive(1.0 / 60); r.step(1.0 / 60); if f > 360: notes.append(k.sim.revs()); row(f, k)
	judge("limping along", gears, notes, 2.5, 1.03); r.queue_free()
