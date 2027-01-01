extends SceneTree
## godot --headless --path godot -s test/net/look.gd -- [ms one way of who watches] [of the other]: how someone else's kart looks while you run into it: from behind, from the side, when it brakes in front of you, and door to door. A kart can't change its speed by more than a few m/s from one frame to the next, and two karts can't be in the same place.
const FRAMES := [1, 1, 2, 1, 1, 2, 1, 1, 1, 2, 2, 1, 1, 1, 3, 1, 1, 2, 1, 2, 1, 1]      ## How many sixtieths of a second each frame takes, much as in a recording of a real race
var lag := Vector2(0.1, 0.055)
func _init() -> void: _go.call_deferred()
func pct(a: Array, q: float) -> float: a.sort(); return a[mini(int(a.size() * q), a.size() - 1)]
func between(r: Racer, f: float) -> Transform3D: var now := r.pose(); return (r.get_meta("was", now) as Transform3D).interpolate_with(now, f)
func flat(v: Vector3) -> Vector3: v.y = 0.0; return v
func _go() -> void:
	OS.set_environment("TRACK", "melbourne")      # It has a long straight
	var o := OS.get_cmdline_user_args(); if o.size() > 1: lag = Vector2(float(o[0]), float(o[1])) / 1000.0
	for kind: String in ["behind", "side", "brake", "rub"]:
		var jolt := []; var deep := []; var off := []
		for n in 6:
			var seen := await once(kind, n); var v := Vector3.INF
			for i in seen.size():
				var mine: Transform3D = seen[i][0]; var far: Transform3D = seen[i][1]; var most := 0.0; off.append(flat(far.origin - seen[i][3]).length())
				for a: float in Race.CIRCLES: for b: float in Race.CIRCLES: most = maxf(most, Race.RADIUS * 2.0 - flat(far * Vector3(0, 0, a) - mine * Vector3(0, 0, b)).length())
				deep.append(most); if i == 0: continue
				var now: Vector3 = flat(far.origin - seen[i - 1][1].origin) / (seen[i][2] - seen[i - 1][2]); if v != Vector3.INF: jolt.append((now - v).length())
				v = now
		if pct(jolt, 0.99) > 2.8 or pct(deep, 0.99) > 0.05 or pct(off, 0.95) > 1.6: print("FAIL  %s: the other kart jumps about, or is inside mine" % kind)
		print("%-6s the other kart jolts by %.1f m/s in the worst 5%% of frames, %.1f worst 1%%; %.0f cm inside mine at worst; place off %.2f m typical, %.2f worst 5%%" % [kind, pct(jolt, 0.95), pct(jolt, 0.99), deep.max() * 100.0, pct(off, 0.5), pct(off, 0.95)])
	quit()
func once(kind: String, n: int) -> Array:
	seed(n + 1); var room := FakeRoom.new(); var hold := Node.new(); root.add_child(hold); var dt := 1.0 / 60; var rec := []
	var a := TestPlayer.new(hold, room, "Ada%d" % n, lag.x); var b := TestPlayer.new(hold, room, "Ben%d" % n, lag.y); var ps := [a, b]
	a.link.join({name = "Ada"}); for k in 60: room.step(dt)
	b.link.join({name = "Ben"}); for k in 60: room.step(dt)
	a.net.cfg.cars = 0; a.net.cfg.laps = 3; a.net.cfg.damage = false
	for k in 120: room.step(dt); for p: TestPlayer in ps: p.step(dt)
	a.net.start(); var guard := 0
	while ps.any(func(p: TestPlayer) -> bool: return not p.in_race or p.race.phase != Race.GREEN) and guard < 2400: guard += 1; room.step(dt); for p: TestPlayer in ps: p.step(dt)
	var tr := TestPlayer.track; var s0 := 125.0 + n * 3.0; var base := 0.0
	var start: Array = {behind = [-9.0, 0.3, 23.0, 18.0], side = [-0.4, 2.6, 20.0, 20.0], brake = [-5.0, 0.3, 20.0, 20.0], rub = [-1.0, 2.0, 20.0, 20.0]}[kind]
	var put := func(m: Racer, s: float, off: float, speed: float) -> void: m.sim.reset(tr.place(s, base + off), tr.heading(s)); m.sim.vel = m.sim.forward() * speed; m.sim.axle = speed / KartSim.RADIUS_R; m.sim.rpm = 11000.0; m.s = fposmod(s, tr.length); m.done = m.s; m.pit = Racer.TRACK; m.ghost = 0.0; m.wait = 0.0; m.sim.held = false
	put.call(a.race.me, s0 + start[0], start[1], start[2]); put.call(b.race.me, s0, 0.0, start[3])
	var due := {a: room.time, b: room.time}; var took := {a: dt, b: dt}; var left := {a: 0.0, b: 0.0}; var fr := {a: 0, b: 0}; var ticks := {a: 0, b: 0}; var t0 := room.time
	while room.time < t0 + 5.5:
		var p: TestPlayer = a if due[a] <= due[b] else b
		room.step(maxf(due[p] - room.time, 0.0))
		left[p] += took[p]
		while left[p] >= dt - 1e-6:
			left[p] -= dt; for r in p.race.racers: r.set_meta("was", r.pose())
			var m := p.race.me; var e := p.of((b if p == a else a).link.id); var f: int = ticks[p]; ticks[p] += 1; m.ai = null; m.spun = false; m.sim.brake = 0.0; m.sim.calm = 0.85
			if f < 29: for k: FarKart in p.net._far.values(): k.k = []
			var here := tr.locate(m.sim.pos, m.sim.at); var there := tr.locate(e.sim.pos, e.sim.at); var gap := there.x - here.x; var d := AiDriver.new(m.sim); d.offset = 0.0; d.want_offset = 0.0; var want := base; var gas := 0.55; var brake := 0.0; var t := f / 60.0
			match kind:      # Ada sits behind or beside Ben. Ben drives straight, brakes, or moves over
				"behind": if p == a: want = base + 0.3; gas = 1.0 if fmod(t, 2.0) > 0.9 or t < 1.2 else 0.2
				"side": if p == a: var x := fmod(t, 1.8); want = base + (2.6 if x < 0.9 else -0.2); gas = clampf(0.6 + gap * 0.5, 0.0, 1.0)
				"brake": if p == a: want = base + 0.3; gas = clampf(0.55 + gap * 0.25, 0.0, 1.0)
				"rub": want = base + (1.6 if p == a else 0.5) * (1.0 if sin(t * 3.0) > 0.0 else 0.4); if p == a: gas = clampf(0.6 + gap * 0.5, 0.0, 1.0)
			if kind == "brake" and p == b and t > 0.7 and fmod(t, 1.7) > 1.0: gas = 0.0; brake = 0.6
			m.sim.steer = 0.0; d.steer_to(tr.place(here.x + 7.0, want), dt); m.sim.throttle = gas; m.sim.brake = brake
			if f < 31: m.sim.vel = m.sim.vel.normalized() * float(start[2 if p == a else 3])
			p.net.duty(dt); p.net.tick(dt); m.ai = null; p.race.step(dt); p.net.draw(dt)
		if p == a and ticks[a] > 40: var far := a.of(b.link.id); rec.append([between(a.race.me, left[a] / dt), between(far, left[a] / dt), room.time, b.race.me.sim.pos])
		fr[p] += 1; took[p] = FRAMES[fr[p] % FRAMES.size()] * dt if p == a else dt; due[p] += took[p]
	hold.queue_free(); await process_frame; return rec
