extends SceneTree
## Turns art/out/signal.bin (tools/blender/box_light.py) into models/signal.scn. godot --headless -s tools/bake_signal.gd
func _init() -> void:
	var f := FileAccess.open(ProjectSettings.globalize_path("res://") + "../art/out/signal.bin", FileAccess.READ); var out := Node3D.new(); out.name = "signal"
	for what: String in ["signal", "frame", "bed", "arm"]:
		var n := f.get_32(); var q := f.get_buffer(n * 40).to_float32_array(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in n / 3:
			for k: int in [0, 2, 1]: var o := (t * 3 + k) * 10; st.set_normal(Vector3(q[o + 3], q[o + 4], q[o + 5])); st.set_uv(Vector2(q[o + 6], q[o + 7])); st.set_color(Color(q[o + 8], q[o + 9], 0)); st.add_vertex(Vector3(q[o], q[o + 1], q[o + 2]))
		st.index(); var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays()); im.generate_lods(60, 0, []); var m := MeshInstance3D.new(); m.name = what; m.mesh = im.get_mesh(); out.add_child(m); m.owner = out
	var ps := PackedScene.new(); ps.pack(out); print(ResourceSaver.save(ps, "res://models/signal.scn", ResourceSaver.FLAG_COMPRESS)); quit()
