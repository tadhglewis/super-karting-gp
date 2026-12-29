extends SceneTree
## godot --headless -s test/late.gd: into the pits from everywhere but the way in. Does it end in a box, and without a jerk? And does running wide beside the lane leave you alone?
func _init() -> void:
	var t := Track.new(); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json")); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); r.laps = 6
	for i in 4: r.add(Racer.COMPUTER, Race.NAMES[i], i + 3, i, i)
	var me := r.racers[2]; me.who = Racer.ME; r.me = me; r.line_up(); r.go(); var P := r.pits; var heard := []; r.said.connect(func(k: String, m: Dictionary) -> void: heard.append(k))
	while r.phase != Race.GREEN: r.step(1.0 / 60)
	print("starts ", P.starts, " my box ", r.box_of(me)); var bad := 0
	for c: Array in [[60, 0, 0, 15], [75, 0, 0, 14], [90, -1, 0, 12], [100, 1, 0.2, 14], [118, 0, -0.3, 14], [125, 4, -0.4, 12], [130, -5, 0.4, 12], [138, 2, 0, 10], [145, 0, 0, 13], [150, 5, 0.2, 9], [160, 0, 0, 12], [166, 6, -0.3, 8], [172, 0, 0, 10], [178, 0, 0, 10], [195, 0, 0, 12], [150, 0, PI, 8], [215, 0, PI, 8], [90, -3.4, 0, 16], [80, -3.0, 0, 18]]:
		var i: int = c[0]; var h: Vector3 = P.heads[i]; var a := P.path[i] + h.cross(Vector3.UP) * float(c[1]); heard.clear()
		for q in r.racers: q.pit = Racer.TRACK; q.box = -1; if q != me: q.out = true; q.ghost = 99.0; q.ai = null
		me.sim.held = false; me.sim.repair(); me.nuts = 0; me.ghost = 0.0; me.in_pits = 0.0; me.astray = 0.0; me.sim.reset(a, atan2(-h.x, -h.z) + float(c[2])); me.sim.vel = me.sim.forward() * float(c[3]); me.sim.axle = float(c[3]) / KartSim.RADIUS_R; me.s = t.locate(me.sim.pos, t.nearest(a.x, a.z)).x; me.done = me.s; me.lap = 1; var from := -1.0; var jerk := 0.0; var turn := 0.0; var end := "nothing"; var v0 := me.sim.vel; var y0 := 0.0; var jobs := []; var where := -1
		for f in 60 * 30:
			var was := me.sim.pos; me.sim.throttle = 0.3; var before := me.pit; r.step(1.0 / 60); var yaw := atan2(-me.sim.basis.z.x, -me.sim.basis.z.z)
			if from >= 0.0 and me.pit != Racer.SERVICE: jerk = maxf(jerk, (me.sim.pos - was).length() * 60.0 - v0.length()); turn = maxf(turn, absf(angle_difference(y0, yaw)) * 60.0)
			y0 = yaw; v0 = me.sim.vel
			if from < 0.0 and me.pit != Racer.TRACK: from = f / 60.0
			if me.pit == Racer.SERVICE: end = "box"; where = r.box_of(me); jobs = me.jobs; break
			if "cut" in heard: end = "put back"; break
			if me.pit == Racer.TRACK and f > 200: break
		print("point %3d, %4.1f to the side, turned %4.1f, %2.0f m/s: taken in after %4.2f s, %s %d %s, jump %.1f m/s, turns %.1f rad/s" % [i, c[1], c[2], c[3], from, end, where, jobs, jerk, turn])
	quit()
