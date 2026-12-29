extends SceneTree
## What a white surface at 0.5, 1, 2 and 4 times white comes out as, with and without colour adjustment
func _init() -> void: _go.call_deferred()
func _go() -> void:
	for adj in [false, true]:
		var n := Node3D.new(); root.add_child(n); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 4.2; env.tonemap_exposure = 1.0; env.adjustment_enabled = adj
		var w := WorldEnvironment.new(); w.environment = env; n.add_child(w); var c := Camera3D.new(); n.add_child(c); c.position.z = 3.0
		for i in 4:
			var m := MeshInstance3D.new(); m.mesh = QuadMesh.new(); m.position.x = i * 1.0 - 1.5; var s := StandardMaterial3D.new(); s.albedo_color = Color.BLACK; s.emission_enabled = true; s.emission = Color.WHITE; s.emission_energy_multiplier = [0.5, 1.0, 2.0, 4.0][i]; m.material_override = s; n.add_child(m)
		for k in 6: await process_frame
		await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); var o := []
		for i in 4: var p := c.unproject_position(Vector3(i - 1.5, 0, 0)); o.append(snappedf(im.get_pixelv(Vector2i(p)).r, 0.001))
		print("TONE adjust ", adj, " ", o); n.queue_free(); await process_frame
	quit()
