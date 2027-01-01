class_name KartView
extends Node3D
## What a kart looks like: takes the state of a KartSim, and turns wheels, bends the frame, moves the driver's arms and hangs the broken fairing.

const WHEEL := Vector3(0, 0.515, -0.120)
const COLUMN := Vector3(0, 0.76822, 0.64018)   ## Up out of the steering wheel, towards the driver
const RIM := 0.165                                ## From the middle of the steering wheel to the middle of its rim
const HANDS := 13.0                              ## How quickly the hands follow, 1/s
const LOCK := 3.9                                 ## Turn of the steering wheel for each turn of the front wheels: about 90 degrees at full lock
const EYE := Vector3(0, 0.8292, 0.3000)
const LIVERIES := [      # Twelve that nobody mixes up: the first colour covers most of the kart, the suit and the helmet
	[Color(0.8, 0.035, 0.03), Color(0.93, 0.93, 0.91), Color(0.03, 0.03, 0.035)], [Color(0.02, 0.13, 0.62), Color(0.95, 0.8, 0.05), Color(0.02, 0.03, 0.08)], [Color(0.96, 0.33, 0.015), Color(0.05, 0.05, 0.06), Color(0.93, 0.93, 0.92)], [Color(0.02, 0.4, 0.12), Color(0.93, 0.93, 0.9), Color(0.02, 0.07, 0.04)], [Color(0.92, 0.92, 0.9), Color(0.8, 0.04, 0.05), Color(0.04, 0.05, 0.1)], [Color(0.5, 0.86, 0.04), Color(0.05, 0.05, 0.06), Color(0.3, 0.3, 0.32)], [Color(0.3, 0.05, 0.52), Color(0.95, 0.72, 0.12), Color(0.06, 0.02, 0.1)], [Color(0.02, 0.56, 0.58), Color(0.94, 0.93, 0.9), Color(0.02, 0.1, 0.12)], [Color(0.95, 0.76, 0.03), Color(0.02, 0.1, 0.42), Color(0.05, 0.05, 0.06)], [Color(0.035, 0.035, 0.042), Color(0.95, 0.55, 0.05), Color(0.45, 0.46, 0.48)], [Color(0.92, 0.12, 0.42), Color(0.95, 0.94, 0.92), Color(0.1, 0.02, 0.08)], [Color(0.34, 0.66, 0.93), Color(0.05, 0.06, 0.1), Color(0.95, 0.95, 0.95)],
	# These you win, and they have metal in the paint
	[Color(0.03, 0.045, 0.13), Color(0.55, 0.95, 0.10), Color(0.30, 0.34, 0.45)], [Color(0.62, 0.01, 0.04), Color(0.80, 0.80, 0.83), Color(0.05, 0.01, 0.015)], [Color(0.86, 0.60, 0.16), Color(0.035, 0.035, 0.04), Color(0.92, 0.90, 0.84)],
	# More for everybody, for a full grid
	[Color(0.30, 0.02, 0.05), Color(0.90, 0.70, 0.18), Color(0.05, 0.02, 0.03)], [Color(0.50, 0.52, 0.55), Color(0.80, 0.05, 0.04), Color(0.05, 0.05, 0.06)], [Color(0.02, 0.03, 0.13), Color(0.95, 0.35, 0.03), Color(0.90, 0.90, 0.90)], [Color(0.48, 0.86, 0.66), Color(0.92, 0.18, 0.44), Color(0.05, 0.10, 0.09)],
	[Color(0.25, 0.12, 0.05), Color(0.93, 0.85, 0.66), Color(0.06, 0.03, 0.02)], [Color(0.62, 0.52, 0.92), Color(0.95, 0.95, 0.93), Color(0.10, 0.07, 0.20)], [Color(0.95, 0.42, 0.36), Color(0.03, 0.06, 0.22), Color(0.95, 0.93, 0.90)], [Color(0.22, 0.27, 0.07), Color(0.95, 0.80, 0.10), Color(0.04, 0.05, 0.02)]]
const FREE := 12              ## The first one you win
const OPEN := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 15, 16, 17, 18, 19, 20, 21, 22]      ## Everybody has these
const LIKE := [9, 0, 8]       ## What the others see online instead of the ones you win
const PLATES := [[Color(0.88, 0.66, 0.02), Color(0.012, 0.012, 0.012)], [Color(0.86, 0.86, 0.84), Color(0.012, 0.012, 0.012)], [Color(0.014, 0.014, 0.016), Color(0.88, 0.88, 0.86)], [Color(0.62, 0.012, 0.012), Color(0.90, 0.90, 0.88)]]      ## Paper and digits: yellow, white, black, red
const HELMETS := [Color(0, 0, 0, 0), Color(0.86, 0.88, 0.92, 1), Color(0.95, 0.68, 0.25, 1)]      ## Painted, chrome, gold

static var _made := {}
static var _model: PackedScene
static var _light: PackedScene

var pulled := PackedFloat32Array([0, 0, 0, 0])      ## Metres each wheel is off its axle, in the pits
var kart: Node3D
var rig: Skeleton3D
var paint: ShaderMaterial
var suit: ShaderMaterial
var shell: ShaderMaterial
var tyre_paint: Array[ShaderMaterial] = []
var wheels: Array[Node3D] = []
var rags: Array[MeshInstance3D] = []      ## On each wheel, what hangs loose on a tyre that is coming apart, or what is left when it has burst
var _torn := PackedFloat32Array([0, 0, 0, 0])      ## The worst each tyre has been. It may hold again when it cools, but it does not heal
var spots := [Vector3(-0.5, 0.127, -0.593), Vector3(0.5, 0.127, -0.593), Vector3(-0.5925, 0.1395, 0.447), Vector3(0.5925, 0.1395, 0.447)]
var turned := 0.0
var axle_turned := 0.0
var lean := Vector2.ZERO      ## How the driver leans: sideways and forward
var look := 0.0
var bare_head := false        ## Seen through the helmet: do not draw it
var display: Label
var revs: Array[ColorRect] = []
var lights: Array[ColorRect] = []   ## Over the screen: when to brake for the rev limit
var small: Array[Label] = []         ## Revs, water, lap
var blob: MeshInstance3D
var _rest: Array[Transform3D] = []
var _chest := 0
var _bone: Array[int] = []                       ## Upper arm, forearm, hand and the two bones that twist the forearm, left and then right
var _dents := 0.0
var _rattle := 0.0
var _far := false
enum { WHOLE, LIGHT, STILL }      ## Every part moves; only wheels, steering and driver move; nothing moves on the kart
const NEAR := 8.5         ## Metres from the camera within which every part is there
const TURNS := 28.0       ## and within which its wheels turn and its driver steers
var detail := WHOLE
var _joined: MeshInstance3D       ## All the parts in one, for LIGHT and STILL
var _rolling: MeshInstance3D     ## The wheels and the steering wheel in one, for STILL
var _parts: Array[Node3D] = []
var _turn := 0
var _late := 0.0
var _said := Vector3(-1, -1, -1)
var _whole: Array[Mesh] = []
var _pedal := Vector2.ZERO    ## Brake and gas, as far as the feet have pressed them
const COLUMN_FOOT := Vector3(0, 0.1184, -0.5628)          ## Where the plate sits that pulls the track rods
const COLUMN_WAY := Vector3(0, 0.6672, 0.7449)            ## Up along the steering column
const LEVER := 0.041
const SIDEWALL := 60000.0     ## How stiff a tyre is sideways, N/m

## The mesh of a good wheel: 0 front, 1 rear.
func whole(k: int) -> Mesh: return _whole[k]

func setup(livery: int, style: int, number: int) -> void:
	if _model == null: _model = Packed.model("kart_fast")
	kart = _model.instantiate(); add_child(kart); kart.position.y = -KartSim.height()
	for old: String in ["rig", "helmet", "boots"]:
		if kart.has_node(old): kart.get_node(old).free()
	var scr: Node3D = kart.get_node("screen"); scr.owner = null; kart.remove_child(scr); kart.get_node("steering").add_child(scr); scr.position = -WHEEL
	paint = material(); colour(livery, style, number)
	for n: Node in kart.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).material_override = paint; (n as MeshInstance3D).lod_bias = 0.6
	driver_setup(livery, style, number)
	var f: MeshInstance3D = kart.get_node("wheel_front"); var r: MeshInstance3D = kart.get_node("wheel_rear"); f.mesh = _hubbed("wheel_front", f.mesh); r.mesh = _hubbed("wheel_rear", r.mesh)
	for i in 4:
		var w: MeshInstance3D = (f if i < 2 else r).duplicate(); var m := rubber(i < 2); w.material_override = m; tyre_paint.append(m); kart.add_child(w); w.position = spots[i]; wheels.append(w)
	for i in 4: var g := MeshInstance3D.new(); g.material_override = tyre_paint[i]; g.visible = false; g.extra_cull_margin = 0.06; g.mesh = Rags.tyre(i < 2, false, i % 2 == 0); wheels[i].add_child(g); rags.append(g); tyre_paint[i].set_shader_parameter("side", -1.0 if i % 2 == 0 else 1.0)
	_whole = [f.mesh, r.mesh]; f.free(); r.free()
	for q: String in PIECES: var n: MeshInstance3D = kart.get_node(q); _made[q] = n.mesh; n.free()
	_made.piece_nose = (kart.get_node("fairing") as MeshInstance3D).mesh
	if _light == null: _light = Packed.model("kart_far")
	var l: Node3D = _light.instantiate(); _joined = l.get_node("frame"); _rolling = l.get_node("rolling")
	for n: MeshInstance3D in [_joined, _rolling]: n.owner = null; l.remove_child(n); kart.add_child(n); n.material_override = paint; n.visible = false; n.lod_bias = 0.6
	l.free()
	for q: String in ["body", "axle", "fairing", "nassau", "stub_l", "stub_r", "pedal_l", "pedal_r", "pitman", "tie_l", "tie_r", "chain"]: _parts.append(kart.get_node(q))
	for q: String in ["stub_l", "stub_r", "pedal_l", "pedal_r", "pitman", "tie_l", "tie_r", "chain"]: (kart.get_node(q) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # They lie within the shadow of the frame
	kart.get_node("steering/screen").material_override = World.plain(Color(0.02, 0.03, 0.025), 0.2); _blob()
	if airy: return
	for q: String in THICK: if kart.has_node(q): _thick(kart.get_node(q), q)
	for i in 4: _thick(wheels[i], "wheel_front" if i < 2 else "wheel_rear")
	_shade(plain_shadows)

## The driver is a model of its own: folded suit, gloves, boots and helmet, with bones for body, head and arms.
func driver_setup(livery: int, style: int, number: int) -> void:
	if not _made.has("driver"): _made.driver = Packed.model("driver")
	var d: Node3D = _made.driver.instantiate(); rig = d.get_node("rig"); var helmet: MeshInstance3D = d.get_node("helmet")
	suit = ShaderMaterial.new(); suit.shader = load("res://shaders/driver.gdshader"); suit.set_shader_parameter("paint", World.tex("driver_paint")); suit.set_shader_parameter("relief", World.tex("driver_relief")); suit.set_shader_parameter("cloth", World.tex("cloth")); suit.set_shader_parameter("word", World.tex("back_word"))
	shell = ShaderMaterial.new(); shell.shader = load("res://shaders/helmet.gdshader"); shell.set_shader_parameter("paint", World.tex("driver_helmet")); shell.set_shader_parameter("noise", World.tex("noise"))
	for n: Node in [rig, helmet]: n.owner = null; d.remove_child(n); kart.add_child(n)
	var body: MeshInstance3D = rig.get_node("driver"); body.owner = null; body.material_override = suit; helmet.material_override = shell; body.lod_bias = 1.2; helmet.lod_bias = 1.0; d.free()
	for b in rig.get_bone_count(): _rest.append(rig.get_bone_global_rest(b))
	for q in ["L", "R"]: for n in ["upperarm_", "forearm_", "hand_", "twist1_", "twist2_"]: _bone.append(rig.find_bone(n + q))
	_chest = rig.find_bone("chest"); _learn_hands()
	_dress(livery, style, number)

func _dress(livery: int, style: int, number: int) -> void:
	if suit == null: return
	var c: Array = LIVERIES[livery % LIVERIES.size()]; var swap := false
	suit.set_shader_parameter("one", c[1] if swap else c[0]); suit.set_shader_parameter("two", c[0] if swap else c[1]); shell.set_shader_parameter("one", c[0]); shell.set_shader_parameter("two", c[1])
	shell.set_shader_parameter("design", (number + style) % 4); shell.set_shader_parameter("tint", [Color(1.0, 0.50, 0.10), Color(0.25, 0.45, 1.0), Color(0.75, 0.78, 0.82), Color(0.95, 0.25, 0.12)][(number + livery) % 4])

## The helmet and the number plates that were won.
func trophies(helmet: int, plate: int) -> void:
	shell.set_shader_parameter("metal", HELMETS[helmet % HELMETS.size()]); var p: Array = PLATES[plate % PLATES.size()]; paint.set_shader_parameter("paper", Vector3(p[0].r, p[0].g, p[0].b)); paint.set_shader_parameter("ink_colour", Vector3(p[1].r, p[1].g, p[1].b))

static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/kart.gdshader"); m.set_shader_parameter("noise", World.tex("noise")); m.set_shader_parameter("detail", World.tex("kart_detail")); m.set_shader_parameter("cloth", World.tex("cloth")); m.set_shader_parameter("numbers", World.tex("numbers")); return m

## The material of one wheel. Effects keeps its wear, heat and dirt up to date.
static func rubber(front: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/tyre.gdshader"); m.set_shader_parameter("noise", World.tex("noise")); m.set_shader_parameter("letters", World.tex("tyre")); m.set_shader_parameter("radius", 0.127 if front else 0.1395); m.set_shader_parameter("half_width", 0.0585 if front else 0.09); return m

func colour(livery: int, style: int, number: int) -> void:
	var c: Array = LIVERIES[livery % LIVERIES.size()]
	paint.set_shader_parameter("one", c[0]); paint.set_shader_parameter("two", c[1]); paint.set_shader_parameter("three", c[2]); paint.set_shader_parameter("style", style % 5); paint.set_shader_parameter("kit", World.tex("kart_kit%d" % (style % 3))); paint.set_shader_parameter("number", number % 100); paint.set_shader_parameter("flake", float(livery >= FREE)); _dress(livery, style, number)

## One simple shape throws the shadow of a whole kart: of every kart on Low, and of those more than a few metres away on the other levels. The real parts would all be drawn again for it, up to three times.
static var plain_shadows := false
var airy := false             ## Throws no shadow at all: a ghost. Set it before setup
var _plain := false
var _caster: MeshInstance3D
var _thins: Array[MeshInstance3D] = []      ## What throws the shadows of the parts in THICK
const THICK := {body = 3, axle = 2, steering = 3, fairing = 2, nassau = 3, wheel_front = 2, wheel_rear = 2}      ## Parts with very many corners, and which of their coarser shapes is good enough for a shadow
func _shade(plain: bool) -> void:
	if airy or _plain == plain: return
	_plain = plain
	if _caster == null: _caster = MeshInstance3D.new(); _caster.mesh = _shape(); _caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; kart.add_child(_caster)
	_caster.visible = _plain
	for c in _thins: c.visible = not _plain
	for n: Node in kart.find_children("*", "MeshInstance3D", true, false):
		if n == _caster or n in _thins: continue
		if _plain: n.set_meta("shadow", n.cast_shadow); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif n.has_meta("shadow"): n.cast_shadow = n.get_meta("shadow")

## The third shape of a wheel had lost the bright hub in the middle, and in the fourth the rim lay over it, so it blinked black whenever a kart came closer or fell back.
## So the third gets the hub of the second and does the work of the fourth as well. Those after it are for wheels of a few pixels.
static func _hubbed(name_: String, m: ArrayMesh) -> ArrayMesh:
	var key := "hubbed_" + name_
	if not _made.has(key):
		var all: Array = m.get("_surfaces"); var at := m.surface_get_arrays(0); var points: PackedVector3Array = at[Mesh.ARRAY_VERTEX]; var kinds: PackedColorArray = at[Mesh.ARRAY_COLOR]; var hub := PackedByteArray(); hub.resize(points.size())
		for i in points.size(): var p := points[i]; hub[i] = int(roundi(kinds[i].a * 16.0) == 13 and p.x > 0.0 and p.y * p.y + p.z * p.z < 0.046 * 0.046)
		var lods: Array = all[0].lods; lods[3] = _pick(lods[3], hub, false) + _pick(lods[1], hub, true); all[0].lods = lods.slice(0, 4) + lods.slice(6)      # [how coarse, its corners, ...]
		var out := ArrayMesh.new(); out.set("_surfaces", all); _made[key] = out
	return _made[key]
static func _pick(corners: PackedByteArray, hub: PackedByteArray, want: bool) -> PackedByteArray:
	var out := PackedByteArray()
	for t in range(0, corners.size(), 6): if (hub[corners.decode_u16(t)] + hub[corners.decode_u16(t + 2)] + hub[corners.decode_u16(t + 4)] == 3) == want: out.append_array(corners.slice(t, t + 6))
	return out

## Nobody sees in a shadow what the finest shape of a part has more than the next ones.
func _thick(n: MeshInstance3D, what: String) -> void:
	var c := MeshInstance3D.new(); c.mesh = _thin(what, n.mesh); c.material_override = n.material_override; c.lod_bias = 0.6; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(c); _thins.append(c)

## The same part, starting at one of its coarser shapes. Godot would pick the finest one for the kart you sit in, because the camera is inside it.
static func _thin(name_: String, m: Mesh) -> Mesh:
	var key := "thin_" + name_
	if not _made.has(key):
		var d := RenderingServer.mesh_get_surface(m.get_rid(), 0); var lods: Array = d.get("lods", []); var k: int = mini(THICK[name_], lods.size()) - 1; if k < 0: _made[key] = m; return m
		d.index_data = lods[k].index_data; d.index_count = d.index_data.size() / (2 if d.vertex_count <= 65536 else 4); d.lods = lods.slice(k + 1); d.erase("material")
		var thin := ArrayMesh.new(); RenderingServer.mesh_add_surface(thin.get_rid(), d); _made[key] = thin
	return _made[key]

## A kart and its driver in boxes and a few round things, everywhere a bit inside the real ones, so that they never put a shadow on themselves.
static func _shape() -> Mesh:
	if _made.has("caster"): return _made.caster
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(m: Mesh, at: Transform3D) -> void: st.append_from(m, 0, at)
	var box := func(size: Vector3, at: Vector3, turn := Vector3.ZERO) -> void: var b := BoxMesh.new(); b.size = size; put.call(b, Transform3D(Basis.from_euler(turn), at))
	for i in 4:
		var c := CylinderMesh.new(); c.height = 0.11 if i < 2 else 0.17; c.top_radius = 0.120 if i < 2 else 0.132; c.bottom_radius = c.top_radius; c.radial_segments = 10; c.rings = 0
		put.call(c, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3((0.5 if i < 2 else 0.5925) * (-1 if i % 2 else 1), 0.127 if i < 2 else 0.1395, -0.593 if i < 2 else 0.447)))
	box.call(Vector3(0.60, 0.03, 1.25), Vector3(0, 0.06, -0.12)); box.call(Vector3(0.95, 0.03, 0.03), Vector3(0, 0.14, 0.447)); box.call(Vector3(0.90, 0.05, 0.05), Vector3(0, 0.12, -0.593))
	for d in [-1.0, 1.0]:
		box.call(Vector3(0.14, 0.14, 0.62), Vector3(0.55 * d, 0.14, -0.06)); box.call(Vector3(0.10, 0.11, 0.62), Vector3(0.13 * d, 0.19, -0.32), Vector3(0.12, 0, 0)); box.call(Vector3(0.07, 0.07, 0.46), Vector3(0.22 * d, 0.50, 0.05), Vector3(-0.25, 0.12 * d, 0))
	box.call(Vector3(1.02, 0.12, 0.18), Vector3(0, 0.12, -0.86)); box.call(Vector3(0.22, 0.46, 0.05), Vector3(0, 0.40, -0.66), Vector3(0.75, 0, 0)); box.call(Vector3(1.22, 0.10, 0.06), Vector3(0, 0.17, 0.65)); box.call(Vector3(0.22, 0.26, 0.28), Vector3(0.38, 0.22, 0.20))
	box.call(Vector3(0.36, 0.44, 0.18), Vector3(0, 0.42, 0.26), Vector3(0.25, 0, 0)); var head := SphereMesh.new(); head.radius = 0.115; head.height = 0.25; head.radial_segments = 10; head.rings = 5; put.call(head, Transform3D(Basis(), Vector3(0, 0.79, 0.36)))
	_made.caster = st.commit(); return _made.caster

func _blob() -> void:
	blob = MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(1.9, 2.5); blob.mesh = q; var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0, 0, 0, 0.62)
	if not _made.has("blob"):
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64: for x in 64:
			var p := Vector2(absf(x - 31.5) / 31.5, absf(y - 31.5) / 31.5); var d := (p - Vector2(0.45, 0.52)).max(Vector2.ZERO).length(); im.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - d / 0.46, 0.0, 1.0), 2.0)))
		im.generate_mipmaps(); _made.blob = ImageTexture.create_from_image(im)
	m.albedo_texture = _made.blob; m.render_priority = -1; blob.material_override = m; blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(blob)

## Every part as fine as it was made: the kart you sit in, and the one in the garage.
func fine() -> void: for n: Node in kart.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).lod_bias = 8.0

## A small screen on the steering wheel that works: revs, last lap, speed.
func with_screen() -> void:
	fine()
	# A yellow screen with black digits; the top strip is not seen, its colours go to the six lights over the screen
	var v := SubViewport.new(); v.size = Vector2i(428, 256); v.render_target_update_mode = SubViewport.UPDATE_DISABLED; _dash = v; add_child(v); var ink := Color(0.05, 0.045, 0.02)
	var box := func(at: Rect2, c: Color) -> ColorRect: var r := ColorRect.new(); r.color = c; r.position = at.position; r.size = at.size; v.add_child(r); return r
	var say := func(at: Rect2, size: int, side: int, t: String) -> Label:
		var l := Label.new(); l.add_theme_font_override("font", load("res://fonts/BarlowCondensed-Bold.ttf")); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", ink); l.position = at.position; l.size = at.size; l.horizontal_alignment = side; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.text = t; v.add_child(l); return l
	box.call(Rect2(0, 0, 428, 32), Color.BLACK); box.call(Rect2(0, 32, 428, 224), Color(0.80, 0.70, 0.16))
	for i in 6: lights.append(box.call(Rect2(i * 71.4, 0, 71, 30), Color.BLACK))
	for i in 24: revs.append(box.call(Rect2(12 + i * 17.0, 66 - 22.0 * pow(i / 23.0, 1.6), 13, 14 + 22.0 * pow(i / 23.0, 1.6)), ink))
	for i in 5: say.call(Rect2(4 + i * 98, 80, 30, 18), 17, HORIZONTAL_ALIGNMENT_CENTER, str([0, 4, 8, 12, 16][i]))
	box.call(Rect2(8, 102, 412, 3), ink); box.call(Rect2(8, 206, 412, 3), ink); box.call(Rect2(142, 208, 3, 46), ink); box.call(Rect2(286, 208, 3, 46), ink)
	display = say.call(Rect2(0, 102, 428, 106), 104, HORIZONTAL_ALIGNMENT_CENTER, "")
	say.call(Rect2(14, 210, 40, 44), 18, HORIZONTAL_ALIGNMENT_LEFT, "RPM"); small.append(say.call(Rect2(46, 210, 92, 44), 38, HORIZONTAL_ALIGNMENT_RIGHT, "0")); say.call(Rect2(152, 210, 50, 44), 18, HORIZONTAL_ALIGNMENT_LEFT, "H2O"); small.append(say.call(Rect2(190, 210, 90, 44), 38, HORIZONTAL_ALIGNMENT_RIGHT, "52°")); say.call(Rect2(296, 210, 50, 44), 18, HORIZONTAL_ALIGNMENT_LEFT, "LAP"); small.append(say.call(Rect2(330, 210, 88, 44), 38, HORIZONTAL_ALIGNMENT_RIGHT, "1"))
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = v.get_texture(); m.albedo_color = Color(0.85, 0.85, 0.85); m.cull_mode = BaseMaterial3D.CULL_DISABLED; kart.get_node("steering/screen").material_override = m

var _dash: SubViewport
var _dash_in := 0.0
func set_revs(rpm: float) -> void:
	_dash_in -= get_process_delta_time()
	if _dash_in > 0.0 or _dash == null: return
	_dash_in = 0.05; _dash.render_target_update_mode = SubViewport.UPDATE_ONCE      # Twenty times a second is as quick as the real one
	for i in revs.size(): revs[i].color.a = 1.0 if rpm > i * 16000.0 / 24.0 else 0.10
	for i in lights.size(): lights[i].color = Color(0.02, 0.02, 0.02) if rpm < 11500.0 + i * (550.0 if not _kit else 420.0) else (Color(0.1, 1.0, 0.2) if i < 2 else (Color(1.0, 0.75, 0.05) if i < 4 else Color(1.0, 0.08, 0.05)))
	if not small.is_empty(): small[0].text = str(int(rpm / 100.0) * 100)

## On the kart with gears the gear stands beside the speed, as big, in a box of its own.
var _gear_now := 0
func show_gear(s: KartSim) -> void:
	if not s.gears or display == null or s.gear == _gear_now: return
	if _gear_num == null:
		var v := display.get_parent(); var box := ColorRect.new(); box.color = Color(0.05, 0.045, 0.02); box.position = Vector2(300, 106); box.size = Vector2(120, 99); v.add_child(box)
		_gear_num = display.duplicate(); _gear_num.position = Vector2(300, 102); _gear_num.size = Vector2(120, 106); _gear_num.add_theme_color_override("font_color", Color(0.80, 0.70, 0.16)); v.add_child(_gear_num); display.size.x = 300
	_gear_now = s.gear; _gear_num.text = str(s.gear); _dash_in = 0.0
var _gear_num: Label

## The driver's right hand and the gear lever. A hand can't be at the lever the moment you press the button, so it goes there when a change is near, as a driver's does: at high revs, or while braking.
## Pulled for a gear up, pushed for one down, and the spring brings the lever back to the middle.
const HAND_OUT := 0.30       ## Seconds from the wheel to the lever
const HAND_BACK := 0.36
const STAYS := 0.30          ## and this long it stays there afterwards, because another gear often follows
var reach := 0.0             ## Where the right hand is: 0 on the wheel, 1 on the lever
var lever := 0.0             ## Where the lever is: 1 pulled, -1 pushed
var _clicked := false
var clicks := 0              ## How often the lever has reached its end. The click you hear goes with it
var _kit := {}
var _had := 0
var _todo := 0               ## Gears that the hand still has to change
var _stroke := 0.0           ## Seconds since the hand began to pull, 0 when it does not
var _stay := 0.0
var _going := 0.0            ## How fast the hand is on its way, 1 is all of it in a second
var _rpm := 0.0
var _rise := 0.0
var _hold := 0.0             ## How far the clutch is pulled
func _gears(s: KartSim, delta: float) -> void:
	if not s.gears:
		if _kit: for n: Node3D in _kit.values(): n.queue_free()
		_kit = {}; reach = 0.0; return
	if _had == 0: _had = s.gear; _rpm = s.rpm
	if s.gear != _had: _todo = clampi(s.gear - _had, -3, 3) if signi(s.gear - _had) != signi(_todo) else clampi(_todo + s.gear - _had, -3, 3); _had = s.gear; _rpm = s.rpm
	if delta > 0.0: _rise = lerpf(_rise, clampf((s.rpm - _rpm) / delta, -30000.0, 30000.0), minf(delta * 18.0, 1.0)); _rpm = s.rpm
	var moving := s.speed() > 4.0; var soon := false
	if moving and s.held:      # The pits roll it, and change the gears at their own speeds
		var ahead := HAND_OUT + 0.08 if reach < 1.0 else 0.85; var lower := s.in_gear(s.gear - 1) if s.gear > 1 else 0.0
		if s.throttle > 0.3 and s.gear < 6: soon = s.rpm + clampf(_rise, 0.0, 6000.0) * ahead > KartSim.ROLL_UP
		elif s.gear > 1 and _rise < 0.0: soon = s.speed() / KartSim.RADIUS_R * lower * 9.5493 + maxf(_rise, -6000.0) * lower / s.in_gear(s.gear) * ahead < KartSim.ROLL_DOWN
	elif moving and s.shifting <= 0.0:
		if s.throttle > 0.3 and s.gear < 6: soon = s.rpm > 10500.0 and s.rpm + clampf(_rise, 0.0, 6000.0) * (HAND_OUT + 0.08 if reach < 1.0 else 0.85) > KartSim.UP_AT and (not s.by_itself or s.worth())
		elif s.brake > 0.2 and s.gear > 1: soon = s.too_high()
		if not soon and s.gear > 2 and _rise < 0.0: soon = s.speed() / KartSim.RADIUS_R * s.in_gear(s.gear) * 9.5493 + maxf(_rise, -5000.0) * (HAND_OUT + 0.08) < 8300.0
	# Once the hand leaves the wheel it goes all the way, and once it goes back it only turns round for a gear that has really changed
	var out := _todo != 0 or _stroke > 0.0 or (soon and (_going >= 0.0 or reach == 0.0)); _stay = STAYS if out or (_going > 0.0 and reach < 1.0) else _stay - delta; out = _stay > 0.0 and moving
	var pace := (1.0 / HAND_OUT if _todo == 0 else 1.5 / HAND_OUT) if out else -1.0 / HAND_BACK; _going = move_toward(_going, pace, delta * 60.0); reach = clampf(reach + _going * delta, 0.0, 1.0); if reach == (1.0 if _going > 0.0 else 0.0): _going = 0.0
	if not moving: _todo = 0
	if _todo != 0 and _stroke == 0.0 and reach > 0.92: _stroke = 0.0001
	if _stroke > 0.0:      # In 45 ms to the end, held for a moment, and back
		_stroke += delta * (1.0 if absi(_todo) < 2 else 1.5); var way := signf(_todo); if _stroke > 0.040 and not _clicked: _clicked = true; clicks += 1
		lever = way * (smoothstep(0.0, 0.045, _stroke) - smoothstep(0.075, 0.17, _stroke))
		if _stroke > 0.17 or (absi(_todo) > 1 and _stroke > 0.13): _stroke = 0.0; lever = 0.0; _clicked = false; _todo -= int(way)
	elif lever != 0.0: lever = move_toward(lever, 0.0, delta * 12.0)
	_hold = move_toward(_hold, 1.0 if s.held and s.speed() < 2.0 and s.rpm > 1000.0 else 0.0, delta * 5.0)

## The parts only this kart has, and where they are now.
func _show_kit(distance: float) -> void:
	if _kit.is_empty():
		for q: String in ["fixed", "lever", "rod", "arm"]: _kit[q] = GearKit.node(q, q == "lever"); kart.add_child(_kit[q])
		for q: String in ["clamp", "clutch"]: _kit[q] = GearKit.node(q); kart.get_node("steering").add_child(_kit[q]); _kit[q].position = -COLUMN * 0.072
		for i in 2:
			var stub: Node3D = kart.get_node("stub_l" if i == 0 else "stub_r"); var turn_ := Basis(Vector3.UP, PI) if i == 0 else Basis()
			_kit["disc%d" % i] = GearKit.node("disc"); _kit["caliper%d" % i] = GearKit.node("caliper"); _kit["hose%d" % i] = GearKit.node("hose")
			for q: String in ["disc", "caliper", "hose"]: var n: Node3D = _kit[q + str(i)]; stub.add_child(n); n.position.x = DISC * (-1.0 if i == 0 else 1.0)
			_kit["caliper%d" % i].basis = Basis() if i == 1 else Basis.from_scale(Vector3(-1, 1, 1)); _kit["hose%d" % i].basis = _kit["caliper%d" % i].basis; _kit["disc%d" % i].basis = turn_
	var near := detail == WHOLE; for q: String in ["fixed", "rod", "arm", "clamp", "clutch"]: (_kit[q] as Node3D).visible = near
	(_kit.lever as Node3D).visible = near or distance < 18.0
	var swing := Basis(GearKit.AXIS.normalized(), -lever * GearKit.STROKE); (_kit.lever as Node3D).transform = Transform3D(swing, GearKit.PIVOT)
	if not near: return
	var foot := GearKit.PIVOT + swing * (GearKit.FOOT - GearKit.PIVOT); var arm := GearKit.ARM - GearKit.SHAFT; var a := asin(clampf((foot.z - GearKit.FOOT.z) / arm.length(), -0.9, 0.9)); var turn := Basis(Vector3.RIGHT, a)
	(_kit.arm as Node3D).transform = Transform3D(turn, GearKit.SHAFT); var end := GearKit.SHAFT + turn * arm; var way := (end - foot).normalized(); var x := Vector3.UP.cross(way).normalized(); (_kit.rod as Node3D).transform = Transform3D(Basis(x, way.cross(x), way), foot)
	(_kit.clutch as Node3D).transform = Transform3D(Basis(COLUMN.cross(Vector3.RIGHT), 0.30 * _hold), -COLUMN * 0.072)
	for i in 2: (_kit["disc%d" % i] as Node3D).basis = Basis(Vector3.RIGHT, -turned) * (Basis(Vector3.UP, PI) if i == 0 else Basis())
const DISC := 0.030      ## From the kingpin out to the front disc

## What you see of the steering has weight: hands, wheel and front wheels follow the steering as a mass on a damper, so its hundred small corrections a second do not show.
var steered := 0.0
var _steer_v := 0.0
func settle(to: float, delta: float) -> void:
	var left := minf(delta, 0.1)
	while left > 0.0: var h := minf(left, 1.0 / 120.0); left -= h; _steer_v += ((to - steered) * HANDS * HANDS - 2.0 * HANDS * _steer_v) * h; _steer_v = clampf(_steer_v, -1.7, 1.7); steered += _steer_v * h

## The big number on the wheel, ten times a second, however many pictures a second there are.
var _shown := 0.0
var _show_in := 0.0
func show_speed(kmh: float, lap: int, delta: float) -> void:
	_shown = lerpf(_shown, kmh, 1.0 - exp(-delta * 14.0)) if absf(kmh - _shown) < 25.0 else kmh; _show_in -= delta
	if _show_in > 0.0 or display == null: return
	_show_in = 0.1
	if absf(_shown - float(display.text)) > 0.75 or display.text == "" or _shown < 1.0: display.text = str(roundi(_shown))
	if small.size() > 2: small[2].text = str(lap)

## How far gone a tyre looks, 0 to 1. It starts to show before the warning.
static func near_burst(strain: float) -> float: return clampf((strain - 0.25) / 0.75, 0.0, 1.0)
var _swell := PackedFloat32Array([0, 0, 0, 0])
var _wore := PackedFloat32Array([0, 0, 0, 0])
var _state := [0, 0, 0, 0]      ## 0 whole, 1 coming apart, 2 burst

## As much of the kart as you can see from this far. A tyre in rags stays visible for longer.
func _choose(s: KartSim, distance: float) -> void:
	var d := distance * (0.94 if detail != WHOLE else 1.0) if detail != STILL else distance * 1.04; var rags := s.puncture[0] + s.puncture[1] + s.puncture[2] + s.puncture[3] > 0.0
	var to := WHOLE if d < NEAR else (LIGHT if d < (TURNS if not rags else 70.0) else STILL)
	if to == detail: return
	detail = to
	for n in _parts: n.visible = to == WHOLE
	_joined.visible = to != WHOLE; _rolling.visible = to == STILL; (kart.get_node("steering") as Node3D).visible = to != STILL
	for w in wheels: w.visible = to != STILL

func update(s: KartSim, delta: float, distance := 0.0) -> void:
	if _joined: _choose(s, distance)
	if _plain != (plain_shadows or detail != WHOLE): _shade(plain_shadows or detail != WHOLE)
	settle(s.angle, delta); _flap(s, delta, distance); _lean(s, delta)
	transform = Transform3D(s.basis, s.pos)
	if s.gears or _kit: _gears(s, delta)
	if _kit and detail == STILL: _kit.lever.visible = false
	if detail == STILL:
		turned = fmod(turned + s.wheel_l * delta, TAU); axle_turned = fmod(axle_turned + s.axle * delta, TAU); _far = true; _damage(s); return
	var jack := 0.128 * sin(deg_to_rad(s.caster)) * sin(steered)
	turned = fmod(turned + s.wheel_l * delta, TAU); axle_turned = fmod(axle_turned + s.axle * delta, TAU); _rattle += delta * 60.0
	for i in 4:
		var front := i < 2; var side := -1.0 if i % 2 == 0 else 1.0; var half := (s.width_f if front else s.width_r) * 0.5; var p: Vector3 = spots[i]; p.x = side * (half + pulled[i])
		if front: p.y += (s.twist * half - jack) * -side
		var b := Basis(Vector3.UP, steered if front else 0.0)
		if front and s.steering > 0.2 and side == s.steering_side: b = b * Basis(Vector3.UP, s.steering * 0.25) * Basis(Vector3.BACK, s.steering * 0.18 * side)
		if not front and s.bent_axle > 0.05: b = b * Basis(Vector3.BACK, 0.05 * s.bent_axle * sin(axle_turned))
		wheels[i].transform = Transform3D(b * Basis(Vector3.RIGHT, -(turned if front else axle_turned)) * (Basis(Vector3.UP, PI) if side < 0.0 else Basis()), p)
		var gone := s.puncture[i] > 0.5; var swell := 0.0 if gone else near_burst(s.strain[i]); var was := _swell[i]
		if s.wear[i] < _wore[i] or was - swell > 0.15 or gone: _torn[i] = 0.0      # A new tyre
		_wore[i] = s.wear[i]; _torn[i] = maxf(_torn[i], swell); var hurt := maxf(swell, _torn[i] * 0.6); var now := 2 if gone else (1 if hurt > 0.0 else 0)
		if absf(was - swell) > 0.004 or (swell == 0.0) != (was == 0.0) or now != _state[i]: _swell[i] = swell; tyre_paint[i].set_shader_parameter("swell", swell); tyre_paint[i].set_shader_parameter("hurt", hurt)
		if now != _state[i]: _state[i] = now; tyre_paint[i].set_shader_parameter("burst", s.puncture[i]); rags[i].mesh = Rags.tyre(front, s.wets, side < 0.0) if gone else Rags.tongues(front, s.wets, side < 0.0); rags[i].visible = now > 0
		if detail == WHOLE or now > 0:     # The tyre is flat where it stands, and its foot stays behind when the kart goes sideways
			var down: Vector3 = wheels[i].basis.inverse() * Vector3.DOWN; var m := tyre_paint[i]; m.set_shader_parameter("down", Vector2(down.y, down.z)); m.set_shader_parameter("squash", s.squash[i]); m.set_shader_parameter("push", clampf(s.g_force.x * s.load[i] / SIDEWALL, -0.02, 0.02) * -side * -1.0)
	if detail == WHOLE: kart.get_node("axle").basis = Basis(Vector3.RIGHT, -axle_turned)
	if detail == LIGHT and _turn & 1: _damage(s); _late += delta; _turn += 1; return
	# Flat on the road however far the kart leans
	var road := s.track.normal(s.pos.x, s.pos.z); var nose := s.basis.z.slide(road).normalized(); var under := Transform3D(Basis(road.cross(nose), road, nose), Vector3(s.pos.x, s.track.land(s.pos.x, s.pos.z) + 0.022, s.pos.z) + nose * 0.05); blob.transform = Transform3D(s.basis, s.pos).affine_inverse() * under; blob.visible = s.pos.y - s.track.land(s.pos.x, s.pos.z) < 0.5
	if detail == LIGHT:      # The driver moves on every second picture, and nobody sees the frame twist
		_damage(s); _late += delta; _turn += 1
		_driver(s, _late); _late = 0.0; if _kit: _show_kit(distance)
		return
	var fair: Node3D = kart.get_node("fairing"); fair.transform = _bend(s, -0.8) * Transform3D(Basis(), Vector3(0, 0.1, -0.8))
	paint.set_shader_parameter("twist", s.twist); paint.set_shader_parameter("run", fposmod(axle_turned / TAU * 39.0, 1.0)); _damage(s)
	if distance > 60.0: _far = true; return
	_far = false; _close_by = distance < FINGERS; _driver(s, delta); if s.gears: _show_kit(distance)

## Bodywork that is bent, hangs loose or is gone. Each part swings on what still holds it: the air gets under it, bumps and corners throw it about, and it knocks on the road. The shader moves it, on the whole kart and on the light one.
const PIECES := ["piece_pod_l", "piece_pod_r", "piece_tail"]
const HOLDS := [Vector3(-0.46, 0.13, -0.30), Vector3(0.46, 0.13, -0.30), Vector3(0.30, 0.17, 0.62), Vector3(0.24, 0.15, -0.68), Vector3(0, 0.20, -0.62)]      ## What still holds them: left pod, right pod, rear bumper, front bumper (those two on the side that is not loose), the panel with the number
const ROAD := [0.055, 0.055, 0.075, 0.038, 0.0]      ## How far the loose end can sink before it lies on the road, rad
const TOP := [0.18, 0.18, 0.28, 0.36, 0.0]
var _swing: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _lift := [0.0, 0.0, 0.0, 0.0, 0.0]        ## Of the loose end, rad
var _lift_v := [0.0, 0.0, 0.0, 0.0, 0.0]
var _back := [0.0, 0.0, 0.0, 0.0, 0.0]        ## How far the road has dragged it round
var _back_v := [0.0, 0.0, 0.0, 0.0, 0.0]
var side_ := [-1.0, 1.0, 1.0, 1.0, 1.0]       ## Which end is loose
var _hangs := false
var _gust := 0.0
## On a bare rim the kart hangs to that corner a bit further than the physics lets it.
const DIP := 0.0085
var _dip := Vector2.ZERO
## A hit moves the kart, and what's loose stays behind for a moment: the driver's back and head, and the kart itself tips on its tyres. Sideways and backwards, rad, on a spring.
const KNOCK := 2.0
const TIPS := 0.18         ## How much of it the kart does
var _knock := Vector2.ZERO
var _knock_v := Vector2.ZERO
## `push` is how the hit changed its speed, as the kart sees it, m/s.
func knock(push: Vector3) -> void: _knock_v = (_knock_v + Vector2(push.x, -push.z) * KNOCK).limit_length(12.0)
func _lean(s: KartSim, delta: float) -> void:
	var to := Vector2(s.puncture[0] + s.puncture[2] - s.puncture[1] - s.puncture[3], s.puncture[0] + s.puncture[1] - s.puncture[2] - s.puncture[3]) * DIP
	var still := _knock == Vector2.ZERO and _knock_v == Vector2.ZERO
	if to == _dip and still: return
	if not still:
		for i in 2: var h := minf(delta, 0.05) * 0.5; _knock_v -= (_knock * 256.0 + _knock_v * 14.0) * h; _knock += _knock_v * h
		if _knock.length() < 0.001 and _knock_v.length() < 0.02: _knock = Vector2.ZERO; _knock_v = Vector2.ZERO
	_dip = _dip.lerp(to, minf(delta * 14.0, 1.0)); if _dip.distance_to(to) < 0.0002: _dip = to
	var tip := _knock * TIPS; kart.basis = Basis.from_euler(Vector3(tip.y - _dip.y / 0.52, 0, tip.x + _dip.x / 0.55)); kart.position.y = absf(tip.y) * 0.5 + absf(tip.x) * 0.6 - KartSim.height()      # It tips over the wheels that stay down

func _flap(s: KartSim, delta: float, distance: float) -> void:
	var worst := maxf(maxf(s.bumper, s.tail), maxf(s.pod_l, s.pod_r))
	if worst < 0.12 and not _hangs: return
	_hangs = worst >= 0.12; var turn := PackedVector4Array(); var move := PackedVector4Array(); turn.resize(5); move.resize(5); var v := s.vel.length(); _gust += delta * (20.0 + v * 3.0)
	var much := [s.pod_l, s.pod_r, s.tail, s.bumper, s.bumper]
	if _hangs: for i in 5:
		var x: float = much[i]; var bent := clampf(x / KartSim.LOOSE, 0.0, 1.0); var free := clampf((x - KartSim.LOOSE) / (KartSim.OFF - KartSim.LOOSE), 0.0, 1.0)
		if x < 0.12: _swing[i] = Vector3.ZERO; _lift[i] = 0.0; _back[i] = 0.0; continue
		if x <= KartSim.LOOSE and i > 1: side_[i] = s.steering_side
		var side: float = side_[i]; var shiver := (minf(v / 14.0, 1.2) + minf(s.shake, 1.0)) * Vector3(sin(_gust * 1.9 + i), sin(_gust * 1.37 + i * 2.0), sin(_gust * 2.23 + i * 3.0))
		if i == 4:      # Held by a bracket on the column as well: it only leans and rattles
			var slack := 0.0 if x <= KartSim.LOOSE else (0.55 + 0.45 * free); var h := minf(delta, 0.05)      # A bolt has gone: it leans over to one side and sways on the other
			_back_v[i] += ((0.10 * slack - _back[i]) * 420.0 - _back_v[i] * 7.0 + slack * (randfn(0, 1.0) * (18.0 + 55.0 * minf(v / 20.0, 1.2) + 60.0 * minf(s.shake, 1.0)) + s.g_force.x * side * 6.0)) * h; _back[i] = clampf(_back[i] + _back_v[i] * h, -0.06, 0.24)
			_swing[i] = Vector3(0.012 * bent - 0.045 * slack, 0.015 * side * bent, side * (0.02 * bent + _back[i])) + shiver * (0.0015 * bent + 0.006 * slack)
		elif x <= KartSim.LOOSE or distance > 60.0: _lift[i] = -ROAD[i] * bent * 0.7; _back[i] = 0.035 * bent; _lift_v[i] = 0.0; _back_v[i] = 0.0; _swing[i] = _pose(i, side, 0.0) + shiver * 0.0012 * bent
		else:
			_hop(i, s, v, free, delta); _swing[i] = _pose(i, side, free) + shiver * (0.004 + 0.004 * free)
		var b := Basis.from_euler(_swing[i]); var q := b.get_rotation_quaternion(); var o := _held_at(i); var m := o - b * o
		turn[i] = Vector4(q.x, q.y, q.z, q.w); move[i] = Vector4(m.x, m.y, m.z, 1.0 if i < 4 and x >= KartSim.OFF else 0.0)
	paint.set_shader_parameter("loose_turn", turn); paint.set_shader_parameter("loose_move", move)

func drags(i: int) -> bool: return _lift[i] < 0.01 - ROAD[i]
func _held_at(i: int) -> Vector3: var o: Vector3 = HOLDS[i]; return Vector3(-o.x * side_[i], o.y, o.z) if i == 2 or i == 3 else o
func _pose(i: int, side: float, free: float) -> Vector3: return Vector3(-_lift[i], side * _back[i], 0) if i < 2 else Vector3((-0.045 if i == 3 else 0.03) * free, -side * _back[i], side * _lift[i])

## The loose end is a weight: it lies on the road and drags, every bump and the tyre behind it throw it up, and it falls back and knocks. The faster, the more the air carries it.
func _hop(i: int, s: KartSim, v: float, free: float, delta: float) -> void:
	var left := minf(delta, 0.05); var fast := minf(v / 22.0, 1.3); var low: float = -ROAD[i]; var top: float = TOP[i]
	while left > 0.0:
		var h := minf(left, 1.0 / 120.0); left -= h; var down: bool = _lift[i] <= low + 0.002
		_lift_v[i] -= 19.0 * (1.0 - 0.55 * minf(fast * fast, 1.0) * float(i > 1)) * h; _lift_v[i] *= 1.0 - 0.8 * h
		if v > 2.0 and randf() < h * (2.0 + 9.0 * fast + 14.0 * s.kerb + 6.0 * minf(s.shake, 1.0)) * (1.0 if down else 0.15):
			_lift_v[i] += randf_range(0.7, 1.7 + 2.8 * fast * free) * (1.0 + 0.6 * s.kerb) * (0.7 if i < 2 else 1.0); _back_v[i] -= randf_range(0.0, 1.6) * fast
		_lift[i] += _lift_v[i] * h
		if _lift[i] < low: _lift[i] = low; _lift_v[i] = -_lift_v[i] * 0.30 if _lift_v[i] < -0.4 else 0.0
		elif _lift[i] > top: _lift[i] = top; _lift_v[i] *= -0.2
		var most: float = [0.13, 0.13, 0.20, 0.16][i] * (0.45 + 0.55 * free); _back_v[i] += ((most * (0.4 + 0.6 * minf(fast * 1.5, 1.0)) - _back[i]) * 170.0 - _back_v[i] * 9.0) * h; _back[i] += _back_v[i] * h
		if _back[i] > most + 0.03: _back[i] = most + 0.03; _back_v[i] *= -0.35
		elif _back[i] < -0.05: _back[i] = -0.05; _back_v[i] *= -0.2

## A part by itself, as it was in the moment when it came off: its shape, its paint, and where it is on the kart.
func piece(i: int) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = _made[(PIECES + ["piece_nose"])[i]]; var m: ShaderMaterial = paint.duplicate(); m.set_shader_parameter("loose_turn", PackedVector4Array([Vector4(), Vector4(), Vector4(), Vector4(), Vector4()])); m.set_shader_parameter("loose_move", PackedVector4Array([Vector4(), Vector4(), Vector4(), Vector4(), Vector4()])); n.material_override = m
	var b := Basis.from_euler(_swing[i]); var o := _held_at(i); n.transform = global_transform * Transform3D(Basis(), kart.position) * Transform3D(b, o - b * o) * Transform3D(Basis(), Vector3(0, 0.1, -0.8) if i == 3 else Vector3.ZERO); return n

## The strip of tread that a burst tyre throws off, where it leaves the wheel.
func tread(i: int, wet: bool) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = Rags.strip(i < 2, wet); var m: ShaderMaterial = tyre_paint[i].duplicate(); m.set_shader_parameter("burst", 1.0); m.set_shader_parameter("spin", 0.0); m.set_shader_parameter("down", Vector2.ZERO); n.material_override = m
	n.transform = global_transform * Transform3D(Basis(Vector3.RIGHT, 0.5), wheels[i].position + Vector3(0, 0.10, 0.05)); return n

func _damage(s: KartSim) -> void:
	var dents := 0.0
	for d in s.dents: dents += d.z
	if dents != _dents:      # Bodywork gives where it was struck
		_dents = dents; var all := PackedVector4Array(s.dents); all.resize(6); paint.set_shader_parameter("dents", all)
	var hurt := Vector3(s.bumper, s.frame, s.steering)
	if hurt != _said: _said = hurt; paint.set_shader_parameter("scuff", clampf(s.bumper * 0.6 + s.frame * 0.6 + s.steering * 0.3, 0.0, 1.0))

func _driver(s: KartSim, delta: float) -> void:
	var angle := steered * LOCK + s.kick * 0.000015; var turn := Basis(COLUMN, angle); _linkage(s, angle, delta); (kart.get_node("steering") as Node3D).basis = turn
	# Hips and legs are held by the seat. Only the back leans a little, and the arms do the steering
	lean = lean.lerp(Vector2(clampf(-s.g_force.x, -2.2, 2.2) * 0.055, clampf(-s.g_force.z, -1.2, 1.2) * -0.045), minf(delta * 6.0, 1.0)); look = lerpf(look, steered * 1.1, minf(delta * 5.0, 1.0))
	var o := _rest[_chest].origin; var jolt := minf(s.shake, 1.0) * 0.0022 * sin(_rattle * 1.7); var b := Transform3D(Basis(Vector3.BACK, lean.x * 0.6 + _knock.x * 0.7) * Basis(Vector3.RIGHT, lean.y * 0.7 + _knock.y * 0.8 + jolt), Vector3.ZERO); b.origin = o - b.basis * o
	rig.set_bone_global_pose(_chest, b * _rest[_chest])
	var h := b * _rest[1]; h.basis = Basis(Vector3.UP, look) * Basis(Vector3.BACK, _knock.x * 0.6 - lean.x * 0.7) * Basis(Vector3.RIGHT, _knock.y * 0.7 - lean.y * 1.2 + jolt) * h.basis; rig.set_bone_global_pose(1, h)
	var helmet: MeshInstance3D = kart.get_node("helmet"); helmet.transform = h * _rest[1].affine_inverse() * Transform3D(Basis.IDENTITY, _rest[1].origin); helmet.visible = not (bare_head and _plain); if not _plain: helmet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if bare_head else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_feel(s, angle, delta); for a in 2: _arm(a, b, turn)

## One arm. The hand stays where it holds the rim, and the arm follows it: the elbow hangs down and out, the shoulder gives when
## the hand is far off, the closed hand rolls round the rim to spare the wrist, and the forearm takes the turn of the hand along its length.
func _arm(a: int, b: Transform3D, turn: Basis) -> void:
	var u := _bone[a * 5]; var f := _bone[a * 5 + 1]; var w := _bone[a * 5 + 2]; var side := -1.0 if a == 0 else 1.0; var s0 := _rest[u].origin; var e0 := _rest[f].origin; var h0 := _rest[w].origin
	var l1 := s0.distance_to(e0); var l2 := e0.distance_to(h0); var sh := b * s0
	var mid: Transform3D = _mid[a]; var along := (turn * mid.basis.x).normalized(); var on := Transform3D()
	var at_lever := reach if a == 1 else 0.0; var hold_way := Basis(); var hold_at := Vector3.ZERO; var palm := Vector3.ZERO
	if at_lever > 0.0:      # How the hand holds the lever: the same fist, round the grip instead of the rim, with the wrist towards the elbow
		var swing := Basis(GearKit.AXIS.normalized(), -lever * GearKit.STROKE); var d := swing * GearKit.GRIP_WAY.normalized(); var n := Vector3(0.10, 0.02, 1.0); n = (n - d * n.dot(d)).normalized()
		hold_way = Basis(d, n, d.cross(n)) * _fist.basis.inverse(); hold_at = GearKit.PIVOT + swing * (GearKit.GRIP - GearKit.PIVOT) + d * HOLD.x + n * HOLD.y + d.cross(n) * HOLD.z + hold_way * (h0 - _fist.origin); palm = d.cross(n)
	var roll := 0.0; var hand := Vector3.ZERO; var e := Vector3.ZERO; var hb := turn; var pole := Vector3.ZERO
	for k in 4:
		on = _on_rim(a, roll); hb = turn * on.basis; hand = WHEEL + turn * (on * h0 - WHEEL)
		if at_lever > 0.0:      # From the rim to the lever: off the rim, over the top of the lever with the palm down, and onto the grip from above
			var u_ := smoothstep(0.0, 1.0, at_lever); hb = Basis(hb.get_rotation_quaternion().slerp(hold_way.get_rotation_quaternion(), smoothstep(0.05, 0.60, at_lever))); hb = Basis(Vector3.BACK, ROLL * (smoothstep(0.05, 0.40, at_lever) - smoothstep(0.55, 0.95, at_lever))) * hb; hand = hand.bezier_interpolate(hand.lerp(h0, 0.7) + OFF_RIM, hold_at + GearKit.GRIP_WAY.normalized() * TO_GRIP.x + Vector3(TO_GRIP.y, 0, TO_GRIP.z), hold_at, u_)
		var to := hand - sh; var far := to.length(); if k == 0: sh += to / far * clampf((far - (l1 + l2) * 0.93) * 0.8, 0.0, 0.07); to = hand - sh; far = to.length()
		var d := clampf(far, absf(l1 - l2) + 0.02, l1 + l2 - 0.004); var dir := to / far; var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d); var y := sqrt(maxf(l1 * l1 - x * x, 0.0))
		pole = Vector3(side * 0.62, -0.80, 0.10); pole = (pole - dir * pole.dot(dir)).normalized(); e = sh + dir * x + pole * y
		# How far the forearm has bent away from the hand, seen along the rim: the hand rolls round the rim by most of that
		var was := turn * (h0 - e0); var now := hand - e; was -= along * was.dot(along); now -= along * now.dot(along)
		roll = lerpf(roll, 0.6 * tanh((was.signed_angle_to(now, along) * 0.75 + _press) / 0.6), 0.7)
	var n0 := (e0 - s0).cross(h0 - e0); var n1 := (e - sh).cross(hand - e)
	rig.set_bone_global_pose(u, Transform3D(_frame(e - sh, n1) * _frame(e0 - s0, n0).inverse() * _rest[u].basis, sh))
	var fore := _frame(hand - e, n1) * _frame(h0 - e0, n0).inverse(); var axis := (h0 - e0).normalized(); var rel := (fore.inverse() * hb).orthonormalized().get_rotation_quaternion()
	var twist := 2.0 * atan2(Vector3(rel.x, rel.y, rel.z).dot(axis), rel.w); twist = wrapf(twist, -PI, PI)
	rig.set_bone_global_pose(f, Transform3D(fore * _rest[f].basis, e))
	for i in 2:
		var t := _bone[a * 5 + 3 + i]; var part := Basis(axis, twist * (0.38 + 0.38 * i)); rig.set_bone_global_pose(t, Transform3D(fore * part * _rest[t].basis, e + fore * (_rest[t].origin - e0)))
	rig.set_bone_global_pose(w, Transform3D(hb * _rest[w].basis, hand))
	_fingers(a, at_lever, on, roll)

# --- how the hands hold the steering wheel

## On film of real karts the hands are never frozen to the wheel. They lag behind it: the palm turns on the rim and slides along it a little. The thumb lies across the rim with its tip hooked inside. It hooks deeper on the hand
## that goes over the top, and lies flatter along the rim on the hand that goes down. The fingers stay where they hold the rim while the palm moves, close when the kart shakes and get loose on a straight.
const FINGERS := 4.0         ## Metres from the camera within which the fingers move
const LAG := 0.17            ## How far the palm turns on the rim at full lock, rad
const SLIDE := 0.050         ## and how far it slides along it, rad round the steering wheel: eight millimetres
const THUMBS := [[Vector3(76, 45, 55), Vector3(97, 28.5, 82), Vector3(124, 26.5, 101)], [Vector3(80, 44, 54), Vector3(108, 28, 77), Vector3(150, 26.5, 90)], [Vector3(83, 43, 53), Vector3(117, 27, 73), Vector3(166, 25.5, 85)]]      ## The two joints and the tip of the thumb on the hand that is low, in the middle, and over the top: degrees round the rim, mm from its middle, mm along it
var _close_by := true
var _mid: Array[Transform3D] = []      ## The middle of each fist on the rim: x along the rim, y up the column
var _ends: Array = []                  ## Of each hand, five fingers with three joints and a tip
var _wraps: Array = []                 ## and where they are round the rim: radians round it, metres from its middle, radians round the steering wheel
var _lag := 0.0
var _slide := 0.0
var _press := 0.0            ## The palms roll over the rim while the driver is pushed forward
var _clench := 0.0           ## 0 is loose, 1 is tight
var _thumb := [0.0, 0.0]     ## -1 to 1, through THUMBS
var _was := 0.0
var _idle := 0.0
func _feel(s: KartSim, angle: float, delta: float) -> void:
	if delta <= 0.0: return
	var rate := clampf((angle - _was) / delta, -8.0, 8.0); _was = angle; _idle += delta
	_lag = lerpf(_lag, LAG * tanh(angle * 1.1) + 0.012 * rate, 1.0 - exp(-delta * 9.0)); _slide = lerpf(_slide, SLIDE * tanh(angle * 0.9), 1.0 - exp(-delta * 2.6))      # It turns at once, and slides only when the wheel stays there
	_press = lerpf(_press, clampf(s.g_force.z, -1.2, 1.2) * 0.07, 1.0 - exp(-delta * 7.0))
	var work := clampf(absf(angle) * 0.5 + absf(rate) * 0.12 + absf(s.g_force.x) * 0.16 + minf(s.shake, 1.0) * 0.5, 0.0, 1.0); _clench = lerpf(_clench, work, 1.0 - exp(-delta * (14.0 if work > _clench else 1.6)))
	for a in 2:
		var side := -1.0 if a == 0 else 1.0; var rest := (1.0 - _clench) * (0.16 * sin(_idle * 0.83 + a * 2.1) + 0.10 * sin(_idle * 1.9 + a * 4.0) - 0.12)
		_thumb[a] = lerpf(_thumb[a], clampf(tanh(angle * side * 1.7) + 0.05 * rate * side + rest, -1.0, 1.0), 1.0 - exp(-delta * 11.0))

## Where a hand is that has turned and slid on the rim, for a steering wheel that stands straight.
func _on_rim(a: int, roll: float) -> Transform3D:
	var m: Transform3D = _mid[a]; var b := Basis(COLUMN, -_lag) * Basis(m.basis.x, roll); var back := Basis(COLUMN, -_slide); var t := Transform3D(back * b, Vector3.ZERO); t.origin = WHEEL + back * (m.origin - b * m.origin - WHEEL); return t

func _round_rim(a: int, q: Vector3) -> Vector3:
	var out := ((_rest[_bone[a * 5 + 2]].origin - WHEEL) - COLUMN * COLUMN.dot(_rest[_bone[a * 5 + 2]].origin - WHEEL)).normalized(); return WHEEL + out.rotated(COLUMN, q.z) * (RIM + q.y * cos(q.x)) + COLUMN * q.y * sin(q.x)

## The turns of all fifteen joints that keep the fingers on the rim under a hand that has moved on it.
func _wrap_rim(a: int, on: Transform3D, roll: float) -> Array:
	var back := on.affine_inverse(); var side := -1.0 if a == 0 else 1.0; var all := []; var t: float = _thumb[a]; var from: Array = THUMBS[1]; var to: Array = THUMBS[2 if t > 0.0 else 0]; var spots_ := []
	for j in 3: var q: Vector3 = (from[j] as Vector3).lerp(to[j], absf(t)); spots_.append(back * _round_rim(a, Vector3(deg_to_rad(q.x) - roll * 0.5, (q.y + 1.5 * (1.0 - _clench)) * 0.001, q.z * 0.001 / RIM * side - _slide)))
	all.append_array(_aim(a * 5, _ends[a][0], spots_, false))
	for f in range(1, 5):
		var loose := (1.0 - _clench) * (1.0 if f == 1 else 0.45); spots_ = []
		for j in range(1, 4): var q: Vector3 = _wraps[a][f][j]; spots_.append(back * _round_rim(a, Vector3(q.x - roll * 0.6 + loose * 0.05 * j, maxf(q.y, 0.0245) + loose * 0.0011 * j, q.z - _slide)))
		all.append_array(_aim(a * 5 + f, _ends[a][f], spots_, false))
	return all

# --- the right hand and the gear lever

## Three bones in each finger, thumb first. As they are modelled they go round the rim of the steering wheel. Two other shapes are worked out from that once: open, on the way, and closed round the grip of the lever, with the thumb over it.
const HOLD := Vector3(-0.006, 0.0, 0.0)            ## Metres that the fist sits off the middle of the grip: along it, to the driver, to the palm
const OFF_RIM := Vector3(-0.037, 0.007, 0.011)      ## How the hand leaves the rim. These four are tried out in test/grip.gd, so that no finger goes through the lever at any place of the wheel
const TO_GRIP := Vector3(0.259, 0.061, -0.018)      ## and from where it comes down on the grip: metres along the grip, to the right, to the driver
const ROLL := 0.9       ## On the way the back of the hand is up, as when you reach for any gear stick
const LOOSE := 0.30     ## and the fingers are only loose. Straight ones look as if they fly about
var _fist := Transform3D()
static var _shapes: Array = []       ## [open, grip, left on the rim, right on the rim]: fifteen turns each
var _finger: Array[int] = []
var _shut := [-1.0, -1.0]
func _learn_hands() -> void:
	for a in 2:
		for f in 5: for j in 3: _finger.append(rig.find_bone("finger%d%d_%s" % [f + 1, j + 1, "LR"[a]]))
		var h := _rest[_bone[a * 5 + 2]].origin - WHEEL; var out_ := (h - COLUMN * COLUMN.dot(h)).normalized(); var m := out_.rotated(COLUMN, (0.040 if a == 1 else -0.040) / RIM); var x := COLUMN.cross(m); _mid.append(Transform3D(Basis(x, COLUMN, x.cross(COLUMN)), WHEEL + m * RIM)); var hand := []; var wraps := []
		for f in 5:
			var at := []; for j in 3: at.append(_rest[_finger[a * 15 + f * 3 + j]].origin)
			at.append(at[2] + _rest[_finger[a * 15 + f * 3 + 2]].basis.y.normalized() * (0.021 if f else 0.024)); hand.append(at); var w := []
			for p: Vector3 in at: var r := p - WHEEL; var up := r.dot(COLUMN); var flat := r - COLUMN * up; var off := flat.length() - RIM; var round_ := atan2(up, off); w.append(Vector3(round_, Vector2(off, up).length(), atan2(flat.dot(COLUMN.cross(out_)), flat.dot(out_))))
			for j in range(1, 4): w[j].x = w[j - 1].x + wrapf(w[j].x - w[j - 1].x, -PI, PI)
			wraps.append(w)
		_ends.append(hand); _wraps.append(wraps)
	var h0 := _rest[_bone[7]].origin; var out := ((h0 - WHEEL) - COLUMN * COLUMN.dot(h0 - WHEEL)).normalized().rotated(COLUMN.normalized(), 0.040 / RIM); var g0 := WHEEL + out * RIM; var al := COLUMN.cross(out).normalized()
	_fist = Transform3D(Basis(al, COLUMN, al.cross(COLUMN)), g0)      # The middle of what the fist holds. The rim bends and the grip does not, so this is under the middle finger
	var spot := func(degrees: float, r: float, along: float) -> Vector3: return g0 + (out * cos(deg_to_rad(degrees)) + COLUMN * sin(deg_to_rad(degrees))) * r * 0.001 + al * along * 0.001      # Round what the hand holds: 0 is away from the wheel, 90 to the driver, 180 inside
	var open := []; var grip := []; var ends: Array = _ends[1]
	for f in 5:
		var at: Array = ends[f]
		if f == 0:
			open.append_array(_aim(5 + f, at, [COLUMN * 0.55 + al * 0.70 + out * 0.35, COLUMN * 0.35 + al * 0.95 + out * 0.10, COLUMN * 0.10 + al * 1.0 - out * 0.10], true))
			grip.append_array(_aim(5 + f, at, THUMB.map(func(q: Vector3) -> Vector3: return spot.call(q.x, q.y, q.z)), false))
		else:
			var fan := (f - 2.4) * -0.07; open.append_array(_aim(5 + f, at, [-COLUMN * 0.93 + out * 0.36 + al * fan, -COLUMN * 0.98 + out * 0.10 + al * fan, -COLUMN * 0.95 - out * 0.22 + al * fan], true)); grip.append_array([Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY])
	_shapes = [open, grip, _wrap_rim(0, Transform3D(), 0.0), _wrap_rim(1, Transform3D(), 0.0)]
const THUMB := [Vector3(100, 33, 12), Vector3(165, 26, 18), Vector3(235, 25, 18)]      ## Where the two joints and the tip of the thumb go round the grip: degrees, mm from the middle, mm along it

## The turns that point the three bones of a finger at these places, or along these ways.
func _aim(f: int, at: Array, to: Array, ways: bool) -> Array:
	var q := Quaternion.IDENTITY; var p: Vector3 = at[0]; var all := []
	for j in 3:
		var was := q; var now: Vector3 = q * ((at[j + 1] as Vector3) - (at[j] as Vector3)); var want: Vector3 = to[j] if ways else (to[j] as Vector3) - p
		q = Quaternion(now.normalized(), want.normalized()) * q; p += q * ((at[j + 1] as Vector3) - (at[j] as Vector3))
		var g := _rest[_finger[f * 3 + j]].basis.get_rotation_quaternion(); all.append(g.inverse() * (was.inverse() * q) * g)
	return all

## The fingers of one hand, `u` of the way from the rim to the lever. Far from the camera they keep still and cost nothing.
func _fingers(a: int, u: float, on: Transform3D, roll: float) -> void:
	if _finger[0] < 0 or (not _close_by and u == _shut[a]): return
	_shut[a] = u if not _close_by else -1.0; var open := LOOSE * smoothstep(0.0, 0.20, u); var close := smoothstep(0.65, 1.0, u); var hold: Array = _wrap_rim(a, on, roll) if _close_by and u < 1.0 else _shapes[2 + a]
	for i in 15:
		var q: Quaternion = hold[i]
		if u > 0.0: q = q.slerp(_shapes[0][i], open).slerp(_shapes[1][i], close)
		var n := _finger[a * 15 + i]; rig.set_bone_pose_rotation(n, rig.get_bone_rest(n).basis.get_rotation_quaternion() * q)

static func _frame(way: Vector3, across: Vector3) -> Basis:
	var x := way.normalized(); var z := (across - x * across.dot(x)).normalized(); return Basis(x, z.cross(x), z)

## Where the eyes are, in the world. The neck evens out some of the shaking, as a real one does.
func eye() -> Vector3: return global_transform * (kart.position + rig.get_bone_global_pose(1) * _rest[1].affine_inverse() * EYE)

## How the frame has twisted at a place along the kart. The shader does the same to every point of the frame and the bodywork.
func _bend(s: KartSim, z: float) -> Transform3D:
	var b := Basis(Vector3.BACK, -s.twist * clampf((0.447 - z) / 1.04, 0.0, 1.25)); var o := Vector3(0, 0.07, 0); return Transform3D(b, o - b * o)

## Pedals, and the way from the steering wheel to the front wheels: the column turns a plate, the plate pulls the track rods, and they turn the stub axles.
func _linkage(s: KartSim, angle: float, delta: float) -> void:
	_pedal = _pedal.lerp(Vector2(s.brake, s.throttle * (1.0 if s.shifting <= 0.0 and lever < 0.3 else 0.15)), minf(delta * 22.0, 1.0)); var ends := [Vector3(-0.395, 0.127, -0.593), Vector3(0.395, 0.127, -0.593)]; var plate := Basis(COLUMN_WAY, angle); var front := _bend(s, -0.593)
	if detail != WHOLE: suit.set_shader_parameter("feet", _pedal * 0.2); return
	kart.get_node("pitman").transform = front * Transform3D(plate, COLUMN_FOOT); var hang := Vector3(0, -COLUMN_WAY.z, COLUMN_WAY.y) * LEVER
	for i in 2:
		var side := -1.0 if i == 0 else 1.0; var q := "l" if i == 0 else "r"; var stub: Node3D = kart.get_node("stub_" + q); stub.transform = front * Transform3D(Basis(Vector3.UP, wheel_angle(s, side)), ends[i])
		var from := COLUMN_FOOT + plate * (Vector3(side * 0.014, 0, 0) + hang - COLUMN_WAY * 0.010); var arm := Vector3(side * -0.020, -0.016, 0.105); var to: Vector3 = ends[i] + stub.basis * arm; from = front * from
		var tie: Node3D = kart.get_node("tie_" + q); var was: Vector3 = ends[i] + arm - (COLUMN_FOOT + Vector3(side * 0.014, 0, 0) + hang - COLUMN_WAY * 0.010); tie.transform = Transform3D(Basis(Quaternion(was.normalized(), (to - from).normalized())), from)
		kart.get_node("pedal_" + q).transform = _bend(s, -0.665) * Transform3D(Basis(Vector3.RIGHT, -0.24 * (_pedal.x if i == 0 else _pedal.y)), Vector3(side * 0.115, 0.062, -0.665))
	suit.set_shader_parameter("feet", _pedal * 0.2)

## A bent track rod turns one wheel more than the other.
func wheel_angle(s: KartSim, side: float) -> float: return steered + (s.steering * 0.25 if s.steering > 0.2 and side == s.steering_side else 0.0)
