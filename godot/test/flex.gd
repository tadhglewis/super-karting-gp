extends SceneTree
## The frame, the tyres and the inside rear wheel at work, seen from cameras on the kart. godot --fixed-fps 60 -s test/flex.gd -- <folder> scan   prints what happens when; then <folder> <second> <seconds> <camera> takes pictures
var main: Node
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; main = load("res://game/main.tscn").instantiate(); root.add_child(main); seed(5)
	while main.state == "loading": await process_frame
	main.light = false; main.world.sun.shadow_enabled = true; root.scaling_3d_scale = 1.0; for i in 18: await process_frame
	main.opt.cars = 1; main.opt.laps = 3; main.opt.camera = 1; main._solo(); var me: Racer = main.race.me; main.race._make_ai(me); var s: KartSim = me.sim
	while main.race.phase != Race.GREEN: await process_frame
	var n := 0; var from := float(a[1]) if a[1] != "scan" else 0.0; var cam := Camera3D.new(); cam.near = 0.03; cam.far = 1500; root.add_child(cam); var k := 0
	while true:
		await process_frame; n += 1; var t := n / 60.0
		if a[1] == "scan":
			if n % 15 == 0: print("%.2f v %.1f gx %.2f gz %.2f twist %.2f deg load %s squash mm %s kerb %.1f thr %.1f br %.1f ang %.2f" % [t, s.speed(), s.g_force.x, s.g_force.z, rad_to_deg(s.twist), Array(s.load).map(func(x: float) -> int: return int(x)), Array(s.squash).map(func(x: float) -> float: return snappedf(x * 1000, 0.1)), s.kerb, s.throttle, s.brake, s.angle])
			if t > 50: quit(); return
			continue
		if t < from: continue
		if t > from + float(a[2]): quit(); return
		var c: Array = {"rear": [Vector3(-1.35, 0.30, 1.25), Vector3(-0.35, 0.16, 0.25), 48.0], "rear_r": [Vector3(1.35, 0.30, 1.25), Vector3(0.35, 0.16, 0.25), 48.0], "back": [Vector3(0, 0.42, 1.95), Vector3(0, 0.26, 0.2), 48.0], "front": [Vector3(0.0, 0.42, -2.3), Vector3(0, 0.22, -0.2), 44.0], "wheel": [Vector3(-1.15, 0.22, -1.35), Vector3(-0.45, 0.14, -0.55), 34.0], "wheel_r": [Vector3(1.15, 0.22, -1.35), Vector3(0.45, 0.14, -0.55), 34.0]}[a[3]]
		var up := Basis(Vector3.UP, s.basis.get_euler().y); cam.global_position = s.pos + up * (c[0] - Vector3(0, 0.235, 0)); cam.look_at(s.pos + up * (c[1] - Vector3(0, 0.235, 0))); cam.fov = c[2]; cam.current = true
		RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [a[0], a[3], k], 0.93); k += 1; n += 1; RenderingServer.render_loop_enabled = false
