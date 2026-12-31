extends SceneTree
## godot --headless -s test/clash.gd -- <laps> <level> <races> [first] [trace over m/s]: computer karts only. How often and how hard do they hit each other, and what did they do just before?
func _init() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json")); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); var over := float(o[4]) if o.size() > 4 else 99.0; var all := [0, 0, 0, 0]; var places := {}; var trail := {}; var shown := [0]; var secs := 0.0
	r.hit.connect(func(p: Vector3, h: float, k: int, _me: bool) -> void:
		if k != 4: return
		all[0 if h < 2.0 else (1 if h < 3.5 else (2 if h < 5.5 else 3))] += 1; var near: Array = r.racers.filter(func(q: Racer) -> bool: return q.sim.pos.distance_to(p) < 1.8)
		if h >= 3.5 and near.size() > 1: var at := int(near[0].s / 50.0) * 50; places[at] = int(places.get(at, 0)) + 1
		if h > over and shown[0] < 3 and near.size() > 1:
			shown[0] += 1; print("hit %.1f at %.1f s: %s" % [h, r.time, near.map(func(q: Racer) -> String: return q.name)])
			for i in range(0, 60, 6): print("   ", near.map(func(q: Racer) -> String: return trail[q][i] if trail[q].size() > i else "")))
	for n in range(int(o[3]) if o.size() > 3 else 0, int(o[2])):
		seed(100 + n); r.clear(); r.laps = int(o[0]); r.level = int(o[1]); var names := Race.NAMES.duplicate(); names.shuffle(); r.me = null
		for i in 8: r.add(Racer.COMPUTER, names[i], i + 3, i, i)
		r.line_up(); r.go()
		for q in r.racers: trail[q] = []
		for f in 60 * 60 * 6:
			r.step(1.0 / 60)
			for q in r.racers: trail[q].append("s%5.1f lat %5.2f v%4.1f st %5.2f off %5.2f beta %3.0f yaw %5.2f%s%s" % [q.s, q.lat, q.sim.speed(), q.sim.steer, q.ai.want_offset if q.ai else 0.0, rad_to_deg(atan2(q.sim.vel.dot(q.sim.basis.x), q.sim.vel.dot(-q.sim.basis.z))), q.sim.spin.y, " H" if q.ai and q.ai.slip else "", " M" if r.temper._minds.has(q) and r.temper._minds[q].plot > 1 else ""]); if trail[q].size() > 60: trail[q].pop_front()
			if r.phase == Race.OVER or r.racers.all(func(q: Racer) -> bool: return q.finished): break
		secs += r.time
	print("%.0f s of racing. Touches under 2 m/s %d, to 3.5 %d, to 5.5 %d, harder %d. Hard ones at %s" % [secs, all[0], all[1], all[2], all[3], places]); quit()
