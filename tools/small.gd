extends SceneTree
## godot --headless -s ../tools/small.gd -- shapes|pictures [id of a track], from the folder of an imported game: writes packed/, which is what players get instead of art/, models/ and world/. game/packed.gd reads it.
## Nothing gets coarser: a picture is the very one Godot made at the import, without the smaller copies of it (the game makes those itself), and a shape is what the graphics card is given today.
const PIECE := 6000000      # Shapes are opened a piece at a time, so that a phone never has to hold them all twice
var folder := "res://"
var bad := 0

func _init() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args(); if a.size() > 1: folder = "res://tracks/%s/" % a[1]
	if a[0] == "pictures": pictures()
	else: shapes(a[1] if a.size() > 1 else "")
	quit(1 if bad else 0)

func room(path: String) -> FileAccess:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir()); var f := FileAccess.open(path, FileAccess.WRITE); if f == null: bad += 1; push_error("can't write " + path)
	return f

# --- pictures

func pictures() -> void:
	var was := 0; var now := 0
	for name in DirAccess.get_files_at(folder + "art"):
		if not name.ends_with(".import") or name.contains(".svg"): continue
		var path := folder + "art/" + name.trim_suffix(".import"); var c := ConfigFile.new(); c.load(path + ".import"); if c.get_value("remap", "importer") != "texture": continue
		var b := FileAccess.get_file_as_bytes(c.get_value("remap", "path"))
		if b.slice(0, 4).get_string_from_ascii() != "GST2" or b.decode_u32(36) != 2: bad += 1; push_error("not a WebP: " + path); continue
		var kind := b.decode_u32(48); var smaller := b.decode_u16(44) > 0; var web := b.slice(56, 56 + b.decode_u32(52))
		# A track's own pictures often come with Godot's first settings, which are meant for signs and buttons. They get those of the first track.
		var like := ConfigFile.new()
		if folder != "res://" and like.load("res://art/" + name) == OK:
			smaller = like.get_value("params", "mipmaps/generate")
			if name.get_slice(".", 0) in ["marks", "light"] and c.get_value("params", "compress/mode") == 0: web = (load(path) as Texture2D).get_image().save_webp_to_buffer(true, like.get_value("params", "compress/lossy_quality"))
		if name.begins_with("sky"): smaller = false      # Nothing looks at the smaller copies of a sky
		var f := room("res://packed/" + path.trim_prefix("res://") + ".pic"); f.store_8(int(smaller) | (2 if kind == Image.FORMAT_L8 else 0)); f.store_buffer(web); f.close(); was += b.size(); now += web.size() + 1
	print("pictures of %s: %d to %d KB" % [folder, was / 1000, now / 1000])

# --- shapes

var _pieces := []
var _body: Array[PackedByteArray] = []
var _part := {}      ## kind: [bytes, bytes of a row]

## Puts bytes with others of their kind. Gives [which piece, from, size].
func put(kind: String, b: PackedByteArray, row: int) -> Array:
	kind += str(row); if _part.has(kind) and _part[kind][0].size() + b.size() > PIECE: _close(kind)
	if not _part.has(kind): _part[kind] = [PackedByteArray(), row, _pieces.size()]; _pieces.append(null); _body.append(PackedByteArray())
	var p: Array = _part[kind]; var at: int = p[0].size(); p[0].append_array(b); return [p[2], at, b.size()]

func _close(kind: String) -> void:
	var p: Array = _part[kind]; _part.erase(kind); var raw: PackedByteArray = p[0]; var row: int = p[1]; var best := raw.compress(FileAccess.COMPRESSION_ZSTD); var how := 0
	for unit: int in [1, 2, 4]:
		if row % unit or unit == row: continue
		var c := split(raw, row, unit).compress(FileAccess.COMPRESSION_ZSTD); if c.size() < best.size(): best = c; how = unit
	if how and Packed.weave(split(raw, row, how), row, how) != raw: bad += 1; push_error("doesn't come back as it was: " + kind)
	_pieces[p[2]] = [kind, 0, best.size(), raw.size(), row, how]; _body[p[2]] = best

func split(b: PackedByteArray, row: int, unit: int) -> PackedByteArray:
	var n := b.size() / row; var kind: Image.Format = {1: Image.FORMAT_L8, 2: Image.FORMAT_RG8, 4: Image.FORMAT_RGBA8}[unit]; var i := Image.create_from_data(row / unit, n, false, kind, b); var out := PackedByteArray()
	for k in row / unit: out.append_array(i.get_region(Rect2i(k, 0, 1, n)).get_data())
	return out

func save(path: String, note: Dictionary) -> void:
	for kind: String in _part.keys(): _close(kind)
	var at := 0; for i in _pieces.size(): _pieces[i][1] = at; at += _body[i].size()
	var raw := var_to_bytes({pieces = _pieces, note = note}); var c := raw.compress(FileAccess.COMPRESSION_ZSTD); var f := room(path); f.store_32(raw.size()); f.store_32(c.size()); f.store_buffer(c); for b in _body: f.store_buffer(b)
	print(path, " ", f.get_position() / 1000, " KB"); f.close(); _pieces = []; _body = []

## What the graphics card gets of a shape, in pieces. `plain` leaves out the direction of its texture, which only bumps need.
func surface(s: Dictionary, plain := false) -> Dictionary:
	var n: int = s.vertex_count; var small: bool = s.format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES; var v: PackedByteArray = s.vertex_data; var p := 8 if small else 12; var way := v.slice(n * p); var out := {}; var rest := {}
	if plain and not small and way.size() == n * 8:
		var i := Image.create_from_data(2, n, false, Image.FORMAT_RGBA8, way); way = i.get_region(Rect2i(0, 0, 1, n)).get_data(); s.format &= ~Mesh.ARRAY_FORMAT_TANGENT
	for k: String in ["format", "primitive", "vertex_count", "aabb", "uv_scale", "index_count", "bone_aabbs"]: if s.has(k): rest[k] = s[k]
	out.rest = rest; out.pos = put("pos", v.slice(0, n * p), p); out.way = put("way", way, way.size() / n)
	for k: String in ["attribute_data", "skin_data"]: if s.has(k) and s[k].size(): out[k] = put("%s %x" % [k, s.format & 0xffffff], s[k], s[k].size() / n)
	if s.has("index_data"): var w: int = s.index_data.size() / s.index_count * 3; out.index_data = put("index", s.index_data, w); if s.has("lods"): out.lods = range(0, s.lods.size(), 2).map(func(i: int) -> Array: return [s.lods[i], put("index", s.lods[i + 1], w)])
	return out

func shapes(id: String) -> void:
	if not id:
		for file in DirAccess.get_files_at("res://models"):
			if file.ends_with(".scn"): model(file.get_basename())
	var t := Track.new(id if id else Track.FIRST); var it := World.raw(t); var world := World.new(); world.track = t; world._materials()
	for m: Dictionary in it.meshes: m.shape = [surface(m.mesh.get("_surfaces")[0], not bumpy(world.mats[m.mat]))]; for k in ["mesh", "v", "n", "t", "uv", "uv2", "col", "i"]: m.erase(k)
	for m: Dictionary in it.insts: m.b = put("grass" if m.has("o") else "things", m.b, 1 if m.has("o") else 64)
	world.free(); save("res://packed/" + folder.trim_prefix("res://") + "world/world.shapes", it)
	if not id: it = World.raw_trees(); for tree: Array in it.trees: for i in tree.size(): tree[i] = [surface(tree[i].get("_surfaces")[0])]
	if not id: save("res://packed/world/trees.shapes", it)

## Whether a material looks at the direction of the texture
func bumpy(m: Material) -> bool:
	if m is ShaderMaterial: return needs(m.shader.code)
	return m is not StandardMaterial3D or m.normal_enabled or m.anisotropy_enabled or m.heightmap_enabled
func needs(code: String) -> bool:
	for word in ["TANGENT", "BINORMAL", "NORMAL_MAP"]: if word in code: return true
	var r := RegEx.create_from_string("#include \"(.+?)\"")
	for m in r.search_all(code): if needs((load(m.get_string(1)) as ShaderInclude).code): return true
	return false

func model(name: String) -> void:
	var scene: PackedScene = load("res://models/%s.scn" % name); var one := scene.instantiate(); var note := {}
	if name == "kart_fast": for old: String in ["rig", "helmet", "boots"]: if one.has_node(old): one.get_node(old).free()      # The driver of before is still in the file; kart_view.gd throws it away
	for n: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
		if not n.mesh: continue
		if n.mesh.get_surface_count(): note[String(one.get_path_to(n))] = n.mesh.get("_surfaces").map(surface)
		var bare := ArrayMesh.new(); bare.custom_aabb = n.mesh.custom_aabb; n.mesh = bare
	var p := PackedScene.new(); bad += p.pack(one); room("res://packed/models/x").close(); DirAccess.remove_absolute("res://packed/models/x"); bad += ResourceSaver.save(p, "res://packed/models/%s.scn" % name, ResourceSaver.FLAG_COMPRESS); one.free(); save("res://packed/models/%s.shapes" % name, note)
