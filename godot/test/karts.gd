extends SceneTree
## Pictures of karts on the track: xvfb-run godot -s test/karts.gd -- <folder>
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false
	var out := OS.get_cmdline_user_args()[0]; var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var cam := Camera3D.new(); cam.near = 0.05; cam.far = 1200.0; root.add_child(cam); cam.current = true; var views: Array[KartView] = []; var sims: Array[KartSim] = []
	for i in 5:
		var s := KartSim.new(); s.track = t; s.reset(t.place(300 - i * 3.0, 1.2 if i % 2 else -1.0), t.heading(300)); var v := KartView.new(); root.add_child(v); v.setup(i, i, 7 + i * 11); views.append(v); sims.append(s)
		for k in 30: s.held = true; s.advance(1.0 / 60, 4)
	sims[1].steer = 0.8; sims[2].bumper = 1.0; sims[2].steering = 0.8; sims[0].steer = -0.6
	for k in 30: for i in 5: sims[i].advance(1.0 / 60, 4); views[i].update(sims[i], 1.0 / 60)
	for q: Array in [["k1", Vector3(1.9, 0.9, -2.0), Vector3(0, 0.3, 0), 45.0], ["k2", Vector3(-1.6, 0.8, 2.2), Vector3(0, 0.3, 0), 45.0], ["k3", Vector3.ZERO, Vector3.ZERO, 82.0], ["k4", Vector3(0, 1.5, 3.2), Vector3(0, 0.6, -2), 60.0]]:
		var s := sims[0]; views[0].bare_head = q[0] == "k3"; views[0].update(s, 0.016)
		if q[0] == "k3": views[0].with_screen(); views[0].display.text = "52.88"; views[0].set_revs(13000); cam.global_position = views[0].eye(); cam.global_basis = s.basis * Basis(Vector3.RIGHT, -0.12)
		else: cam.global_position = s.pos + s.basis * q[1] - Vector3(0, 0.235, 0); cam.look_at(s.pos + s.basis * q[2] - Vector3(0, 0.235, 0))
		cam.fov = q[3]; RenderingServer.render_loop_enabled = true
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, q[0]]); print(q[0], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
