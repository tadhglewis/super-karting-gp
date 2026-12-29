extends SceneTree
## Does the hand go round the gear lever or through it: xvfb-run godot --fixed-fps 60 -s test/grip.gd -- [folder] [views]. Works without pictures too. How deep any finger, the palm or the wrist is in the lever or in the rim, in mm, at every point of the way there.
func _init() -> void: _go.call_deferred()
func gap(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> float: var q := Geometry3D.get_closest_points_between_segments(a, b, c, d); return q[0].distance_to(q[1])
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var a := OS.get_cmdline_user_args(); root.size = Vector2i(960, 720); var t := Track.new(); var cam: Camera3D
	if a: var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame); cam = Camera3D.new(); cam.near = 0.04; root.add_child(cam); cam.current = true
	var s := KartSim.new(); s.track = t; s.gears = true; s.reset(t.place(300, 0.0), t.heading(300)); s.gear = 3; s.held = true; var v := KartView.new(); root.add_child(v); v.setup(2, 0, 27); v.with_screen()
	for k in 40: s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
	var views := {fist = [Vector3(0.95, 0.85, -0.45), 20.0], near = [Vector3(0.45, 0.95, 0.35), 20.0], palm = [Vector3(-0.25, 0.95, -0.55), 20.0], front = [Vector3(0.35, 0.75, -1.0), 16.0], eye = [Vector3.ZERO, 60.0]}
	var steps := 20; var worst := 0.0
	for turned: float in ([0.0] if a else [0.0, 0.25, -0.25]):
		v.steered = turned
		for k in steps + 1:
			v.reach = float(k) / steps; v.lever = 0.0; v._driver(s, 0.0); v._show_kit(0.0); var rig := v.rig; var p := func(b: String) -> Vector3: return rig.get_bone_global_pose(rig.find_bone(b)).origin
			var d := GearKit.GRIP_WAY.normalized(); var low := GearKit.GRIP - d * 0.052; var high := GearKit.GRIP + d * 0.050; var bits := []
			for f in range(1, 6):
				var at := []; for j in range(1, 4): at.append(p.call("finger%d%d_R" % [f, j]))
				at.append(at[2] + (rig.get_bone_global_pose(rig.find_bone("finger%d3_R" % f)).basis.y).normalized() * 0.014); for j in 3: if f > 1 or j > 0: bits.append(["finger %d, joint %d" % [f, j + 1], at[j], at[j + 1], 0.0085])
				if f > 1: bits.append(["palm %d" % f, (p.call("hand_R") as Vector3).lerp(at[0], 0.45), at[0], 0.012])
			var deep := -99.0; var who := ""; var rim := -99.0; var who2 := ""
			for q: Array in bits:
				var g: float = 1000.0 * (q[3] + 0.0142 - gap(q[1], q[2], low, high)); if g > deep: deep = g; who = q[0]
				for n in 48:
					var x := KartView.COLUMN.cross(Vector3.RIGHT).normalized(); var c1 := KartView.WHEEL + (Vector3.RIGHT * cos(TAU * n / 48) + x * sin(TAU * n / 48)) * KartView.RIM; var c2 := KartView.WHEEL + (Vector3.RIGHT * cos(TAU * (n + 1) / 48) + x * sin(TAU * (n + 1) / 48)) * KartView.RIM
					g = 1000.0 * (q[3] + 0.0142 - gap(q[1], q[2], c1, c2)); if g > rim: rim = g; who2 = q[0]
			print("turned %5.2f, reach %.2f: lever %5.1f mm %-18s rim %5.1f mm %s" % [turned, v.reach, deep, who, rim, who2]); if k > 0 and k < steps: worst = maxf(worst, deep)
			if a and k % 4 == 0:
				for q: String in a[1].split(","):
					var e: Array = views[q]; v.bare_head = q == "eye"
					if q == "eye": cam.global_transform = Transform3D(s.basis * Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.UP, -0.15), v.eye())
					else: cam.global_position = s.pos + s.basis * e[0] - Vector3(0, 0.235, 0); cam.look_at(s.pos + s.basis * Vector3(0.24, 0.52, -0.14) - Vector3(0, 0.235, 0))
					cam.fov = e[1]; RenderingServer.render_loop_enabled = true
					for n in 2: await process_frame
					await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [a[0], q, k], 0.93); RenderingServer.render_loop_enabled = false
	print("deepest on the way: %.1f mm" % worst); quit()
