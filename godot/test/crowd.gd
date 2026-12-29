extends SceneTree
## People beside the track, from the track and close by: godot --fixed-fps 60 -s test/crowd.gd -- <folder>
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; root.size = Vector2i(1920, 1080); var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var cam := Camera3D.new(); cam.near = 0.05; cam.far = 1200.0; root.add_child(cam); cam.current = true; cam.fov = 60.0; var g: Node = root.get_node_or_null("DevsListened")
	var who := []; for n in w.get_children(): if n is MultiMeshInstance3D and n.material_override == w.mats.crowd: for i in n.multimesh.instance_count: who.append(n.multimesh.get_instance_transform(i).origin)
	print("people ", who.size()); var k := 0
	for q: Array in [[20.0, 1.0, 6.0], [20.0, 0.0, 14.0], [t.length - 40.0, 0.0, 14.0], [t.length * 0.31, 0.0, 14.0]]:
		var at := t.place(q[0], 0.0); var best: Vector3 = who[0]
		for p: Vector3 in who: if p.distance_to(at) < best.distance_to(at): best = p
		var dir := (t.points[t.nearest(best.x, best.z)] - best); dir.y = 0; dir = dir.normalized(); cam.global_position = best + dir * (3.2 if q[1] > 0 else 9.0) + Vector3(0, 1.3, 0) + dir.cross(Vector3.UP) * (0.8 if q[1] > 0 else 5.0); cam.look_at(best + Vector3(0, 1.0, 0)); w.rich(); RenderingServer.render_loop_enabled = true
		for i in 5: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/c%d.png" % [OS.get_cmdline_user_args()[0], k]); RenderingServer.render_loop_enabled = false; k += 1
	quit()
