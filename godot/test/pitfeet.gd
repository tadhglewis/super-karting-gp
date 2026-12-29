extends SceneTree
## godot --headless -s test/pitfeet.gd: through the pits with the player standing on both pedals. The driver's feet should follow the kart, not the player.
func _init() -> void:
	var t := Track.new(); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json")); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); r.laps = 6; r.long = true
	for i in 3: r.add(Racer.COMPUTER, Race.NAMES[i], i + 3, i, i)
	r.me = r.racers[1]; r.line_up(); r.go()
	while r.phase != Race.GREEN: r.step(1.0 / 60)
	var P := r.pits; var k := r.me; var at := P.from - 40.0; k.sim.reset(t.place(at, t.at(t.line, at)), t.heading(at)); k.sim.vel = k.sim.forward() * 17.0; k.sim.axle = 17.0 / KartSim.RADIUS_R; k.s = fposmod(at, t.length); k.wants_pit = true
	var wrong := 0; var jump := 0.0; var was := Vector2.ZERO; var was_v := 0.0; var before := 0
	for f in 60 * 60:
		if k.pit != Racer.TRACK: k.ai = null; k.sim.throttle = 1.0; k.sim.brake = 0.9
		r.step(1.0 / 60); var s := k.sim
		if k.pit == Racer.TRACK and before != Racer.TRACK: break
		if k.pit != Racer.TRACK:
			var feet := Vector2(s.throttle, s.brake); var push := (s.speed() - was_v) * 60.0
			if before != Racer.TRACK: jump = maxf(jump, (feet - was).length()); if k.pit != Racer.SERVICE and before != Racer.SERVICE and ((push > 1.5 and s.brake > 0.5) or (push < -2.5 and s.throttle > 0.5)): wrong += 1
			if f % 30 == 0: print("%5.1f  %s  %4.1f km/h  gas %.2f  brake %.2f  %5.0f revs" % [r.time, ["TRACK", "LANE", "PARKING", "SERVICE", "LEAVING"][k.pit], s.speed() * 3.6, s.throttle, s.brake, s.revs()])
			was = feet
		before = k.pit; was_v = s.speed()
	print("FAIL  " if wrong > 10 or jump > 0.25 else "ok  ", wrong, " frames with the wrong foot, biggest step ", snappedf(jump, 0.01)); quit()
