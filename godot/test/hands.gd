extends SceneTree
## The driver's arms and hands: xvfb-run godot --fixed-fps 60 -s test/hands.gd -- <folder> [stills|clip] [names]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; root.size = Vector2i(640, 720) if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "clip" else Vector2i(960, 720)
	var a := OS.get_cmdline_user_args(); var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var cam := Camera3D.new(); cam.near = 0.04; cam.far = 1200.0; root.add_child(cam); cam.current = true
	var s := KartSim.new(); s.track = t; s.reset(t.place(300, 0.0), t.heading(300)); var v := KartView.new(); root.add_child(v); v.setup(2, 0, 27); v.with_screen(); s.held = true
	for k in 40: s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
	var views := [["side", Vector3(-3.6, 0.95, -0.5), Vector3(0, 0.48, 0.0), 20.0], ["front", Vector3(2.5, 1.15, -2.3), Vector3(0, 0.48, 0.05), 25.0], ["eye", Vector3.ZERO, Vector3.ZERO, 80.0], ["top", Vector3(-0.35, 1.35, 0.35), Vector3(0, 0.5, -0.1), 40.0]]; var clip := a.size() > 1 and a[1] == "clip"
	var steps := []
	if clip: for i in 120: steps.append(-sin(i / 120.0 * TAU) if true else 0.0)
	else: steps = [-1.0, -0.5, 0.0, 0.5, 1.0]
	for i in steps.size():
		s.angle = 0.40 * float(steps[i])
		for k in (1 if clip else 60): v.update(s, 1.0 / (30.0 if clip else 60.0))
		for q: Array in views:
			if a.size() > 2 and not q[0] in a[2].split(","): continue
			var first: bool = q[0] == "eye"; v.bare_head = first; v.update(s, 0.0)
			if first: cam.global_transform = Transform3D(s.basis * Basis(Vector3.UP, s.angle * 0.55) * Basis(Vector3.RIGHT, -0.10), v.eye())
			else: cam.global_position = s.pos + s.basis * q[1] - Vector3(0, 0.235, 0); cam.look_at(s.pos + s.basis * q[2] - Vector3(0, 0.235, 0))
			cam.fov = q[3]; RenderingServer.render_loop_enabled = true
			for k in (1 if clip else 3): await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [a[0], q[0], i], 0.93); RenderingServer.render_loop_enabled = false
	quit()
