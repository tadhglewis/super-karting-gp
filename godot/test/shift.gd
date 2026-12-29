extends SceneTree
## A gear change, picture by picture: xvfb-run godot --fixed-fps 60 -s test/shift.gd -- <folder> [views] [frames after the start, or "clip"] [way] [steering]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var a := OS.get_cmdline_user_args(); root.size = Vector2i(960, 720) if not "card" in a[1] else Vector2i(1920, 1280)
	var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var cam := Camera3D.new(); cam.near = 0.04; cam.far = 1200.0; root.add_child(cam); cam.current = true
	var s := KartSim.new(); s.track = t; s.gears = true; s.reset(t.place(300, 0.0), t.heading(300)); s.gear = 3; var v := KartView.new(); root.add_child(v); v.setup(2, 0, 27); v.with_screen(); s.held = true
	for k in 40: s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
	s.angle = float(a[4]) if a.size() > 4 else 0.0; for k in 60: v.update(s, 1.0 / 60)
	var views := {eye = [Vector3.ZERO, Vector3.ZERO, 80.0], right = [Vector3(1.5, 0.95, -0.9), Vector3(0.12, 0.40, 0.0), 32.0], top = [Vector3(0.75, 1.35, 0.25), Vector3(0.15, 0.40, -0.05), 40.0], low = [Vector3(1.2, 0.55, -0.55), Vector3(0.2, 0.28, 0.0), 32.0], left = [Vector3(-1.05, 0.98, -0.45), Vector3(-0.20, 0.50, 0.0), 24.0], sleeve = [Vector3(1.05, 0.98, -0.35), Vector3(0.22, 0.50, 0.05), 20.0], card = [Vector3(1.05, 0.98, -0.55), Vector3(0.16, 0.42, -0.14), 24.0], palm = [Vector3(-0.25, 0.95, -0.55), Vector3(0.24, 0.52, -0.14), 24.0], near = [Vector3(0.45, 0.95, 0.35), Vector3(0.24, 0.52, -0.14), 24.0], fist = [Vector3(0.95, 0.85, -0.45), Vector3(0.21, 0.50, -0.12), 26.0], patch = [Vector3(0.95, 0.85, -0.45), Vector3(0.10, 0.46, -0.12), 9.0], rear = [Vector3(0.45, 0.90, 0.62), Vector3(0.20, 0.49, -0.12), 34.0], behind = [Vector3(0.75, 1.0, 1.15), Vector3(0.15, 0.40, -0.1), 34.0], front = [Vector3(0.75, 0.95, -1.35), Vector3(0.1, 0.42, -0.1), 28.0], stub = [Vector3(1.15, 0.45, -1.25), Vector3(0.42, 0.15, -0.6), 26.0], motor = [Vector3(1.35, 0.70, 0.55), Vector3(0.32, 0.18, 0.13), 26.0]}
	s.held = false; s.vel = -s.basis.z * 22.0; s.rpm = 9000.0
	var clip := a.size() > 2 and a[2] == "clip"; var at := [0] if a.size() < 3 else (range(0, 50) if clip else Array(a[2].split(",")).map(func(q: String) -> int: return int(q))); var way := int(a[3]) if a.size() > 3 else 1
	for f in int(at[-1]) + 1:
		if f == 10: s.gear += way
		v.update(s, 1.0 / 60)
		if not f in at: continue
		for q: String in a[1].split(","):
			var e: Array = views[q]; v.bare_head = q == "eye"; v.update(s, 0.0)
			if q == "eye": cam.global_transform = Transform3D(s.basis * Basis(Vector3.RIGHT, -0.32 if a.size() > 5 else -0.10), v.eye())
			else: cam.global_position = s.pos + s.basis * e[0] - Vector3(0, 0.235, 0); cam.look_at(s.pos + s.basis * e[1] - Vector3(0, 0.235, 0))
			cam.fov = e[2]; RenderingServer.render_loop_enabled = true
			for k in 2: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [a[0], q, f], 0.93); RenderingServer.render_loop_enabled = false
	quit()
