extends SceneTree
## godot --headless --fixed-fps 60 -s test/shiftrace.gd -- <seconds> [folder from to camera]: how long after each gear change the lever moves, in a race with gears. With a folder: every second picture between two times.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	main.opt.gears = 1; main.opt.races = 9; main.opt.level = 2; main.opt.cars = 5; main.opt.kind = 0; main.opt.quali = 0; main.opt.laps = 5; main.opt.sky = 0; main.opt.hour = 0; main.opt.track = "mooresville"; main.opt.own_gears = false; main.opt.camera = int(a[4]) if a.size() > 4 else 0; main._apply(); seed(3); main._solo(); var race: Race = main.race
	while race.phase != Race.GREEN: await physics_frame
	race._make_ai(race.me); var s := race.me.sim; var v := race.me.view; var g := s.gear; var c := v.clicks; var due: Array[float] = []; var lags := []; var n := 0; var shifts := 0; var away := 0.0; var t := 0.0
	while race.time < float(a[0]):
		await process_frame; t += 1.0 / 60.0
		if s.gear != g: due.append(t); shifts += 1; print("%.2f gear %d  %.0f km/h todo %d reach %.2f stroke %.2f pit %d held %s shake" % [race.time, s.gear, s.speed() * 3.6, v._todo, v.reach, v._stroke, race.me.pit, s.held]); g = s.gear
		if v.clicks != c: c = v.clicks; if due: lags.append(roundi((t - due.pop_front()) * 1000.0))
		if v.reach > 0.05: away += 1.0 / 60.0
		if a.size() > 3 and race.time > float(a[2]) and race.time < float(a[3]):
			n += 1; RenderingServer.render_loop_enabled = n % 2 == 0
			if n % 2 == 0: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [a[1], n / 2], 0.93)
	print("at the end %.0f km/h, pit %d, phase %d, out %s" % [s.speed() * 3.6, race.me.pit, race.phase, str(race.me.get("dead_for"))]); lags.sort(); print("shifts ", shifts, " pulled ", lags.size(), " left ", due.size(), " late by ms: median ", lags[lags.size() / 2], " 90% ", lags[int(lags.size() * 0.9)], " all ", lags); print("hand off the wheel %.0f%% of the time" % (away / t * 100.0)); quit()
