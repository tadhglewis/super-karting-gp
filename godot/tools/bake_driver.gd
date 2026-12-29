extends SceneTree
## godot --headless -s tools/bake_driver.gd: driver.glb from Blender becomes driver.scn, one surface for the driver and one for the helmet, with simpler versions for far away.
const ROUGH := {suit = [0.88, 1.0], glove = [0.72, 0.55], boot = [0.58, 0.1], brace = [0.93, 0.7], cuff = [0.75, 0.6], sole = [0.8, 0.0], helmet = [0.0, 0.0], visor = [0.334, 0.0], trim = [0.667, 0.0], post = [1.0, 0.0]}
func _init() -> void:
	var src: Node3D = load("res://models/driver.glb").instantiate(); var out := Node3D.new(); out.name = "Driver"; var sk: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var v := PackedVector3Array(); var n := PackedVector3Array(); var t := PackedFloat32Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var bones := PackedInt32Array(); var weights := PackedFloat32Array()
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i); var k := v.size(); var r: Array = ROUGH[m.mesh.surface_get_material(i).resource_name]; v.append_array(a[0]); n.append_array(a[1]); t.append_array(a[2]); uv.append_array(a[4])
			for j in a[0].size(): c.append(Color(r[0], r[1], 0))
			for j: int in a[12]: ix.append(j + k)
			if m.skin: bones.append_array(a[10]); weights.append_array(a[11])
		var arr := []; arr.resize(13); arr[0] = v; arr[1] = n; arr[2] = t; arr[3] = c; arr[4] = uv; arr[12] = ix
		if m.skin: arr[10] = bones; arr[11] = weights
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr); im.generate_lods(50, 0, []); var node := MeshInstance3D.new(); node.name = m.name; node.mesh = im.get_mesh(); print(m.name, " tris ", ix.size() / 3, " lods ", im.get_surface_lod_count(0), " box ", node.mesh.get_aabb())
		if m.skin:
			var s2 := Skeleton3D.new(); s2.name = "rig"; out.add_child(s2); s2.owner = out
			for b in sk.get_bone_count(): s2.add_bone(sk.get_bone_name(b))
			for b in sk.get_bone_count(): s2.set_bone_parent(b, sk.get_bone_parent(b)); s2.set_bone_rest(b, sk.get_bone_rest(b)); s2.set_bone_pose(b, sk.get_bone_rest(b)); print(b, " ", sk.get_bone_name(b), " ", sk.get_bone_global_rest(b).origin)
			s2.add_child(node); node.owner = out; node.skin = m.skin; node.skeleton = NodePath("..")
		else: out.add_child(node); node.owner = out; node.position = m.position
	var ps := PackedScene.new(); ps.pack(out); print(ResourceSaver.save(ps, "res://models/driver.scn", ResourceSaver.FLAG_COMPRESS)); quit()
