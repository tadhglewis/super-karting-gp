extends SceneTree
## godot --headless --path godot -s test/net/after.gd -- [ms one way of the hitter] [of the other] [jitter] [loss %] [behind, side, brake or corner]: what each player sees of the other kart in the 1.2 seconds after they hit each other. It should be the same as what is true at that moment. Without anything it takes a player in Melbourne and one in Bangkok.
var room: FakeRoom
var seen: Array = []
func _init() -> void: _go.call_deferred()
func pct(a: Array, q: float) -> float:
	if a.is_empty(): return 0.0
	a.sort(); return a[mini(int(a.size() * q), a.size() - 1)]
func _go() -> void:
	var o := OS.get_cmdline_user_args(); var x := float(o[0]) if o.size() > 0 else 55.0; var y := float(o[1]) if o.size() > 1 else 18.0; var jit := float(o[2]) if o.size() > 2 else 8.0; var loss := float(o[3]) if o.size() > 3 else 0.0
	for kind: String in ["behind", "side", "brake", "corner"]:
		if o.size() > 4 and kind != o[4]: continue
		var turn := []; var top := []; var off := []; var rate := []; var real := []; var jump := []
		for n in 12:
			seen = []; await once(kind, x / 1000.0, y / 1000.0, jit / 1000.0, loss / 100.0, n); var worst := 0.0; var truth := 0.0
			for q: Array in seen: turn.append(q[0]); off.append(q[1]); jump.append(q[3]); worst = maxf(worst, q[0]); truth = maxf(truth, q[2])
			top.append(worst); real.append(truth)
		if pct(turn, 0.95) > 30.0 or pct(off, 0.95) > 1.0: print("FAIL  %s: others see the kart far from how it is" % kind)
		print("%-6s turned wrong by %4.1f deg typical, %4.1f worst 5%%, worst of each hit %s; place off %.2f m typical, %.2f worst 5%%; jumps %3.0f cm worst 1%%; the kart really slid %s" % [kind, pct(turn, 0.5), pct(turn, 0.95), " ".join(top.map(func(v: float) -> String: return "%.0f" % v)), pct(off, 0.5), pct(off, 0.95), pct(jump, 0.99), " ".join(real.map(func(v: float) -> String: return "%.0f" % v))])
	quit()
func once(kind: String, la: float, lb: float, jit: float, loss: float, n: int) -> Array:
	seed(n + 1); room = FakeRoom.new(); var hold := Node.new(); root.add_child(hold)
	var a := TestPlayer.new(hold, room, "Ada%d" % n, la, jit, loss); var b := TestPlayer.new(hold, room, "Ben%d" % n, lb, jit, loss); var ps := [a, b]; var dt := 1.0 / 60
	a.link.join({name = "Ada"}); for k in 60: room.step(dt)
	b.link.join({name = "Ben"}); for k in 60: room.step(dt)
	a.net.cfg.cars = 0; a.net.cfg.laps = 3; a.net.cfg.damage = false
	for k in 120: room.step(dt); for p: TestPlayer in ps: p.step(dt)
	a.net.start(); var guard := 0
	while ps.any(func(p: TestPlayer) -> bool: return not p.in_race or p.race.phase != Race.GREEN) and guard < 2400: guard += 1; room.step(dt); for p: TestPlayer in ps: p.step(dt)
	# Put them on the straight: Ada behind or beside Ben
	var tr := TestPlayer.track; var s0 := 60.0; var va := 20.0 if kind != "behind" else 23.0; var vb := 20.0 if kind != "behind" else 18.0
	var sa := s0 - (9.0 + n * 0.3 if kind == "behind" else (6.0 + n * 0.4 if kind == "brake" else (1.1 if kind == "corner" else 0.0))); var lat := tr.at(tr.line, s0)
	for q: Array in [[a, sa, va, 2.4 if kind in ["side", "corner"] else 0.0], [b, s0, vb, 0.0]]:
		var m: Racer = q[0].race.me; m.sim.reset(tr.place(q[1], lat + q[3]), tr.heading(q[1])); m.sim.vel = m.sim.forward() * float(q[2]); m.sim.axle = q[2] / KartSim.RADIUS_R; m.sim.rpm = 11000.0; m.s = fposmod(q[1], tr.length); m.done = m.s; m.pit = Racer.TRACK; m.ghost = 0.0; m.wait = 0.0; m.sim.held = false
	var felt := {a: 0.0, b: 0.0}
	var at := -1; var was := {}
	for f in 210:
		if f < 29: for p: TestPlayer in ps: for k: FarKart in p.net._far.values(): k.k = []      # They were moved by hand, which nobody would believe
		for p: TestPlayer in ps:
			var m := p.race.me; m.ai = null; m.sim.calm = 0.85; m.sim.throttle = 0.5; m.sim.brake = 0.0; m.spun = false
			m.sim.steer = 0.0; var d := AiDriver.new(m.sim); d.offset = 0.0; d.want_offset = 0.0
			if f > 30 and kind == "brake" and p == b: m.sim.throttle = 0.0; m.sim.brake = 0.7
			var side := 2.4 - minf(maxf(f - 30, 0) * (0.055 if kind == "side" else 0.12), 3.4) if kind in ["side", "corner"] and p == a else 0.0
			d.steer_to(tr.place(tr.locate(m.sim.pos, m.sim.at).x + 6.0, lat + side), dt)
			if f <= 30 and kind == "behind": m.sim.vel = m.sim.vel.normalized() * (23.0 if p == a else 18.0)
			elif f <= 30 and kind == "brake": m.sim.vel = m.sim.vel.normalized() * 20.0
			m.set_meta("before", m.sim.vel)
		room.step(dt)
		for p: TestPlayer in ps:
			if p.net.has_method("duty"): p.net.duty(dt)
			var m := p.race.me; var v0 := m.sim.vel; p.net.tick(dt); var late := m.sim.vel - v0      # What a message from the other one did
			m.ai = null; var c0 := p.race._contacts_felt if "_contacts_felt" in p.race else 0.0; p.race.step(dt); felt[p] += late.length() + (p.race._contacts_felt - c0 if "_contacts_felt" in p.race else 0.0)
		if at < 0 and f > 30 and felt[a] + felt[b] > 0.5: at = f
		for q: Array in [[a, b], [b, a]]:
			var r: Racer = q[0].of(q[1].link.id); var m: Racer = q[1].race.me; var w: Array = was.get(q[0], []); was[q[0]] = [r.sim.pos, m.sim.pos]
			if at >= 0 and f - at < 72: seen.append([rad_to_deg(absf(angle_difference(r.sim.basis.get_euler().y, m.sim.basis.get_euler().y))), r.sim.pos.distance_to(m.sim.pos), rad_to_deg(m.sim.forward().angle_to(m.sim.vel)) if m.sim.speed() > 3.0 else 0.0, (r.sim.pos - w[0] - m.sim.pos + w[1]).length() * 100.0 if w else 0.0])
	hold.queue_free(); await process_frame
	return [felt[a], felt[b]]
