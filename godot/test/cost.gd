extends SceneTree
## What a track costs to draw, all round the lap and without karts. TRACK=<id> xvfb-run godot -s test/cost.gd -- [levels, as 02] [plain]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; root.size = Vector2i(844, 390); var a := OS.get_cmdline_user_args(); var plain := "plain" in a; var t := Track.new(OS.get_environment("TRACK") if OS.has_environment("TRACK") else Track.FIRST); var w := World.new(); root.add_child(w); var t0 := Time.get_ticks_msec(); await w.build(t, plain, func() -> void: await process_frame); print("COST ready after %d ms" % (Time.get_ticks_msec() - t0))
	var cam := Camera3D.new(); cam.near = 0.05; cam.far = 1200.0; cam.fov = 70.0; root.add_child(cam); cam.current = true; var R := RenderingServer; var v := root.get_viewport_rid(); R.render_loop_enabled = true
	for l: String in (a[0] if a.size() and a[0].is_valid_int() else "02"):
		var q: Dictionary = Picture.LEVELS[int(l)]; var sun := w.sun; sun.shadow_enabled = not plain; R.directional_shadow_atlas_set_size(q.map, true); sun.directional_shadow_max_distance = q.far
		sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][q.split]; var sum := [0, 0, 0, 0]; var most := [0, 0, 0, 0]; var ms := 0.0
		for i in 16:
			var s := t.length * i / 16; cam.position = t.place(s, t.at(t.lane, s)) + Vector3(0, 1.6, 0); cam.look_at(t.place(s + 12.0, t.at(t.lane, s + 12.0)) + Vector3(0, 1.0, 0)); w.air.update(0.016, cam)
			if w.has_method("look_from"): w.look_from(cam.position)
			for k in 2: await process_frame
			var began := Time.get_ticks_usec(); await R.frame_post_draw; ms += (Time.get_ticks_usec() - began) / 16000.0; var n := [R.viewport_get_render_info(v, 0, 2), R.viewport_get_render_info(v, 1, 2), R.viewport_get_render_info(v, 0, 1), R.viewport_get_render_info(v, 1, 1)]
			for k in 4: sum[k] += n[k]; most[k] = maxi(most[k], n[k])
		print("COST %s %s%s: draws %d + %d for shadows, triangles %dk + %dk, at most %d + %d, %dk + %dk, %.0f ms a picture without a graphics card" % [t.id, Picture.NAMES[int(l)], " plain" if plain else "", sum[0] / 16, sum[1] / 16, sum[2] / 16000, sum[3] / 16000, most[0], most[1], most[2] / 1000, most[3] / 1000, ms])
	quit()
