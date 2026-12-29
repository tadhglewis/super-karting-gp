extends SceneTree
## godot --headless -s test/laps.gd -- [skill] [steps]: one computer driver on an empty track. Prints lap times and what the kart does.
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var skill := float(a[0]) if a.size() > 0 else 0.94; var steps := int(a[1]) if a.size() > 1 else 4
	var t := Track.new(OS.get_environment("TRACK")); var k := KartSim.new(); k.track = t; k.reset(t.place(-20, 0), t.heading(-20)); var d := AiDriver.new(k, skill)
	var time := 0.0; var lap := 0; var from := 0.0; var last := t.locate(k.pos, k.at).x; var top := 0.0; var gl := 0.0; var gb := 0.0; var lifted := 0; var off := 0; var frames := 0; var tw := 0.0
	var spun := 0.0; var began := Time.get_ticks_usec()
	while time < 260.0 and lap < 5:
		d.drive(1.0 / 60); k.advance(1.0 / 60, steps); time += 1.0 / 60; frames += 1
		var s := t.locate(k.pos, k.at); top = maxf(top, k.speed()); gl = maxf(gl, absf(k.g_force.x)); gb = minf(gb, k.g_force.z); tw = maxf(tw, absf(k.twist))
		if k.load[2] == 0.0 or k.load[3] == 0.0: lifted += 1
		if absf(s.y) > 6.0: off += 1
		if a.size() > 2 and frames % int(a[2]) == 0: print("%.1f s=%d lat=%.1f line=%.1f v=%.0f want=%.0f st=%.2f th=%.2f br=%.2f load=%s slip=%.1f %.1f %.1f %.1f rpm=%d g=%.2f y=%.3f up=%.2f" % [time, s.x, s.y, t.line[k.at], k.speed() * 3.6, t.at(t.speed, s.x) * 3.6, k.steer, k.throttle, k.brake, Array(k.load).map(func(q): return int(q)), k.slip[0], k.slip[1], k.slip[2], k.slip[3], k.rpm, k.g_force.x, k.pos.y - t.land(k.pos.x, k.pos.z), k.basis.y.y])
		if last > t.length * 0.8 and s.x < t.length * 0.2:
			lap += 1; print("lap %d %.2f  top %.0f km/h  side %.2f g  brake %.2f g  inside rear up %d%%  off %d  twist %.1f deg  temp %s wear %s fuel %.2f" % [lap, time - from, top * 3.6, gl, gb, 100 * lifted / frames, off, rad_to_deg(tw), Array(k.temp).map(func(q): return int(q)), Array(k.wear).map(func(q): return snappedf(q, 0.001)), k.fuel]); from = time; top = 0.0; gl = 0.0; gb = 0.0; frames = 0; lifted = 0; off = 0
		last = s.x
		var sl := atan2(k.vel.dot(k.basis.x), maxf(k.vel.dot(-k.basis.z), 0.1))
		if absf(sl) > 0.4 and k.speed() > 5.0 and time > spun: spun = time + 3.0; print('SLIDE t=%.1f s=%d lat=%.1f line=%.1f v=%.0f want=%.0f %.2f st=%.2f th=%.2f br=%.2f slip %.1f %.1f %.1f %.1f load %d %d %d %d' % [time, s.x, s.y, t.line[k.at], k.speed() * 3.6, t.speed[k.at] * 3.6, sl, k.steer, k.throttle, k.brake, k.slip[0], k.slip[1], k.slip[2], k.slip[3], k.load[0], k.load[1], k.load[2], k.load[3]])
	print("cost per frame %.3f ms" % [(Time.get_ticks_usec() - began) / 1000.0 / (time * 60)]); quit()
