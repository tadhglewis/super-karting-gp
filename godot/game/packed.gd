class_name Packed
## Reads what tools/small.gd made for the game that players get: the same pictures and shapes as in art/, models/ and world/, in files that are smaller and open faster.
## Where there are none, as in the editor and the tests, everything comes from those folders.

const AT := "res://packed/"

# --- pictures

## A picture by its path, such as res://art/noise.png. Someone who already has it shares it.
static func picture(path: String) -> Texture2D:
	var from := AT + path.trim_prefix("res://") + ".pic"
	if ResourceLoader.has_cached(path) or not FileAccess.file_exists(from): return load(path)
	var i := image(path); var t := ImageTexture.create_from_image(i); t.take_over_path(path); return t

static func image(path: String) -> Image:
	var from := AT + path.trim_prefix("res://") + ".pic"
	if not FileAccess.file_exists(from): var was: Image = load(path).get_image(); if was.is_compressed(): was.decompress(); return was
	var f := FileAccess.open(from, FileAccess.READ); var how := f.get_8(); var i := Image.new(); i.load_webp_from_buffer(f.get_buffer(f.get_length() - 1))
	if how & 2: i.convert(Image.FORMAT_L8)
	if how & 1: i.generate_mipmaps()      # The smaller copies for far away aren't in the file
	return i

# --- shapes

var _file: FileAccess
var _from := 0
var _pieces: Array      ## [name, where, size in the file, size, bytes of a row, bytes that stay together]
var _open := {}         ## name: [which piece, its bytes]
var note: Dictionary    ## What else the file tells

static func open(path: String) -> Packed:
	var f := FileAccess.open(path, FileAccess.READ); if f == null: return null
	var p := Packed.new(); p._file = f; var size := f.get_32(); var it: Dictionary = bytes_to_var(f.get_buffer(f.get_32()).decompress(size, FileAccess.COMPRESSION_ZSTD)); p._from = f.get_position(); p._pieces = it.pieces; p.note = it.note; return p

## A part of a piece: [which, from, size]. The last one of each kind stays open, because the next part is mostly in there too.
func cut(r: Array) -> PackedByteArray:
	var it: Array = _pieces[r[0]]; var had: Array = _open.get(it[0], [-1, null])
	if had[0] != r[0]: _open.erase(it[0]); _file.seek(_from + it[1]); had = [r[0], weave(_file.get_buffer(it[2]).decompress(it[3], FileAccess.COMPRESSION_ZSTD), it[4], it[5])]; _open[it[0]] = had
	return had[1] if r[1] == 0 and r[2] == it[3] else had[1].slice(r[1], r[1] + r[2])

## Rows of `row` bytes were stored as columns of `unit` bytes, because like next to like packs better. Godot's own copying of pictures turns them back, which is far quicker than a loop here.
static func weave(b: PackedByteArray, row: int, unit: int) -> PackedByteArray:
	if unit == 0 or row == unit: return b
	var n := b.size() / row; var kind: Image.Format = [Image.FORMAT_L8, Image.FORMAT_L8, Image.FORMAT_RG8, Image.FORMAT_L8, Image.FORMAT_RGBA8][unit]; var out := Image.create_empty(row / unit, n, false, kind)
	for k in row / unit: out.blit_rect(Image.create_from_data(1, n, false, kind, b.slice(k * n * unit, (k + 1) * n * unit)), Rect2i(0, 0, 1, n), Vector2i(k, 0))
	return out.get_data()

## Fills a shape with surfaces as Godot itself keeps them
func fill(mesh: ArrayMesh, surfaces: Array) -> void:
	var out := []
	for s: Dictionary in surfaces:
		var d: Dictionary = s.rest.duplicate(); var v := cut(s.pos); v.append_array(cut(s.way)); d.vertex_data = v
		for k: String in ["attribute_data", "skin_data", "index_data"]: if s.has(k): d[k] = cut(s[k])
		if s.has("lods"):
			d.lods = []; for l: Array in s.lods: d.lods.append_array([l[0], cut(l[1])])
		out.append(d)
	mesh.set("_surfaces", out)

## A model by its name in models/
static func model(name: String) -> PackedScene:
	var at := AT + "models/" + name; if not FileAccess.file_exists(at + ".shapes"): return load("res://models/%s.scn" % name)
	var scene: PackedScene = load(at + ".scn"); var one := scene.instantiate(); var p: Packed = null
	for n: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
		if not n.mesh or n.mesh.get_surface_count(): continue
		if p == null: p = open(at + ".shapes")
		p.fill(n.mesh, p.note[String(one.get_path_to(n))])
	one.free(); return scene
