extends SceneTree
## godot --headless -s test/sky.gd -- <laps> <long 0/1> <first seed> <how many>: races in changeable weather. Whoever comes in for other tyres has to get them. Says what a stop costs next to those who stayed out on that lap, and who was right.
## Without numbers: two short races where a shower is over soon after it began.
func _init() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); var wasted := 0
	var todo := [[5, false, 1], [5, false, 13]] if o.is_empty() else range(int(o[2]), int(o[2]) + int(o[3])).map(func(n: int) -> Array: return [int(o[0]), o[1] == "1", n])
	for q: Array in todo: wasted += _race(r, q[0], q[1], q[2])
	print("%s  a stop for other tyres brings other tyres (%d did not)" % ["ok    " if wasted == 0 else "FAIL  ", wasted]); quit(int(wasted > 0))

func _race(r: Race, laps: int, long: bool, number: int) -> int:
	seed(number); r.clear(); r.laps = laps; r.long = long; r.level = 2; r.sky = Weather.CHANGING; r.seed_ = number; var long_way := r.track.length
	for i in 8: r.add(Racer.COMPUTER, Race.NAMES[i], i + 3, i, i)
	r.line_up(); r.go(); var half := {}; var at := {}; var ins := {}; var stops := []; var empty := 0
	for q in r.racers: half[q] = {}
	for f in 60 * 60 * 25:
		r.step(1.0 / 60)
		for q in r.racers:
			var h := floori(q.done / long_way - 0.5)
			if h != at.get(q, -99): at[q] = h; half[q][h] = r.time      # From half way round to half way round, with the pits in the middle
			if q.pit != Racer.TRACK and not ins.has(q): ins[q] = [h, q.sim.wets, q.for_sky]
			elif q.pit == Racer.TRACK and ins.has(q):
				var x: Array = ins[q]; ins.erase(q); stops.append([q, x[0]]); var kind := "%s to %s" % ["wets" if x[1] else "slicks", "wets" if q.sim.wets else "slicks"]
				if x[2] and q.sim.wets == x[1]: empty += 1; kind += ", for nothing"
				elif q.jobs.is_empty(): kind += " (ran wide into the lane)"
				elif q.why not in ["wet", "dry"]: kind += " (%s)" % ", ".join(q.jobs)
				print("  lap %d  %s: %s" % [x[0] + 1, q.name, kind])
		if r.phase == Race.OVER: break
	var cost := []
	for s: Array in stops:
		var q: Racer = s[0]; var h: int = s[1]; var out := r.racers.filter(func(p: Racer) -> bool: return half[p].has(h) and half[p].has(h + 1) and not stops.any(func(y: Array) -> bool: return y[0] == p and y[1] == h)).map(func(p: Racer) -> float: return half[p][h + 1] - half[p][h])
		out.sort(); if out and half[q].has(h + 1): cost.append(snappedf(half[q][h + 1] - half[q][h] - out[out.size() / 2], 0.1))
	print("%d laps%s, number %d: %s. A stop cost %s" % [laps, ", long" if long else "", number, ", ".join(r.order.map(func(q: Racer) -> String: return "%.0f%s" % [q.time, "*".repeat(stops.filter(func(y: Array) -> bool: return y[0] == q).size())])), cost]); return empty
