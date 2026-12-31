extends SceneTree
## godot --headless -s test/wear.gd: what tyres and fuel do in a sprint and in a long race, and what the box changes. TRACK=chicago for another track, GEARS=1 for six gears.
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)

func race(laps: int, long: bool, karts: int) -> Race:
	var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); r.laps = laps; r.long = long; r.gears = OS.get_environment("GEARS") == "1"; r.level = 3
	for i in karts: r.add(Racer.COMPUTER, Race.NAMES[i], i + 3, i, i)
	r.me = r.racers[0]; r.line_up(); r.go(); return r

## What the box would do to a kart like this, halfway through the race.
func plan(r: Race, how: Callable) -> Racer:
	var k := r.me; k.who = Racer.ME; k.sim.repair(); k.sim.new_tyres(); k.stops = 0; k.set_at = 0.0; k.done = r.track.length * r.laps * 0.5; k.sim.fuel = 6.0; how.call(k); r._plan(k); print("      ", Hud.plan_words(k), "  ", snappedf(k.service, 0.1), " s"); return k

## A whole stop in the box, with a tap at this place on the bar for every wheel (-1: none, 0: in the green) and one more in every other step. Gives the seconds it took.
func stand(r: Race, how: Callable, where: float) -> float:
	var k := plan(r, how); k.box = -1; k.from_pose = r._box_pose(k); k.clock = 0.0; k.steps_done = 0; k.pit = Racer.SERVICE; var secs := 0.0; var wrong := 0
	while k.pit == Racer.SERVICE and secs < 30.0:
		r._pits(k, 1.0 / 60); secs += 1.0 / 60; var now := k.step_now(); if k.pit != Racer.SERVICE or now.x >= k.steps.size(): continue
		var q := k.steps[now.x]
		if q.what != "wheel": wrong += r.tap()
		elif q.hit == 0 and where >= 0.0 and now.y / Race.SWEEP >= (where if where > 0.0 else q.green - 0.02): r.tap(); wrong += r.tap()
	check(wrong == 0, "a tap counts once for a wheel, and never for anything else"); return secs

func _init() -> void:
	seed(3); var s := race(3, false, 1); s.damage = false; var none := func(_k: Racer) -> void: pass
	var k := plan(s, none); check(k.jobs.is_empty(), "sprint, nothing wrong: nothing to do")
	k = plan(s, func(q: Racer) -> void: q.sim.steering = 0.4; q.sim.bumper = 0.3); check(k.jobs == ["repairs"] and k.broken == ["steering", "bumper"], "sprint, bent steering: repairs, and the tyres stay")
	k = plan(s, func(q: Racer) -> void: q.sim.puncture[2] = 1.0); check(k.fresh == [2], "sprint, one burst tyre: only that one")
	k = plan(s, func(q: Racer) -> void: q.sim.wear.fill(0.6)); check(k.fresh.size() == 4 and k.why == "worn", "tyres that won't last: a new set")
	k = plan(s, func(q: Racer) -> void: q.sim.wear.fill(0.3)); check(k.fresh.is_empty(), "tyres that will: they stay")
	k = plan(s, func(q: Racer) -> void: q.sim.wets = true); check(k.fresh.size() == 4 and k.why == "dry", "rain tyres on a dry road: a new set"); k.sim.wets = false
	s.long = true; k = plan(s, none); check(k.jobs == ["tyres", "fuel"] and k.fresh.size() == 4, "the stop of a long race: tyres and fuel")
	k = plan(s, func(q: Racer) -> void: q.stops = 1; q.sim.fuel = 8.0; q.sim.steering = 0.4); check(k.jobs == ["repairs"], "a second stop, for bent steering: only that")
	s.long = false; k = plan(s, func(q: Racer) -> void: q.sim.temp.fill(112.0); q.sim.steering = 0.4; s._came_in(q)); check(k.jobs == ["repairs"] and k.came_hot, "hot tyres stay on, they only need to cool")
	s.long = true; var full_ := func(q: Racer) -> void: q.sim.steering = 0.4; q.sim.bumper = 0.3
	var slow := stand(s, full_, -1.0); check(k.hits() == 0 and k.sim.steering + k.sim.bumper + k.sim.wear[3] == 0.0 and absf(k.sim.fuel - s._tank(k)) < 0.01, "after a stop everything is done")
	var missed := stand(s, full_, 0.95); check(k.hits() == 0 and absf(missed - slow) < 0.05, "beside the green costs nothing")
	var quick := stand(s, full_, 0.0); check(k.hits() == 4 and absf(slow - quick - k.saved) < 0.1 and k.saved > 1.0, "four in the green save %.1f s" % k.saved)
	s.long = false; stand(s, func(q: Racer) -> void: q.sim.puncture[2] = 1.0, 0.0); check(k.hits() == 1 and k.sim.puncture[2] == 0.0, "one burst tyre, one hit")
	var h := race(3, false, 1); h.damage = false; var me := h.me; var hot := 0.0
	while me.stops == 0 or me.pit != Racer.TRACK:
		h.step(1.0 / 60); if me.lap == 1 and not me.wants_pit and me.stops == 0: me.wants_pit = true; me.sim.steering = 0.4
		if me.pit == Racer.LANE and hot == 0.0: me.sim.temp.fill(112.0); hot = 112.0
		if h.time > 200.0: break
	print("      112 degrees on the way in, %.0f on the way out" % me.sim.temp[2]); check(me.stops == 1 and me.sim.temp[2] < 90.0 and me.sim.temp[2] > 50.0, "they cool in the pits")
	for q: Array in [[3, false], [6, true]]:      # Without a stop, to see how far a set and a tank go
		var r := race(q[0], q[1], 2); r.damage = false; var full := r.me.sim.fuel; var used := 0.0
		while r.me.lap <= r.laps and r.time < 700.0:
			r.step(1.0 / 60)
			for o in r.racers: o.wants_pit = false; o.sim.fuel = maxf(o.sim.fuel, 0.5) if o != r.me else o.sim.fuel
			if r.me.sim.fuel < 1.0: r.me.sim.fuel += 4.0; used += 4.0
		used += full - r.me.sim.fuel; var w: float = Array(r.me.sim.wear).max(); print("      %d laps: worn %.2f, %.1f of %.1f litres" % [r.laps, w, used, full])
		if q[1]: check(w > 0.5 and w < 1.0, "a set is well worn after a long race"); check(used > full * 1.05 and used < KartSim.CAPACITY, "the fuel at the start isn't enough, a full tank is")
		else: check(w < 0.1 and used < 1.0, "both last in a sprint")
	print("%d wrong" % bad); quit(bad)
