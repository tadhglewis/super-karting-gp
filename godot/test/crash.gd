extends SceneTree
## xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 --fixed-fps 60 -s test/crash.gd -- <folder> <what> <view> [frames between pictures] [pictures]: damage in the real game. What: loose, off, pods, burst, burst_rear, all. View: 0 helmet, 1 behind, 2 nose, or front and side.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var what := a[1]; var view := a[2]; var gap := int(a[3]) if a.size() > 3 else 6; var many := int(a[4]) if a.size() > 4 else 8
	RenderingServer.render_loop_enabled = false; var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	main.opt.races = 9; main.opt.cars = 3; main.opt.laps = 5; main.opt.camera = int(view) if view.is_valid_int() else 1; main.opt.line = false; main.opt.livery = 0; seed(5); main._solo(); var race: Race = main.race; race._make_ai(race.me)
	while race.phase != Race.GREEN or race.time < 9.0: await process_frame
	var s := race.me.sim
	match what:
		"loose": s.bumper = 0.8; s.dent(Vector3(-0.3, 0, -0.95), 6.0)
		"off": s.bumper = 0.8; for k in 20: await process_frame
		"pods": s.pod_l = 0.85; s.pod_r = 0.85; s.tail = 0.85
		"all": s.pod_l = 0.85; s.tail = 0.85; s.bumper = 0.85
	if what == "all" or what == "loose": for k in 30: await process_frame
	if what == "off": s.bumper = 1.0
	elif what == "burst": s.blow(0)
	elif what == "burst_rear": s.blow(3)
	elif what == "all": s.pod_l = 1.0; s.tail = 1.0; s.bumper = 1.0
	for i in many:
		for k in gap: await process_frame
		if not view.is_valid_int(): main.set_process(false); main.cam.global_position = s.pos + s.basis * (Vector3(-1.5, 0.6, -2.6) if view == "front" else Vector3(-2.6, 0.7, -0.2)); main.cam.look_at(s.pos + s.basis * Vector3(0, 0.05, -0.3)); main.cam.fov = 48.0
		RenderingServer.render_loop_enabled = true; for k in 2: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s-%s-%02d.jpg" % [a[0], what, view, i], 0.9); RenderingServer.render_loop_enabled = false; main.set_process(true)
	print("bumper %.2f pods %.2f %.2f tail %.2f speed %.0f km/h  pieces %d" % [s.bumper, s.pod_l, s.pod_r, s.tail, s.speed() * 3.6, main.effects.wreck._all.size()]); quit()
