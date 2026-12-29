extends SceneTree
## Does leaving out what the houses hide ever show? Pictures from the road, once with everything and once without what tools/see.py says is hidden, and how many points differ. TRACK=<id> xvfb-run godot -s test/see.gd -- [folder for the worst]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; root.size = Vector2i(384, 216); var a := OS.get_cmdline_user_args(); var t := Track.new(OS.get_environment("TRACK") if OS.has_environment("TRACK") else Track.FIRST); var w := World.new(); root.add_child(w); await w.build(t, true, func() -> void: await process_frame)
	var cam := Camera3D.new(); cam.near = 0.05; cam.far = 1200.0; cam.fov = 80.0; root.add_child(cam); cam.current = true; w.sun.shadow_enabled = false; w.air.update(0.016, cam); w.process_mode = Node.PROCESS_MODE_DISABLED; var bad := 0; RenderingServer.render_loop_enabled = true
	for i in 40:
		var s := t.length * (i + 0.5) / 40; cam.position = t.place(s, [-2.5, 0.0, 2.5][i % 3]) + Vector3(0, [1.0, 2.6][i % 2], 0); cam.look_at(t.place(s + (12.0 if i % 5 else -12.0), 0.0) + Vector3(0, 2.0, 0)); var im: Array[Image] = []
		for all: bool in [true, false]:
			w.look_from(Vector3(0, 500, 0) if all else cam.position)
			for k in 2: await process_frame
			await RenderingServer.frame_post_draw; im.append(root.get_texture().get_image())
		var n := 0; var p := im[0].get_data(); var q := im[1].get_data()
		for k in range(0, p.size(), 3): if absi(p[k] - q[k]) > 24: n += 1
		if n > 60: bad += 1; print("SEE at %d m: %d points differ" % [s, n]); if a.size(): for k in 2: im[k].save_png("%s/see%d_%d.png" % [a[0], s, k])
	print("SEE %s: %d of 40 places show it" % [t.id, bad]); quit()
