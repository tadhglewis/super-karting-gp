class_name PitLane
extends RefCounted
## The way through the pits, one point a metre: a lane past the boxes, and a second one behind them for the way out. tools/pits.py lays them.

const LIMIT := 13.0      ## 47 km/h
const SHARP := 5.2       ## Metres: the tightest a kart turns into its box
const RUN := 3.0         ## Metres of straight before the bend, where it gets in line
var track: Track
var path: PackedVector3Array
var heads := PackedVector3Array()
var out: PackedVector3Array          ## From the first box behind them all and out. Its last part is that of `path`
var out_heads := PackedVector3Array()
var fast: PackedFloat32Array         ## What each point can be taken at, with room to slow down for the next
var out_fast: PackedFloat32Array
var boxes: Array[Transform3D] = []
var starts := PackedInt32Array()     ## The point of the lane where the bend into each box begins
var box_at := PackedInt32Array()     ## The point of the lane next to each box
var from := 0.0          ## Metres along the track where the way in begins and the way out ends
var to := 0.0
var leaves := 0          ## The first point that is off the track, and the last
var joins := 0
var out_joins := 0
var turn := 0.7          ## How far the boxes are turned from the lane, rad
var over := 7.0          ## Metres from the first lane to the second

func _init(t: Track, points: PackedVector3Array, marks: Array) -> void:
	track = t; path = points; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.path("data/pits.json"))); turn = it.turn; over = it.over
	for p: Array in it.out: out.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	heads = _heads(path); out_heads = _heads(out); fast = _fast(path); out_fast = _fast(out)
	var off := []
	for i in path.size():
		if gap(path[i]) > 0.6: off.append(i)
	leaves = off[0]; joins = off[-1]; out_joins = joins + out.size() - path.size()
	from = _s(path[leaves]); to = _s(path[path.size() - 1])
	for b: Array in marks:
		var p := Vector3(b[0], 0, -b[1]); p.y = t.land(p.x, p.z); boxes.append(Transform3D(Basis(Vector3.UP, b[2] - PI / 2), p))
		box_at.append(near(p - Vector3(-sin(b[2]), 0, -cos(b[2])).rotated(Vector3.UP, -turn) * over * 0.5))
	for k in boxes.size(): var a := way_in(k)[0]; starts.append(near(Vector3(a.x, 0, a.y)) - 4)

static func _heads(p: PackedVector3Array) -> PackedVector3Array:
	var h := PackedVector3Array()
	for i in p.size(): var d := p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]; d.y = 0.0; h.append(d.normalized())
	return h

static func _fast(p: PackedVector3Array) -> PackedFloat32Array:
	var h := _heads(p); var v := PackedFloat32Array(); var n := p.size()
	for i in n: v.append(clampf(sqrt(6.0 * 6.0 / maxf(h[maxi(i - 3, 0)].angle_to(h[mini(i + 3, n - 1)]), 0.01)), 5.0, LIMIT))
	for i in range(n - 2, -1, -1): v[i] = minf(v[i], sqrt(v[i + 1] * v[i + 1] + 2.0 * 3.0))
	return v

func _s(p: Vector3) -> float: return track.locate(p, track.nearest(p.x, p.z)).x

## Metres outside the white line. Below 0 is on the track.
func gap(p: Vector3) -> float:
	var i := track.nearest(p.x, p.z); var l := track.locate(p, i).y; return l - track.half_l[i] if l > 0.0 else -l - track.half_r[i]

func near(p: Vector3, hint := -1, w := path) -> int:
	var best := 0; var bd := 1e9; var a := 0; var b := w.size()
	if hint >= 0: a = maxi(hint - 4, 0); b = mini(hint + 14, w.size())
	else:      # The whole lane: every sixth point first, and then round the best of those
		for i in range(0, b, 6):
			var q := w[i]; var d := (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z)
			if d < bd: bd = d; best = i
		a = maxi(best - 6, 0); b = mini(best + 7, b)
	for i in range(a, b):
		var q := w[i]; var d := (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z)
		if d < bd: bd = d; best = i
	return best

func away(p: Vector3, i: int) -> float: return Vector2(path[i].x - p.x, path[i].z - p.z).length()

## The middle of the rear axle, which is what follows a line when a kart is steered slowly.
static func axle_of(p: Vector3, b: Basis) -> Vector3: return p + b.z * KartSim.B

## One soft bend of `turn` from straight on: metres ahead and metres to the side after each step, and how long it is.
const STEP := 0.1
func _bend() -> PackedVector2Array:
	var l := turn * SHARP * 1.5; var n := int(l / STEP); var p := PackedVector2Array([Vector2.ZERO]); var at := Vector2.ZERO
	for i in n: at += Vector2.from_angle(turn * smoothstep(0.0, 1.0, (i + 0.5) / n)) * l / n; p.append(at)
	return p

## The line of the rear axle from the lane into box `k`, on the ground (x, z). It ends where the kart stops.
func way_in(k: int) -> PackedVector2Array:
	var b := boxes[k]; var end := axle_of(b.origin, b.basis); var lane := Basis(Vector3.UP, -turn) * b.basis; var f := Vector2(-lane.z.x, -lane.z.z); var side := Vector2(-lane.x.x, -lane.x.z)
	var bend := _bend(); var nose := (f * cos(turn) + side * sin(turn)); var i := box_at[k]; var e2 := Vector2(end.x, end.z)
	var lat := (e2 - Vector2(path[i].x, path[i].z)).dot(side); var straight := maxf((lat - bend[-1].y) / sin(turn), 0.2)
	var a := e2 - nose * straight; var o := a - f * bend[-1].x - side * bend[-1].y; var w := PackedVector2Array()
	for j in int(RUN / STEP): w.append(o - f * (RUN - j * STEP))
	for q in bend: w.append(o + f * q.x + side * q.y)
	for j in range(1, int(straight / STEP) + 1): w.append(a + nose * j * STEP)
	w.append(e2); return even(w)

## Out of box `k`: straight ahead and one bend back, onto the second lane.
func way_out(k: int) -> PackedVector2Array:
	var b := boxes[k]; var start := axle_of(b.origin, b.basis); var lane := Basis(Vector3.UP, -turn) * b.basis; var f := Vector2(-lane.z.x, -lane.z.z); var side := Vector2(-lane.x.x, -lane.x.z)
	var bend := _bend(); var nose := f * cos(turn) + side * sin(turn); var s2 := Vector2(start.x, start.z); var i := near(b.origin + b.basis * Vector3(0, 0, -over * 0.5 / sin(turn)), -1, out)
	var lat := (Vector2(out[i].x, out[i].z) - s2).dot(side); var straight := maxf((lat - bend[-1].y) / sin(turn), 0.2); var w := PackedVector2Array()
	for j in int(straight / STEP): w.append(s2 + nose * j * STEP)
	var a := s2 + nose * straight; var last := bend[-1]
	for j in range(bend.size() - 1, -1, -1): var q := last - bend[j]; w.append(a + f * q.x + side * q.y)      # The same bend from its other end
	var e := w[-1]; for j in range(1, 41): w.append(e + f * j * STEP)
	# The lane itself may bend a little by then
	var l := near(Vector3(e.x, 0, e.y), -1, out); var n := 60; var from_ := w.size() - n
	for j in n:
		var q := w[from_ + j]; var m := near(Vector3(q.x, 0, q.y), maxi(l - 6, 0), out); var h := out_heads[m]; var s3 := Vector2(h.z, -h.x)
		w[from_ + j] = q + s3 * (Vector2(out[m].x, out[m].z) - q).dot(s3) * smoothstep(0.0, 1.0, float(j) / n)
	return even(w)

## The same line with a point at every STEP.
static func even(w: PackedVector2Array) -> PackedVector2Array:
	var p := PackedVector2Array([w[0]]); var need := STEP
	for i in range(1, w.size()):
		var a := w[i - 1]; var l := a.distance_to(w[i])
		while l > 0.0 and need <= l: p.append(a.lerp(w[i], need / l)); need += STEP
		need -= l
	return p
