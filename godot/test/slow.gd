extends SceneTree
## Which karts nearly stop on the road, where, and what hit them just before: TRACK=<id> godot --headless -s test/slow.gd -- <karts> <seed>
func _init() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	seed(int(o[1])); var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); r.laps = 3; r.long = false; r.level = 1
	for i in int(o[0]): r.add(Racer.COMPUTER, "k%d" % i, i + 3, i, i)
	r.me = r.racers[3]; var hard := [0, 0, 0.0]
	r.hit.connect(func(p: Vector3, h: float, k: int, _m: bool) -> void:
		if h > 2.0: hard[0] += 1
		if h > 6.0: hard[1] += 1
		hard[2] = maxf(hard[2], h)
		if h > 4.0: print("%.1f HIT %.1f kind %d s=%d" % [r.time, h, k, t.locate(p, t.nearest(p.x, p.z)).x]))
	r.line_up(); r.go(); var low := {}
	for f in 60 * 260:
		r.step(1.0 / 60)
		if r.phase == Race.OVER: break
		if r.time < 5.0: continue
		for q: Racer in r.racers:
			if q.sim.speed() < 5.0 and q.pit == 0 and not low.has(q): low[q] = r.time; var l := t.locate(q.sim.pos, q.sim.at); print("%.1f %s SLOW s=%d lat=%.1f steer dmg %.2f heading off %.1f" % [r.time, q.name, l.x, l.y, q.sim.steering, q.sim.basis.z.angle_to(-t.heads[q.sim.at])])
			elif q.sim.speed() > 9.0 and low.has(q): print("%.1f %s moving again after %.1f s" % [r.time, q.name, r.time - low[q]]); low.erase(q)
	print("hits >2: %d, >6: %d, hardest %.1f" % hard); quit()
