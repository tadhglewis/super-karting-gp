extends SceneTree
## Close looks at the parts of the kart: xvfb-run godot --fixed-fps 60 -s test/parts.gd -- <folder> [which] [steer] [nobody]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args(); var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var cam := Camera3D.new(); cam.near = 0.02; cam.far = 1200.0; root.add_child(cam); cam.current = true
	var s := KartSim.new(); s.track = t; s.reset(t.place(300, 0.0), t.heading(300)); var v := KartView.new(); root.add_child(v); v.setup(2, 0, 27); s.held = true; s.steer = float(a[2]) if a.size() > 2 else 0.0; v.with_screen()
	for k in 40: s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
	if OS.get_environment("BURST"): for i in 4: s.puncture[i] = 1.0
	for k in 20: s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
	if a.size() > 3: v.rig.visible = false; v.kart.get_node("helmet").visible = false
	for q: Array in [["steer", Vector3(0.55, 0.75, -1.25), Vector3(0.05, 0.10, -0.56), 32.0], ["stub", Vector3(0.10, 0.42, -0.10), Vector3(0.38, 0.12, -0.58), 34.0], ["pedals", Vector3(0.0, 0.62, -0.25), Vector3(0.0, 0.12, -0.66), 46.0], ["brake", Vector3(-0.75, 0.62, 1.05), Vector3(-0.22, 0.16, 0.43), 28.0], ["chain", Vector3(0.55, 0.75, 1.05), Vector3(0.20, 0.17, 0.30), 32.0], ["burst", Vector3(1.15, 0.42, 1.25), Vector3(0.52, 0.11, 0.42), 26.0], ["burstf", Vector3(-1.2, 0.40, -1.35), Vector3(-0.47, 0.10, -0.58), 26.0], ["inside", Vector3(0.05, 0.34, -0.18), Vector3(0.45, 0.12, -0.60), 30.0], ["back", Vector3(-0.25, 0.62, 1.55), Vector3(-0.05, 0.25, 0.35), 40.0], ["engine", Vector3(1.25, 0.75, -0.25), Vector3(0.28, 0.22, 0.05), 34.0], ["left", Vector3(-1.25, 0.95, -0.35), Vector3(-0.28, 0.25, 0.05), 38.0]]:
		if a.size() > 1 and a[1] != "all" and not q[0] in a[1].split(","): continue
		cam.global_position = s.pos + s.basis * q[1] - Vector3(0, 0.235, 0); cam.look_at(s.pos + s.basis * q[2] - Vector3(0, 0.235, 0)); cam.fov = q[3]; RenderingServer.render_loop_enabled = true
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[0], q[0]]); RenderingServer.render_loop_enabled = false
	quit()
