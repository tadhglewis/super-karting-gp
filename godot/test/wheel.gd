extends SceneTree
## The steering wheel and what the driver sees, sharp: xvfb-run -s "-screen 0 1920x1080x24" godot --fixed-fps 60 -s test/wheel.gd -- <folder>
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false     # Needs --fixed-fps. Only the pictures are drawn
	root.size = Vector2i(1920, 1080); var a := OS.get_cmdline_user_args(); var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var cam := Camera3D.new(); cam.near = 0.03; cam.far = 1200.0; root.add_child(cam); cam.current = true
	var s := KartSim.new(); s.track = t; s.reset(t.place(300, 0.0), t.heading(300)); var v := KartView.new(); root.add_child(v); v.setup(2, 0, 27); v.with_screen(); s.held = true; v.set_revs(13200.0); v.display.text = "58.42"; v.small[0].text = "13200"
	for k in 40: s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
	for q: Array in [["w1", 0.0], ["w2", 0.0], ["w3", -0.22]]:
		s.angle = q[1]; for k in 60: v.update(s, 1.0 / 60)
		var wheel := s.pos + s.basis * (KartView.WHEEL - Vector3(0, KartSim.height(), 0)); v.bare_head = true; v.update(s, 0.0)
		if q[0] == "w1": cam.global_position = wheel + s.basis * Vector3(0.10, 0.34, 0.34); cam.look_at(wheel); cam.fov = 48.0
		else: cam.global_transform = Transform3D(s.basis * Basis(Vector3.UP, s.angle * 0.5) * Basis(Vector3.RIGHT, -0.20), v.eye()); cam.fov = 62.0
		RenderingServer.render_loop_enabled = true
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[0], q[0]]); RenderingServer.render_loop_enabled = false
	quit()
