extends SceneTree
## Which things a place on a track spends its triangles on, with a grid of karts. For the whole lap without karts see cost.gd. What a track costs to draw on a phone, around a lap behind a grid of karts, and which things it goes to: TRACK=<id> godot --fixed-fps 60 -s test/spot.gd -- [level, 1 is a phone's] [metres along the lap: what everything there costs]. Shadows are counted too, as everything in them is drawn again.
func _init() -> void: _go.call_deferred()
var main: Node
func frame() -> Vector2i:
	RenderingServer.render_loop_enabled = true; for i in 3: await process_frame
	await RenderingServer.frame_post_draw; RenderingServer.render_loop_enabled = false
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func _go() -> void:
	RenderingServer.render_loop_enabled = false; root.size = Vector2i(1280, 720); var a := OS.get_cmdline_user_args(); var level := int(a[0]) if a.size() > 0 else 1; var id := OS.get_environment("TRACK"); if id == "": id = "mooresville"     # Needs --fixed-fps
	main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.opt.track = id; main.opt.quality = level; main.opt.cars = 11; main.opt.laps = 3; main._quality(); await main._solo(); main.race._make_ai(main.race.me); var worst := Vector2i.ZERO; var most := 0; var sum := 0.0; var where := 0.0
	main.set_process(false); var t: Track = main.track; var n := 16; var cam: Camera3D = main.cam; var worst_at := 0
	for i in (0 if a.size() > 1 else n):      # From a kart's seat, all karts still on the grid, which is where most is seen at once
		look(t, cam, t.length * i / n - 14.0); var c := await frame(); sum += float(c.x) / n; most = maxi(most, c.y)
		if c.x > worst.x: worst = c; worst_at = i
	if a.size() < 2: print("%s level %d: most %d triangles (at %d m), mean %d, most draws %d, pictures and shapes %d MB" % [id, level, worst.x, t.length * worst_at / n, sum, most, (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)) / 1048576])
	if a.size() > 1:
		look(t, cam, float(a[1]) - 14.0); var kinds := {}; var all := await frame(); print(id, " level ", level, " at ", a[1], " m: ", all.x, " triangles, ", all.y, " draws, of them:")
		for c in main.world.get_children(): if c is GeometryInstance3D and c.visible:
			var m: Material = c.material_override if c.material_override else (c.mesh.surface_get_material(0) if c is MeshInstance3D and c.mesh.get_surface_count() > 0 else null); var k := "other"
			for name: String in main.world.mats: if main.world.mats[name] == m: k = name
			if not kinds.has(k): kinds[k] = []
			kinds[k].append(c)
		var rows := []
		for k: String in kinds:
			for c: Node3D in kinds[k]: c.visible = false
			var less := await frame(); rows.append([all.x - less.x, all.y - less.y, k])
			for c: Node3D in kinds[k]: c.visible = true
		main.world.sun.shadow_enabled = false; var dark := await frame(); rows.append([all.x - dark.x, all.y - dark.y, "(all shadows)"]); main.world.sun.shadow_enabled = true
		main.world.visible = false; var bare := await frame(); rows.append([bare.x, bare.y, "(all but the world)"])
		rows.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
		for r: Array in rows: if r[0] > 3000 or r[1] > 8: print("  %8d triangles %4d draws  %s" % r)
	quit()
func look(t: Track, cam: Camera3D, s: float) -> void: cam.position = t.place(s, 0.0) + Vector3(0, 0.9, 0); cam.rotation = Vector3(0, t.heading(s), 0); cam.h_offset = 0.0; cam.v_offset = 0.0; cam.fov = 72.0
