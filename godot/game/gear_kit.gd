class_name GearKit
extends RefCounted
## The parts that only the kart with gears has, after photos of real ones: a bent chrome lever that turns on a bracket under the steering wheel, the rod from its lower end to the gearbox,
## the case of that gearbox, the clutch lever behind the wheel on the left, its cable, and brakes on the front wheels. Everything is in the space of the kart.

const PIVOT := Vector3(0.082, 0.352, -0.262)                 ## The bolt in the bracket that the lever turns on
const AXIS := Vector3(0.0, 0.948, 0.318)                     ## That bolt: about square to the lever, and leaning with the steering column
const GRIP := Vector3(0.256, 0.522, -0.162)                  ## The middle of the grip: two fingers from the rim
const GRIP_WAY := Vector3(0.480, 0.860, 0.120)               ## Along the grip, up and out
const FOOT := Vector3(0.292, 0.105, -0.185)                  ## The lower end, that pulls the rod
const ARM := Vector3(0.292, 0.112, 0.040)                    ## The other end of the rod, on the arm of the gearbox
const SHAFT := Vector3(0.292, 0.152, 0.050)                  ## The shaft that arm sits on
const STROKE := 0.25                                         ## Radians each way: about five centimetres at the grip
enum { SHINY, DULL }
const CHROME := Color(0.80, 0.81, 0.83)
const STEEL := Color(0.50, 0.51, 0.53)
const CAST := Color(0.36, 0.36, 0.37)
const ALU := Color(0.66, 0.67, 0.69)
const BLACK := Color(0.018, 0.018, 0.020)
const BRONZE := Color(0.36, 0.25, 0.16)

static var _all := {}
static var _paint: Array[StandardMaterial3D] = []

var _v: Array = [PackedVector3Array(), PackedVector3Array()]
var _n: Array = [PackedVector3Array(), PackedVector3Array()]
var _c: Array = [PackedColorArray(), PackedColorArray()]
var _i: Array = [PackedInt32Array(), PackedInt32Array()]

static func get_mesh(what: String) -> Mesh:
	if _all.is_empty(): _make()
	return _all[what]

static func node(what: String, shadow := false) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = get_mesh(what); m.name = what
	if not shadow: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _done() -> ArrayMesh:
	if _paint.is_empty():
		for k in 2: var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = false; m.metallic = [0.92, 0.0][k]; m.roughness = [0.15, 0.55][k]; m.metallic_specular = 0.5; _paint.append(m)
	var out := ArrayMesh.new()
	for k in 2:
		if (_v[k] as PackedVector3Array).is_empty(): continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _v[k]; a[Mesh.ARRAY_NORMAL] = _n[k]; a[Mesh.ARRAY_COLOR] = _c[k]; a[Mesh.ARRAY_INDEX] = _i[k]; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); out.surface_set_material(out.get_surface_count() - 1, _paint[k])
	return out

## A shape turned round a line: pairs of how far along it and how thick.
func turned(from: Vector3, way: Vector3, shape: Array, c: Color, k := SHINY, sides := 20) -> void:
	way = way.normalized(); var x := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized(); var y := way.cross(x)
	for j in shape.size() - 1:      # Every step has its own corners, so the edges stay sharp
		var p: Vector2 = shape[j]; var q: Vector2 = shape[j + 1]; var slope := Vector2(q.y - p.y, q.x - p.x).normalized(); var base := (_v[k] as PackedVector3Array).size()
		for s in sides + 1:
			var a := TAU * s / sides; var r := x * cos(a) + y * sin(a); var n := (r * slope.y - way * slope.x).normalized()
			for e: Vector2 in [p, q]: _v[k].append(from + way * e.x + r * e.y); _n[k].append(n); _c[k].append(c)
		for s in sides: var b := base + s * 2; _i[k].append_array([b, b + 1, b + 2, b + 2, b + 1, b + 3])

## A tube that bends through these points.
func tube(points: Array, r: float, c: Color, k := SHINY, sides := 12, steps := 5) -> void:
	var line := PackedVector3Array(); var last := points.size() - 1
	for j in last:
		for s in steps: line.append((points[j] as Vector3).cubic_interpolate(points[j + 1], points[maxi(j - 1, 0)], points[mini(j + 2, last)], float(s) / steps))
	line.append(points[last]); var side := Vector3.ZERO; var base := (_v[k] as PackedVector3Array).size()
	for j in line.size():
		var way := (line[mini(j + 1, line.size() - 1)] - line[maxi(j - 1, 0)]).normalized()
		side = way.cross(Vector3(0.31, 0.2, 0.93)).normalized() if j == 0 else (side - way * way.dot(side)).normalized()
		var up := way.cross(side)
		for s in sides + 1: var a := TAU * s / sides; var n := side * cos(a) + up * sin(a); _v[k].append(line[j] + n * r); _n[k].append(n); _c[k].append(c)
	for j in line.size() - 1: for s in sides: var b := base + j * (sides + 1) + s; _i[k].append_array([b, b + 1, b + sides + 1, b + 1, b + sides + 2, b + sides + 1])

## A plate with this outline, in the plane of x and y of the basis, cut to `thick`, with softened edges.
func plate(at: Transform3D, outline: PackedVector2Array, thick: float, c: Color, k := SHINY) -> void:
	var tri := Geometry2D.triangulate_polygon(outline); var n := outline.size(); var soft := minf(thick * 0.2, 0.0012)
	if Geometry2D.is_polygon_clockwise(outline): var o := outline.duplicate(); o.reverse(); outline = o; tri = Geometry2D.triangulate_polygon(outline)
	for face: float in [1.0, -1.0]:
		var base := (_v[k] as PackedVector3Array).size()
		for p in outline: _v[k].append(at * Vector3(p.x, p.y, face * thick * 0.5)); _n[k].append(at.basis * Vector3(0, 0, face)); _c[k].append(c)
		for t in range(0, tri.size(), 3):
			var q := [tri[t], tri[t + 1], tri[t + 2]]; var way := (outline[q[1]] - outline[q[0]]).cross(outline[q[2]] - outline[q[0]])
			if (way > 0.0) == (face > 0.0): q.reverse()
			_i[k].append_array([base + q[0], base + q[1], base + q[2]])
	for j in n:
		var p := outline[j]; var q := outline[(j + 1) % n]; var out := Vector2(q.y - p.y, p.x - q.x).normalized(); var base := (_v[k] as PackedVector3Array).size()
		for w: Vector2 in [p, q]: for h: float in [-1.0, 1.0]: _v[k].append(at * Vector3(w.x + out.x * soft, w.y + out.y * soft, h * thick * 0.5)); _n[k].append(at.basis * Vector3(out.x, out.y, 0)); _c[k].append(c)
		_i[k].append_array([base, base + 1, base + 2, base + 2, base + 1, base + 3])

func bolt(at: Vector3, way: Vector3, r := 0.0065, c := STEEL) -> void:
	turned(at, way, [Vector2(0, r * 1.7), Vector2(0.0012, r * 1.7), Vector2(0.0012, 0)], c, SHINY, 16); turned(at, way, [Vector2(0.001, r * 1.15), Vector2(r * 0.9, r * 1.15), Vector2(r * 1.1, r * 0.95), Vector2(r * 1.1, 0)], c, SHINY, 6); turned(at, way, [Vector2(r, r * 0.62), Vector2(r * 1.8, r * 0.55), Vector2(r * 1.8, 0)], c, SHINY, 10)

## The ball joint at the end of a rod: a ring, with the ball and its bolt through it.
func joint(at: Vector3, through: Vector3, rod: Vector3) -> void:
	through = through.normalized(); turned(at - through * 0.0045, through, [Vector2(0, 0.0065), Vector2(0, 0.0115), Vector2(0.0015, 0.0125), Vector2(0.0075, 0.0125), Vector2(0.009, 0.0115), Vector2(0.009, 0.0065)], STEEL, SHINY, 20)
	turned(at - through * 0.0065, through, [Vector2(0, 0.0045), Vector2(0.002, 0.0070), Vector2(0.011, 0.0070), Vector2(0.013, 0.0045)], ALU, SHINY, 14); turned(at, rod, [Vector2(0.010, 0.0052), Vector2(0.034, 0.0046)], STEEL, SHINY, 12); turned(at, rod, [Vector2(0.026, 0.0), Vector2(0.026, 0.0082), Vector2(0.032, 0.0082), Vector2(0.032, 0.0)], STEEL, SHINY, 6)
	bolt(at + through * 0.0065, through, 0.0052, BRONZE); bolt(at - through * 0.0065, -through, 0.0052)

static func _make() -> void:
	var k := GearKit.new(); var d := GRIP_WAY.normalized(); var axis := AXIS.normalized()      # ---- the lever, from its own pivot
	var low := GRIP - d * 0.052 - PIVOT; var foot := FOOT - PIVOT
	k.tube([foot * 0.94, foot * 0.72, foot * 0.35, foot * 0.12 + Vector3(0.006, 0.004, 0), Vector3(0.026, 0.018, 0.016), Vector3(0.070, 0.047, 0.050), low - d * 0.030 - Vector3(0.004, 0.0, 0.0), low], 0.0084, CHROME, SHINY, 16, 8)
	k.turned(foot * 0.95, -foot, [Vector2(-0.006, 0.006), Vector2(-0.006, 0.0095), Vector2(0.006, 0.0108), Vector2(0.026, 0.0108), Vector2(0.032, 0.0090)], STEEL)
	k.turned(-axis * 0.009, axis, [Vector2(0, 0.005), Vector2(0, 0.0120), Vector2(0.0015, 0.0135), Vector2(0.0165, 0.0135), Vector2(0.018, 0.0120), Vector2(0.018, 0.005)], STEEL)
	var ribs := [Vector2(-0.004, 0.0085), Vector2(-0.003, 0.0125)]
	for r in 8: var x := r * 0.0118; ribs.append_array([Vector2(x, 0.0142 + 0.0010 * sin(r / 7.0 * PI)), Vector2(x + 0.0082, 0.0146 + 0.0010 * sin(r / 7.0 * PI)), Vector2(x + 0.0092, 0.0126), Vector2(x + 0.0110, 0.0126)])
	k.turned(low, d, ribs + [Vector2(0.097, 0.0126)], BLACK, DULL, 24); k.turned(low, d, [Vector2(0.095, 0.0135), Vector2(0.096, 0.0142), Vector2(0.1015, 0.0142), Vector2(0.104, 0.0125), Vector2(0.104, 0)], ALU, SHINY, 24)
	k.turned(low, d, [Vector2(-0.010, 0.0081), Vector2(-0.010, 0.0100), Vector2(-0.003, 0.0100), Vector2(-0.003, 0.008)], STEEL)
	_all.lever = k._done()
	k = GearKit.new()      # ---- the rod: from its front end, along -> +z, as long as it is there
	var long := FOOT.distance_to(ARM); k.joint(Vector3.ZERO, Vector3(0.75, 0.66, 0), Vector3.BACK); k.joint(Vector3(0, 0, long), Vector3.RIGHT, Vector3.FORWARD); k.turned(Vector3(0, 0, 0.032), Vector3.BACK, [Vector2(0, 0), Vector2(0, 0.0066), Vector2(0.002, 0.0078), Vector2(long - 0.066, 0.0078), Vector2(long - 0.064, 0.0066), Vector2(long - 0.064, 0)], BRONZE, SHINY, 6); _all.rod = k._done()
	k = GearKit.new()      # ---- the arm on the gearbox, from its shaft
	var way := ARM - SHAFT; var u := way.normalized(); var side := Vector3.RIGHT.cross(u); var at := Transform3D(Basis(u, side, u.cross(side)), Vector3(-0.009, 0, 0)); var l := way.length(); var shape := PackedVector2Array()
	for s in 13: var a := PI * 0.5 + PI * s / 12.0; shape.append(Vector2(cos(a), sin(a)) * 0.013)
	for s in 9: var a := -PI * 0.5 + PI * s / 8.0; shape.append(Vector2(l, 0) + Vector2(cos(a), sin(a)) * 0.0085)
	k.plate(at, shape, 0.006, ALU); k.bolt(Vector3(-0.006, 0, 0), Vector3.RIGHT, 0.006); _all.arm = k._done()
	k = GearKit.new()      # ---- what does not move: bracket, gearbox, clutch cover, cable
	var plate_ := PackedVector2Array([Vector2(-0.030, -0.014), Vector2(0.030, -0.018), Vector2(0.078, -0.013), Vector2(0.091, -0.004), Vector2(0.091, 0.006), Vector2(0.080, 0.015), Vector2(0.030, 0.021), Vector2(-0.030, 0.014)])
	var from := Vector3(0.004, 0.330, -0.302); var to := PIVOT - axis * 0.0125; var ux := (to - from).normalized(); var uy := axis.cross(ux).normalized(); from = to - ux * 0.078; k.plate(Transform3D(Basis(ux, uy, ux.cross(uy)), from), plate_, 0.004, STEEL)
	k.bolt(PIVOT + axis * 0.0095, axis, 0.0055); k.bolt(to - axis * 0.002, -axis, 0.0055); k.turned(PIVOT - axis * 0.011, axis, [Vector2(0, 0.0075), Vector2(0.003, 0.0075)], ALU); k.bolt(from + axis * 0.002, axis, 0.005); k.bolt(from + ux * 0.024 + axis * 0.002, axis, 0.005)
	for h: float in [0.022, 0.050]: k.turned(from + ux * h + axis * 0.0021, axis, [Vector2(0, 0.0052), Vector2(0.0002, 0)], BLACK, DULL, 14)
	k.turned(SHAFT - Vector3(0.030, 0, 0), Vector3.RIGHT, [Vector2(0, 0.011), Vector2(0.012, 0.011), Vector2(0.012, 0.0055), Vector2(0.040, 0.0055)], STEEL)
	k.tube([Vector3(-0.030, 0.418, -0.215), Vector3(-0.030, 0.352, -0.262), Vector3(0.006, 0.235, -0.225), Vector3(0.110, 0.105, -0.120), Vector3(0.235, 0.092, 0.010), Vector3(0.292, 0.170, 0.085)], 0.0034, BLACK, DULL, 8, 8)
	var hub := Vector3(0.330, 0.128, 0.022); var case_ := PackedVector2Array()      # The gearbox sits in front of the crankcase, with the clutch under a round cover
	for s in 24: var a := TAU * s / 24.0; case_.append(Vector2(cos(a) * 0.074 + 0.030 * maxf(cos(a), 0.0), sin(a) * 0.058))
	k.plate(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), hub), case_, 0.085, CAST)
	k.turned(hub + Vector3(0.0425, 0, -0.004), Vector3.RIGHT, [Vector2(0, 0.0555), Vector2(0.007, 0.0555), Vector2(0.007, 0.0500), Vector2(0.021, 0.0475), Vector2(0.026, 0.0410), Vector2(0.0275, 0.0300), Vector2(0.0275, 0.0140), Vector2(0.0300, 0.0130), Vector2(0.0300, 0)], CAST, SHINY, 32)
	for b in 7: var a := TAU * b / 7.0 + 0.2; k.bolt(hub + Vector3(0.0490, sin(a) * 0.0526, cos(a) * 0.0526 - 0.004), Vector3.RIGHT, 0.0030)
	k.turned(hub + Vector3(0.02, 0.056, -0.045), Vector3.UP, [Vector2(0, 0.0085), Vector2(0.008, 0.0085), Vector2(0.008, 0.0105), Vector2(0.016, 0.0105), Vector2(0.017, 0.0090), Vector2(0.017, 0)], BRONZE, SHINY, 10)
	_all.fixed = k._done()
	k = GearKit.new()      # ---- the clutch lever, from the middle of the steering wheel: a flat bar with holes, under the left side of the rim
	var c := KartView.COLUMN; var right := Vector3.RIGHT; var up := c.cross(right); var flat := Transform3D(Basis(right, up, c), Vector3.ZERO); var bar := PackedVector2Array(); var back := PackedVector2Array()
	for s in 13: var t := s / 12.0; var p := Vector2(lerpf(0.0, -0.128, t), -0.004 + 0.034 * sin(t * PI * 0.62)); bar.append(p + Vector2(0, 0.0075 - 0.0015 * t)); back.append(p - Vector2(0, 0.0075 - 0.0015 * t))
	back.reverse(); k.plate(flat, bar + back, 0.005, ALU)
	for s in 6: var t := 0.30 + s * 0.12; var p := Vector2(lerpf(0.0, -0.128, t), -0.004 + 0.034 * sin(t * PI * 0.62)); k.turned(flat * Vector3(p.x, p.y, -0.00262), -c, [Vector2(0, 0.0036), Vector2(0.0001, 0)], BLACK, DULL, 12); k.turned(flat * Vector3(p.x, p.y, 0.00262), c, [Vector2(0, 0.0036), Vector2(0.0001, 0)], BLACK, DULL, 12)
	k.turned(flat * Vector3(-0.128, 0.0275, -0.0025), c, [Vector2(0, 0), Vector2(0, 0.0062), Vector2(0.005, 0.0062), Vector2(0.005, 0)], ALU, SHINY, 16); k.bolt(flat * Vector3(0, -0.004, 0.0025), c, 0.0045); _all.clutch = k._done()
	k = GearKit.new(); k.turned(-c * 0.012, c, [Vector2(0, 0.013), Vector2(0, 0.0195), Vector2(0.024, 0.0195), Vector2(0.024, 0.013)], ALU, SHINY, 24); k.plate(Transform3D(Basis(right, up, c), Vector3(-0.026, 0, 0) - c * 0.0062), PackedVector2Array([Vector2(-0.014, -0.010), Vector2(0.010, -0.010), Vector2(0.010, 0.010), Vector2(-0.014, 0.008)]), 0.004, ALU); _all.clamp = k._done()
	k = GearKit.new()      # ---- a front disc, round its own middle, with the axle along x. Its edge is wavy and it has holes, so you see it turn
	var rim := PackedVector2Array(); for s in 72: var a := TAU * s / 72.0; rim.append(Vector2(cos(a), sin(a)) * (0.0760 + 0.0022 * cos(a * 9.0)))
	var x_ := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO); k.plate(x_, rim, 0.0060, STEEL)
	for h in 27: var a := TAU * h / 27.0; var r := [0.054, 0.061, 0.068][h % 3] as float; for f: float in [-1.0, 1.0]: k.turned(Vector3(f * 0.0031, sin(a) * r, cos(a) * r), Vector3(f, 0, 0), [Vector2(0, 0.0030), Vector2(0.0001, 0)], BLACK, DULL, 8)
	for f: float in [-1.0, 1.0]: k.turned(Vector3(f * 0.0031, 0, 0), Vector3(f, 0, 0), [Vector2(0, 0.0445), Vector2(0.0002, 0.0435), Vector2(0.0002, 0.0)], CAST, SHINY, 30)
	k.turned(Vector3(-0.012, 0, 0), Vector3.RIGHT, [Vector2(0, 0.012), Vector2(0, 0.028), Vector2(0.006, 0.030), Vector2(0.018, 0.030), Vector2(0.024, 0.026), Vector2(0.030, 0.026)], ALU, SHINY, 24)
	for b in 5: var a := TAU * b / 5.0; k.bolt(Vector3(-0.0035, sin(a) * 0.037, cos(a) * 0.037), Vector3.LEFT, 0.0036)
	_all.disc = k._done()
	k = GearKit.new()      # ---- the caliper over the back of it: two halves with two pistons each, held by an arm
	var mid := Vector3(0, 0.040, 0.050); var o := mid.normalized(); var tang := Vector3.RIGHT.cross(o); var body := PackedVector2Array([Vector2(-0.036, -0.014), Vector2(-0.030, -0.021), Vector2(0.030, -0.021), Vector2(0.036, -0.014), Vector2(0.034, 0.014), Vector2(0.024, 0.024), Vector2(-0.024, 0.024), Vector2(-0.034, 0.014)])
	for f: float in [-1.0, 1.0]:
		var place := Transform3D(Basis(tang, o, tang.cross(o)), mid + Vector3(f * 0.0170, 0, 0)); k.plate(place, body, 0.0200, BLACK, DULL)
		for h: float in [-0.0155, 0.0155]: k.turned(mid + tang * h + Vector3(f * 0.0270, 0, 0), Vector3(f, 0, 0), [Vector2(0, 0.0118), Vector2(0.0025, 0.0118), Vector2(0.0035, 0.0100), Vector2(0.0035, 0)], ALU, SHINY, 18)
		for h: float in [-0.028, 0.028]: k.bolt(mid + tang * h + o * 0.013 + Vector3(f * 0.0270, 0, 0), Vector3(f, 0, 0), 0.0034)
	k.plate(Transform3D(Basis(tang, Vector3.RIGHT, o * -1.0), mid + o * 0.0215), PackedVector2Array([Vector2(-0.018, -0.026), Vector2(0.018, -0.026), Vector2(0.018, 0.026), Vector2(-0.018, 0.026)]), 0.0070, BLACK, DULL)
	_all.caliper = k._done()
	k = GearKit.new()
	k.tube([mid + Vector3(-0.024, 0.016, 0.006), mid + Vector3(-0.055, 0.050, 0.020), mid + Vector3(-0.115, 0.020, 0.060), mid + Vector3(-0.205, -0.040, 0.070)], 0.0034, STEEL, SHINY, 8, 6); _all.hose = k._done()
