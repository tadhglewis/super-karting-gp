extends SceneTree
## godot --headless -s tools/bake_kart.gd: melts the many parts of the Blender kart into a few that draw fast. What each bit is made of goes into the points.
const KINDS := {paint = 1, grip = 3, suede2 = 4, number = 5, rubber = 6, plate7 = 7, glass8 = 8, seat = 9, chain = 10, pipe = 11, cast = 12, alu = 13, frame = 14, trim = 2, tank = 15}
const ROUGH := {frame = 0.24, alu = 0.30, steel = 0.20, red = 0.42, trim = 0.52, rag = 0.86, cord = 0.95, seat = 0.30, tank = 0.42, dark = 0.6, radiator = 0.5, chain = 0.45, boot = 0.62, grip = 0.88, rim = 0.38, rubber = 0.8, cast = 0.5, pipe = 0.36, hose = 0.3, steel_ = 0.2, thread = 0.8, dash = 0.42, glass8 = 0.05, btn = 0.7, plate7 = 0.33}
const PARTS := {body = ["chassis", "pod_l", "pod_r", "rear_bumper", "number_rear"], boots = ["brace", "boots"], axle = ["axle"], fairing = ["fairing"], nassau = ["nassau"], steering = ["steering/steering"], stub_l = ["stub_l"], stub_r = ["stub_r"],
	wheel_front = ["wheel_front"], wheel_rear = ["wheel_rear"], burst_front = ["burst_front"], burst_rear = ["burst_rear"], pedal_l = ["pedal_l"], pedal_r = ["pedal_r"], pitman = ["pitman"], tie_l = ["tie_l"], tie_r = ["tie_r"], chain = ["chain"], piece_pod_l = ["pod_l"], piece_pod_r = ["pod_r"], piece_tail = ["rear_bumper", "number_rear"], helmet = ["helmet"], screen = ["screen"], driver = ["rig/Skeleton3D/driver"]}
## Bodywork that can come loose. The shader moves each of these by its number, on the kart and on the light one of tools/bake_far.gd alike. `piece_` is the same part by itself, for when it has come off
const LOOSE := {pod_l = 1, pod_r = 2, rear_bumper = 3, number_rear = 3, fairing = 4, nassau = 5}
const OWN := ["axle", "fairing", "steering", "stub_l", "stub_r", "wheel_front", "wheel_rear", "burst_front", "burst_rear", "helmet", "pedal_l", "pedal_r", "pitman", "tie_l", "tie_r"]   ## Keep their own middle to turn about
## CUSTOM1 as half floats, which is what the mesh stores.
func _half(f: PackedFloat32Array) -> PackedByteArray:
	var b := PackedByteArray(); b.resize(f.size() * 2)
	for i in f.size(): b.encode_half(i * 2, f[i])
	return b

func _init() -> void:
	var kart: Node3D = load("res://models/kart.glb").instantiate(); var out := Node3D.new(); out.name = "Kart"
	var sk: Skeleton3D = kart.get_node("rig/Skeleton3D"); var s2: Skeleton3D
	for part: String in PARTS:
		var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var rest := PackedFloat32Array(); var mat := PackedByteArray(); var ix := PackedInt32Array(); var bones := PackedInt32Array(); var weights := PackedFloat32Array(); var centre := Vector3.ZERO; var skin: Skin
		for name: String in PARTS[part]:
			var m: MeshInstance3D = kart.get_node(name); var x := Transform3D(); var p: Node = m
			while p != kart and p is Node3D: x = p.transform * x; p = p.get_parent()
			if part in OWN: centre = x.origin; x.origin = Vector3.ZERO
			skin = m.skin
			for i in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(i); var sm: StandardMaterial3D = m.mesh.surface_get_material(i); var k := v.size(); var kind: int = KINDS.get(sm.resource_name, 0); var av: PackedVector3Array = a[0]; var col := sm.albedo_color.srgb_to_linear()
				#print(part, " ", sm.resource_name, " ", sm.albedo_color, " r", sm.roughness, " m", sm.metallic, " ", av.size())
				var next: PackedVector3Array = m.mesh.surface_get_blend_shape_arrays(i)[0][0] if part == "chain" else PackedVector3Array()     # The same chain two links on
				for j in av.size():
					var q := x * av[j]; v.append(q); n.append(x.basis * a[1][j]); var ao: float = a[3][j].r if a[3] else 1.0
					c.append(Color(col.r, col.g, col.b, kind / 16.0)); uv.append(a[4][j].snappedf(1.0 / 8192) if a[4] else Vector2.ZERO); var r := q + centre if part != "chain" else x.basis * (next[j] - av[j]); r = r.snappedf(0.0005); rest.append_array([r.x, r.y, r.z, 0.0]); mat.append_array([int(ROUGH.get(sm.resource_name, 0.4) * 255), int(sm.metallic * 255), int(clampf(ao, 0, 1) * 255), LOOSE.get(name, 0)])
				for j: int in a[12]: ix.append(j + k)
				if skin: bones.append_array(a[10]); weights.append_array(a[11])
		var arr := []; arr.resize(13); arr[0] = v; arr[1] = n; arr[3] = c; arr[4] = uv; arr[6] = mat; arr[7] = _half(rest); arr[12] = ix
		if skin: arr[10] = bones; arr[11] = weights
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		if part != "screen": im.generate_lods(50, 0, sk.get_children().map(func(_x: Node) -> Transform3D: return Transform3D()) if false else [])
		var node := MeshInstance3D.new(); node.name = part; node.mesh = im.get_mesh(); node.position = centre
		print("  = ", part, " tris ", ix.size() / 3, " lods ", im.get_surface_lod_count(0))
		if skin:
			s2 = Skeleton3D.new(); s2.name = "rig"; out.add_child(s2); s2.owner = out
			for b in sk.get_bone_count(): s2.add_bone(sk.get_bone_name(b))
			for b in sk.get_bone_count(): s2.set_bone_parent(b, sk.get_bone_parent(b)); s2.set_bone_rest(b, sk.get_bone_rest(b)); s2.set_bone_pose(b, sk.get_bone_rest(b))
			s2.add_child(node); node.owner = out; node.skin = skin; node.skeleton = NodePath("..")
		else: out.add_child(node); node.owner = out
	var ps := PackedScene.new(); ps.pack(out); print(ResourceSaver.save(ps, "res://models/kart_fast.scn", ResourceSaver.FLAG_COMPRESS)); quit()
