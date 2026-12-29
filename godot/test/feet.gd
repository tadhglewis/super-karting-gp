extends SceneTree
## tools: xvfb godot -s test/feet.gd -- <folder>: the driver's feet, legs and body: at rest, on the gas, on the brake, steering left and right.
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var dir := OS.get_cmdline_user_args()[0]; var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var c := Camera3D.new(); root.add_child(c); c.near = 0.02; c.far = 900.0; c.current = true
	var s := KartSim.new(); s.track = t; s.reset(t.place(300, 0.0), t.heading(300)); var v := KartView.new(); root.add_child(v); v.setup(3, 1, 27); s.held = true
	for q: Array in [["rest", 0.0, 0.0, 0.0], ["gas", 1.0, 0.0, 0.0], ["brake", 0.0, 1.0, 0.0], ["left", 0.6, 0.0, 0.35], ["right", 0.6, 0.0, -0.35]]:
		s.throttle = q[1]; s.brake = q[2]; s.angle = q[3]; s.g_force = Vector3(signf(q[3]) * 2.0, 0, 0)
		for f in 40: v.update(s, 1.0 / 60)
		for cam: Array in [["side", Vector3(0.62, 0.50, -0.30), Vector3(0.14, 0.13, -0.60), 40.0], ["top", Vector3(-0.55, 0.42, -0.45), Vector3(-0.14, 0.13, -0.62), 40.0], ["knee", Vector3(0.75, 0.75, -0.75), Vector3(0.22, 0.27, -0.25), 30.0], ["front", Vector3(1.0, 1.3, -2.3), Vector3(0, 0.38, 0.0), 30.0]]:
			c.global_position = v.kart.global_transform * cam[1]; c.look_at(v.kart.global_transform * cam[2]); c.fov = cam[3]; RenderingServer.render_loop_enabled = true
			for f in 3: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_%s.png" % [dir, q[0], cam[0]]); RenderingServer.render_loop_enabled = false
	quit()
