extends SceneTree
## godot --headless --path godot -s test/net/bump.gd: two players run into each other on purpose, with more and more delay. Fair means that both feel the same hit, and that it is the hit they would have felt side by side on one computer.
var room: FakeRoom
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var o := OS.get_cmdline_user_args()
	for kind: String in ["behind", "side", "brake"]:
		if o.size() and kind != o[0]: continue
		for ms: float in [0.0, 30.0, 60.0, 100.0, 150.0]:
			var a := []; var b := []; var missed := 0; var twice := 0; var ghosts := 0
			for n in 5:
				var q: Array = await once(kind, ms / 1000.0, n)
				a.append(q[0]); b.append(q[1]); if q[0] > 0.6 and q[1] < 0.3 or q[1] > 0.6 and q[0] < 0.3: missed += 1
			print("%-6s %3d ms ping: hitter changes by %s m/s, the other by %s, felt by one only: %d of 5" % [kind, ms * 2.0, a.map(func(x: float) -> String: return "%.1f" % x), b.map(func(x: float) -> String: return "%.1f" % x), missed])
	quit()
func once(kind: String, lag: float, n: int) -> Array:
	seed(n + 1); room = FakeRoom.new(); var hold := Node.new(); root.add_child(hold)
	var a := TestPlayer.new(hold, room, "Ada%d" % n, lag, lag * 0.15); var b := TestPlayer.new(hold, room, "Ben%d" % n, lag, lag * 0.15); var ps := [a, b]; var dt := 1.0 / 60
	a.link.join({name = "Ada"}); for k in 60: room.step(dt)
	b.link.join({name = "Ben"}); for k in 60: room.step(dt)
	a.net.cfg.cars = 0; a.net.cfg.laps = 3; a.net.cfg.damage = false
	for k in 120: room.step(dt); for p: TestPlayer in ps: p.step(dt)
	a.net.start(); var guard := 0
	while ps.any(func(p: TestPlayer) -> bool: return not p.in_race or p.race.phase != Race.GREEN) and guard < 2400: guard += 1; room.step(dt); for p: TestPlayer in ps: p.step(dt)
	# Put them on the straight: Ada behind or beside Ben
	var tr := TestPlayer.track; var s0 := 60.0; var va := 20.0 if kind != "behind" else 23.0; var vb := 20.0 if kind != "behind" else 18.0
	var sa := s0 - (9.0 + n * 0.3 if kind == "behind" else (6.0 + n * 0.4 if kind == "brake" else 0.0)); var lat := tr.at(tr.line, s0)
	for q: Array in [[a, sa, va, 0.0 if kind != "side" else 2.4], [b, s0, vb, 0.0]]:
		var m: Racer = q[0].race.me; m.sim.reset(tr.place(q[1], lat + q[3]), tr.heading(q[1])); m.sim.vel = m.sim.forward() * float(q[2]); m.sim.axle = q[2] / KartSim.RADIUS_R; m.sim.rpm = 11000.0; m.s = fposmod(q[1], tr.length); m.done = m.s; m.pit = Racer.TRACK; m.ghost = 0.0; m.wait = 0.0; m.sim.held = false
	var felt := {a: 0.0, b: 0.0}
	for f in 170:
		if f < 29: for p: TestPlayer in ps: for k: FarKart in p.net._far.values(): k.k = []      # They were moved by hand, which nobody would believe
		for p: TestPlayer in ps:
			var m := p.race.me; m.ai = null; m.sim.throttle = 0.5; m.sim.brake = 0.0; m.spun = false
			m.sim.steer = 0.0; var d := AiDriver.new(m.sim); d.offset = 0.0; d.want_offset = 0.0
			if f > 30 and kind == "brake" and p == b: m.sim.throttle = 0.0; m.sim.brake = 0.7
			var side := 2.4 - minf(maxf(f - 30, 0) * 0.055, 3.4) if kind == "side" and p == a else 0.0
			d.steer_to(tr.place(tr.locate(m.sim.pos, m.sim.at).x + 6.0, lat + side), dt)
			if f <= 30 and kind == "behind": m.sim.vel = m.sim.vel.normalized() * (23.0 if p == a else 18.0)
			elif f <= 30 and kind == "brake": m.sim.vel = m.sim.vel.normalized() * 20.0
			m.set_meta("before", m.sim.vel)
		room.step(dt)
		for p: TestPlayer in ps:
			if p.net.has_method("duty"): p.net.duty(dt)
			var m := p.race.me; var v0 := m.sim.vel; p.net.tick(dt); var late := m.sim.vel - v0      # What a message from the other one did
			m.ai = null; var c0 := p.race._contacts_felt if "_contacts_felt" in p.race else 0.0; p.race.step(dt); felt[p] += late.length() + (p.race._contacts_felt - c0 if "_contacts_felt" in p.race else 0.0)
	hold.queue_free(); await process_frame
	return [felt[a], felt[b]]
