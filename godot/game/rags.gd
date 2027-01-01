class_name Rags
extends RefCounted
## What is left of a tyre that burst: walls torn off in pieces that still sit on the rim, the tread in one long band that peels off, and threads of the carcass. The bare rim under it is the wheel's own.
## Made once from numbers, for front and rear, slick and rain, and both sides of the kart. tyre.gdshader draws it with the tyre's own paint.
## Before that, the tongues of tread that come loose on a tyre that is about to go. They lie on the whole tyre.
## COLOR.a * 16 = 7. COLOR.r: how near a torn edge, g: 1 on the inside, b: over 0.5 for a thread, and the rest of it how badly the tyre is hurt when this comes loose. CUSTOM0: where this bit was on the whole tyre, and how loose it hangs (0 to 1).

const FLANGE := 0.0765      ## The edge of the rim
const DROP := 0.034         ## How much nearer to the road the axle is without air
const OPEN := 1.25          ## How much of the way round has no tread, rad

## Where a tyre comes apart first, second and third: the middle and half the length of the spot round the tyre, rad, then the same across it, in half widths, and how hurt the tyre is by then. tyre.gdshader has the same numbers.
const SPOTS: Array[PackedFloat32Array] = [[0.5, 0.60, 0.44, 0.44, 0.02], [2.7, 0.44, -0.46, 0.42, 0.28], [4.6, 0.54, 0.12, 0.46, 0.52]]

static var _made := {}

## Behind the loading screen, so that a bang in a race costs nothing.
static func all() -> void:
	for i in 8: tyre(i & 1, i & 2, i & 4); strip(i & 1, i & 2); tongues(i & 1, i & 2, i & 4)

static func tyre(front: bool, wet: bool, left: bool) -> Mesh: return _piece(int(front) + 2 * int(wet) + 4 * int(left), TYRE)
## What hangs loose on a tyre that still holds.
static func tongues(front: bool, wet: bool, left: bool) -> Mesh: return _piece(int(front) + 2 * int(wet) + 4 * int(left), TONGUES)
## The piece that flies off.
static func strip(front: bool, wet: bool) -> Mesh: return _piece(int(front) + 2 * int(wet), STRIP)

enum {TYRE, STRIP, TONGUES}
static func _piece(key: int, what: int) -> Mesh:
	var k := key + 100 * what
	if not _made.has(k): _made[k] = Rags.new()._build(key & 1, key & 2, key & 4, what)
	return _made[k]

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _o := PackedFloat32Array()
var _i := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var _when := 0.0       ## How hurt the tyre is when what is being made comes loose
var _way := 1.0        ## The wheels on the left are the same model turned round, so there it rolls the other way
var _r := 0.1395
var _w := 0.09

func _at(a: float, r: float, x: float) -> Vector3: return Vector3(x, sin(a * _way) * r, cos(a * _way) * r)

func _put(p: Vector3, n: Vector3, c: Color, rest: Vector3, loose: float) -> int:
	_v.append(p); _n.append(n); _c.append(c); _o.append_array([rest.x, rest.y, rest.z, loose]); return _v.size() - 1

func _tri(a: int, b: int, c: int) -> void:
	var out := (_v[c] - _v[a]).cross(_v[b] - _v[a])      # Godot's front is clockwise
	if out.dot(_n[a] + _n[b] + _n[c]) < 0.0: var t := b; b = c; c = t
	_i.append_array([a, b, c])

func _quad(a: int, b: int, c: int, d: int) -> void: _tri(a, b, c); _tri(b, d, c)

## A sheet of rubber with two sides and a torn rim. `spot` gives [place, place on the whole tyre, how loose] for a column and a row; `edge` how near to a tear; `out` roughly which way the outside looks.
func _sheet(cols: int, rows: int, thick: float, spot: Callable, edge: Callable, out: Callable) -> void:
	var p := []; var n := []
	for i in cols: for j in rows: p.append(spot.call(i, j))
	for i in cols:
		for j in rows:
			var u: Vector3 = p[mini(i + 1, cols - 1) * rows + j][0] - p[maxi(i - 1, 0) * rows + j][0]; var w: Vector3 = p[i * rows + mini(j + 1, rows - 1)][0] - p[i * rows + maxi(j - 1, 0)][0]; var q := u.cross(w).normalized(); var o: Vector3 = out.call(i, j)
			n.append(q if q.dot(o) > 0.0 else -q)
	var ids := [[], []]
	for side in 2: for k in p.size(): var e: float = edge.call(k / rows, k % rows); ids[side].append(_put(p[k][0] - n[k] * thick * side, n[k] * (1.0 - 2.0 * side), Color(e, float(side), _when * 0.45, 7.0 / 16.0), p[k][1], p[k][2]))
	for side in 2: for i in cols - 1: for j in rows - 1: var a := i * rows + j; _quad(ids[side][a], ids[side][a + 1], ids[side][a + rows], ids[side][a + rows + 1])
	var round_ := []      # The torn edge itself
	for i in cols: round_.append(i * rows)
	for j in range(1, rows): round_.append((cols - 1) * rows + j)
	for i in range(cols - 2, -1, -1): round_.append(i * rows + rows - 1)
	for j in range(rows - 2, 0, -1): round_.append(j)
	var mid := Vector3.ZERO; var last := []; var first := []
	for k: int in round_: mid += p[k][0] / round_.size()
	for m in round_.size() + 1:
		var k: int = round_[m % round_.size()]; var before: Vector3 = p[round_[(m - 1 + round_.size()) % round_.size()]][0]; var after: Vector3 = p[round_[(m + 1) % round_.size()]][0]; var along := (after - before).normalized(); var face := along.cross(n[k]).normalized()
		if first.is_empty(): first = [k / rows, k % rows]
		var to_in: Vector3 = p[clampi(k / rows, 1, cols - 2) * rows + clampi(k % rows, 1, rows - 2)][0] - p[k][0]; if face.dot(to_in) > 0.0: face = -face
		var two := [_put(p[k][0], face, Color(1.0, 0.5, _when * 0.45, 7.0 / 16.0), p[k][1], p[k][2]), _put(p[k][0] - n[k] * thick, face, Color(1.0, 0.5, _when * 0.45, 7.0 / 16.0), p[k][1], p[k][2])]
		if last: _quad(last[0], last[1], two[0], two[1])
		last = two

## A thread of the carcass that sticks out of a tear.
func _thread(from: Vector3, way: Vector3, long: float, rest: Vector3, loose: float) -> void:
	var side := way.cross(Vector3(_rng.randf() - 0.5, _rng.randf() - 0.5, _rng.randf() - 0.5)).normalized() * _rng.randf_range(0.0004, 0.0007); var bend := Vector3(_rng.randfn(0, 1), _rng.randfn(0, 1), _rng.randfn(0, 1)) * long * 0.45; var ids := []
	for k in 3:
		var t := k / 2.0; var q := from + way * long * t + bend * t * t; var n := side.cross(way).normalized()
		for s: float in [-1.0, 1.0]: ids.append(_put(q + side * s * (1.0 - 0.6 * t), n, Color(t, 0.0, 0.55 + _when * 0.45, 7.0 / 16.0), rest, minf(loose + t * 0.25, 1.0))); ids.append(_put(q + side * s * (1.0 - 0.6 * t), -n, Color(t, 0.0, 0.55 + _when * 0.45, 7.0 / 16.0), rest, minf(loose + t * 0.25, 1.0)))
	for k in 2: var a: int = k * 4; _quad(ids[a], ids[a + 2], ids[a + 4], ids[a + 6]); _quad(ids[a + 1], ids[a + 3], ids[a + 5], ids[a + 7])

func _build(front: bool, wet: bool, left: bool, what: int) -> Mesh:
	_rng.seed = 11 + int(front) * 3 + int(wet) * 7; _way = -1.0 if left else 1.0; _r = 0.127 if front else 0.1395; _w = 0.0585 if front else 0.09
	if what == TONGUES: for q in SPOTS: _tongue(q, wet)
	elif what == STRIP: _band(0.0, OPEN * 0.85, wet, true)
	else: _wall(-1.0, wet); _wall(1.0, wet); _band(OPEN, TAU, wet, false)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_CUSTOM0] = _o; a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m

## One side wall, held by its bead. What is left of it is long in some places and short in others, and leans outwards.
func _wall(side: float, wet: bool) -> void:
	var cols := 73; var tall := PackedFloat32Array(); var lean := PackedFloat32Array(); var turn := _rng.randf() * TAU; var full := _r * 0.95 - FLANGE
	var rag := 0.0; var rip := 0
	for i in cols - 1:      # Long rags with a rip between them here and there, not a saw
		rag = lerpf(rag, _rng.randf_range(-0.34, 0.34), 0.45); rip = _rng.randi_range(3, 11) if rip <= 0 else rip - 1
		var a := TAU * i / (cols - 1); var much := 0.64 + 0.22 * sin(a * 2.0 + turn) + 0.10 * sin(a * 5.0 + turn * 2.0) + rag - (_rng.randf_range(0.25, 0.55) if rip == 0 else 0.0); tall.append(clampf(much, 0.16, 0.98) * full); lean.append(0.50 + 0.30 * sin(a * 3.0 + turn) + 0.14 * sin(a * 7.0) + _rng.randf_range(-0.05, 0.05))
	tall.append(tall[0]); lean.append(lean[0]); var x0 := side * (0.060 if _w < 0.07 else 0.0895); var rows := 4
	var spot := func(i: int, j: int) -> Array:
		var a := TAU * i / (cols - 1); var t := j / (rows - 1.0); var l := tall[i] * t; var th := lean[i] * (0.35 + 0.9 * t); var x := x0 + side * sin(th) * l * 0.85; var r := FLANGE - 0.004 + cos(th) * l
		return [_at(a + 0.05 * t * sin(a * 11.0), r, x), _at(a, FLANGE + l, side * _w * 0.985), clampf((l - 0.02) * 9.0, 0.0, 0.35)]
	_sheet(cols, rows, 0.0032, spot, func(_i_: int, j: int) -> float: return pow(j / (rows - 1.0), 2.0), func(i: int, _j: int) -> Vector3: return Vector3(side, 0, 0) + _at(TAU * i / (cols - 1), 0.2, 0.0))
	for k in 32 if not wet else 24:
		var i := _rng.randi_range(0, cols - 1); var q: Array = spot.call(i, rows - 1); var a := TAU * i / (cols - 1); _thread(q[0], (_at(a + _rng.randfn(0, 0.5), 1.0, side * 0.7)).normalized(), _rng.randf_range(0.005, 0.018), q[1], q[2])

## A flap of tread that still hangs on at its front end. Its back end lifts off the tyre.
func _tongue(q: PackedFloat32Array, wet: bool) -> void:
	_when = q[4]; var cols := 9; var rows := 6; var ends := PackedFloat32Array(); var sides := PackedFloat32Array()
	for j in rows: ends.append(_rng.randf_range(-0.10, 0.10))
	for i in cols * 2: sides.append(_rng.randf_range(0.80, 1.0))
	var spot := func(i: int, j: int) -> Array:
		var t := i / (cols - 1.0); var s := j / (rows - 1.0) * 2.0 - 1.0; var a := q[0] + q[1] * (t * 2.0 - 1.0 + ends[j] * t); var x := _w * (q[2] + q[3] * s * (sides[i * 2 + int(s > 0.0)] if t > 0.0 else 1.0))
		return [_at(a - 0.06 * t * t, _r + 0.0012 + t * t * (0.036 + 0.014 * s * q[2] + 0.006 * sin(s * 4.0 + q[0])), x + 0.008 * t * t * signf(q[2])), _at(a, _r, x), t * 0.95]
	var edge := func(i: int, j: int) -> float: return 1.0 if i >= cols - 2 or j == 0 or j == rows - 1 else 0.2
	_sheet(cols, rows, 0.0042 if not wet else 0.0058, spot, edge, func(i: int, _j: int) -> Vector3: return _at(q[0] + q[1] * (i / (cols - 1.0) * 2.0 - 1.0), 1.0, 0.0))
	for k in 12:
		var i := cols - 1 if k < 8 else _rng.randi_range(2, cols - 2); var j := _rng.randi_range(0, rows - 1) if k < 8 else (0 if k & 1 else rows - 1); var at: Array = spot.call(i, j); var p: Array = spot.call(i - 1, clampi(j, 1, rows - 2)); var way: Vector3 = (at[0] - p[0]).normalized(); _thread(at[0] - way * 0.002, way, _rng.randf_range(0.006, 0.020), at[1], at[2])

## The tread, torn off both walls. It lies round the rim in folds, and its ends peel away: the one at the back most.
func _band(from: float, to: float, wet: bool, off: bool) -> void:
	var cols := 15 if off else 70; var rows := 9; var cut := [PackedFloat32Array(), PackedFloat32Array()]; var tear := PackedFloat32Array(); var lie := _r - DROP
	for side in 2: for i in cols:
		var a := lerpf(from, to, i / (cols - 1.0)); var bite := 0.10 + 0.07 * sin(a * 3.0 + side * 2.0) + _rng.randf_range(0.0, 0.10)
		if wet: bite += 0.20 * float(fposmod(a / TAU * 26.0 + side * 0.5, 1.0) < 0.35 and sin(a * 2.3 + side) > -0.1)      # It tears along the grooves, block by block
		cut[side].append(1.0 - bite)
	var crease := PackedFloat32Array(); var bend := 0.0      # Where it has folded is never the same twice
	for i in cols: bend = lerpf(bend, _rng.randf_range(-0.009, 0.009), 0.45); crease.append(bend)
	for j in rows: tear.append(_rng.randf_range(-0.5, 0.5) * 0.16 + 0.10 * sin(j * 1.7))
	var spot := func(i: int, j: int) -> Array:
		var t := i / (cols - 1.0); var s := j / (rows - 1.0) * 2.0 - 1.0; var ends := (1.0 - smoothstep(0.0, 0.06, t)) + smoothstep(0.94, 1.0, t); var a := lerpf(from, to, t) + tear[j] * ends; var x: float = s * _w * (cut[0][i] if s < 0.0 else cut[1][i])
		if off: var curl := (t - 0.5) * (to - from); var bow := 0.115 + 0.02 * sin(t * 9.0); return [Vector3(x, cos(curl * 1.5) * bow - 0.09 + 0.008 * sin(t * 11.0 + s * 2.0), sin(curl * 1.15) * bow * 1.2) + Vector3(0, 0.012 * s * s, 0), _at(a, _r, x), 0.0]
		var back := smoothstep(0.80, 1.0, t); var fore := 1.0 - smoothstep(0.0, 0.10, t); var fold := 0.0060 * sin(a * 4.0 + 1.0) + 0.0040 * sin(a * 7.0 + 1.6 * sin(a * 2.0) + s * 1.5) + crease[i] * (0.6 + 0.4 * s * sin(a * 3.0))
		var r := lie + fold - 0.007 * (1.0 - s * s) * (1.0 - back) + back * back * 0.040 + fore * fore * 0.016 + 0.006 * s * sin(a * 2.0); var slide := 0.007 * sin(a + 0.6) + back * 0.018 * s + 0.014 * back
		return [_at(a, r, x + slide), _at(a, _r, x), maxf(back, fore * 0.45)]
	var edge := func(i: int, j: int) -> float: var t := i / (cols - 1.0); var end := maxf(1.0 - t * (cols - 1.0) / 3.0, 1.0 - (1.0 - t) * (cols - 1.0) / 3.0); return clampf(maxf(end, 1.0 if j == 0 or j == rows - 1 else (0.25 if j == 1 or j == rows - 2 else 0.0)), 0.0, 1.0)
	_sheet(cols, rows, 0.0052 if not wet else 0.0066, spot, edge, func(i: int, _j: int) -> Vector3: return _at(lerpf(from, to, i / (cols - 1.0)), 1.0, 0.0) if not off else Vector3.UP)
	for k in 16 if off else 48:
		var end := _rng.randf() < 0.45; var i := (cols - 1 if _rng.randf() < 0.65 else 0) if end else _rng.randi_range(0, cols - 1); var j := _rng.randi_range(0, rows - 1) if end else (0 if _rng.randf() < 0.5 else rows - 1); var q: Array = spot.call(i, j); var p: Array = spot.call(clampi(i, 1, cols - 2), clampi(j, 1, rows - 2)); var way: Vector3 = (q[0] - p[0]).normalized()
		_thread(q[0] - way * 0.002, way, _rng.randf_range(0.010, 0.030) if end else _rng.randf_range(0.004, 0.014), q[1], q[2])
