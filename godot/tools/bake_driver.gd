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
		var chest := sk.get_bone_count()
		if m.skin:
			# The feet: heels on the floor, the balls of the feet on the bars of the pedals. And a bone for the chest, so that only the back leans, never hips and legs
			for i in v.size():
				var p := v[i]; var hip := false
				for j in 4: if bones[i * 4 + j] == 0 and weights[i * 4 + j] > 0.5: hip = true
				if not hip: continue
				# The trouser leg goes into the boot instead of through it
				if p.z < -0.36: p -= n[i] * 0.012 * smoothstep(0.375, 0.405, -p.z) if c[i].r > 0.87 else (-n[i] * 0.004 * smoothstep(0.52, 0.47, -p.z) if absf(c[i].r - 0.58) < 0.01 else Vector3.ZERO); v[i] = p
				# The right leg lies against the airbox, not in it
				if p.x > 0.2: var q2 := smoothstep(-0.02, -0.14, p.z) * smoothstep(-0.44, -0.34, p.z); p.x = lerpf(p.x, 0.2 + 0.048 * tanh((p.x - 0.2) / 0.048), q2); v[i] = p
				if p.z < -0.2:
					p.x -= signf(p.x) * 0.066 * smoothstep(0.2, 0.5, -p.z); var d := Vector2(p.y - 0.04, p.z + 0.555).rotated(0.34); var l := smoothstep(0.2, 0.5, -p.z); var q := smoothstep(-0.02, 0.04, (p.y - 0.125) * 0.5 - (p.z + 0.505) * 0.87) * smoothstep(0.38, 0.42, -p.z); p.y = lerpf(p.y - 0.022 * l, 0.04 + d.x, q); p.z = lerpf(p.z + 0.025 * l, -0.555 + d.y, q); v[i] = p
				var up := smoothstep(0.22, 0.50, p.y) * smoothstep(-0.02, 0.15, p.z)
				if up > 0.0:
					for j in 4: if weights[i * 4 + j] == 0.0 and bones[i * 4] == 0: bones[i * 4 + j] = chest; weights[i * 4 + j] = up * weights[i * 4]; weights[i * 4] *= 1.0 - up; break
		var arr := []; arr.resize(13); arr[0] = v; arr[1] = n; arr[2] = t; arr[3] = c; arr[4] = uv; arr[12] = ix
		if m.skin: arr[10] = bones; arr[11] = weights
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr); im.generate_lods(50, 0, []); var node := MeshInstance3D.new(); node.name = m.name; node.mesh = im.get_mesh(); print(m.name, " tris ", ix.size() / 3, " lods ", im.get_surface_lod_count(0), " box ", node.mesh.get_aabb())
		if m.skin:
			var s2 := Skeleton3D.new(); s2.name = "rig"; out.add_child(s2); s2.owner = out
			for b in sk.get_bone_count(): s2.add_bone(sk.get_bone_name(b))
			for b in sk.get_bone_count(): s2.set_bone_parent(b, sk.get_bone_parent(b)); s2.set_bone_rest(b, sk.get_bone_rest(b)); s2.set_bone_pose(b, sk.get_bone_rest(b)); print(b, " ", sk.get_bone_name(b), " ", sk.get_bone_global_rest(b).origin)
			s2.add_bone("chest"); s2.set_bone_parent(chest, 0); s2.set_bone_rest(chest, sk.get_bone_global_rest(0).affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0.26))); s2.set_bone_pose(chest, s2.get_bone_rest(chest)); m.skin.add_bind(chest, Transform3D(Basis.IDENTITY, Vector3(0, -0.2, -0.26)))
			s2.add_child(node); node.owner = out; node.skin = m.skin; node.skeleton = NodePath("..")
		else: out.add_child(node); node.owner = out; node.position = m.position
	var ps := PackedScene.new(); ps.pack(out); print(ResourceSaver.save(ps, "res://models/driver.scn", ResourceSaver.FLAG_COMPRESS)); quit()
