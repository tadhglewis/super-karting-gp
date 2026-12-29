extends SceneTree
## godot --headless -s tools/bake_far.gd: joins the parts of models/kart_fast.scn that nobody sees move from a few metres away into two light meshes, models/kart_far.scn. `frame` is the whole kart without wheels and steering wheel, `rolling` is those, for karts so far away that they don't turn either.
const FRAME := ["body", "axle", "fairing", "nassau", "stub_l", "stub_r", "pedal_l", "pedal_r", "pitman", "tie_l", "tie_r", "chain"]
const SPOTS := [Vector3(-0.5, 0.127, -0.593), Vector3(0.5, 0.127, -0.593), Vector3(-0.5925, 0.1395, 0.447), Vector3(0.5925, 0.1395, 0.447)]
var flags := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
func _add(to: Array, m: Mesh, x: Transform3D, wheel := false) -> void:
	var a := m.surface_get_arrays(0); var k: int = to[0].size(); var c: PackedColorArray = a[3]
	for i in a[0].size():
		var p: Vector3 = a[0][i]; to[0].append(x * p); to[1].append((x.basis * (a[1][i] as Vector3)).normalized())
		if wheel:      # Painted like the kart: rubber outside, aluminium inside
			var r := Vector2(p.y, p.z).length(); var rubber := r > 0.071; to[3].append(Color(0.022, 0.022, 0.023, 0.0) if rubber else Color(0.30, 0.31, 0.33, 0.0)); to[4].append(Vector2.ZERO); to[6].append_array([215 if rubber else 95, 0 if rubber else 220, 255, 255]); var q := x * p
			var h := PackedByteArray(); h.resize(8); for j in 3: h.encode_half(j * 2, q[j])
			to[7].append_array(h)
		else: to[3].append(c[i]); to[4].append(a[4][i] if a[4] else Vector2.ZERO)
	if not wheel: to[6].append_array(a[6]); to[7].append_array(a[7])
	for i: int in a[12]: to[12].append(i + k)
func _init() -> void:
	var kart: Node3D = load("res://models/kart_fast.scn").instantiate(); var out := Node3D.new(); out.name = "far"
	for part: String in ["frame", "rolling"]:
		var arr := []; arr.resize(13); arr[0] = PackedVector3Array(); arr[1] = PackedVector3Array(); arr[3] = PackedColorArray(); arr[4] = PackedVector2Array(); arr[6] = PackedByteArray(); arr[7] = PackedByteArray(); arr[12] = PackedInt32Array()
		if part == "frame": for n: String in FRAME: var m: MeshInstance3D = kart.get_node(n); _add(arr, m.mesh, m.transform)
		else:
			var w: MeshInstance3D = kart.get_node("steering"); _add(arr, w.mesh, w.transform)
			for i in 4: _add(arr, (kart.get_node("wheel_front" if i < 2 else "wheel_rear") as MeshInstance3D).mesh, Transform3D(Basis(Vector3.UP, PI) if i % 2 == 0 else Basis(), SPOTS[i]), true)
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", flags); im.generate_lods(50, 0, []); var most := 25000 if part == "frame" else 6000; var ix: PackedInt32Array = arr[12]
		for l in im.get_surface_lod_count(0):
			var t := im.get_surface_lod_indices(0, l); print("  ", part, " lod ", l, " tris ", t.size() / 3, " size ", im.get_surface_lod_size(0, l))
			if ix.size() / 3 > most: ix = t
		# Only the points that are still used
		var use := {}; var small := []; small.resize(13); for i in [0, 1, 3, 4, 6, 7, 12]: small[i] = arr[i].duplicate(); small[i].clear()
		for i in ix:
			if not use.has(i):
				use[i] = small[0].size(); for q in [0, 1, 3, 4]: small[q].append(arr[q][i])
				small[6].append_array(arr[6].slice(i * 4, i * 4 + 4)); small[7].append_array(arr[7].slice(i * 8, i * 8 + 8))
			small[12].append(use[i])
		im = ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, small, [], {}, null, "", flags); im.generate_lods(50, 0, [])
		var node := MeshInstance3D.new(); node.name = part; node.mesh = im.get_mesh(); out.add_child(node); node.owner = out; print(part, " points ", small[0].size(), " tris ", small[12].size() / 3, " lods ", im.get_surface_lod_count(0))
	var ps := PackedScene.new(); ps.pack(out); print(ResourceSaver.save(ps, "res://models/kart_far.scn", ResourceSaver.FLAG_COMPRESS)); quit()
