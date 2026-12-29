extends SceneTree
## godot --headless --fixed-fps 60 -s test/many.gd -- <other karts> [folder for a picture]: what a race costs per frame in the real game, piece by piece. With a folder and a window it counts what is drawn too.
var main: Node
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[0]); var out: String = a[1] if a.size() > 1 else ""
	if out: RenderingServer.render_loop_enabled = false
	main = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	main.opt.races = 9; main.opt.cars = n; main.opt.laps = 5; main.opt.kind = 0; main.opt.camera = 1; seed(5); main._solo(); var race: Race = main.race; race._make_ai(race.me)
	while race.phase != Race.GREEN: await process_frame
	var parts := {}; var marks := {}
	for secs: Array in [[0.0, 4.0, "start"], [10.0, 40.0, "race"]]:
		while race.time < secs[0]: await process_frame
		var q := 0.0; var k := 0; var wall := 0; var draws := 0; var tris := 0; var shots := 0; var phys := 0.0; var peak := 0.0
		while race.time < secs[1]:
			var t0 := Time.get_ticks_usec(); await process_frame; wall += Time.get_ticks_usec() - t0; t0 = Time.get_ticks_usec(); main._process(0.0001); q += Time.get_ticks_usec() - t0; k += 1; var ph := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0; phys += ph; peak = maxf(peak, ph)
			if out and k % (60 if secs[1] < 5.0 else 300) == 0:
				RenderingServer.render_loop_enabled = true; for i in 2: await process_frame
				await RenderingServer.frame_post_draw; draws += RenderingServer.viewport_get_render_info(main.picture.view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME) + RenderingServer.viewport_get_render_info(main.picture.view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME); tris += RenderingServer.viewport_get_render_info(main.picture.view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) + RenderingServer.viewport_get_render_info(main.picture.view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME); shots += 1
				root.get_texture().get_image().save_jpg("%s/%s%d-%d.jpg" % [out, secs[2], n + 1, shots], 0.9); RenderingServer.render_loop_enabled = false
		print("%d karts, %s: all %.2f ms a frame, of which the picture %.2f ms, the race %.2f ms (worst second %.2f)%s" % [n + 1, secs[2], (wall - q * 0.0) / k / 1000.0, q / k / 1000.0, phys / k, peak, ", %d draws, %d thousand triangles" % [draws / maxi(shots, 1), tris / maxi(shots, 1) / 1000] if shots else ""])
	var timed := func(what: String, f: Callable) -> void:
		var t := Time.get_ticks_usec(); for i in 200: f.call()
		print("  %-9s %.3f ms" % [what, (Time.get_ticks_usec() - t) / 200000.0])
	var eye: Vector3 = main.cam.position
	timed.call("views", func() -> void: for r: Racer in race.racers: r.view.update(r.sim, 0.0001, r.sim.pos.distance_to(eye)))
	timed.call("effects", func() -> void: main.effects.update(0.0001, race.racers, eye)); timed.call("sound", func() -> void: main.sound.update(0.0001, false)); timed.call("backfire", func() -> void: main.backfire.update(0.0001, race.racers, eye)); timed.call("boxes", func() -> void: main.boxes.update(0.0001, eye)); timed.call("crowd", main._crowd_sees)
	timed.call("contacts", race._contacts); timed.call("sort", race._sort); timed.call("tow", func() -> void: for r: Racer in race.racers: race._tow(r)); timed.call("where", func() -> void: for r: Racer in race.racers: race._where(r)); timed.call("walls", func() -> void: for r: Racer in race.racers: race._walls(r))
	timed.call("loose", func() -> void: race.world.loose.step(0.0001, race.racers, race.track, func(_a: Vector3, _b: float, _c: bool) -> void: pass, race.me))
	timed.call("think", func() -> void: for r: Racer in race.racers: if r.ai: race._think(r, 0.0001))
	timed.call("step", func() -> void: race.step(0.00001))
	timed.call("rules", func() -> void: for r: Racer in race.racers: race._rules(r, 0.00001))
	timed.call("trouble", func() -> void: for r: Racer in race.racers: race._trouble(r, 0.00001))
	timed.call("pits", func() -> void: for r: Racer in race.racers: race._pits(r, 0.00001))
	print("  short: ", race.racers.filter(func(r: Racer) -> bool: return r.short).size(), " can: ", race.racers.filter(func(r: Racer) -> bool: return r.short and r.sim.can_glide()).size())
	timed.call("sims", func() -> void: for r: Racer in race.racers: r.sim.advance(0.0001, 2))
	timed.call("glides", func() -> void: for r: Racer in race.racers: r.sim.glide(0.0001))
	timed.call("drives", func() -> void: for r: Racer in race.racers: r.ai.drive(0.0001))
	timed.call("choose", race._choose); timed.call("where", func() -> void: for r: Racer in race.racers: race._where(r))
	timed.call("sims x1", func() -> void: for r: Racer in race.racers: r.sim.advance(0.0001, 1))
	for what: String in ["everything", "hud", "names", "sounds", "views", "pictures"]:
		if what == "hud": main.hud.visible = false
		elif what == "sounds": for o: Array in main.sound._others.values(): for q: AudioStreamPlayer3D in o: q.stop()
		elif what == "views": for r: Racer in race.racers: r.view.visible = false
		elif what == "pictures": main.set_process(false)
		if what == "names": continue
		var t := Time.get_ticks_usec(); for i in 200: await process_frame
		print("  without %-10s %.2f ms a frame" % [what, (Time.get_ticks_usec() - t) / 200000.0])
	quit()
