extends SceneTree
## godot --headless -s test/field.gd -- <laps> <level> <races> <my pace> [karts] [first]: whole races against a person who drives a little quicker or slower than the level (-0.02 to 0.02).
## How far apart is the field, is there somebody to race, who wins, and how often do they go past each other, hit each other or make a mistake? TRACK=<id> is another track, GEARS=1 the kart with gears, SKY=2 rain, EASE=0.03 rivals that much slower, SHOW=1 prints each race.
func _init() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); var karts := int(o[4]) if o.size() > 4 else 8; var first := int(o[5]) if o.size() > 5 else 0; var show := OS.get_environment("SHOW") != ""
	var hits := [0, 0, 0, 0]; r.hit.connect(func(_p: Vector3, h: float, k: int, mine: bool) -> void: if k == 4 and h > 2.0: hits[0] += 1; hits[1] += int(h > 3.5); hits[2] += int(mine))
	var feuds := [0, 0, 0]; r.said.connect(func(k: String, _m: Dictionary) -> void: if k.begins_with("feud"): feuds[["feud", "feud_back", "feud_even"].find(k)] += 1)
	var races := int(o[2]); var places := []; var wide := {}; var near := 0; var looks := 0; var passes := 0; var mine_passes := 0; var spins := 0; var off := 0; var ends := []; var to_win := []; var laps := {}; var top := []; var secs := 0.0; var stops := 0; var hot := 0; var driven := 0; var bursts := 0
	for n in range(first, first + races):
		seed(100 + n); r.clear(); r.laps = int(o[0]); r.level = int(o[1]); r.ease = float(OS.get_environment("EASE")); r.gears = OS.get_environment("GEARS") == "1"; r.sky = int(OS.get_environment("SKY")); r.seed_ = 100 + n; var names := Race.NAMES.duplicate(); names.shuffle(); var mine := karts / 2
		for i in karts: r.add(Racer.ME if i == mine else Racer.COMPUTER, "ME" if i == mine else names[i], i + 3, i, i)
		r.me.talent = float(o[3]); r.line_up(); r._make_ai(r.me); r.me.ai.nerve = 0.5; r.go(); var was := []; var at := 0; var spun := {}; var outs := {}; var flats := {}
		for f in 60 * 60 * 15:
			r.step(1.0 / 60)
			for q in r.racers:
				if q.spun and not spun.get(q, false): spins += 1
				if f % 60 == 0 and q.pit == Racer.TRACK: driven += 1; hot += int(q.sim.hot())
				var flat := q.sim.puncture.has(1.0); bursts += int(flat and not flats.get(q, false)); flats[q] = flat
				spun[q] = q.spun; var gone: bool = r._wheels_out(q) and q.pit == Racer.TRACK
				if gone and not outs.get(q, false): off += 1
				outs[q] = gone
			if r.phase == Race.GREEN and f % 30 == 0 and r.time > 8.0:
				var now := r.order.duplicate()
				if was:
					for i in now.size(): for k in i: if was.find(now[k]) > was.find(now[i]) and now[k].pit == Racer.TRACK and now[i].pit == Racer.TRACK: passes += 1; mine_passes += int(now[k] == r.me or now[i] == r.me)
				was = now
				if not r.me.finished: looks += 1; near += int(r.racers.any(func(q: Racer) -> bool: return q != r.me and absf(q.done - r.me.done) < 25.0))
			var tenth := mini(int(r.order[0].done / (r.laps * t.length) * 10.0), 10) if r.phase == Race.GREEN else 0
			if tenth > at:
				at = tenth; var there := r.order.filter(func(q: Racer) -> bool: return not q.out and q.stops == 0 and not q.wants_pit and q.dead_for == 0.0); var all: Array = wide.get_or_add(tenth, []); all.append([there[0].done - there[-1].done, there[0].done - r.me.done, r.racers.filter(func(q: Racer) -> bool: return q != r.me and absf(q.done - r.me.done) < 40.0).size()])
			if r.phase == Race.OVER: break
		secs += r.time; stops += r.racers.reduce(func(x: int, q: Racer) -> int: return x + q.stops, 0); places.append(r.me.place); var t0 := r.order[0].time; ends.append(r.order.filter(func(q: Racer) -> bool: return not q.out).map(func(q: Racer) -> float: return q.time - t0)[-1]); to_win.append(r.me.time - t0 if r.me.place > 1 else r.me.time - r.order[1].time)
		for q in r.order: if q != r.me: laps.get_or_add(q.name, []).append(q.place)
		if show: print("race %d: " % n, ", ".join(r.order.map(func(q: Racer) -> String: return "%s +%.1f (%.1f)" % [q.name, q.time - t0, q.best_lap])))
	var mean := func(a: Array) -> float: return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxf(a.size(), 1)
	print("%s level %s, me %s: my places %s, mean %.1f. Me to the winner (or second to me) %s" % [t.id, o[1], o[3], places, mean.call(places), to_win.map(func(x: float) -> float: return snappedf(x, 0.1))])
	print("  two bots fell out %.1f times a race, %.1f tried to get it back, %.1f did" % [float(feuds[0]) / races, float(feuds[1]) / races, float(feuds[2]) / races])
	print("  first to last, without who had to stop: ", ", ".join(wide.keys().map(func(k: int) -> String: return "%d%% %.0f m" % [k * 10, mean.call(wide[k].map(func(x: Array) -> float: return x[0]))])), ". At the end %.1f s" % mean.call(ends))
	print("  leader to me: ", ", ".join(wide.keys().map(func(k: int) -> String: return "%d%% %.0f m" % [k * 10, mean.call(wide[k].map(func(x: Array) -> float: return x[1]))])))
	print("  karts within 40 m of me: ", ", ".join(wide.keys().map(func(k: int) -> String: return "%.1f" % mean.call(wide[k].map(func(x: Array) -> float: return float(x[2]))))))
	print("  someone within 25 m of me %d%% of the time. In a race: %.1f passes, %.1f with me, %.1f hits over 2 m/s, %.1f over 3.5, %.1f of mine, %.1f spins, %.1f times off, %.1f stops, %.1f burst tyres, a hot tyre %.1f%% of the time" % [100 * near / maxi(looks, 1), float(passes) / races, float(mine_passes) / races, float(hits[0]) / races, float(hits[1]) / races, float(hits[2]) / races, float(spins) / races, float(off) / races, float(stops) / races, float(bursts) / races, 100.0 * hot / maxi(driven, 1)]); quit()
