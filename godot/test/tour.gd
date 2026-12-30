extends SceneTree
## Round the lap at the height of your eyes: godot --fixed-fps 60 -s test/tour.gd -- <folder> [share of the lap,...]. FAST=1: smaller, and without what only the big renderer has
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false     # Needs --fixed-fps
	var fast := OS.has_environment("FAST"); root.size = Vector2i(960, 540) if fast else Vector2i(1920, 1080); var t := Track.new(OS.get_environment("TRACK")); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame); w.pit_signs(PitLane.new(t, w.pit, w.boxes))
	if not fast: w.rich()
	var cam := Camera3D.new(); cam.near = 0.05; cam.far = 4000.0; root.add_child(cam); cam.current = true; cam.fov = 62.0
	var a := OS.get_cmdline_user_args(); var at := (a[1] if a.size() > 1 else "0.985,0.10,0.24,0.38,0.52,0.66,0.80,0.92").split(",")
	for k in at.size():
		if at[k].begins_with("@"):     # @east/north/height/east/north/height, and how wide the view is if not 62 degrees from top to bottom
			var e := Array(at[k].substr(1).split("/")).map(func(v: String) -> float: return float(v)); cam.fov = e[6] if e.size() > 6 else 62.0; cam.global_position = Vector3(e[0], t.land(e[0], -e[1]) + e[2], -e[1]); cam.look_at(Vector3(e[3], t.land(e[3], -e[4]) + e[5], -e[4])); RenderingServer.render_loop_enabled = true
			for j in (3 if fast else 5): await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/r%d.png" % [a[0], k]); RenderingServer.render_loop_enabled = false
			continue
		var s := float(at[k]) * t.length; var lat := 99.0
		if at[k].begins_with("w"): var q: Vector4 = w.mats.track.get_shader_parameter("words")[int(at[k][1])]; s = q.y - float(at[k].substr(2)); lat = q.x * 0.7 if q.w > 0.0 else 0.0      # w0, w1: before what is sprayed on the road for the pits, and how many metres
		var i := posmod(int(s / t.step), t.n); var p := t.place(s, t.line[i] if lat == 99.0 else lat); var ahead := t.place(s + 16.0, t.line[(i + int(16.0 / t.step)) % t.n] if lat == 99.0 else lat); cam.global_position = p + Vector3(0, 0.85 if lat == 99.0 else 1.3, 0); cam.look_at(ahead + Vector3(0, 0.75, 0)); RenderingServer.render_loop_enabled = true
		for j in (3 if fast else 5): await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/r%d.png" % [a[0], k]); RenderingServer.render_loop_enabled = false
	quit()
