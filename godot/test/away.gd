extends SceneTree
## TRACK=<id> godot --headless -s test/away.gd: whoever is far off the track is back on it soon, all round the lap and beside the way into the pits.
func _init() -> void:
	var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); w.walls = []; r.laps = 60
	var k := r.add(Racer.COMPUTER, "A", 3, 0, 0); r.me = k; r.line_up(); r.go()
	while r.phase != Race.GREEN: r.step(1.0 / 60)
	k.ai = null; var bad := 0; var tried := 0
	for n in 24:
		var s := n * t.length / 24.0
		for sd: float in [-1.0, 1.0]:
			k.pit = Racer.TRACK; k.sim.held = false; k.wants_pit = false; k.sim.reset(t.place(s, 0.0), t.heading(s)); k.s = s; k.sim.at = t.nearest(k.sim.pos.x, k.sim.pos.z); r.step(1.0 / 60)
			var a := t.heading(s) - sd * 1.5; k.sim.reset(t.place(s, sd * 7.0), a); k.sim.vel = k.sim.forward() * 15.0; var gone := 0.0; var worst := 0.0; tried += 1
			for f in 60 * 12:
				k.sim.throttle = 1.0; k.sim.brake = 0.0; k.sim.steer = 0.0; r.step(1.0 / 60)
				var i := t.nearest(k.sim.pos.x, k.sim.pos.z); var far := absf(t.locate(k.sim.pos, i).y); if far > 30.0 and k.pit == Racer.TRACK: gone += 1.0 / 60; worst = maxf(worst, far)
				else: gone = 0.0
				if gone > 4.0: bad += 1; print("FAIL  still away at %.0f, %.0f m off" % [s, worst]); break
	print("%s: %d tries, %d stayed away" % [t.id, tried, bad]); quit()
