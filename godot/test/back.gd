extends SceneTree
## xvfb godot --fixed-fps 60 -s test/back.gd -- <folder>: looking back with Shift, before and after, straight and in a corner.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var dir := OS.get_cmdline_user_args()[0]; var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var c := Camera3D.new(); root.add_child(c); c.near = 0.05; c.far = 900.0; c.current = true; c.fov = 84.0
	var s := KartSim.new(); s.track = t; s.reset(t.place(300, 0.0), t.heading(300)); var v := KartView.new(); root.add_child(v); v.setup(3, 1, 27); s.held = true; v.bare_head = true
	for a: float in [0.0, 0.3]:
		s.angle = a; for f in 40: v.update(s, 1.0 / 60)
		for q: Array in [["old", Vector3.ZERO], ["new", Vector3(0, 0.04, 0.30)]]:
			c.global_basis = v.global_basis * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.10); c.position = v.eye() + v.global_basis * q[1]; RenderingServer.render_loop_enabled = true
			for f in 3: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s%d.png" % [dir, q[0], int(a * 10)]); RenderingServer.render_loop_enabled = false
	print(v.eye() - v.position); quit()
