extends SceneTree
## Turns art/out/props.bin (tools/props.py) into models/props.scn, each with no more triangles than it needs. godot --headless -s tools/bake_props.gd
func _init() -> void:
	var what: String = (OS.get_cmdline_user_args() + PackedStringArray(["props"]))[0]
	var f := FileAccess.open(ProjectSettings.globalize_path("res://") + "../art/out/%s.bin" % what, FileAccess.READ); var out := Node3D.new(); out.name = "props"
	for k in f.get_32():
		var most := f.get_32(); var nv := f.get_32(); var ni := f.get_32(); var q := f.get_buffer(nv * 32).to_float32_array(); var ix := f.get_buffer(ni * 4).to_int32_array()
		var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array()
		for i in nv: var o := i * 8; v.append(Vector3(q[o], q[o + 1], q[o + 2])); n.append(Vector3(q[o + 3], q[o + 4], q[o + 5])); uv.append(Vector2(q[o + 6], q[o + 7]))
		for i in range(0, ni, 3): var t := ix[i + 1]; ix[i + 1] = ix[i + 2]; ix[i + 2] = t   # glTF turns the other way
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60, 0, []); var best := ix
		for l in im.get_surface_lod_count(0):
			if best.size() / 3 <= most: break
			best = im.get_surface_lod_indices(0, l)
		a[Mesh.ARRAY_INDEX] = best; var st := SurfaceTool.new(); st.create_from_arrays(a); st.deindex(); st.index(); st.generate_tangents(); a = st.commit_to_arrays()
		im = ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); im.generate_lods(60, 0, [])
		var m := MeshInstance3D.new(); m.name = "p%d" % k; m.mesh = im.get_mesh(); out.add_child(m); m.owner = out; print("p", k, " tris ", ni / 3, " to ", best.size() / 3)
	var ps := PackedScene.new(); ps.pack(out); print(ResourceSaver.save(ps, "res://models/%s.scn" % what, ResourceSaver.FLAG_COMPRESS)); quit()
