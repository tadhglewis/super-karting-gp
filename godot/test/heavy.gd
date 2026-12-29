extends SceneTree
## What the graphics card gets to draw, from places all around a track: thousands of triangles by kind, without shadows and before Godot leaves out detail far away.
## godot --headless -s test/heavy.gd -- new_orleans 0      (the number is the graphics setting, 0 is Low)
func _init() -> void: run.call_deferred()
func run() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(o[0] if o else Track.FIRST); var w := World.new(); w.eye = root; root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var level := int(o[1]) if o.size() > 1 else 0; w.detail(level, Picture.LEVELS[level].grass)
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); var names := []; for m: Dictionary in it.meshes: names.append("mesh " + str(m.mat))
	var size := int(it.get("size", 0)); for m: Dictionary in it.meshes: size = maxi(size, int(m.i[0] + m.i[1]))
	for m: Dictionary in it.insts: size = maxi(size, int(m.b[0] + m.b[1]))
	var raw := FileAccess.get_file_as_bytes(t.path("world/world.zst")).decompress(size, FileAccess.COMPRESSION_ZSTD)
	var insts: Array = it.insts.map(func(m: Dictionary) -> String: return "many " + str(m.kind)); var parts := []; var a := 0; var b := 0
	for n in w.get_children():
		if not n is GeometryInstance3D: continue
		var g := n as GeometryInstance3D; var tris := 0; var says := ""; var box := g.global_transform * g.get_aabb()
		if n is MultiMeshInstance3D:
			var mm: MultiMesh = n.multimesh; for s in mm.mesh.get_surface_count(): tris += _tris(mm.mesh, s)
			tris *= mm.instance_count; says = "many of %d" % (tris / maxi(mm.instance_count, 1)); if b < insts.size() and mm.instance_count == int(it.insts[b].count): says = insts[b]; box = _box(w, raw, it.insts[b], mm.mesh.get_aabb()); b += 1
			if says.begins_with("many real") and level < 2:      # These stand on their own there
				for i in mm.instance_count: parts.append([says, tris / mm.instance_count, _box(w, raw, it.insts[b - 1], mm.mesh.get_aabb(), i), World.REACH[level] + 4.0, 0])
				continue
			elif mm.custom_aabb.size != Vector3.ZERO: box = mm.custom_aabb; says = "people close by"
		elif n is MeshInstance3D and n.mesh:
			for s in n.mesh.get_surface_count(): tris += _tris(n.mesh, s)
			says = names[a] if a < names.size() else "other"; a += 1
		parts.append([says, tris if g.visible else 0, box, g.visibility_range_end, g.cast_shadow])
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 80.0; cam.far = 1000.0; var sum := {}; var spots := 12; var worst := 0
	for i in spots:
		var s := t.length * i / spots; var at := t.place(s, 0.0) + Vector3(0, 1.0, 0); cam.look_at_from_position(at, t.place(s + 8.0, 0.0) + Vector3(0, 0.9, 0)); var planes := cam.get_frustum(); var all := 0
		for p: Array in parts:
			var box: AABB = p[2]; if p[3] > 0.0 and at.distance_to(box.get_center()) > p[3] + 0.0: continue
			var inside := true
			for q: Plane in planes: if q.distance_to(box.get_support(-q.normal)) > 0.0: inside = false; break
			if inside: all += p[1]; sum[p[0]] = sum.get(p[0], 0) + p[1]; sum[p[0] + " n"] = sum.get(p[0] + " n", 0) + 1
		worst = maxi(worst, all)
	var keys := sum.keys().filter(func(k: String) -> bool: return not k.ends_with(" n")); keys.sort_custom(func(x: String, y: String) -> bool: return sum[x] > sum[y]); var mean := 0
	for k: String in keys: mean += sum[k]
	print("%s, %s: %d thousand triangles on average, %d at most" % [t.id, Picture.NAMES[level], mean / spots / 1000, worst / 1000])
	for k: String in keys.slice(0, 24): print("  %-26s %6.1f thousand in %.1f draws" % [k, sum[k] / float(spots) / 1000.0, sum[k + " n"] / float(spots)])
	quit()
func _tris(m: Mesh, s: int) -> int:
	if m is ArrayMesh: var i: int = m.surface_get_array_index_len(s); return (i if i else m.surface_get_array_len(s)) / 3
	var a := m.surface_get_arrays(s); return (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3

## Where the things of one group stand. Without a window Godot doesn't know that itself.
func _box(w: World, raw: PackedByteArray, m: Dictionary, one: AABB, only := -1) -> AABB:
	var cut := raw.slice(int(m.b[0]), int(m.b[0] + m.b[1])); var f := w._grass(cut, int(m.count), m.o) if m.has("o") else cut.to_float32_array(); var k := f.size() / int(m.count); var all := AABB(Vector3(f[3], f[7], f[11]), Vector3.ZERO)
	if only >= 0: all = AABB(Vector3(f[only * k + 3], f[only * k + 7], f[only * k + 11]), Vector3.ZERO)
	for i in (range(only, only + 1) if only >= 0 else range(int(m.count))): var j: int = i * k; all = all.merge(Transform3D(Basis(Vector3(f[j], f[j + 4], f[j + 8]), Vector3(f[j + 1], f[j + 5], f[j + 9]), Vector3(f[j + 2], f[j + 6], f[j + 10])), Vector3(f[j + 3], f[j + 7], f[j + 11])) * one)
	return all
