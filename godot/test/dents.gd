extends SceneTree
## xvfb godot --fixed-fps 60 -s test/dents.gd -- <folder>: the same kart whole, after a knock and after a hard race: nose, side and tail.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var dir := OS.get_cmdline_user_args()[0]; var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var cam := Camera3D.new(); cam.near = 0.05; cam.far = 1200.0; root.add_child(cam); cam.current = true; cam.fov = 34.0
	var s := KartSim.new(); s.track = t; s.reset(t.place(300, 0.0), t.heading(300)); var v := KartView.new(); root.add_child(v); v.setup(0, 0, 27); s.held = true; seed(3); s.bursts = false
	for state in 3:
		for hit: Array in [[], [[Vector3(-0.3, 0, -0.95), 3.0], [Vector3(-1, 0, 0.1), 3.0]], [[Vector3(0.3, 0, -0.95), 6.5], [Vector3(-1, 0, 0.1), 6.0], [Vector3(-0.4, 0, 0.9), 6.0]]][state]: s.hurt(hit[0], hit[1])
		for k in 60: s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
		for q: Array in [["a", Vector3(-1.9, 1.0, -2.6), Vector3(-0.1, 0.25, -0.35)], ["b", Vector3(-1.7, 1.1, 2.4), Vector3(-0.1, 0.25, 0.4)]]:
			cam.global_position = s.pos + s.basis * q[1] - Vector3(0, 0.235, 0); cam.look_at(s.pos + s.basis * q[2] - Vector3(0, 0.235, 0)); RenderingServer.render_loop_enabled = true
			for k in 4: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s%d.png" % [dir, q[0], state]); RenderingServer.render_loop_enabled = false
	quit()
