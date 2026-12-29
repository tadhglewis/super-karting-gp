extends SceneTree
## The five real trees side by side, and a row of their pictures: godot --fixed-fps 60 -s test/trees.gd -- <folder>
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false     # Needs --fixed-fps. Only the pictures are drawn
	root.size = Vector2i(1920, 1080); var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var shapes := {}; w._real(shapes); var at := t.place(300, 0.0); var f := t.heading(300); var side := Vector3(cos(f), 0, -sin(f)); var ahead := Vector3(-side.z, 0, side.x)
	var cam := Camera3D.new(); cam.near = 0.1; cam.far = 1200.0; root.add_child(cam); cam.current = true; cam.fov = 50.0
	for k in 5:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = shapes["real%d" % k]; mm.instance_count = 1; var h: float = [9.0, 8.0, 9.0, 6.0, 6.0][k]
		mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * h), at + side * (k - 2) * 6.5)); mm.set_instance_custom_data(0, Color(0, 0.5, 1.0, 0.5)); var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(n)
	for q: int in 2:
		var s := 1.0 if q == 0 else -1.0; cam.global_position = at + ahead * 19.0 * s + Vector3(0, 1.6, 0); cam.look_at(at + Vector3(0, 4.0, 0)); RenderingServer.render_loop_enabled = true
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/t%d.png" % [OS.get_cmdline_user_args()[0], q]); RenderingServer.render_loop_enabled = false
	quit()
