extends SceneTree
## godot --headless --path godot -s test/net/fight.gd -- [ms one way of Ada] [of Ben] [jitter] [weave, stop, rub, ram or slow]: two players who fight for five seconds, as friends do. after.gd and bump.gd only know single hits. It says how wrong each sees the other, and how much they shove each other. That should be about the same with and without delay.
const MOST := {weave = 30.0, stop = 25.0, rub = 30.0, ram = 45.0, slow = 50.0}      ## Degrees in the worst 5%
var room: FakeRoom
func _init() -> void: _go.call_deferred()
func pct(a: Array, q: float) -> float:
	if a.is_empty(): return 0.0
	a.sort(); return a[mini(int(a.size() * q), a.size() - 1)]
func _go() -> void:
	var o := OS.get_cmdline_user_args(); var x := float(o[0]) if o.size() > 0 else 100.0; var y := float(o[1]) if o.size() > 1 else 55.0; var jit := float(o[2]) if o.size() > 2 else 8.0
	for kind: String in MOST:
		if o.size() > 3 and kind != o[3]: continue
		var s := {turn = [], off = [], shove = [], late = [], mine = [], theirs = []}
		for n in 12: await once(kind, x / 1000.0, y / 1000.0, jit / 1000.0, n, s)
		var wrong: float = s.turn.filter(func(v: float) -> bool: return v > 20.0).size() * 100.0 / maxf(s.turn.size(), 1.0); var apart := 0.0; var all := 0.0
		for i in s.mine.size(): apart += absf(s.mine[i] - s.theirs[i]); all += s.mine[i] + s.theirs[i]
		if pct(s.turn, 0.95) > MOST[kind] or pct(s.off, 0.95) > 1.3: print("FAIL  %s: others see the kart far from how it is" % kind)
		print("%-5s turned wrong by %4.1f deg typical, %4.1f worst 5%%, over 20 deg %2.0f%% of the time; place off %.2f m typical, %.2f worst 5%%; shoves %4.1f m/s for each fight, %4.1f of it late; one got %2.0f%% more than the other" % [kind, pct(s.turn, 0.5), pct(s.turn, 0.95), wrong, pct(s.off, 0.5), pct(s.off, 0.95), s.shove.reduce(func(a: float, b: float) -> float: return a + b) / 12.0, s.late.reduce(func(a: float, b: float) -> float: return a + b) / 12.0, 200.0 * apart / maxf(all, 0.1)])
	quit()
func once(kind: String, la: float, lb: float, jit: float, n: int, out: Dictionary) -> void:
	seed(n + 1); room = FakeRoom.new(); var hold := Node.new(); root.add_child(hold)
	var a := TestPlayer.new(hold, room, "Ada%d" % n, la, jit); var b := TestPlayer.new(hold, room, "Ben%d" % n, lb, jit); var ps := [a, b]; var dt := 1.0 / 60
	a.link.join({name = "Ada"}); for k in 60: room.step(dt)
	b.link.join({name = "Ben"}); for k in 60: room.step(dt)
	a.net.cfg.cars = 0; a.net.cfg.laps = 3; a.net.cfg.damage = false
	for k in 120: room.step(dt); for p: TestPlayer in ps: p.step(dt)
	a.net.start(); var guard := 0
	while ps.any(func(p: TestPlayer) -> bool: return not p.in_race or p.race.phase != Race.GREEN) and guard < 2400: guard += 1; room.step(dt); for p: TestPlayer in ps: p.step(dt)
	var tr := TestPlayer.track; var s0 := 60.0 + n * 7.0; var lat := tr.at(tr.line, s0); var slow := kind == "slow"
	for q: Array in [[a, s0 - (0.0 if slow else 5.0), 1.8, 4.0 if slow else 21.0], [b, s0, 0.0, 4.0 if slow else 20.0]]:
		var m: Racer = q[0].race.me; m.sim.reset(tr.place(q[1], lat + q[2]), tr.heading(q[1])); m.sim.vel = m.sim.forward() * float(q[3]); m.sim.axle = q[3] / KartSim.RADIUS_R; m.sim.rpm = 11000.0; m.s = fposmod(q[1], tr.length); m.done = m.s; m.pit = Racer.TRACK; m.ghost = 0.0; m.wait = 0.0; m.sim.held = false
	var got := {a: 0.0, b: 0.0}; var late := 0.0
	for f in 330:
		if f < 29: for p: TestPlayer in ps: for k: FarKart in p.net._far.values(): k.k = []      # They were moved by hand, which nobody would believe
		for p: TestPlayer in ps:
			var m := p.race.me; var e := p.of((b if p == a else a).link.id); m.ai = null; m.sim.calm = 0.85; m.spun = false; m.sim.brake = 0.0; var to := (e.sim.pos - m.sim.pos).dot(m.sim.basis.x)
			var here := tr.locate(m.sim.pos, m.sim.at); var there := tr.locate(e.sim.pos, e.sim.at); var gap := there.x - here.x; var d := AiDriver.new(m.sim); d.offset = 0.0; d.want_offset = 0.0; var want := lat
			if f > 30: want = there.y + (sin(f * 0.06) * 2.5 if kind == "weave" and p == b else 0.0)
			m.sim.steer = 0.0; d.steer_to(tr.place(here.x + 5.0, want), dt); m.sim.throttle = clampf(0.55 + gap * 0.25, 0.0, 1.0) if p == a else 0.55
			if f <= 30: continue
			if kind == "ram" and p == b and absf(gap) < 3.0: m.sim.steer = clampf(to * 1.2, -1.0, 1.0)
			elif kind == "stop" and p == b and int(f / 50.0) % 2 == 1: m.sim.throttle = 0.0; m.sim.brake = 0.6
			elif slow: m.sim.steer = (1.0 if int(f / 70.0) % 2 == 0 else -1.0) if p == b else clampf(to, -1.0, 1.0); m.sim.throttle = 1.0 if p == b else 0.6; m.sim.puncture[1] = 1.0; m.sim.puncture[2] = 1.0
			elif gap < -3.0 and p == a: m.sim.brake = 0.3
		var before := {}; for p: TestPlayer in ps: before[p] = p.race.me.sim.vel
		room.step(dt)
		for p: TestPlayer in ps:
			p.net.duty(dt); p.net.tick(dt); var m := p.race.me; var told := (m.sim.vel - before[p] as Vector3).length(); m.ai = null; var c0 := p.race._contacts_felt; p.race.step(dt)
			if f > 30: late += told; got[p] += told + p.race._contacts_felt - c0
		if f < 36: continue
		for q: Array in [[a, b], [b, a]]:
			var r: Racer = q[0].of(q[1].link.id); var m: Racer = q[1].race.me; if r.sim.pos.distance_to(q[0].race.me.sim.pos) > 6.0: continue
			out.turn.append(rad_to_deg(absf(angle_difference(m.sim.basis.get_euler().y, r.sim.basis.get_euler().y)))); out.off.append(r.sim.pos.distance_to(m.sim.pos))
	out.shove.append(got[a] + got[b]); out.late.append(late); out.mine.append(got[a]); out.theirs.append(got[b]); hold.queue_free(); await process_frame
