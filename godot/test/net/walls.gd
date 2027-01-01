extends SceneTree
## godot --headless --path godot -s test/net/walls.gd -- [ms one way of who watches] [of who drives]: someone drives into a wall. Nobody may see them behind it, although word of the crash comes late.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var o := OS.get_cmdline_user_args(); seed(3); var room := FakeRoom.new(); var hold := Node.new(); root.add_child(hold); var dt := 1.0 / 60
	var a := TestPlayer.new(hold, room, "Ada", (float(o[0]) if o.size() > 0 else 100.0) / 1000.0); var b := TestPlayer.new(hold, room, "Ben", (float(o[1]) if o.size() > 1 else 55.0) / 1000.0); var ps := [a, b]; var tr := TestPlayer.track
	a.link.join({name = "Ada"}); for k in 60: room.step(dt)
	b.link.join({name = "Ben"}); for k in 60: room.step(dt)
	a.net.cfg.cars = 0; a.net.cfg.laps = 3; a.net.cfg.damage = false
	for k in 120: room.step(dt); for p: TestPlayer in ps: p.step(dt)
	a.net.start(); var guard := 0
	while ps.any(func(p: TestPlayer) -> bool: return not p.in_race or p.race.phase != Race.GREEN) and guard < 2400: guard += 1; room.step(dt); for p: TestPlayer in ps: p.step(dt)
	for speed: float in [5.0, 10.0, 20.0, 27.0]:
		var line := []
		for turn: float in [15.0, 30.0, 60.0]:
			var really := 0; var seen := 0
			for i in 6:
				var s0 := 60.0 + i * 15.0; var m := b.race.me; var r := a.of("Ben")
				for f in 190:
					if f < 40: for k: FarKart in a.net._far.values(): k.k = []; k._err = Vector3.ZERO; k._nudges = []      # Moved by hand, which nobody would believe
					if f < 50: m.sim.reset(tr.place(s0, tr.at(tr.line, s0)), tr.heading(s0) + deg_to_rad(turn) * (1 if i % 2 else -1)); m.sim.vel = m.sim.forward() * (speed if f == 49 else 0.01); m.sim.axle = m.sim.vel.length() / KartSim.RADIUS_R; m.s = s0; m.done = s0; m.pit = Racer.TRACK; m.ghost = 0.0; m.wait = 0.0; m.sim.held = false
					m.ai = null; m.sim.throttle = 0.5; m.sim.steer = 0.0; room.step(dt)
					for p: TestPlayer in ps: p.net.duty(dt); p.net.tick(dt); p.race.me.ai = null; p.race.step(dt)
					if f > 51: really += int(behind(a.race, m.sim.pos)); seen += int(behind(a.race, r.sim.pos))
			line.append("at %.0f deg %.0f ms (really %.0f)" % [turn, seen / 0.36, really / 0.36])
			if seen > really + 4: print("FAIL  a kart is behind the wall that it ran into")
		print("%3.0f km/h: behind the wall for each crash %s" % [speed * 3.6, ", ".join(line)])
	quit()
## Whether there is a wall between a place and the middle of the track.
func behind(race: Race, p: Vector3) -> bool:
	var mid := race.track.place(race.track.locate(p, race.track.nearest(p.x, p.z)).x, 0.0); var a := Vector2(mid.x, mid.z); var b := Vector2(p.x, p.z)
	for i in 9:
		var c := a.lerp(b, i / 8.0)
		for w: Array in race._grid.get(Vector2i(floori(c.x / 6.0), floori(c.y / 6.0)), []): if Geometry2D.segment_intersects_segment(a, b, w[0], w[1]) != null: return true
	return false
