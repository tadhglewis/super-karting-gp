extends SceneTree
## Goes from track to track in the game itself and drives a bit on each. godot --headless --fixed-fps 60 -s test/switch.gd -- [folder for pictures, needs a screen]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var a := OS.get_cmdline_user_args(); var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main); main.opt.track = "mooresville"      # Needs --fixed-fps
	while main.state == "loading": await process_frame
	var bad := 0; var many := main.get_child_count()
	for id: String in ["new_orleans", "savannah", "chicago", "san_francisco", "new_castle", "pittsburgh", "mooresville", "new_orleans"]:
		if not Track.here(id): continue
		var t0 := Time.get_ticks_msec(); main.opt.track = id; main.opt.cars = 7; main.opt.laps = 3; await main._solo(); print(id, " ready after ", Time.get_ticks_msec() - t0, " ms, asked again: ", await main.use_track(id))
		var me: Racer = main.race.me; main.race._make_ai(me); me.wait = 0.0
		for f in 60 * 18: await process_frame
		var parts := {race = main.race.track, kart = me.sim.track, world = main.world.track, effects = main.effects.track, pits = main.race.pits.track, ghost = main.ghost.track, show = main.show_sim.track}
		for k: String in parts: if parts[k] != main.track: print("FAIL  ", k, " is still on the old track"); bad += 1
		if main.track.id != id or me.done < 60.0 or main.state != "race": print("FAIL  ", main.track.id, " drove ", me.done, " state ", main.state); bad += 1
		print("  drove %.0f m, place %d, off the road %s" % [me.done, me.place, me.off_for])
		if a.size() > 0:
			RenderingServer.render_loop_enabled = true
			for i in 4: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[0], id]); RenderingServer.render_loop_enabled = false
		main.home(); await process_frame
	if main.get_child_count() > many + 1: print("FAIL  things of the old track are left: ", many, " to ", main.get_child_count()); bad += 1
	print("all fine" if bad == 0 else "FAIL"); quit(bad)
