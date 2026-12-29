extends SceneTree
## One track at one graphics setting, seen from my kart in a race: godot --fixed-fps 60 -s test/levels.gd -- <folder> <track> <0 low to 3 ultra> [seconds of racing, ...]. Prints what a frame draws.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; root.size = Vector2i(1280, 720); var a := OS.get_cmdline_user_args(); var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main)     # Needs --fixed-fps
	while main.state == "loading": await process_frame
	main.opt.track = a[1]; main.opt.quality = int(a[2]); main.opt.cars = 11; main.opt.laps = 3; main._quality(); await main._solo(); main.race._make_ai(main.race.me); main.race.me.wait = 0.0; var at := 0.0
	for s: String in (a[3] if a.size() > 3 else "9,34").split(","):
		while at < float(s): await process_frame; at += 1.0 / 60
		RenderingServer.render_loop_enabled = true
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%s_%s.jpg" % [a[0], a[1], a[2], s], 0.92); RenderingServer.render_loop_enabled = false
		print("%s level %s: %d triangles, %d draws" % [a[1], a[2], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
