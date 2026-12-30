class_name World
extends Node3D
## Puts up everything that stands still. The shapes come ready-made from tools/world.py, so this only hands them to the graphics card, a few at a time.

const SUN_FROM := Vector3(-0.52, 0.29, 0.42)   ## Late afternoon, from the south-west, 23 degrees up

var track: Track
var walls: Array = []        ## [x1, north1, x2, north2, kind, half thickness]. Kinds: 0 tyres, 1 plastic, 2 hard, 3 fence
var boxes: Array = []        ## Pit boxes: x, north, direction
var pit := PackedVector3Array()
var panels: Array = []       ## Flag panels: where along the track, and their material
var loose := Loose.new() ## What flies when you hit it
var lamps := []          ## Two to each start light, each with its lens and its glow
var sun: DirectionalLight3D
var env: Environment
var grade: ColorRect
var eye: Viewport         ## Where the race is drawn, when that isn't the window itself
var light := false           ## The plain look for slow machines
var mats := {}
var noise: Texture2D
var star := Vector4()       ## Where your kart is (x, z) and how fast it goes
var _news: Array[Vector4] = [Vector4(0, 0, 99, 0), Vector4(0, 0, 99, 0), Vector4(0, 0, 99, 0), Vector4(0, 0, 99, 0)]
var air: Air               ## The hour and the weather as you see them
var sunny: Array[ShaderMaterial] = []      ## Materials that want to know where the sun stands
var kit := {}       ## Meshes others may use
var _crowd: Node3D          ## The people beside the track, one mesh each
var _lit_road: ShaderMaterial
const CLOSE := 14.0      # How far from a row of tyres its plainer copy takes over
const CLEAR := [26.0, 36.0, 48.0, 48.0]       ## The same for people, who are pictures beyond
const REACH := [40.0, 70.0, 115.0, 115.0]     ## How far from the camera trees are real, and pictures beyond, at each graphics setting
var _trees: Array[ShaderMaterial] = []       ## Everything that has to know that
var _mobs := []      ## Groups of people close by, and how far each reaches from its middle
var _groves: Array[MultiMeshInstance3D] = []
var _bits: Array[MultiMeshInstance3D] = []   ## Things and cars that stand about
var _stacks := []        ## Tyres and blocks: [where they are, whole, plain]
var _tufts: Array[MultiMeshInstance3D] = []
var _sod := []           ## Grass as it was packed, until a graphics setting shows it: unpacked it takes 20 MB, and Low has none

## Pictures, programs and models that every track uses. main.gd holds on to them from one track to the next, so that a phone doesn't unpack them all again.
static var kept := {}
static func keep(path: String) -> Resource: var r := load(path); kept[r] = true; return r

static func tex(name: String) -> Texture2D: var t := Packed.picture("res://art/%s.png" % name); kept[t] = true; return t
func own(name: String) -> Texture2D: return Packed.picture(track.path("art/%s.png" % name))     # A picture of this track

func shader(name: String, set := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = keep("res://shaders/%s.gdshader" % name)
	for k: String in set: m.set_shader_parameter(k, set[k])
	return m

static func plain(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal; m.vertex_color_use_as_albedo = true; kept[m] = true; return m

func _materials() -> void:
	noise = tex("noise"); var land := own("land"); var asphalt := tex("asphalt")
	var soil := {land = land, grass = tex("grass"), grass2 = tex("grass2"), leaves = tex("leaves"), grass_n = tex("grass_n"), asphalt = asphalt, noise = noise, baked = own("light"), window = track.window}
	soil.tarmac = Vector3(track.tarmac.r, track.tarmac.g, track.tarmac.b); mats.ground = shader("ground", soil); mats.ground.set_shader_parameter("streets", track.streets); mats.far = shader("ground", soil); mats.far.set_shader_parameter("far_away", true)
	mats.track = shader("track", {asphalt = asphalt, noise = noise, land = land, letters = tex("pit_road"), marks = own("marks"), baked = own("light"), window = track.window, length_m = track.length, grid = track.grid, bricks = track.bricks, cable = track.cable, tram = track.tram, tarmac = Vector3(track.tarmac.r, track.tarmac.g, track.tarmac.b)})
	mats.kerb = shader("kerb", {asphalt = asphalt, noise = noise, baked = own("light"), window = track.window, paint_a = Vector3(track.kerb_a.r, track.kerb_a.g, track.kerb_a.b), paint_b = Vector3(track.kerb_b.r, track.kerb_b.g, track.kerb_b.b)})
	mats.fence = shader("fence"); mats.water = shader("river" if track.brown else "water", {noise = noise})
	mats.tree = shader("tree", {trees = tex("trees")})
	mats.iron = shader("pack", {pack = tex("iron"), noise = noise, scale = 0.36, colour = Color(0.86, 0.86, 0.85), rough = 0.5, metal = 0.1, dirt = 0.25})
	mats.shutter = shader("pack", {pack = tex("shutter"), noise = noise, scale = 0.32, colour = Color(0.9, 0.9, 0.9), rough = 0.45, dirt = 0.3})
	mats.concrete = shader("pack", {pack = tex("concrete"), noise = noise, scale = 0.5, colour = Color(0.72, 0.71, 0.68), rough = 0.85, dirt = 0.5})
	mats.cone = shader("cone")
	if track.city: for k: String in ["track", "ground", "far", "kerb"]: mats[k].set_shader_parameter("bounce", Color(0.75, 0.63, 0.50))
	if track.city: mats.facade = shader("facade", {noise = noise}); var sg := StandardMaterial3D.new(); sg.albedo_texture = tex("shops"); sg.roughness = 0.6; mats.shops = sg; kept[sg] = true; mats.plant = shader("plant", {sheet = tex("plants")}); mats.palm = shader("plant", {sheet = tex("palm")}); mats.south = shader("plant", {sheet = tex("south") if track.moss else tex("palm")}); mats.hedge = shader("plant", {sheet = tex("hedge"), solid = true}); mats.home = shader("home", {noise = noise, plaster = tex("concrete")}); mats.tower = shader("tower", {noise = noise}); mats.lace = shader("lace"); mats.lampglass = shader("lampglass"); mats.roof = shader("pack", {pack = tex("shutter"), noise = noise, scale = 0.9, colour = Color(1.0, 1.0, 1.0), rough = 0.8, dirt = 0.4})
	mats.cloth = shader("tent", {cloth = tex("cloth"), noise = noise}); 
	mats.steel = plain(Color.WHITE, 0.42, 0.6)
	mats.glass = plain(Color(0.035, 0.045, 0.05), 0.04, 0.0); mats.glass.metallic_specular = 1.0
	mats.window = shader("window", {noise = noise}); mats.paint = shader("pad", {tint = Color(0.93, 0.93, 0.89), noise = noise, ends = 0.0}); mats.paint.render_priority = -3
	var b := StandardMaterial3D.new(); b.albedo_texture = tex("banners"); b.roughness = 0.55; b.cull_mode = BaseMaterial3D.CULL_DISABLED; mats.banner = b; kept[b] = true
	mats.props = shader("props", {sheet = tex("props"), bumps = tex("props_n")}); mats.cars = shader("cars", {sheet = tex("cars"), what = tex("cars_m")}); mats.bits = shader("bits"); mats.tyres = shader("tyres", {noise = noise}); mats.block = shader("block", {noise = noise}); mats.folk = shader("folk", {folk = tex("folk"), near = _near()}); mats.crowd = shader("crowd", {crowd = tex("crowd"), near = _near()}); mats.sail = shader("sail", {noise = noise}); mats.tuft = shader("tuft", {baked = own("light"), window = track.window, blades = tex("blades"), noise = noise, grass = tex("grass")})

var _pieces: Array[GeometryInstance3D] = []      ## All that world.json lists, in its order
var _see: Array[PackedByteArray] = []            ## For every few metres of the lap, a bit for each piece that can be seen from there. tools/see.py works it out
var _see_step := 1
var _see_pits := []                          ## Where that also holds for the pit lane beside the road
var _see_now := -1
var _see_near := -1

## Leaves out what the houses hide from someone on the road. From anywhere else, such as high up, everything stays.
func look_from(p: Vector3) -> void:
	if _see.is_empty(): return
	_see_near = track.nearest(p.x, p.z, _see_near); var at := track.locate(p, _see_near); var now := -1
	if absf(at.y) < (24.0 if _see_near / _see_step in _see_pits else 9.0) and p.y - track.land(p.x, p.z) < 4.0: now = clampi(_see_near / _see_step, 0, _see.size() - 1)
	if now == _see_now: return
	_see_now = now
	for i in _pieces.size(): if _pieces[i]: _pieces[i].visible = now < 0 or _see[now][i >> 3] >> (i & 7) & 1 == 1

func build(t: Track, simple: bool, wait: Callable) -> void:
	track = t; light = simple; _materials()
	var from := Packed.open(Packed.AT + t.path("world/world.shapes").trim_prefix("res://")); var it: Dictionary = from.note if from else raw(t)
	walls = it.walls; boxes = it.boxes
	for p: Array in it.pit: pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	_sky(); await wait.call()
	var count := 0; street.assign(it.street)
	for m: Dictionary in it.meshes:
		var mesh: ArrayMesh = m.get("mesh"); if from: mesh = ArrayMesh.new(); from.fill(mesh, m.shape)
		mesh.surface_set_material(0, mats[m.mat])
		var n := MeshInstance3D.new(); n.mesh = mesh; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if m.shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _pieces.append(n)
		if m.has("far"): n.visibility_range_end = float(m.far) * (1.0 if light else 1.7)      # Too small to see from further away
		count += 1
		if count % 12 == 0: await wait.call()
	var shapes := {tree = _tree(), tyres = _tyres(), block = _block(), tuft = _tuft(), folk = _tree(), sail = _sail(), leaf = _leaf(), bloom = _bloom(), cone = _cone()}
	var plainer := {tyres = _tyres(true), block = _block(true)}; var tiny := _tyres(true, true)
	if light: mats.tree.set_shader_parameter("reach", 0.0)
	else: _real(shapes)
	var things: Node = Packed.model("props").instantiate()
	for m: Node in things.get_children(): shapes["prop" + String(m.name).substr(1)] = m.mesh
	things.free(); things = Packed.model("cars").instantiate()
	for m: Node in things.get_children(): shapes["car" + String(m.name).substr(1)] = m.mesh
	things.free()
	kit = {cart = shapes.prop8, fuel = shapes.prop3}
	for m: Dictionary in it.insts:
		_pieces.append(null)
		if light and (m.kind in ["tuft", "bloom"] or m.kind.begins_with("real")): continue
		var rows: PackedByteArray = from.cut(m.b) if from else m.b
		if m.kind == "folk": _people(rows.to_float32_array())
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = shapes[m.kind]; 
		if m.has("o"): _sod.append([mm, rows, int(m.count), m.o])
		else: mm.instance_count = int(m.count); mm.buffer = rows.to_float32_array()
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mats.bits if m.kind in ["leaf", "bloom"] else mats.cone if m.kind == "cone" else mats.props if m.kind.begins_with("prop") else mats.cars if m.kind.begins_with("car") else mats.get(m.kind); add_child(n)
		if plainer.has(m.kind):      # Most of what a lap is lined with: round and grooved close by, with few corners farther off and in the shadows
			var few := MultiMesh.new(); few.transform_format = MultiMesh.TRANSFORM_3D; few.use_custom_data = true; few.mesh = plainer[m.kind]; few.instance_count = mm.instance_count; few.buffer = mm.buffer; var out := mm.get_aabb().size.length() * 0.5 + CLOSE
			for shade: bool in [false, true]:
				var f := MultiMeshInstance3D.new(); f.multimesh = few; f.material_override = mats[m.kind]; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(f)
				if shade: f.visibility_range_end = out + 130.0; _shades.append(f)
				else:
					f.visibility_range_begin = out
					if m.kind == "tyres":      # And from where a tyre is a few points high, hardly any corners
						f.visibility_range_end = out + 26.0; var speck := MultiMesh.new(); speck.transform_format = MultiMesh.TRANSFORM_3D; speck.use_custom_data = true; speck.mesh = tiny; speck.instance_count = mm.instance_count; speck.buffer = mm.buffer
						var g := MultiMeshInstance3D.new(); g.multimesh = speck; g.material_override = mats.tyres; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_begin = out + 26.0; n.add_child(g)
			n.visibility_range_end = out
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if m.kind in ["sail", "cone"] or m.kind.begins_with("prop") or m.kind.begins_with("car") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.kind != "tuft": _pieces[-1] = n
		if Loose.KINDS.has(m.kind): loose.take(m.kind, mm)
		if m.kind.begins_with("real"): _groves.append(n)
		if m.kind in ["leaf", "bloom"]: n.visibility_range_end = 95.0
		if m.kind.begins_with("prop") or m.kind.begins_with("car"):
			_bits.append(n)
			if not Loose.KINDS.has(m.kind): _cells(n, 24.0 if m.kind.begins_with("car") else 60.0)
		if plainer.has(m.kind): _stacks.append([mm, shapes[m.kind], plainer[m.kind]])
		if m.kind == "tuft": n.visibility_range_end = 46.0; _tufts.append(n)
		count += 1
		if count % 12 == 0: await wait.call()
	if it.has("see"): _see.assign(it.see.at)
	_see_step = int(it.get("see", {}).get("step", 1)); _see_pits = it.get("see", {}).get("pits", []).map(func(v: float) -> int: return int(v))
	_lights(it); _alive(); air = Air.new(); add_child(air); air.setup(self, it.get("masts", []))

var street: Array[Vector3] = []      ## Where the lamps of a street hang

## The shapes and things of a track as the tools wrote them: a list in world.json, the numbers in world.zst. Players get the same from tools/small.gd, ready for the graphics card.
static func raw(t: Track) -> Dictionary:
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("world/world.json"))); var size := int(it.get("size", 0)); it.street = []
	for m: Dictionary in it.meshes: size = maxi(size, int(m.i[0] + m.i[1]))
	for m: Dictionary in it.insts: size = maxi(size, int(m.b[0] + m.b[1]))
	var all := FileAccess.get_file_as_bytes(t.path("world/world.zst")).decompress(size, FileAccess.COMPRESSION_ZSTD)
	for m: Dictionary in it.meshes:
		m.mesh = _shape(all, m)
		if m.mat == "lampglass":      # In the middle of each piece of glass
			for p: Vector3 in all.slice(int(m.v[0]), int(m.v[0] + m.v[1])).to_vector3_array(): if not it.street.any(func(q: Vector3) -> bool: return q.distance_squared_to(p) < 1.5): it.street.append(p)
	for m: Dictionary in it.insts: m.b = all.slice(int(m.b[0]), int(m.b[0] + m.b[1]))
	if it.has("see"): it.see.at = it.see.at.map(func(r: String) -> PackedByteArray: return r.hex_decode())
	return it

static func _shape(all: PackedByteArray, m: Dictionary) -> ArrayMesh:
	var cut := func(r: Array) -> PackedByteArray: return all.slice(int(r[0]), int(r[0] + r[1]))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = cut.call(m.v).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = cut.call(m.n).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = cut.call(m.uv).to_vector2_array(); a[Mesh.ARRAY_INDEX] = cut.call(m.i).to_int32_array()
	if m.has("t"): a[Mesh.ARRAY_TANGENT] = cut.call(m.t).to_float32_array()
	if m.has("uv2"): a[Mesh.ARRAY_TEX_UV2] = cut.call(m.uv2).to_vector2_array()
	if m.has("col"): a[Mesh.ARRAY_COLOR] = cut.call(m.col).to_color_array()
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return mesh

## Something the people nearby should have seen: 1 a pass or a finish, 2 a crash.
func react(at: Vector3, what: int) -> void:
	for n in _news: if n.w == what and n.z < 1.2 and Vector2(n.x - at.x, n.y - at.z).length() < 15.0: return
	_news.push_front(Vector4(at.x, at.z, 0.0, what)); _news.resize(4)

func _process(d: float) -> void:
	for i in 4: _news[i].z = minf(_news[i].z + d, 99.0)
	if mats.has("crowd"): mats.crowd.set_shader_parameter("news", _news); mats.crowd.set_shader_parameter("me", star)
	var c := eye.get_camera_3d() if eye else get_viewport().get_camera_3d()
	if c and mats.has("crowd"): mats.crowd.set_shader_parameter("eye", c.global_position)

func _near() -> float: return 24.0 if light else 48.0

static func _apart(p: Vector3, a: Vector3, c: Vector3) -> float: var d := Vector2(c.x - a.x, c.z - a.z); var q := Vector2(p.x - a.x, p.z - a.z); return q.distance_to(d * clampf(q.dot(d) / maxf(d.length_squared(), 0.01), 0.0, 1.0))
func _by_pits(p: Vector3) -> bool:
	for i in range(1, pit.size()): if _apart(p, pit[i - 1], pit[i]) < 24.0: return true
	return false

## The same people in 3D for those close to you, facing the track. The flat ones take over far away.
func _people(b: PackedFloat32Array) -> void:
	if not _crowd: _crowd = Packed.model("crowd").instantiate()
	var kinds := {}
	for i in range(0, b.size(), 16):
		var k := int(b[i + 12] + 0.5); if not kinds.has(k): kinds[k] = PackedFloat32Array()
		var at := Vector3(b[i + 3], b[i + 7], b[i + 11]); if _by_pits(at): continue      # Nobody stands where you drive past at arm's length
		var size := Vector3(b[i + 1], b[i + 5], b[i + 9]).length(); var to := track.points[track.nearest(at.x, at.z)] - at
		var y := atan2(-to.x, -to.z) + (b[i + 15] - 0.5) * 0.9; var s := size * b[i + 13]
		kinds[k].append_array(PackedFloat32Array([cos(y) * s, 0.0, sin(y) * s, at.x, 0.0, size, 0.0, at.y, -sin(y) * s, 0.0, cos(y) * s, at.z, k, b[i + 13], b[i + 14], b[i + 15]]))
	for k: int in kinds:
		if kinds[k].is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _crowd.get_child(k).mesh; mm.instance_count = kinds[k].size() / 16; mm.buffer = kinds[k]
		var b_ := AABB(Vector3(kinds[k][3], kinds[k][7], kinds[k][11]), Vector3.ZERO); for i in range(0, kinds[k].size(), 16): b_ = b_.expand(Vector3(kinds[k][i + 3], kinds[k][i + 7], kinds[k][i + 11]))
		mm.custom_aabb = b_.grow(1.0).expand(b_.end + Vector3.UP * 2.0)
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mats.crowd; n.visibility_range_end = _near() + mm.custom_aabb.size.length() * 0.5; _mobs.append(n); add_child(n)      # Godot measures to the middle of the group; nobody in it is close by from farther than this


func _sky() -> void:
	sun = DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(SUN_FROM, Vector3.ZERO); sun.light_color = Color(1.0, 0.82, 0.60); sun.light_energy = 2.35; sun.light_angular_distance = 0.6
	sun.shadow_enabled = true; sun.shadow_opacity = 0.84; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if light else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 40.0 if light else 80.0; sun.directional_shadow_split_1 = 0.045; sun.directional_shadow_split_2 = 0.14; sun.directional_shadow_split_3 = 0.42; sun.directional_shadow_blend_splits = false; sun.directional_shadow_fade_start = 0.8; sun.shadow_bias = 0.03; sun.shadow_normal_bias = 1.2; sun.shadow_blur = 1.0
	var big := RenderingServer.get_current_rendering_method() == "forward_plus"
	env = Environment.new(); var sky := Sky.new(); sky.radiance_size = Sky.RADIANCE_SIZE_64 if light else Sky.RADIANCE_SIZE_256
	sky.sky_material = shader("sky", {photo = Packed.picture("res://art/sky.png"), turn = _turn(), gain = 0.62, sun_at = SUN_FROM.normalized(), web = 0.0 if big else 1.0}); env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 3.6; env.background_energy_multiplier = 1.0 if big else 1.4142; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.55; env.tonemap_agx_white = 12.0; env.tonemap_agx_contrast = 1.10
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_depth_begin = 60.0; env.fog_depth_end = 900.0; env.fog_depth_curve = 1.0; env.fog_light_color = Color(0.80, 0.70, 0.58); env.fog_density = 0.30; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.25
	env.adjustment_enabled = false     # In the web renderer this cuts every highlight off at 1 before the tone curve (test/tone.gd)
	if big: rich()
	var lab := CanvasLayer.new(); lab.layer = 1; add_child(lab); grade = ColorRect.new(); grade.set_anchors_preset(Control.PRESET_FULL_RECT); grade.mouse_filter = Control.MOUSE_FILTER_IGNORE; grade.material = shader("grade", {cost = 0.0 if light else 1.0}); lab.add_child(grade)
	var w := WorldEnvironment.new(); w.environment = env; add_child(w)

## What only the big renderer has: shade in corners, light that bounces, reflections, haze with depth.
func rich() -> void:
	env.ssao_enabled = true; env.ssao_radius = 0.7; env.ssao_intensity = 2.2; env.ssao_power = 1.6; env.ssao_light_affect = 0.15
	env.ssil_enabled = true; env.ssil_radius = 3.0; env.ssil_intensity = 1.1
	env.ssr_enabled = true; env.ssr_max_steps = 48; env.ssr_fade_in = 0.1; env.ssr_fade_out = 2.0; env.ssr_depth_tolerance = 0.15
	env.glow_enabled = true; env.glow_intensity = 0.35; env.glow_bloom = 0.02; env.glow_hdr_threshold = 1.6

## The photo's bright patch is at 0.595 across. Turns the sky until it stands where the shadows say it is.
func _turn() -> float: return 0.607 - (atan2(SUN_FROM.x, -SUN_FROM.z) / TAU + 0.5)

func _tree() -> ArrayMesh: return _from([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], [0, 2, 1, 0, 3, 2])

func _from(v: Array, uv: Array, ix: Array) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = PackedVector3Array(v); a[Mesh.ARRAY_TEX_UV] = PackedVector2Array(uv); a[Mesh.ARRAY_INDEX] = PackedInt32Array(ix)
	var n := PackedVector3Array(); n.resize(v.size()); n.fill(Vector3.UP); a[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.custom_aabb = AABB(Vector3(-0.6, 0, -0.6), Vector3(1.2, 1.1, 1.2)); return m

## How much there is to draw at a graphics setting, 0 to 3. Phones have a tenth of the time for it that a computer has.
var _shades: Array[GeometryInstance3D] = []
func detail(level: int, grass: float) -> void:
	if grass > 0.0:
		for t: Array in _sod: t[0].instance_count = t[2]; t[0].buffer = _grass(t[1], t[2], t[3])
		_sod.clear()
	for t in _tufts: t.visible = grass > 0.0; t.visibility_range_end = maxf(grass, 1.0)
	for t in _groves:      # Up to Medium every tree is on its own, so only the few that are close are worked out at all. Above, whole groups are fewer calls
		t.visibility_range_end = REACH[level] + 45.0; t.multimesh.visible_instance_count = 0 if level < 2 else -1
		if level < 2 and t.get_child_count() == 0: _single(t)
		for one: GeometryInstance3D in t.get_children(): one.visible = level < 2; one.visibility_range_end = REACH[level] + 4.0
	for t in _bits: t.visibility_range_end = 130.0 if level == 0 else 0.0; t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if level == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for t in _shades: t.visible = level > 0      # Rows of tyres are low, and what they stand on is dark already
	for m in _trees: m.set_shader_parameter("reach", REACH[level])
	var near: float = minf(_near(), CLEAR[level]); mats.folk.set_shader_parameter("near", near); mats.crowd.set_shader_parameter("near", near)
	for n: MultiMeshInstance3D in _mobs: n.visibility_range_end = near + n.multimesh.custom_aabb.size.length() * 0.5
	for m: Array in _stacks: m[0].mesh = m[2 if level == 0 else 1]

## Cuts a group that stands all over the place into squares of so many metres. Godot picks how finely to draw a group by its nearest edge: whoever drives past one parked car would get every car of that kind in full.
func _cells(n: MultiMeshInstance3D, wide: float) -> void:
	var all := n.multimesh; var b := all.buffer; var k := b.size() / maxi(all.instance_count, 1); var by := {}
	if k == 0: return
	for i in all.instance_count: var at := Vector2i(floori(b[i * k + 3] / wide), floori(b[i * k + 11] / wide)); if not by.has(at): by[at] = PackedFloat32Array()
	if by.size() < 2: return
	for i in all.instance_count: (by[Vector2i(floori(b[i * k + 3] / wide), floori(b[i * k + 11] / wide))] as PackedFloat32Array).append_array(b.slice(i * k, (i + 1) * k))
	n.multimesh = null
	for part: PackedFloat32Array in by.values():
		var mm := MultiMesh.new(); mm.transform_format = all.transform_format; mm.use_custom_data = true; mm.mesh = all.mesh; mm.instance_count = part.size() / k; mm.buffer = part
		var c := MultiMeshInstance3D.new(); c.multimesh = mm; c.material_override = n.material_override; c.cast_shadow = n.cast_shadow; n.add_child(c); _bits.append(c)

func _single(grove: MultiMeshInstance3D) -> void:
	var all := grove.multimesh; var b := all.buffer; var k := b.size() / maxi(all.instance_count, 1)
	if k == 0: return      # Without a window there is nothing in it
	for i in all.instance_count:
		var mm := MultiMesh.new(); mm.transform_format = all.transform_format; mm.use_custom_data = true; mm.mesh = all.mesh; mm.instance_count = 1; mm.buffer = b.slice(i * k, (i + 1) * k)
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = grove.material_override; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; grove.add_child(n)

## A stack of three old car tyres, turned on a lathe. The colour says which of the three, for the shader to push them about a little.
func _tyres(far := false, tiny := false) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows: Array[Vector3] = []
	for k in 3:
		for p: Vector2 in ([Vector2(0.300, 0.005), Vector2(0.300, 0.200)] if tiny else [Vector2(0.255, 0.008), Vector2(0.310, 0.055), Vector2(0.310, 0.150), Vector2(0.255, 0.197)] if far else [Vector2(0.215, 0.004), Vector2(0.272, 0.010), Vector2(0.301, 0.038), Vector2(0.309, 0.102), Vector2(0.301, 0.167), Vector2(0.272, 0.195), Vector2(0.215, 0.201)]): rows.append(Vector3(p.x, p.y + k * 0.205, k))
	if tiny: rows.append(Vector3(0.0, 0.52, 2))
	elif far: rows.append(Vector3(0.19, 0.56, 2)); rows.append(Vector3(0.0, 0.50, 2))
	else: rows.append(Vector3(0.190, 0.590, 2)); rows.append(Vector3(0.182, 0.45, 2)); rows.append(Vector3(0.182, 0.24, 2)); rows.append(Vector3(0.0, 0.22, 2))     # Down the hole it ends in the dark, never in thin air
	var sides := 6 if tiny else 9 if far else 16; var n := rows.size()
	for i in sides + 1:
		for j in n: st.set_uv(Vector2(float(i) / sides, float(j))); st.set_color(Color(rows[j].z / 2.0, 0, 0)); st.add_vertex(Vector3(cos(TAU * i / sides) * rows[j].x, rows[j].y, sin(TAU * i / sides) * rows[j].x))
	for i in sides: for j in n - 1:
		var q := i * n + j; var o := q + n
		for v: int in [q, o, q + 1, o, o + 1, q + 1]: st.add_index(v)
	st.generate_normals(); return st.commit()

## A plastic barrier block, a metre long, with rounded shoulders and a groove.
func _block(far := false) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	var side: Array[Vector2] = [Vector2(0.23, 0.0), Vector2(0.24, 0.10), Vector2(0.215, 0.16), Vector2(0.215, 0.24), Vector2(0.235, 0.30), Vector2(0.225, 0.50), Vector2(0.18, 0.56)]
	if far: side = [Vector2(0.235, 0.0), Vector2(0.225, 0.50), Vector2(0.18, 0.56)]
	var ring: Array[Vector2] = []; ring.append_array(side)
	for i in range(side.size() - 1, -1, -1): ring.append(Vector2(-side[i].x, side[i].y))
	for i in ring.size() - 1:
		var p := ring[i]; var q := ring[i + 1]
		var v := [Vector3(-0.49, p.y, p.x), Vector3(0.49, p.y, p.x), Vector3(0.49, q.y, q.x), Vector3(-0.49, q.y, q.x)]
		for k: int in [0, 2, 1, 0, 3, 2]: st.set_uv(Vector2(v[k].x, v[k].y)); st.add_vertex(v[k])
	for s: float in [-1.0, 1.0]:
		for i in range(1, ring.size() - 1):
			for r: Vector2 in ([ring[0], ring[i], ring[i + 1]] if s < 0.0 else [ring[0], ring[i + 1], ring[i]]): st.set_uv(Vector2(s * 0.5, r.y)); st.add_vertex(Vector3(s * 0.49, r.y, r.x))
	st.generate_normals(); return st.commit()

## Trees with a trunk, branches and sprays of leaves (tools/trees.py)
static func raw_trees() -> Dictionary:
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/trees.json")); var all := FileAccess.get_file_as_bytes("res://world/trees.zst").decompress(int(it.size), FileAccess.COMPRESSION_ZSTD)
	it.trees = it.trees.map(func(m: Dictionary) -> Array: return [_shape(all, m.wood), _shape(all, m.leaf)]); return it

func _real(shapes: Dictionary) -> void:
	var from := Packed.open(Packed.AT + "world/trees.shapes"); var it: Dictionary = from.note if from else raw_trees(); var strip := Packed.image("res://art/bark.jpg")
	strip.convert(Image.FORMAT_RGB8); var layers: Array[Image] = []
	for i in int(it.bark): var q := strip.get_region(Rect2i(0, i * 512, 512, 512)); q.generate_mipmaps(); layers.append(q)
	var bark := Texture2DArray.new(); bark.create_from_images(layers); var kinds := {wood = shader("bark", {bark = bark, baked = own("light"), window = track.window}), leaf = shader("leaves", {sprays = tex("sprays")})}; _trees.assign([kinds.wood, kinds.leaf, mats.tree])
	for k in it.trees.size():
		var mesh := ArrayMesh.new(); if from: from.fill(mesh, it.trees[k][0] + it.trees[k][1])
		else: for part: ArrayMesh in it.trees[k]: mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part.surface_get_arrays(0))
		mesh.surface_set_material(0, kinds.wood); mesh.surface_set_material(1, kinds.leaf)
		shapes["real%d" % k] = mesh

## A tall flag on a bent pole, as organisers put beside a track. UV2.x: how loose the cloth is there, 0 on the pole
func _sail() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var bow := func(y: float) -> float: return 0.0 if y < 2.6 else -pow((y - 2.6) / 1.6, 2.0) * 0.42
	for i in 14:
		var y0 := 4.2 * i / 14.0; var y1 := 4.2 * (i + 1) / 14.0; var r0 := 0.022 * (1.0 - 0.6 * i / 14.0); var r1 := 0.022 * (1.0 - 0.6 * (i + 1) / 14.0)
		for k in 6:
			var a := TAU * k / 6.0; var b := TAU * (k + 1) / 6.0; var q := [Vector3(cos(a) * r0 + bow.call(y0), y0, sin(a) * r0), Vector3(cos(b) * r0 + bow.call(y0), y0, sin(b) * r0), Vector3(cos(b) * r1 + bow.call(y1), y1, sin(b) * r1), Vector3(cos(a) * r1 + bow.call(y1), y1, sin(a) * r1)]
			for j: int in [0, 1, 2, 0, 2, 3]: st.set_normal(Vector3(cos(a), 0, sin(a))); st.set_uv(Vector2(0, 0)); st.set_uv2(Vector2(0, 1)); st.add_vertex(q[j])
	for i in 18: for k in 6:
		for j: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var v := (i + j.y) / 18.0; var u := (k + j.x) / 6.0; var y := 1.0 + 3.2 * v; var wide := 0.78 * (1.0 - pow(v, 5.0)) * (0.72 + 0.28 * smoothstep(0.0, 0.25, v)); var x: float = bow.call(y); st.set_normal(Vector3(0, 0, 1)); st.set_uv(Vector2(u, v)); st.set_uv2(Vector2(u * wide, 0)); st.add_vertex(Vector3(x + u * wide, y - u * 0.10 * (1.0 - v), 0))
	return st.commit()

func _bit(v: Array, col: Array, ix: Array) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in ix: st.set_color(col[i]); st.add_vertex(v[i])
	st.generate_normals(); st.index(); return st.commit()

## A road cone of soft orange plastic with two white bands, on a rubber foot.
func _cone() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var black := Color(0.02, 0.02, 0.02); var orange := Color(0.80, 0.12, 0.012); var white := Color(0.78, 0.78, 0.75)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		st.set_color(col); st.set_normal((c - a).cross(b - a).normalized())
		for q: Vector3 in [a, b, c, a, c, d]: st.add_vertex(q)
	var f := 0.15; var h := 0.035
	quad.call(Vector3(-f, h, f), Vector3(-f, h, -f), Vector3(f, h, -f), Vector3(f, h, f), black)
	for i in 4: var a := Basis(Vector3.UP, i * PI / 2); quad.call(a * Vector3(-f, 0, f), a * Vector3(-f, h, f), a * Vector3(f, h, f), a * Vector3(f, 0, f), black)
	var rings := [[h, 0.105, orange], [0.17, 0.083, white], [0.25, 0.067, orange], [0.32, 0.054, white], [0.38, 0.043, orange], [0.47, 0.026, orange]]
	for k in 5: for i in 16:
		var a := TAU * i / 16.0; var b := TAU * (i + 1) / 16.0; var lo: Array = rings[k]; var hi: Array = rings[k + 1]
		quad.call(Vector3(cos(a) * lo[1], lo[0], sin(a) * lo[1]), Vector3(cos(a) * hi[1], hi[0], sin(a) * hi[1]), Vector3(cos(b) * hi[1], hi[0], sin(b) * hi[1]), Vector3(cos(b) * lo[1], lo[0], sin(b) * lo[1]), lo[2])
	return st.commit()

func _leaf() -> ArrayMesh:   # Curled up a little, so that the low sun catches it
	var o := Color(1, 1, 1, 1)
	return _bit([Vector3(-0.5, 0.10, 0), Vector3(0, 0.02, -0.30), Vector3(0.5, 0.13, 0.05), Vector3(0.05, 0.16, 0.30), Vector3(0, 0.05, 0)], [o, o, o, o, o], [0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4])

func _bloom() -> ArrayMesh:   # A flower on its stalk
	var v := [Vector3(-0.03, 0, 0), Vector3(0.03, 0, 0), Vector3(0.02, 0.92, 0), Vector3(-0.02, 0.92, 0), Vector3(0, 1.0, 0)]; var g := Color(0.05, 0.10, 0.02, 0.0); var o := Color(1, 1, 1, 1); var col := [g, g, g, g, o]; var ix := [0, 1, 2, 0, 2, 3]
	for i in 7: v.append(Vector3(cos(i * TAU / 7.0) * 0.17, 1.03, sin(i * TAU / 7.0) * 0.17)); col.append(o); ix.append_array([4, 5 + i, 5 + (i + 1) % 7])
	return _bit(v, col, ix)

## What moves on its own: birds over the trees, seeds and leaves in the air.
func _alive() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var o := Color(1, 1, 1); var w := [Vector3(0, 0, 0.13), Vector3(0, 0, -0.08), Vector3(0.24, 0, -0.03), Vector3(0.24, 0, 0.10), Vector3(0.52, 0, -0.08), Vector3(-0.24, 0, -0.03), Vector3(-0.24, 0, 0.10), Vector3(-0.52, 0, -0.08), Vector3(0, 0, 0.24), Vector3(0.05, 0, -0.24), Vector3(-0.05, 0, -0.24)]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in [0, 1, 2, 0, 2, 3, 3, 2, 4, 0, 5, 1, 0, 6, 5, 6, 7, 5, 8, 2, 5, 1, 9, 10]: st.set_uv(Vector2(absf(w[i].x) * 2.0, 0)); st.add_vertex(w[i])
	for kind: String in ["birds", "drift"]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = st.commit() if kind == "birds" else _tree(); mm.instance_count = 5 if kind == "birds" else (70 if light else 190)
		for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(rng.randf() if kind == "drift" else rng.randf() * 0.16 + (i % 3) * 0.33, rng.randf() if kind == "drift" else (i % 3) * 0.33 + rng.randf() * 0.10, rng.randf(), rng.randf()))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = shader(kind, {sun_at = SUN_FROM.normalized()} if kind == "drift" else {}); n.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 400, 1800)); if kind == "drift": sunny.append(n.material_override)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)

func _tuft() -> ArrayMesh:   # Three crossed cards with a picture of real grass
	var v := []; var uv := []; var ix := []
	for i in 3:
		var a := i * PI / 3.0 + 0.2 * i; var s := Vector3(cos(a), 0, sin(a)) * 0.17; var o := Vector3(-sin(a), 0, cos(a)) * (0.07 * (i - 1)); var k := v.size()
		v.append_array([o - s, o + s, o + s + Vector3(0, 0.15, 0), o - s + Vector3(0, 0.15, 0)]); uv.append_array([Vector2(0, i + 1), Vector2(1, i + 1), Vector2(1, i), Vector2(0, i)]); ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	return _from(v, uv, ix)

func _lights(it: Dictionary) -> void:
	var lens := SphereMesh.new(); lens.radius = 0.2; lens.height = 0.12; lens.is_hemisphere = false; lens.radial_segments = 28; lens.rings = 8; var card := QuadMesh.new(); card.size = Vector2(1.5, 1.5)
	var dir := Vector3(it.lamps_dir[0], 0, -it.lamps_dir[1])
	for p: Array in it.lamps:
		var m := shader("lamp"); var g := shader("glow"); var n := MeshInstance3D.new(); n.mesh = lens; n.material_override = m; add_child(n); n.position = Vector3(p[0], p[1], -p[2]); n.basis = Basis.looking_at(dir) * Basis(Vector3.RIGHT, -PI / 2); lamps.append([m, g])
		var h := MeshInstance3D.new(); h.mesh = card; h.material_override = g; h.position = n.position; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(h)
	_lit_road = shader("glow", {flat_ = 1.0}); var pool := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(11, 15); pool.mesh = pm; pool.material_override = _lit_road; pool.position = Vector3(it.gate[0], it.gate[1] + 0.05, -it.gate[2]) + dir * 3.0; pool.basis = Basis.looking_at(dir); add_child(pool)
	var quad := QuadMesh.new(); quad.size = Vector2(0.96, 0.86)
	for p: Array in it.panels:
		var m := shader("panel"); m.set_shader_parameter("post", panels.size() + 1); var n := MeshInstance3D.new(); n.mesh = quad; n.material_override = m; add_child(n); n.position = Vector3(p[0], p[1], -p[2]); var h := Vector3(p[3], 0, -p[4]); n.basis = Basis.looking_at(h); panels.append({s = p[5], mat = m})
	panels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s < b.s)

## Blue boards before the way into the pits, and the word sprayed on the road with an arrow. The lane leaves on the outside of a bend, so an arrow to the side means something only where it leaves.
## A hundred metres before that a board says how far it is; in between an arrow points straight on, unless a bend comes first.
func pit_signs(pits: PitLane) -> void:
	var at := func(i: int) -> Vector2: var p := pits.path[i]; return track.locate(p, track.nearest(p.x, p.z))
	var left: bool = at.call(pits.leaves).y > 0.0; var sd := 1.0 if left else -1.0; var high := 0.75 if track.city else 0.0      # In a street it hangs over the barrier
	var last := pits.leaves
	while last > 0 and pits.gap(pits.path[last]) > -1.25: last -= 1      # The whole word lies on the track
	var end: Vector2 = at.call(last); var signs := [[end.x - 100.0, 0, 0.0]]; var best := 0.0; var how := 99.0
	for ago in range(30, 61, 2):      # Where the road runs straightest, and does not bend much from there to the lane
		var s := end.x - ago; var bends := 0.0; var here := 0.0
		for m in ago: bends += absf(_bend(s + m))
		for m in range(-4, 14): here += absf(_bend(s + m))
		if bends < 0.9 and here + absf(ago - 45.0) * 0.004 < how: how = here + absf(ago - 45.0) * 0.004; best = ago
	if best > 0.0: signs.append([end.x - best, 1, sd * (_half(end.x - best, left) - (1.10 if track.city and track.tram.x >= 0.0 else 1.75))])
	signs.append([end.x, 2 if left else 3, end.y])
	var words: Array[Vector4] = []
	for q: Array in signs:
		if q[1] == 0 or fposmod(q[0], track.length) > track.length - 84.0: continue      # Not between the lines of the grid
		var s := fposmod(q[0] - 5.6, track.length); words.append(Vector4(q[2], minf(s, track.length - 5.7), sd, mini(q[1], 2)))
	while words.size() < 2: words.push_front(Vector4())
	if mats.has("track"): mats.track.set_shader_parameter("words", words)
	var board := QuadMesh.new(); board.size = Vector2(1.9, 0.95); var back := BoxMesh.new(); back.size = Vector3(1.98, 1.03, 0.05); var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.10, 0.10, 0.11); dark.roughness = 0.7; var post := BoxMesh.new(); post.size = Vector3(0.07, 1.7, 0.07)
	for q: Array in signs:
		var m := StandardMaterial3D.new(); m.albedo_texture = tex("pit_sign"); m.roughness = 0.6; m.emission_enabled = true; m.emission_texture = tex("pit_sign"); m.albedo_color = Color(0.55, 0.55, 0.55); m.emission_energy_multiplier = 0.10; m.uv1_scale = Vector3(1.0, 0.25, 1.0); m.uv1_offset = Vector3(0.0, 0.25 * q[1], 0.0)
		var s: float = q[0]; var lat := _half(s, left) + (1.25 if track.city else 1.9); var p := track.place(s, lat * sd)
		if panels.any(func(e: Dictionary) -> bool: return absf(fposmod(e.s - s + 12.0 + track.length * 0.5, track.length) - track.length * 0.5) < 13.0): lat += 1.0 if track.city else 1.9; p = track.place(s, lat * sd)      # Not behind the panel with the flags
		while not track.city and lat < 16.0 and pits.away(p, pits.near(p)) < 4.3: lat += 0.3; p = track.place(s, lat * sd)      # Beside the lane, never in it
		var free := false
		for less in range(0, 25, 2):      # Where no house stands in its place
			var x := track.place(s - less, lat * sd); var wide := Basis(Vector3.UP, track.heading(s - less)).x * 1.7; free = not track.city or not walls.any(func(k: Array) -> bool: return k[4] == 2 and Geometry2D.segment_intersects_segment(Vector2(k[0], k[1]), Vector2(k[2], k[3]), Vector2(x.x - wide.x, -(x.z - wide.z)), Vector2(x.x + wide.x, -(x.z + wide.z))) != null)
			if free: p = x; s -= less; break
		if not free: continue
		p.y = track.land(p.x, p.z); var way := Basis(Vector3.UP, track.heading(s))
		for e: Array in [[board, m, Vector3(0, 1.75 + high, 0.035)], [back, dark, Vector3(0, 1.75 + high, 0)], [post, dark, Vector3(-0.7, 0.8, -0.02)], [post, dark, Vector3(0.7, 0.8, -0.02)]]:
			var n := MeshInstance3D.new(); n.mesh = e[0]; n.material_override = e[1]; n.transform = Transform3D(way, p) * Transform3D(Basis(), e[2]); add_child(n)
		var w := way.x * 0.95; if not track.city: walls.append([p.x - w.x, -(p.z - w.z), p.x + w.x, -(p.z + w.z), 2, 0.06])

func _half(s: float, left: bool) -> float: var p := track.place(s, 0.0); var i := track.nearest(p.x, p.z); return track.half_l[i] if left else track.half_r[i]
func _bend(s: float) -> float: return angle_difference(track.heading(s), track.heading(s + 1.0))

func start_lights(count: int) -> void:
	for i in lamps.size():
		for m: ShaderMaterial in lamps[i]: m.set_shader_parameter("on", 1.0 if i / 2 < count else 0.0)
	_lit_road.set_shader_parameter("on", count / 5.0)

## Tufts of grass as tools/world.py `pack` wrote them: a column of low bytes, then one of high bytes, for each number.
func _grass(b: PackedByteArray, n: int, o: Array) -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(n * 16); var z := 0; var ox := float(o[0]); var oy := float(o[1]); var oz := float(o[2]); var turns := PackedVector2Array()
	for i in 48: turns.append(Vector2.from_angle(i * PI / 24.0))
	var h := n * 2; var d := n * 4; var e := n * 6; var k := 0
	for i in n:
		var t := turns[b[e + i]] * (b[e + n + i] / 32.0); var c := b[e + h + i]
		var dz := b[d + i] + b[d + n + i] * 256; z += dz - 65536 if dz > 32767 else dz
		a[k] = t.x; a[k + 2] = t.y; a[k + 3] = ox + (b[i] + b[n + i] * 256) / 64.0
		a[k + 5] = b[e + n + i] / 32.0; a[k + 7] = oy + (b[h + i] + b[h + n + i] * 256) / 128.0
		a[k + 8] = -t.y; a[k + 10] = t.x; a[k + 11] = oz + z / 64.0
		a[k + 12] = (c >> 4) / 15.0; a[k + 13] = (c & 15) / 15.0; a[k + 14] = b[e + n * 3 + i] / 128.0; k += 16
	return a
