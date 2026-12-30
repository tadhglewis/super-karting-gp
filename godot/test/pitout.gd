extends SceneTree
## TRACK=<id> godot --headless -s test/pitout.gd -- [gears]: out of the pits with your foot flat on the gas, next to the same kart at the same speed that was never in the pits.
func _init() -> void:
	var gears := "gears" in OS.get_cmdline_user_args(); var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); r.laps = 6; r.long = true
	var k := r.add(Racer.COMPUTER, "A", 3, 0, 0); r.me = k; r.line_up(); r.go()
	while r.phase != Race.GREEN: r.step(1.0 / 60)
	var P := r.pits; var s := P.from - 40.0; k.sim.gears = gears; k.sim.reset(t.place(s, t.at(t.line, s)), t.heading(s)); k.sim.vel = k.sim.forward() * 17.0; k.sim.axle = 17.0 / KartSim.RADIUS_R; k.s = fposmod(s, t.length); k.wants_pit = true; k.told_stop = 9
	var out := -1; var was := 0.0; var top := 0.0; var rev := 0.0; var jump := 0.0; var before := k.pit; var log_: Array[String] = []
	for f in 60 * 80:
		if k.pit == Racer.LANE: k.ai = null
		if k.ai == null: k.sim.throttle = 1.0; k.sim.brake = 0.0
		r.step(1.0 / 60); var v := k.sim.speed(); var q := k.sim.revs()
		if before != Racer.TRACK and k.pit == Racer.TRACK: out = f
		if k.pit_out or out >= 0:
			log_.append("%5.2f pit %d v %5.2f  a %6.2f  revs %5.0f (%+5.0f)  gas %.2f gear %d slip %.2f high %.3f nose %.3f road %.3f" % [(f - out) / 60.0 if out >= 0 else -1.0, k.pit, v, (v - was) * 60.0, q, q - rev, k.sim.throttle, k.sim.gear, k.sim.slip[2], k.sim.pos.y - t.land(k.sim.pos.x, k.sim.pos.z) - KartSim.height(), k.sim.forward().y, -t.normal(k.sim.pos.x, k.sim.pos.z).dot(Vector3(k.sim.forward().x, 0, k.sim.forward().z))])
		if out >= 0 and f - out < 90: top = maxf(top, (v - was) * 60.0); jump = maxf(jump, absf(q - rev))
		was = v; rev = q; before = k.pit
		if out >= 0 and f > out + 120: break
	for i in range(maxi(log_.size() - 121 - 24, 0), log_.size()): if i < log_.size() - 121 + 10 or i % 4 == 0: print(log_[i])
	print("most push after the pits %.1f m/s2, most change of the revs in a frame %.0f" % [top, jump]); quit()
