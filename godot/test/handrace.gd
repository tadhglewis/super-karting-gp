extends SceneTree
## A whole lap at the speed you see it, with gears: every gear change, every trip of the right hand and how fast the hand and the fingers move. Headless for the numbers:
## godot --headless --fixed-fps 60 -s test/handrace.gd -- <track> [folder from to views]: with a folder also every picture between two times, from the seat (eye), close (near) or from the side (right).
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; root.size = Vector2i(960, 720); var step := maxi(int(OS.get_environment("STEP")), 1); var t := Track.new(a[0] if a else "mooresville"); var cam: Camera3D
	if a.size() > 1: var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame); cam = Camera3D.new(); cam.near = 0.04; cam.far = 1200.0; root.add_child(cam); cam.current = true
	var s := KartSim.new(); s.track = t; s.gears = true; s.reset(t.place(t.length - 20.0, 0.0), t.heading(t.length - 20.0)); var v := KartView.new(); root.add_child(v); v.setup(2, 0, 27); v.with_screen(); var ai := AiDriver.new(s, 0.96)
	var views := {eye = [Vector3.ZERO, Vector3.ZERO, 70.0], near = [Vector3(0.45, 0.95, 0.35), Vector3(0.22, 0.50, -0.14), 26.0], right = [Vector3(1.5, 0.95, -0.9), Vector3(0.12, 0.40, 0.0), 32.0]}
	var hid := v.rig.find_bone("hand_R"); var tip := v.rig.find_bone("finger23_R"); var g := s.gear; var trips := 0; var aborted := 0; var away := 0.0; var ups := 0; var downs := 0; var last := 0.0; var gaps := []; var was := Vector3.ZERO; var bent := Quaternion.IDENTITY; var quick := 0.0; var curl := 0.0; var clicks := 0; var r0 := 0.0; var gone := 0.0; var got := 0
	var time := 0.0; var from := s.at; var begun := -1.0; var n := 0; var lap := 0.0; var flick := 0; var way := 0.0
	while time < 240.0:
		time += 1.0 / 60; ai.drive(1.0 / 60)
		if OS.get_environment("KEYS"): s.throttle = 1.0 if s.throttle > 0.45 else 0.0; s.brake = 1.0 if s.brake > 0.25 else 0.0      # As someone with a keyboard
		if OS.get_environment("OWN"):      # Changes in quick rows, as someone who does it themselves
			s.by_itself = false; var turn := s.speed() / KartSim.RADIUS_R * 9.5493
			if s.gear < 6 and turn * s.in_gear(s.gear) > 13000.0 and s.brake < 0.1: s.shift(1)
			elif s.gear > 1 and turn * s.in_gear(s.gear - 1) < 12000.0 and s.brake > 0.1: s.shift(-1)
		s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
		if begun < 0.0:
			if time > 15.0 and s.at < 40: begun = time
		if s.gear != g:
			if begun >= 0.0: ups += int(s.gear > g); downs += int(s.gear < g); gaps.append(time - last)
			if a.size() > 1 or OS.get_environment("LIST"): print("%.2f  %d to %d  %3.0f km/h  reach %.2f" % [time, g, s.gear, s.speed() * 3.6, v.reach])
			last = time; g = s.gear
		var h := v.rig.get_bone_global_pose(hid).origin; var q := v.rig.get_bone_pose_rotation(tip)
		if begun >= 0.0:
			quick = maxf(quick, h.distance_to(was) * 60.0); curl = maxf(curl, rad_to_deg(q.angle_to(bent)))
			if v.reach > 0.02: away += 1.0 / 60
			if r0 <= 0.02 and v.reach > 0.02: trips += 1; got = v.clicks; gone = time
			if r0 > 0.02 and v.reach <= 0.02 and v.clicks == got: aborted += 1
			if signf(v.reach - r0) != way and v.reach != r0: flick += int(way != 0.0); way = signf(v.reach - r0)
		was = h; bent = q; r0 = v.reach
		if begun >= 0.0 and time > begun + 15.0 and s.at < 40: lap = time - begun; break
		if a.size() > 4 and time > float(a[2]) and time <= float(a[3]):
			n += 1; if n % step != 0: continue
			for k: String in a[4].split(","):
				var e: Array = views[k]; v.bare_head = k == "eye"; v.update(s, 0.0)
				if k == "eye": cam.global_transform = Transform3D(s.basis * Basis(Vector3.RIGHT, -0.22), v.eye())
				else: cam.global_position = s.pos + s.basis * e[0] - Vector3(0, 0.235, 0); cam.look_at(s.pos + s.basis * e[1] - Vector3(0, 0.235, 0))
				cam.fov = e[2]; RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [a[1], k, n], 0.9); RenderingServer.render_loop_enabled = false
		elif a.size() > 4 and time > float(a[3]): quit(); return
	gaps.sort(); var all := ups + downs
	print("%s: lap %.2f s, %d up, %d down, one every %.2f s (half of them within %.2f s of the last), %d trips of the hand, %d for nothing, turned round %d times, off the wheel %.0f%%, hand up to %.1f m/s, fingertip joint up to %.0f degrees a picture" % [a[0] if a else "", lap, ups, downs, lap / maxi(all, 1), gaps[gaps.size() / 2] if gaps else 0.0, trips, aborted, flick, away / maxf(lap, 1.0) * 100.0, quick, curl]); quit()
