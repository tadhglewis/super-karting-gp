extends SceneTree
## Does the hand change the gears in a replay too: godot --headless --fixed-fps 60 -s test/tapehand.gd [-- <folder>]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	var o: Dictionary = main.opt; o.races = 9; o.cars = 3; o.quali = 0; o.laps = 3; o.sky = 0; o.gears = 1; o.camera = 1; o.track = "mooresville"; main._learn = 9; seed(4); await main._solo(); var race: Race = main.race; race._make_ai(race.me); var R: Replay = main.replay
	while race.phase != Race.GREEN or race.time < 40.0: await physics_frame
	R.open("pause")
	for r in race.racers:
		R.seek(R.tape.green / Tape.RATE + 0.5); R.watch(r); R.use(R.AROUND); R.far = 2.4; R.yaw = 1.0 + 1.6; R.pitch = 0.5; R.play(true); var was := -1; var changes := 0; var from := r.view.clicks; var shown := false; var on := 0
		for i in 60 * 36:
			await process_frame
			if was >= 0 and r.sim.gear != was: changes += 1
			was = r.sim.gear; on += int(r.view.reach > 0.9)
			if a and not shown and r.view.reach > 0.97 and i > 200: shown = true; RenderingServer.render_loop_enabled = true; for k in 2: await process_frame
			if shown and RenderingServer.render_loop_enabled: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/h%d.jpg" % [a[0], r.slot], 0.92); RenderingServer.render_loop_enabled = false
		print("%s: %d gear changes, %d pulls, hand on the lever %d frames" % [r.name, changes, r.view.clicks - from, on])
	quit()
