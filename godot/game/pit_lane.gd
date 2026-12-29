class_name PitLane
extends RefCounted
## The way through the pits, one point a metre, and the boxes beside it.

const LIMIT := 13.0      ## 47 km/h
var track: Track
var path: PackedVector3Array
var heads := PackedVector3Array()
var boxes: Array[Transform3D] = []
var box_at := PackedInt32Array()     ## The point of the lane next to each box
var from := 0.0          ## Metres along the track where the way in begins and the way out ends
var to := 0.0
var leaves := 0          ## The first point that is off the track, and the last
var joins := 0

func _init(t: Track, points: PackedVector3Array, marks: Array) -> void:
	track = t; path = points
	for i in path.size():
		var d := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]; d.y = 0.0; heads.append(d.normalized())
	var off := []
	for i in path.size():
		if gap(path[i]) > 0.6: off.append(i)
	leaves = off[0]; joins = off[-1]
	from = _s(path[0]); to = _s(path[path.size() - 1])
	for b: Array in marks:
		var p := Vector3(b[0], 0, -b[1]); p.y = t.land(p.x, p.z); boxes.append(Transform3D(Basis(Vector3.UP, b[2] - PI / 2), p)); box_at.append(near(p))

func _s(p: Vector3) -> float: return track.locate(p, track.nearest(p.x, p.z)).x

## Metres outside the white line. Below 0 is on the track.
func gap(p: Vector3) -> float:
	var i := track.nearest(p.x, p.z); var l := track.locate(p, i).y; return l - track.half_l[i] if l > 0.0 else -l - track.half_r[i]

func near(p: Vector3, hint := -1) -> int:
	var best := 0; var bd := 1e9; var a := 0; var b := path.size()
	if hint >= 0: a = maxi(hint - 4, 0); b = mini(hint + 14, path.size())
	for i in range(a, b):
		var d := Vector2(path[i].x - p.x, path[i].z - p.z).length_squared()
		if d < bd: bd = d; best = i
	return best

func away(p: Vector3, i: int) -> float: return Vector2(path[i].x - p.x, path[i].z - p.z).length()
