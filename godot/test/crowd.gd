extends SceneTree
## Pictures of the people by the track: calm, at a pass, at a crash. godot --fixed-fps 60 -s test/crowd.gd -- <folder>
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var out := OS.get_cmdline_user_args()[0]; RenderingServer.render_loop_enabled = false; var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.light = false; main.picture.use(1, false); main.opt.cars = 1; main._solo(); main.hud.hide(); main.set_process(false); var c := Camera3D.new(); c.fov = 50; main.picture.view.add_child(c); c.make_current()
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json")); var best := Vector3.ZERO; var most := 0; var who: Array[Vector3] = []
	for n in main.world.get_children(): if n is MultiMeshInstance3D and n.material_override == main.world.mats.crowd: for i in n.multimesh.instance_count: who.append(n.multimesh.get_instance_transform(i).origin)
	for a in who: var k := 0; for b in who: k += int(a.distance_to(b) < 6.0); if k > most: most = k; best = a
	print(who.size(), " people, most together ", most, " at ", best); var i: int = main.track.nearest(best.x, best.z); var t: Vector3 = main.track.points[i]; var at := best + (t - best).normalized() * 7.0 + Vector3(0, 1.7, 0); c.look_at_from_position(at, best + Vector3(0, 1.0, 0))
	for s: String in ["calm", "pass", "crash"]:
		if s != "calm": main.world.react(best + (t - best).normalized() * 5.0, 1 if s == "pass" else 2)
		for q in 75: await process_frame
		RenderingServer.render_loop_enabled = true; for q in 4: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, s]); RenderingServer.render_loop_enabled = false; main.world._news[0].z = 99.0; main.world._news[1].z = 99.0
	quit()
