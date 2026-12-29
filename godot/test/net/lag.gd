extends SceneTree
## godot --headless --path godot -s test/net/lag.gd -- <ms to the server, one way: half the ping> [jitter ms] [loss %] [seconds] [players]
## A race with several players, each on a connection of its own: how far off everyone sees the others, how smooth they move, and whether both drivers feel the same hit.
var room := FakeRoom.new()
var ps: Array[TestPlayer] = []
func _init() -> void: _go.call_deferred()
func pct(a: Array, q: float) -> float:
	if a.is_empty(): return 0.0
	a.sort(); return a[mini(int(a.size() * q), a.size() - 1)]
func _go() -> void:
	seed(5); var o := OS.get_cmdline_user_args(); var d := float(o[0]) / 1000.0; var j := (float(o[1]) if o.size() > 1 else d * 100.0) / 1000.0; var loss := (float(o[2]) if o.size() > 2 else 0.0) / 100.0; var secs := float(o[3]) if o.size() > 3 else 60.0; var count := int(o[4]) if o.size() > 4 else 4
	for i in count: var p := TestPlayer.new(root, room, ["Ada", "Ben", "Cat", "Dan", "Eve", "Fay", "Gus", "Hal"][i], d * [1.0, 0.7, 1.4, 0.4, 1.2, 0.9, 1.1, 0.6][i], j, loss); ps.append(p); p.link.join({name = p.name}); for k in 30: room.step(1.0 / 60)
	ps[0].net.cfg.cars = 8; ps[0].net.cfg.laps = 3
	for k in 90: room.step(1.0 / 60); for p in ps: p.step(1.0 / 60)
	ps[0].net.start(); var err := []; var jump := []; var bump := []; var began := Time.get_ticks_msec(); var hits := {}
	for p in ps: p.race.hit.connect(func(at: Vector3, hard: float, kind: int, _m: bool) -> void: if kind == 4 and hard > 1.0: hits[p.name] = hits.get(p.name, 0) + 1)
	var f := 0
	while f < secs * 60:
		room.step(1.0 / 60); for p in ps: p.step(1.0 / 60)
		if ps[0].race.phase != Race.GREEN: if ps[0].race.phase == Race.OVER: break
		if ps.any(func(p: TestPlayer) -> bool: return p.race.phase != Race.GREEN): continue
		f += 1
		for v in ps: for s in ps:
			if v == s: continue
			var r := v.of(s.link.id); var truth := s.race.me; var was: Array = v.seen.get(s.name, [])
			err.append(r.sim.pos.distance_to(truth.sim.pos))
			if was.size() == 2: jump.append((r.sim.pos - was[0] - (truth.sim.pos - was[1])).length() * 100.0)
			v.seen[s.name] = [r.sim.pos, truth.sim.pos]
	print("ping %d ms, jitter %d, loss %.0f%%: seen off by %.2f m typical, %.2f m worst 5%%, %.2f m worst 0.1%%; moves differently from the truth by %.1f cm a frame typical, %.1f worst 5%%, %.0f worst 0.1%%" % [d * 2000, j * 1000, loss * 100, pct(err, 0.5), pct(err, 0.95), pct(err, 0.999), pct(jump, 0.5), pct(jump, 0.95), pct(jump, 0.999)])
	print("  hits over 1 m/s seen by each: ", hits, "  server sends %.0f KB/s for %d players, %.1f ms a step for all" % [room.bytes / (f / 60.0) / 1000.0, ps.size(), float(Time.get_ticks_msec() - began) / f])
	quit()
