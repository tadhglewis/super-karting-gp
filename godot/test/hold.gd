extends SceneTree
## How the hands hold the steering wheel. godot --headless --fixed-fps 60 -s test/hold.gd: how deep a finger or thumb is in the rim, in mm, at every place of the wheel and while it is thrown from side to side over bumps, how far the thumbs move,
## and that nothing jumps. With pictures: xvfb-run godot --fixed-fps 60 -s test/hold.gd -- <folder> <stills|drive> [views: eye,left,right]. "drive" is part of a real lap, 30 pictures a second, FROM and FOR in seconds.
const TUBE := 0.0165      ## The rim with its leather
const THICK := 0.0085     ## Half a finger with its glove. The leather and the glove give, so a few mm is a firm grip
const MOST := 5.0
var v: KartView
func _init() -> void: _go.call_deferred()
func joints(a: int) -> Array:
	var all := []; var q: String = "LR"[a]
	for f in range(1, 6):
		var at := []; for j in range(1, 4): at.append(v.rig.get_bone_global_pose(v.rig.find_bone("finger%d%d_%s" % [f, j, q])).origin)
		at.append(at[2] + v.rig.get_bone_global_pose(v.rig.find_bone("finger%d3_%s" % [f, q])).basis.y.normalized() * (0.021 if f > 1 else 0.024)); all.append(at)
	return all
func deep(at: Array, f: int) -> float:
	var worst := -99.0
	for j in range(1 if f == 0 else 0, 3): for k in 9:
		var p: Vector3 = (at[j] as Vector3).lerp(at[j + 1], k / 8.0) - KartView.WHEEL; var up := p.dot(KartView.COLUMN); worst = maxf(worst, 1000.0 * (TUBE + THICK - Vector2((p - KartView.COLUMN * up).length() - KartView.RIM, up).length()))
	return worst
func tip(a: int) -> Vector3: return Basis(KartView.COLUMN, -v.steered * KartView.LOCK) * (joints(a)[0][3] - KartView.WHEEL) * 1000.0
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var a := OS.get_cmdline_user_args(); root.size = Vector2i(960, 720); var t := Track.new(); var s := KartSim.new(); s.track = t; var start := 300.0; s.reset(t.place(start, 0.0), t.heading(start)); v = KartView.new(); var cam: Camera3D
	if a: var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame); cam = Camera3D.new(); cam.near = 0.04; cam.far = 1200.0; root.add_child(cam); cam.current = true
	root.add_child(v); v.setup(2, 0, 27); v.with_screen()
	var views := {eye = [Vector3.ZERO, Vector3.ZERO, 62.0], left = [Vector3(-0.02, 0.98, 0.10), Vector3(-0.15, 0.55, -0.14), 34.0], right = [Vector3(0.02, 0.98, 0.10), Vector3(0.15, 0.55, -0.14), 34.0], under = [Vector3(-0.75, 0.62, -0.75), Vector3(-0.15, 0.52, -0.14), 20.0]}
	var shot := func(name_: String, which: String) -> void:
		for k: String in which.split(","):
			var e: Array = views[k]; v.bare_head = true; v.update(s, 0.0)
			if k == "eye": cam.global_transform = Transform3D(s.basis * Basis(Vector3.RIGHT, -0.34), v.eye())
			else: cam.global_position = s.pos + s.basis * e[0] - Vector3(0, 0.235, 0); cam.look_at(s.pos + s.basis * e[1] - Vector3(0, 0.235, 0))
			cam.fov = e[2]; RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [a[0], k, name_], 0.92); RenderingServer.render_loop_enabled = false
	var which := a[2] if a.size() > 2 else "eye"
	if a.size() > 1 and a[1] == "drive":
		var ai := AiDriver.new(s, 0.96); var n := 0; var from := float(OS.get_environment("FROM")); var long := float(OS.get_environment("FOR")) if OS.get_environment("FOR") else 6.0
		for i in int((from + long) * 60.0):
			ai.drive(1.0 / 60); s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
			if i >= from * 60.0 and i % 2 == 0: await shot.call("%04d" % n, which); n += 1
		quit(); return
	s.held = true; for k in 40: s.advance(1.0 / 60, 4); v.update(s, 1.0 / 60)
	var bad := 0; var home := [Vector3.ZERO, Vector3.ZERO]
	for turned: float in [0.0, 0.05, 0.1, 0.2, 0.3, 0.4, -0.05, -0.1, -0.2, -0.3, -0.4]:
		if a and not turned in [0.0, 0.1, 0.4, -0.1, -0.4]: continue
		s.angle = turned; for k in 90: v.update(s, 1.0 / 60)
		var line := "wheel %4.0f degrees:" % rad_to_deg(turned * KartView.LOCK)
		for h in 2:
			var all := joints(h); if turned == 0.0: home[h] = tip(h)
			line += "  %s thumb %4.1f deep, moved %4.1f mm, fingers" % [["left", "right"][h], deep(all[0], 0), tip(h).distance_to(home[h])]
			for f in 5: var d := deep(all[f], f); bad += int(d > MOST); if f: line += " %4.1f" % d
		print(line); if a: await shot.call("%+03d" % int(turned * 100), which)
	if a: quit(); return
	var was := [[], []]; var quick := 0.0; var worst := -99.0; seed(3)      # Thrown about, as on a kerb in a slide
	for i in 1200:
		s.angle = 0.4 * sin(i * 0.05) * sin(i * 0.013) + (0.06 * sin(i * 0.9) if i % 300 > 200 else 0.0); s.shake = 1.0 if i % 300 > 200 else 0.0; s.g_force = Vector3(2.0 * sin(i * 0.05), 0, 1.2 * sin(i * 0.031)); v.update(s, 1.0 / 60)
		for h in 2:
			var all := joints(h); var hand := v.rig.get_bone_global_pose(v.rig.find_bone("hand_" + "LR"[h])).affine_inverse(); var now := []
			for f in 5: worst = maxf(worst, deep(all[f], f)); now.append(hand * (all[f][3] as Vector3))
			if was[h]: for f in 5: quick = maxf(quick, (now[f] as Vector3).distance_to(was[h][f]) * 1000.0)
			was[h] = now
	bad += int(worst > MOST) + int(quick > 4.0); print("thrown about: %.1f mm deep at most, a fingertip moves up to %.1f mm in the hand from one picture to the next" % [worst, quick])
	s.shake = 0.0; var t0 := Time.get_ticks_usec(); for i in 600: v._driver(s, 1.0 / 60)
	var near := (Time.get_ticks_usec() - t0) / 600.0; v._close_by = false; t0 = Time.get_ticks_usec(); for i in 600: v._driver(s, 1.0 / 60)
	print("the driver costs %.0f us a picture, %.0f us with still fingers" % [near, (Time.get_ticks_usec() - t0) / 600.0]); print("all fine" if bad == 0 else "FAIL  %d" % bad); quit()
