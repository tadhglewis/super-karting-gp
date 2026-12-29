extends SceneTree
## godot --headless -s test/glide.gd -- [skill...]: laps alone with the whole kart and with the short way that far karts use. Lap time, tyres and fuel have to come out the same.
func _init() -> void:
	var t := Track.new(); var skills := Array(OS.get_cmdline_user_args()).map(func(x: String) -> float: return float(x)); if skills.is_empty(): skills = [0.86, 0.92, 0.97]
	for k: float in skills:
		for way in 2:
			seed(4); var s := KartSim.new(); s.track = t; s.gears = OS.get_environment("GEARS") != ""; s.reset(t.place(0, t.at(t.line, 0)), t.heading(0)); s.fuel = 6.0; for i in 4: s.temp[i] = 72.0
			var a := AiDriver.new(s, k); var time := 0.0; var laps := []; var from := 0.0; var was := 0.0; var glided := 0; var n := 0; var off := 0.0; var cost := 0; var pace := []
			while laps.size() < 5 and time < 420.0:
				a.drive(1.0 / 60); var t0 := Time.get_ticks_usec()
				if way == 1 and s.can_glide(): s.glide(1.0 / 60); glided += 1
				else: s.advance(1.0 / 60, 2)
				cost += Time.get_ticks_usec() - t0; n += 1; time += 1.0 / 60; var here := t.locate(s.pos, s.at); var x := fposmod(here.x, t.length); if time > 5.0: off = maxf(off, absf(here.y - t.at(t.line, here.x)))
				if laps.size() == 2 and int(x / 100.0) != int(was / 100.0): pace.append(roundi(s.speed() * 3.6))
				if x < 100.0 and was > t.length - 100.0: laps.append(snappedf(time - from, 0.01)); from = time
				was = x
			print("%.2f %s laps %s  off line %.2f m  temp %s wear %s fuel %.2f  short %d%%  %.1f us  speeds %s" % [k, ["whole", "short"][way], laps, off, Array(s.temp).map(func(q: float) -> int: return roundi(q)), Array(s.wear).map(func(q: float) -> float: return snappedf(q, 0.001)), s.fuel, 100 * glided / n, float(cost) / n, pace])
	quit()
