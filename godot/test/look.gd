extends SceneTree
## xvfb-run godot -s test/look.gd -- <folder> name:x,y,z:tx,ty,tz[:fov] ...  Pictures of the empty world. y is above the land.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	w.start_lights(3); w.panels[0].mat.set_shader_parameter("flag", 2); w.panels[1].mat.set_shader_parameter("flag", 1)
	var cam := Camera3D.new(); cam.near = 0.05; cam.far = 1200.0; root.add_child(cam); cam.current = true
	for i in range(1, a.size()):
		var p := a[i].split(":"); var u := p[1].split_floats(","); var v := p[2].split_floats(",")
		if p[1].begins_with("s"):   # s<metres>,lat,height and metres ahead,lat,height
			var s := float(p[1].substr(1).get_slice(",", 0)); cam.position = t.place(s, u[1]) + Vector3(0, u[2], 0); cam.look_at(t.place(s + v[0], v[1]) + Vector3(0, v[2], 0))
		else: cam.position = Vector3(u[0], t.land(u[0], u[2]) + u[1], u[2]); cam.look_at(Vector3(v[0], t.land(v[0], v[2]) + v[1], v[2]))
		cam.fov = float(p[3]) if p.size() > 3 else 65.0
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[0], p[0]]); print(p[0], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
