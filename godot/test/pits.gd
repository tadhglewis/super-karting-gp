extends SceneTree
## godot --headless -s test/pits.gd -- [how many karts stop] [metres between them]: everyone through the pits at once, me with no hand on the wheel. Looks for sliding, jumps and karts that touch.
func _init() -> void:
	var o := OS.get_cmdline_user_args(); var many := int(o[0]) if o.size() > 0 else 8; var apart := float(o[1]) if o.size() > 1 else 9.0
	var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); r.laps = 6; r.long = true
	for i in 8: r.add(Racer.COMPUTER, Race.NAMES[i], i + 3, i, i)
	r.me = r.racers[3]; r.line_up(); r.go()
	while r.phase != Race.GREEN: r.step(1.0 / 60)
	var P := r.pits; print("from ", P.from, " to ", P.to, " leaves ", P.leaves, " joins ", P.joins, "/", P.out_joins, " boxes ", P.box_at)
	for i in 8:
		var k := r.racers[i]; var s := P.from - 40.0 - (i * apart if i < many else 200.0 + i * 12); k.sim.reset(t.place(s, t.at(t.line, s)), t.heading(s)); k.sim.vel = k.sim.forward() * 17.0; k.sim.axle = 17.0 / KartSim.RADIUS_R; k.s = fposmod(s, t.length); k.wants_pit = i < many; k.stops = 0 if i < many else 1; k.told_stop = 9
	var worst := {}; var was := {}; var names := ["TRACK", "LANE", "PARKING", "SERVICE", "LEAVING"]; var done := {}; var closest := [99.0, ""]
	r.hit.connect(func(p: Vector3, h: float, k: int, _m: bool) -> void: if P.away(p, P.near(p)) < 5.0: print("  HIT %.1f kind %d at %.0f %.0f" % [h, k, p.x, -p.z]))
	for f in 60 * 80:
		if f % 60 == 0 and f < 900 and o.size() > 2: var k := r.racers[int(o[2])]; print("%.1f s=%.0f lat=%.1f at %.0f %.0f v=%.1f near %d gap %.1f pit %d want %s phase %d" % [r.time, k.s, k.lat, k.sim.pos.x, -k.sim.pos.z, k.sim.speed(), P.near(k.sim.pos), P.gap(k.sim.pos), k.pit, k.wants_pit, r.phase])
		r.step(1.0 / 60)
		for i in many:
			var k := r.racers[i]; var s := k.sim; var b := {pit = k.pit, pos = s.pos, rear = PitLane.axle_of(s.pos, s.basis), yaw = atan2(-s.basis.z.x, -s.basis.z.z), v = s.vel, t = r.time}
			if k == r.me and k.pit == Racer.LANE: k.ai = null
			if k.pit == Racer.TRACK and k.ai == null: k.ai = AiDriver.new(s, 0.9)
			if was.has(i):
				var a: Dictionary = was[i]; var key := str(i, " ", names[a.pit], "2" if k.pit_out and a.pit == 1 else ""); var m: Dictionary = worst.get_or_add(key, {slide = 0.0, jump = 0.0, spin = 0.0, slow = 99.0, fast = 0.0, secs = 0.0, side = 0.0})
				if a.pit != Racer.TRACK or k.pit != Racer.TRACK:
					var step: Vector3 = s.pos - a.pos; m.jump = maxf(m.jump, absf(step.length() * 60.0 - s.vel.length())); if absf(step.length() * 60.0 - s.vel.length()) > 1.5 and a.pit != Racer.SERVICE: print("   ", i, " jump at %.2f %s to %s: moved %s, speed %s, before %s" % [r.time, names[a.pit], names[k.pit], step * 60.0, s.vel, a.v])
					m.spin = maxf(m.spin, absf(angle_difference(a.yaw, b.yaw)) * 60.0); m.secs += 1.0 / 60; m.fast = maxf(m.fast, s.speed()); m.slow = minf(m.slow, s.speed())
					step = b.rear - a.rear
					if step.length() > 0.02 and a.pit != Racer.SERVICE: m.slide = maxf(m.slide, rad_to_deg(absf(Vector2(step.x, step.z).angle_to(Vector2(-s.basis.z.x, -s.basis.z.z)))))
					if k.pit == Racer.LANE: var way := P.out if k.pit_out else P.path; m.side = maxf(m.side, Vector2(way[k.pit_i].x - s.pos.x, way[k.pit_i].z - s.pos.z).length())
				if a.pit != k.pit: print("  %.1f  %d %s  %.1f m/s lat %.1f" % [r.time, i, names[k.pit], s.speed(), P.gap(s.pos)])
			was[i] = b
			for j in i:
				var q := r.racers[j]
				if k.pit != Racer.TRACK and q.pit != Racer.TRACK:
					var d := q.sim.pos.distance_to(s.pos)
					if d < closest[0]: closest = [d, "%d %s and %d %s at %.1f" % [i, names[k.pit], j, names[q.pit], r.time]]
	for k: String in worst: var m: Dictionary = worst[k]; if m.secs > 0.0: print("%-12s %5.1f s  speed %4.1f to %4.1f  crabwise %4.1f deg  jump %4.1f m/s  turns %4.1f rad/s  off the line %.1f m" % [k, m.secs, m.slow, m.fast, m.slide, m.jump, m.spin, m.side])
	print("closest two karts ", closest); quit()
