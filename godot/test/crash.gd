extends SceneTree
## xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 --fixed-fps 60 -s test/crash.gd -- <folder> <what> <view> [frames between pictures] [pictures]: damage in the real game. What: loose, off, pods, burst, burst_rear, all. View: 0 helmet, 1 behind, 2 nose, or front, side, nose and wheel from outside, without the instruments.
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
	main.picture.use(2, false)      # Always as many pixels, however slow this computer is
	var eyes := {front = [Vector3(-1.5, 0.6, -2.6), Vector3(0, 0.05, -0.3), 48.0], side = [Vector3(-2.6, 0.7, -0.2), Vector3(0, 0.05, -0.3), 48.0], nose = [Vector3(1.1, 0.45, -2.1), Vector3(0, 0.0, -0.7), 42.0], wheel = [Vector3(-1.7, 0.18, -1.1), Vector3(-0.45, -0.02, -0.5), 34.0]}      # Where it is seen from, at what, how wide
	if not view.is_valid_int(): main.hud.visible = false
	for i in many:
		for k in gap: await process_frame
		main.set_process(false); var had: Transform3D = main.cam.global_transform; var fov: float = main.cam.fov
		if eyes.has(view): var e: Array = eyes[view]; main.cam.global_position = s.pos + s.basis * (e[0] as Vector3); main.cam.look_at(s.pos + s.basis * (e[1] as Vector3)); main.cam.fov = e[2]
		print("  %02d nose lift %.1f back %.1f deg, pod %.1f, rear %.1f" % [i, rad_to_deg(race.me.view._lift[3]), rad_to_deg(race.me.view._back[3]), rad_to_deg(race.me.view._lift[0]), rad_to_deg(race.me.view._lift[2])])
		RenderingServer.render_loop_enabled = true; for k in 2: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s-%s-%02d.jpg" % [a[0], what, view, i], 0.9); RenderingServer.render_loop_enabled = false; main.cam.global_transform = had; main.cam.fov = fov; main.set_process(true)
	print("bumper %.2f pods %.2f %.2f tail %.2f speed %.0f km/h  pieces %d" % [s.bumper, s.pod_l, s.pod_r, s.tail, s.speed() * 3.6, main.effects.wreck._all.size()]); quit()
