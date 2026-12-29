extends SceneTree
## godot --headless --fixed-fps 60 -s test/gears.gd [-- say]: the kart with gears against the one without: 0 to 100, top speed, braking, lap times, and whether the kart without gears still drives as it did.
var t: Track
var bad := 0
func ok(what: String, yes: bool, more := "") -> void: print("%s  %s  %s" % ["ok " if yes else "BAD", what, more]); bad += int(not yes)
func kart(gears: bool) -> KartSim: var k := KartSim.new(); k.track = t; k.gears = gears; k.temp.fill(80.0); return k
func _init() -> void:
	t = Track.new(OS.get_environment("TRACK")); var o := OS.get_cmdline_user_args(); var laps := {}
	var s0 := 0.0; var long := 0.0; var run := 0.0
	for i in t.n * 2:
		run = run + t.step if absf(t.curve[i % t.n]) < 0.012 else 0.0
		if run > long: long = run; s0 = fposmod((i + 1) * t.step - run, t.length)
	print("the longest straight has %.0f m" % long)
	for g in [false, true]:
		var k := kart(g); k.reset(t.place(s0, t.at(t.line, s0)), t.heading(s0 + 5.0))
		var time := 0.0; var hundred := 0.0; var d := AiDriver.new(k, 1.0); var said := ""; var from := 0.0
		for f in 60 * 9:
			var here := t.locate(k.pos, k.at).x; d.steer_to(t.place(here + 6.0, t.at(t.line, here + 6.0)), 1.0 / 60); k.throttle = 1.0; k.brake = 0.0; k.advance(1.0 / 60, 3); time += 1.0 / 60
			if f % 15 == 0 and time < 4.0: said += "%d/%d/%d " % [k.speed() * 3.6, k.gear, k.rpm]
			if hundred == 0.0 and k.speed() > 27.78: hundred = time; break
			if fposmod(here - s0, t.length) > long and time > 1.0: break
		from = k.speed(); var p := k.pos; var b := 0.0
		while k.speed() > 8.0 and b < 6.0: k.throttle = 0.0; k.brake = 0.7; var here := t.locate(k.pos, k.at).x; d.steer_to(t.place(here + 5.0, t.at(t.line, here + 5.0)), 1.0 / 60); k.advance(1.0 / 60, 3); b += 1.0 / 60
		print("%s: 0-100 %.1f s, brakes from %.0f to 29 km/h in %.1f m (%.2f g)   %s" % ["gears" if g else "plain", hundred, from * 3.6, p.distance_to(k.pos), (from * from - 64.0) / 2.0 / maxf(p.distance_to(k.pos), 0.1) / 9.81, said])
		for skill: float in [0.865, 0.925, 0.972]: laps[[g, skill]] = lap(g, skill, "say" in o)
	ok("gears are quicker at every level", [0.865, 0.925, 0.972].all(func(q: float) -> bool: return laps[[true, q]] < laps[[false, q]] - 1.5 and laps[[true, q]] > 0.0), str(laps.values()))
	quit(bad)

func lap(g: bool, skill: float, say: bool) -> float:
	var k := kart(g); k.reset(t.place(-30, t.at(t.line, -30.0)), t.heading(-30)); var d := AiDriver.new(k, skill); d._wobble = 3.0; var time := 0.0; var last := t.locate(k.pos, k.at).x; var from := 0.0; var best := 999.0; var n := 0; var top := 0.0; var off := 0; var slides := 0.0; var shifts := 0; var was := 1; var gb := 0.0; var each := [0, 0, 0, 0, 0, 0, 0]
	while time < 330.0 and n < 5:
		d.drive(1.0 / 60); k.advance(1.0 / 60, 2); time += 1.0 / 60; var s := t.locate(k.pos, k.at); top = maxf(top, k.speed()); each[k.gear] += 1; gb = minf(gb, k.g_force.z)
		if k.gear != was: shifts += 1; was = k.gear
		if s.y > t.half_l[k.at] + 0.6 or s.y < -t.half_r[k.at] - 0.6: off += 1
		if k.speed() > 5.0 and k.vel.normalized().dot(k.forward()) < 0.9: slides += 1.0 / 60
		if say and g and skill > 0.95 and n == 2 and int(time * 60) % 20 == 0: print("  s %4d v %3d want %3d g%d rpm %d th %.2f br %.2f lat %.1f/%.1f slip %.1f %.1f" % [s.x, k.speed() * 3.6, t.at(t.pace(g), s.x) * 3.6, k.gear, k.rpm, k.throttle, k.brake, s.y, t.line[k.at], maxf(k.slip[0], k.slip[1]), maxf(k.slip[2], k.slip[3])])
		if last > t.length * 0.8 and s.x < t.length * 0.2:
			if n > 1: best = minf(best, time - from)
			n += 1; from = time
		last = s.x
	print("  %s at %.3f: best lap %.2f, top %.0f km/h, brakes %.2f g, off %d, slides %.1f s, %d shifts, seconds in each gear %s" % ["gears" if g else "plain", skill, best, top * 3.6, gb, off, slides, shifts, each.map(func(q: int) -> int: return q / 60)]); return best if n > 4 and off < 40 else 0.0
