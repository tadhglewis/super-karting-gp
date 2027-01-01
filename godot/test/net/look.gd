extends SceneTree
## godot --headless --path godot -s test/net/look.gd -- [ms one way of who watches] [of the other] [jitter] [loss %] [kind, or all] [worst]: how someone else's kart looks, next to where it really is, in everything that two players do to each other. It measures what a player would notice:
## how far it is from its place, how far it's turned wrong, how much it jolts, whether it's inside yours, and how hard you get shoved while nobody seems to touch you.
const FRAMES := [1, 1, 2, 1, 1, 2, 1, 1, 1, 2, 2, 1, 1, 1, 3, 1, 1, 2, 1, 2, 1, 1]      ## How many sixtieths of a second each frame takes, much as in a recording of a real race
## Where Ada starts next to Ben: metres ahead, metres to the left, her speed, his speed, and where on the lap
const KINDS := {
	follow = [-7.0, 0.3, 20.0, 20.0, 125.0], behind = [-9.0, 0.3, 23.0, 18.0, 125.0], side = [-0.4, 2.6, 20.0, 20.0, 125.0], brake = [-5.0, 0.3, 20.0, 20.0, 125.0], rub = [-1.0, 2.0, 20.0, 20.0, 125.0],
	weave = [-3.0, 0.5, 20.0, 20.0, 125.0], swerve = [0.4, 2.2, 20.0, 20.0, 125.0], corner = [-1.6, 3.0, 21.0, 20.0, 125.0], parked = [-16.0, 0.4, 15.0, 0.0, 125.0], wall = [-0.5, 2.0, 18.0, 18.0, 125.0], laps = [-4.0, 1.5, 15.0, 15.0, 560.0], slow = [-3.0, 0.5, 5.0, 5.0, 125.0]}
var lag := Vector2(0.1, 0.055); var jit := 0.008; var loss := 0.0
func _init() -> void: _go.call_deferred()
func pct(a: Array, q: float) -> float:
	if a.is_empty(): return 0.0
	a.sort(); return a[mini(int(a.size() * q), a.size() - 1)]
func between(r: Racer, f: float) -> Transform3D: var now := r.pose(); return (r.get_meta("was", now) as Transform3D).interpolate_with(now, f)
func flat(v: Vector3) -> Vector3: v.y = 0.0; return v
func deep(p: Transform3D, q: Transform3D) -> float:
	# With air between them: how far they'd have to move together
	var in_ := Race.overlap(p.origin, p.basis.z, q.origin, q.basis.z); if in_: return in_[0]
	var to := flat(q.origin - p.origin); for i in range(1, 9): if Race.overlap(p.origin + to.normalized() * i * 0.1, p.basis.z, q.origin, q.basis.z): return -i * 0.1 + 0.05
	return -9.0
func _go() -> void:
	OS.set_environment("TRACK", "melbourne")      # It has a long straight
	var o := OS.get_cmdline_user_args(); if o.size() > 1: lag = Vector2(float(o[0]), float(o[1])) / 1000.0
	if o.size() > 3: jit = float(o[2]) / 1000.0; loss = float(o[3]) / 100.0
	for kind: String in KINDS:
		if o.size() > 4 and kind != o[4] and o[4] != "all": continue
		var jolt := []; var real := []; var inside := []; var off := []; var turn := []; var out_of_nowhere := []; var worst := [0.0, 0, 0.0]
		for n in (6 if o else 3):
			var both := await once(kind, n)
			for seen: Array in both:
				var v := Vector3.INF; var w := Vector3.INF; var nowhere := 0.0
				for i in seen.size():
					var q: Array = seen[i]; var mine: Transform3D = q[0]; var far: Transform3D = q[1]; var truth: Transform3D = q[3]; off.append(flat(far.origin - truth.origin).length()); inside.append(maxf(deep(mine, far), 0.0))
					var t := rad_to_deg(absf(angle_difference(far.basis.get_euler().y, truth.basis.get_euler().y))); turn.append(t); if t > worst[0]: worst = [t, n, q[2] - seen[0][2]]
					if q[4] > 0.0 and range(maxi(i - 2, 0), mini(i + 8, seen.size())).all(func(x: int) -> bool: return deep(seen[x][0], seen[x][1]) < -0.15): nowhere += q[4]      # Nobody touches it then, or within a tenth of a second
					if i == 0: continue
					var dt: float = q[2] - seen[i - 1][2]; var now: Vector3 = flat(far.origin - seen[i - 1][1].origin) / dt; var is_ := flat(truth.origin - seen[i - 1][3].origin) / dt
					if v != Vector3.INF: jolt.append((now - v).length()); real.append((is_ - w).length())
					v = now; w = is_
				out_of_nowhere.append(nowhere)
		var bad := pct(jolt, 0.99) > 4.5 or pct(inside, 0.99) > 0.1 or pct(off, 0.95) > 1.2 or pct(turn, 0.95) > 28.0
		print("%s%-7s place off %.2f m typical, %.2f worst 5%%, %.2f ever; turned wrong %4.1f, %4.1f, %4.1f deg; jolts %.1f m/s worst 5%%, %.1f worst 1%% (really %.1f, %.1f); shoved from nowhere %.1f m/s each time; %.0f cm inside mine at worst%s" % ["FAIL  " if bad else "", kind, pct(off, 0.5), pct(off, 0.95), off.max(), pct(turn, 0.5), pct(turn, 0.95), turn.max(), pct(jolt, 0.95), pct(jolt, 0.99), pct(real, 0.95), pct(real, 0.99), out_of_nowhere.reduce(func(x: float, y: float) -> float: return x + y) / out_of_nowhere.size(), inside.max() * 100.0, "; worst turn in run %d at %.2f s" % [worst[1], worst[2]] if o.size() > 5 else ""])
	quit()
func once(kind: String, n: int) -> Array:
	seed(n + 1); var room := FakeRoom.new(); var hold := Node.new(); root.add_child(hold); var dt := 1.0 / 60; var rec := {}
	var a := TestPlayer.new(hold, room, "Ada%d" % n, lag.x, jit); var b := TestPlayer.new(hold, room, "Ben%d" % n, lag.y, jit); var ps := [a, b]
	a.link.join({name = "Ada"}); for k in 60: room.step(dt)
	b.link.join({name = "Ben"}); for k in 60: room.step(dt)
	a.net.cfg.cars = 0; a.net.cfg.laps = 3; a.net.cfg.damage = false
	for k in 120: room.step(dt); for p: TestPlayer in ps: p.step(dt)
	a.net.start(); var guard := 0
	while ps.any(func(p: TestPlayer) -> bool: return not p.in_race or p.race.phase != Race.GREEN) and guard < 2400: guard += 1; room.step(dt); for p: TestPlayer in ps: p.step(dt)
	var tr := TestPlayer.track; var start: Array = KINDS[kind]; var s0: float = start[4] + n * 3.0; var base := 0.0; var mind := {}
	var put := func(m: Racer, s: float, off: float, speed: float) -> void: m.sim.reset(tr.place(s, base + off), tr.heading(s)); m.sim.vel = m.sim.forward() * speed; m.sim.axle = speed / KartSim.RADIUS_R; m.sim.rpm = 11000.0; m.s = fposmod(s, tr.length); m.done = m.s; m.pit = Racer.TRACK; m.ghost = 0.0; m.wait = 0.0; m.sim.held = false
	put.call(a.race.me, s0 + start[0], start[1], start[2]); put.call(b.race.me, s0, 0.0, start[3]); for p: TestPlayer in ps: rec[p] = []; mind[p] = AiDriver.new(p.race.me.sim, 0.9 if p == a else 0.84)
	a.link.loss = loss; b.link.loss = loss
	var due := {a: room.time, b: room.time}; var took := {a: dt, b: dt}; var left := {a: 0.0, b: 0.0}; var fr := {a: 0, b: 0}; var ticks := {a: 0, b: 0}; var t0 := room.time
	var told := {a: 0.0, b: 0.0}
	while room.time < t0 + 6.0:
		var p: TestPlayer = a if due[a] <= due[b] else b
		var v0 := {}; for z: TestPlayer in ps: v0[z] = z.race.me.sim.vel
		room.step(maxf(due[p] - room.time, 0.0)); for z: TestPlayer in ps: told[z] += (z.race.me.sim.vel - v0[z] as Vector3).length()
		left[p] += took[p]
		while left[p] >= dt - 1e-6:
			left[p] -= dt; for r in p.race.racers: r.set_meta("was", r.pose())
			var m := p.race.me; var e := p.of((b if p == a else a).link.id); var f: int = ticks[p]; ticks[p] += 1; m.ai = null; m.spun = false; m.sim.brake = 0.0; m.sim.calm = 0.85
			if f < 45: for k: FarKart in p.net._far.values(): k.k = []
			var here := tr.locate(m.sim.pos, m.sim.at); var there := tr.locate(e.sim.pos, e.sim.at); var gap := there.x - here.x; var d := AiDriver.new(m.sim); d.offset = 0.0; d.want_offset = 0.0; var want := base; var gas := 0.55; var brake := 0.0; var t := f / 60.0
			match kind:      # Ada drives at Ben. Ben drives straight, brakes, or moves over
				"follow": gas = 0.55 if p == b else clampf(0.55 + (gap - 6.0) * 0.1, 0.0, 1.0); want = base + sin(t * 1.5) * 1.5
				"behind": if p == a: want = base + 0.3; gas = 1.0 if fmod(t, 2.0) > 0.9 or t < 1.2 else 0.2
				"side": if p == a: var x := fmod(t, 1.8); want = base + (2.6 if x < 0.9 else -0.2); gas = clampf(0.6 + gap * 0.5, 0.0, 1.0)
				"brake": if p == a: want = base + 0.3; gas = clampf(0.55 + gap * 0.25, 0.0, 1.0)
				"weave": want = base + sin(t * 3.6) * 2.2 if p == b else there.y; if p == a: gas = clampf(0.55 + (gap - 1.5) * 0.25, 0.0, 1.0)
				"swerve": if p == b: want = base + (2.6 if fmod(t, 1.6) > 1.0 else 0.0)
				"corner": if p == a: want = there.y + (0.9 if fmod(t, 2.2) < 1.0 else 2.2); gas = clampf(0.6 + (gap - 1.5) * 0.5, 0.0, 1.0)
				"wall": want = base + (4.0 if p == a else 9.0) if fmod(t, 2.4) > 0.8 else base
				"parked": if p == b: gas = 0.0; brake = 1.0
				"slow": gas = 0.7 if p == a else (0.6 if fmod(t, 1.4) > 0.6 else 0.1); if p == b: want = base + sin(t * 2.0) * 2.5
				"rub": want = base + (1.6 if p == a else 0.5) * (1.0 if sin(t * 3.0) > 0.0 else 0.4); if p == a: gas = clampf(0.6 + gap * 0.5, 0.0, 1.0)
			if kind == "brake" and p == b and t > 0.7 and fmod(t, 1.7) > 1.0: gas = 0.0; brake = 0.6
			if kind == "laps" and f > 46: mind[p].drive(dt)
			else: m.sim.steer = 0.0; d.steer_to(tr.place(here.x + 7.0, want), dt); m.sim.throttle = gas; m.sim.brake = brake
			if f < 46: m.sim.vel = m.sim.forward() * float(start[2 if p == a else 3])
			p.net.duty(dt); p.net.tick(dt); m.ai = null; p.race.step(dt); p.net.draw(dt)
		var z: TestPlayer = b if p == a else a; var far := p.of(z.link.id)
		if ticks[p] > 62: rec[p].append([between(p.race.me, left[p] / dt), between(far, left[p] / dt), room.time, between(z.race.me, clampf((left[z] + room.time - due[z] + took[z]) / dt, 0.0, 4.0)), told[p]])
		told[p] = 0.0
		fr[p] += 1; took[p] = FRAMES[fr[p] % FRAMES.size()] * dt; due[p] += took[p]
	hold.queue_free(); await process_frame; return rec.values()
