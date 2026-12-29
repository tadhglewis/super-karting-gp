extends SceneTree
## godot --headless -s test/race.gd -- <laps> <long 0/1> <level> <karts> [seconds]: a whole race between computer drivers. One of them counts as me, to hear race control. With seconds, my tyre gets cut then (0 is never). GEARS=1 gives everyone six gears, SKY=1 is changeable weather, 2 rain, and SEED says how it goes.
func _init() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w)
	print("pit from s=%.0f to s=%.0f  leaves %d joins %d of %d" % [r.pits.from, r.pits.to, r.pits.leaves, r.pits.joins, r.pits.path.size()], " boxes ", r.pits.box_at)
	r.gears = OS.get_environment("GEARS") == "1"; r.laps = int(o[0]); r.long = o[1] == "1"; r.level = int(o[2])
	for i in int(o[3]): r.add(Racer.COMPUTER, Race.NAMES[i % Race.NAMES.size()], i + 3, i, i)
	r.me = r.racers[3]; var hits := [0, 0.0]
	r.said.connect(func(k: String, m: Dictionary) -> void: print("  %.1f  %s %s" % [r.time, k, m]))
	r.hit.connect(func(p: Vector3, h: float, k: int, _m: bool) -> void:
		if h > 8.0: print("   HIT %.1f kind %d at %.0f %.0f" % [h, k, p.x, p.z])
		if h > 2.0: hits[0] += 1; hits[1] = maxf(hits[1], h))
	r.sky = int(OS.get_environment("SKY")); r.seed_ = int(OS.get_environment("SEED")); r.line_up(); r.go(); var worst := {}; var began := Time.get_ticks_msec()
	var changes := 0; var last := []; var ins := {}
	for f in 60 * 60 * 20:
		r.step(1.0 / 60)
		if o.size() > 4 and float(o[4]) > 0.0 and f == int(float(o[4]) * 60): r.me.sim.hurt(Vector3(1, 0, 0.1), 7.0)
		var now := r.order.map(func(q: Racer) -> int: return q.slot)
		if now != last: changes += 1; last = now
		for q in r.racers:
			if q.pit == Racer.SERVICE: ins[q] = true
			elif ins.has(q): ins.erase(q); print("    %.0f %s leaves on %s, lap %d" % [r.time, q.name, "wets" if q.sim.wets else "slicks", q.lap])
		if r.sky > 0 and f % 1200 == 0: print("  %4.0f s  rain %.2f water %.2f line %.2f  wets %d  spun %d" % [r.time, r.weather.rain, r.weather.film, r.weather.line, r.racers.filter(func(q: Racer) -> bool: return q.sim.wets).size(), r.racers.filter(func(q: Racer) -> bool: return q.spun).size()])
		if r.phase == Race.OVER: break
	print("%.0f s, %d changes of order, %d hits over 2 m/s, hardest %.1f, cost %.2f ms a frame" % [r.time, changes, hits[0], hits[1], float(Time.get_ticks_msec() - began) / (r.time * 60)])
	for q in r.order: print("%d %-16s laps %d  time %.1f +%d  best %.2f stops %d  damage b%.2f s%.2f a%.2f f%.2f e%.2f wear %s fuel %.1f %s" % [q.place, q.name, q.lap - 1, q.time, q.penalty, q.best_lap, q.stops, q.sim.bumper, q.sim.steering, q.sim.bent_axle, q.sim.frame, q.sim.engine, Array(q.sim.wear).map(func(x: float) -> float: return snappedf(x, 0.01)), q.sim.fuel, "OUT" if q.out else ""])
	quit()
