extends SceneTree
## Turns art/out/crowd.bin into the sixteen people's meshes. godot --headless -s tools/bake_folk.gd
func _init() -> void:
	var f := FileAccess.open(ProjectSettings.globalize_path("res://") + "../art/out/crowd.bin", FileAccess.READ); var out := Node3D.new(); out.name = "crowd"
	for k in mini(f.get_32(), 16):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF); var moods := k < 16      # Those who work do not cheer
		if moods: st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_HALF); st.set_custom_format(2, SurfaceTool.CUSTOM_RGBA_HALF)
		for i in f.get_32():
			var q := f.get_buffer(72).to_float32_array(); st.set_normal(Vector3(q[3], q[4], q[5])); st.set_uv(Vector2(q[6], q[7])); st.set_custom(0, Color(q[8], q[9], q[10], q[11])); if moods: st.set_custom(1, Color(q[12], q[13], q[14], 0)); st.set_custom(2, Color(q[15], q[16], q[17], 0))
			st.add_vertex(Vector3(q[0], q[1], q[2]))
		st.index(); var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, null, "", (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | ((Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) if moods else 0) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		im.generate_lods(60, 0, []); var n := MeshInstance3D.new(); n.name = "p%d" % k; n.mesh = im.get_mesh(); out.add_child(n); n.owner = out; print("p", k, " points ", im.get_surface_arrays(0)[0].size(), " lods ", im.get_surface_lod_count(0))
	var ps := PackedScene.new(); ps.pack(out); print(ResourceSaver.save(ps, "res://models/crowd.scn", ResourceSaver.FLAG_COMPRESS)); quit()
