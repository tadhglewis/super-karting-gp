extends SceneTree
## godot --headless --path godot -s test/net/smooth.gd -- [ms one way of who watches] [of who drives]: how evenly someone else's kart moves on a screen that draws its frames as unevenly as browsers do. The other tests go on by exactly one step at a time, which hides this.
const FRAMES := [1, 1, 2, 1, 1, 2, 1, 1, 1, 2, 2, 1, 1, 1, 3, 1, 1, 2, 1, 2, 1, 1]      ## How many sixtieths of a second each frame takes, much as in a recording of a real race
func _init() -> void: _go.call_deferred()
func pct(a: Array, q: float) -> float: a.sort(); return a[mini(int(a.size() * q), a.size() - 1)]
func _go() -> void:
	var o := OS.get_cmdline_user_args(); seed(5); var room := FakeRoom.new(); var hold := Node.new(); root.add_child(hold); var dt := 1.0 / 60
	var a := TestPlayer.new(hold, room, "Ada", (float(o[0]) if o.size() > 0 else 100.0) / 1000.0); var b := TestPlayer.new(hold, room, "Ben", (float(o[1]) if o.size() > 1 else 55.0) / 1000.0); var ps := [a, b]
	a.link.join({name = "Ada"}); for k in 60: room.step(dt)
	b.link.join({name = "Ben"}); for k in 60: room.step(dt)
	a.net.cfg.cars = 0; a.net.cfg.laps = 3; a.net.cfg.damage = false
	for k in 120: room.step(dt); for p: TestPlayer in ps: p.step(dt)
	a.net.start(); var guard := 0
	while ps.any(func(p: TestPlayer) -> bool: return not p.in_race or p.race.phase != Race.GREEN) and guard < 2400: guard += 1; room.step(dt); for p: TestPlayer in ps: p.step(dt)
	var due := {a: room.time, b: room.time}; var took := {a: dt, b: dt}; var left := {a: 0.0, b: 0.0}; var n := {a: 0, b: 7}; var seen := []; var until := room.time + 30.0
	while room.time < until:
		var p: TestPlayer = a if due[a] <= due[b] else b; room.step(maxf(due[p] - room.time, 0.0)); left[p] += took[p]
		while left[p] >= dt:      # All the steps of one frame run at the same moment
			left[p] -= dt; for r in p.race.racers: r.set_meta("was", r.pose().origin)
			p.step(dt)
		if p == a: var two := [room.time]; for r: Racer in [a.of("Ben"), a.race.me]: two.append((r.get_meta("was", r.pose().origin) as Vector3).lerp(r.pose().origin, left[p] / dt)); seen.append_array([two])
		n[p] += 1; took[p] = FRAMES[n[p] % FRAMES.size()] * dt * randf_range(0.9, 1.1); due[p] += took[p]
	# How far each place is from a smooth curve through the ones around it
	var off := [[], []]
	for i in range(200, seen.size() - 12): for q in 2:
		var m := [0.0, 0.0, 0.0, 0.0, 0.0]; var y := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		for k in range(i - 10, i + 11):
			var t: float = seen[k][0] - seen[i][0]; if absf(t) > 0.15: continue
			for e in 5: m[e] += pow(t, e)
			for e in 3: y[e] += (seen[k][1 + q] - seen[i][1 + q]) * pow(t, e)
		var c0: float = m[2] * m[4] - m[3] * m[3]; var c1: float = m[1] * m[4] - m[3] * m[2]; var c2: float = m[1] * m[3] - m[2] * m[2]; var det: float = m[0] * c0 - m[1] * c1 + m[2] * c2
		if m[0] >= 6.0 and absf(det) > 1e-14: off[q].append(((y[0] * c0 - y[1] * c1 + y[2] * c2) / det).length() * 100.0)
	if pct(off[0], 0.95) > 6.0: print("FAIL  the other kart shakes")
	print("the other kart shakes by %.1f cm typical, %.1f worst 5%%; my own by %.1f and %.1f" % [pct(off[0], 0.5), pct(off[0], 0.95), pct(off[1], 0.5), pct(off[1], 0.95)]); quit()
