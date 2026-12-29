extends SceneTree
## Our kart from the angles of the photos: xvfb-run godot --fixed-fps 60 -s test/kartlook.gd -- <folder> [livery] [style] [which] [helmet] [plate]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false     # Needs --fixed-fps. Only the pictures are drawn
	var a := OS.get_cmdline_user_args(); var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var cam := Camera3D.new(); cam.near = 0.05; cam.far = 1200.0; root.add_child(cam); cam.current = true
	var s := KartSim.new(); s.track = t; s.reset(t.place(300, 0.0), t.heading(300)); var v := KartView.new(); root.add_child(v); v.setup(int(a[1]) if a.size() > 1 else 2, int(a[2]) if a.size() > 2 else 0, 27); v.trophies(int(a[4]) if a.size() > 4 else 0, int(a[5]) if a.size() > 5 else 0); s.held = true; s.steer = -0.25
	for k in 40: s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
	for q: Array in [["p4", Vector3(4.4, 1.15, -2.9), Vector3(0.0, 0.42, -0.12), 23.0], ["p2", Vector3(3.6, 0.75, -4.2), Vector3(0, 0.36, 0.0), 23.0], ["p10", Vector3(1.9, 1.25, 2.3), Vector3(0, 0.25, -0.1), 40.0], ["p6", Vector3(-1.5, 1.2, -2.4), Vector3(0, 0.25, -0.2), 40.0]]:
		if a.size() > 3 and not q[0] in a[3].split(","): continue
		cam.global_position = s.pos + s.basis * q[1] - Vector3(0, 0.235, 0); cam.look_at(s.pos + s.basis * q[2] - Vector3(0, 0.235, 0)); cam.fov = q[3]; RenderingServer.render_loop_enabled = true
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[0], q[0]]); RenderingServer.render_loop_enabled = false
	quit()
