extends SceneTree
## godot --headless -s test/home.gd: after the finish the computer drives your kart home. Does the engine rise and fall on the way, with and without gears, after a race and after a qualifying? TRACK=<name> takes another circuit, ROWS=1 prints every half second.
func _init() -> void:
	var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); w.track = t
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	w._lights(it)
	for gears: bool in [false, true]:
		for quali: bool in [false, true]:
			var r := Race.new(); root.add_child(r); r.setup(t, w); r.gears = gears; r.laps = 1
			for i in 2: r.add(Racer.COMPUTER, Race.NAMES[i], i + 3, i, i)
			var me := r.racers[1]; me.who = Racer.ME; r.me = me; r.line_up(); r.go()
			var you := AiDriver.new(me.sim, 0.9)
			for f in 60 * 120:
				if me.finished: break
				if r.phase == Race.GREEN: you.drive(1.0 / 60)
				r.step(1.0 / 60)
				if me.done > 150.0: (r._stop if quali else r._finish).call(me)
			var revs := []; var most := 0.0; var least := 99.0; var off := 0; var stuck := 0; var from := me.done; var secs := 0.0; var note := 0.0; var held := 0; var longest := 0
			for f in 60 * 60:
				r.step(1.0 / 60); secs += 1.0 / 60
				if f < 300: continue      # Slowing down from racing speed
				var v := me.sim.speed(); most = maxf(most, v); least = minf(least, v); revs.append(me.sim.revs())
				if absf(revs[-1] - note) > note * 0.015: note = revs[-1]; held = 0
				held += 1; longest = maxi(longest, held)
				if absf(me.lat) > maxf(t.at(t.half_l, me.s), t.at(t.half_r, me.s)): off += 1
				if v < 3.0: stuck += 1
				if OS.get_environment("ROWS") and f % 30 == 0: print("  %4.1f s  %3.0f km/h  gas %.2f  gear %d  %5.0f revs" % [secs, v * 3.6, me.sim.throttle, me.sim.gear, me.sim.revs()])
			revs.sort(); var low: float = revs[revs.size() / 10]; var high: float = revs[revs.size() * 9 / 10]
			print("%s  gears %s %s: %.0f m in a minute, %.0f to %.0f km/h, revs mostly %.0f to %.0f (x%.2f), one note for at most %.1f s, off the road %d, stuck %d" % ["ok  " if high / low > 1.3 and longest < 240 and off == 0 and stuck == 0 else "FAIL", gears, "qualifying" if quali else "race", me.done - from, least * 3.6, most * 3.6, low, high, high / low, longest / 60.0, off, stuck])
			r.queue_free()
	quit()
