class_name Wreck
extends Node3D
## Bodywork that has come off a kart, and tread off a tyre that burst. It flies, tumbles, slides along the road and stays where it comes to rest, until marshals clear it when nobody is near. Only to look at: karts knock it aside.

signal off(where: Vector3, part: int, r: Racer)     ## Left pod, right pod, rear bumper, front bumper

const MOST := 12          ## Pieces on the track at a time. The oldest goes first
const STAYS := 75.0       ## Seconds
var track: Track
var _all: Array[Dictionary] = []
var _seen := {}           ## Per kart: which parts were gone already

func clear() -> void:
	for q in _all: q.n.queue_free()
	_all.clear(); _seen.clear()

func update(delta: float, racers: Array[Racer], eye: Vector3) -> void:
	for r in racers:
		var s := r.sim; var now := int(s.pod_l >= KartSim.OFF) | int(s.pod_r >= KartSim.OFF) << 1 | int(s.tail >= KartSim.OFF) << 2 | int(s.bumper >= KartSim.OFF) << 3; var was: int = _seen.get(r, now)
		if now & ~was: for i in 4: if now & ~was & (1 << i): _shed(r, i, eye)
		_seen[r] = now
	if delta <= 0.0: return
	for i in range(_all.size() - 1, -1, -1):
		var q := _all[i]; q.t += delta
		if q.t > STAYS and q.mid.distance_squared_to(eye) > 3600.0: q.n.queue_free(); _all.remove_at(i); continue
		_knock(q, racers); if q.t < 0.8: _clear(q)
		if q.still > 0.4: continue
		var left := minf(delta, 0.05)
		while left > 0.0: _fly(q, minf(left, 1.0 / 60.0)); left -= 1.0 / 60.0

func _shed(r: Racer, i: int, eye: Vector3) -> void:
	off.emit(r.sim.pos, i, r)
	if r.sim.pos.distance_squared_to(eye) > 14400.0 or not r.view.visible: return
	var n := r.view.piece(i); add_child(n); n.visibility_range_end = 110.0; var box := n.mesh.get_aabb(); var s := r.sim; var x := s.basis.x; var up := s.basis.y
	var side: float = r.view.side_[i]; var v := s.speed(); var fast := clampf(v / 20.0, 0.0, 1.3)
	# The loose end digs into the road and pulls it out from under the kart to that side
	var vel := s.vel * randf_range(0.90, 0.96) + x * side * randf_range(2.0, 3.2) * (0.5 + 0.5 * fast) + Vector3.UP * randf_range(0.5, 1.5) * (0.4 + 0.6 * fast)
	var spin := up * -side * randf_range(3.0, 6.5) * fast + s.basis.z * randf_range(-3.0, 3.0) * fast + x * randf_range(-2.5, 1.0) * fast
	var mid: Vector3 = n.transform * box.get_center(); _all.append({n = n, box = box, mid = mid, turn = n.transform.basis.orthonormalized(), vel = vel, spin = spin, half = box.size * 0.5, t = 0.0, still = 0.0, hit = 0.6, from = r})
	if _all.size() > MOST: _all.pop_front().n.queue_free()

## The wheel throws the strip up and out, turning fast.
func tread(r: Racer, i: int, eye: Vector3) -> void:
	if r.sim.pos.distance_squared_to(eye) > 14400.0 or not r.view.visible: return
	var n := r.view.tread(i, r.sim.wets); add_child(n); n.visibility_range_end = 70.0; var box := n.mesh.get_aabb(); var s := r.sim; var x := s.basis.x; var side := -1.0 if i % 2 == 0 else 1.0; var fast := clampf(s.speed() / 20.0, 0.0, 1.3)
	var vel := s.vel * randf_range(0.72, 0.88) + x * side * randf_range(2.6, 4.2) * (0.4 + 0.6 * fast) + Vector3.UP * randf_range(2.4, 4.2) * (0.3 + 0.7 * fast); var spin := x * -randf_range(7.0, 14.0) * fast + s.basis.z * randfn(0, 4.0) * fast + s.basis.y * randfn(0, 4.0) * fast
	_all.append({n = n, box = box, mid = n.transform * box.get_center(), turn = n.transform.basis.orthonormalized(), vel = vel, spin = spin, half = box.size * 0.5, t = 0.0, still = 0.0, hit = 0.6, from = r})
	if _all.size() > MOST: _all.pop_front().n.queue_free()

## It does not go through the kart it came off, but along its side or under its nose.
func _clear(q: Dictionary) -> void:
	var s: KartSim = q.from.sim; var at: Vector3 = (q.mid - s.pos) * s.basis; var out := 0.72 + (q.half as Vector3).z
	if at.z < -0.75 or at.z > 0.75 or absf(at.x) > out: return
	var side := signf(at.x) if absf(at.x) > 0.1 else 1.0; var goes: float = (q.vel - s.vel).dot(s.basis.x) * side
	if goes < 3.0: q.vel += s.basis.x * side * (3.0 - goes) * 0.35; q.spin += s.basis.y * -side * 0.8

func _knock(q: Dictionary, racers: Array[Racer]) -> void:
	if q.t < q.hit: return
	for r in racers:
		var d: Vector3 = q.mid - r.sim.pos
		if d.length_squared() > 1.2 or r.sim.speed() < 1.5: continue
		q.hit = q.t + 0.5; q.still = 0.0; q.vel = r.sim.vel * randf_range(0.7, 1.05) + Vector3(d.x, 0, d.z).normalized() * 2.5 + Vector3(0, randf_range(1.0, 3.0), 0); q.spin = Vector3(randfn(0, 6), randfn(0, 6), randfn(0, 6)); return

## A light box: its corners touch the road, bounce a little and drag.
func _fly(q: Dictionary, h: float) -> void:
	var v: Vector3 = q.vel; var w: Vector3 = q.spin; var b: Basis = q.turn; var half: Vector3 = q.half; var mid: Vector3 = q.mid
	v.y -= 9.8 * h; v -= v * minf(v.length() * 0.018 * h, 0.5); w *= 1.0 - 0.5 * h; mid += v * h; var l := w.length(); if l > 0.001: b = Basis(w / l, l * h) * b
	var land := track.land(mid.x, mid.z); var touch := 0; var deepest := 0.0
	if mid.y - land < half.length() + 0.05:
		var iv := Vector3(1.0 / (half.y * half.y + half.z * half.z), 1.0 / (half.x * half.x + half.z * half.z), 1.0 / (half.x * half.x + half.y * half.y)) * 3.0; var drag := 0.38 if track.surface(mid.x, mid.z) != Track.GRASS else 0.75
		for c in 8:
			var arm := b * Vector3(half.x if c & 1 else -half.x, half.y if c & 2 else -half.y, half.z if c & 4 else -half.z); var deep := land - (mid.y + arm.y)
			if deep <= 0.0: continue
			touch += 1; deepest = maxf(deepest, deep); var u := v + w.cross(arm)
			if u.y >= 0.0: continue
			var turn := func(j: Vector3) -> Vector3: var t := arm.cross(j) * b; return b * (t * iv)
			var up := Vector3.UP; var j := -u.y * (1.28 if u.y < -0.8 else 1.0) / (1.0 + up.dot((turn.call(up) as Vector3).cross(arm))); var flat := Vector3(u.x, 0, u.z); var f := up * j; var slip := flat.length()
			if slip > 0.01: var way := flat / slip; f -= way * minf(drag * j, slip / (1.0 + way.dot((turn.call(way) as Vector3).cross(arm))))
			v += f; w += turn.call(f)
		mid.y += deepest * 0.6
	q.still = q.still + h if touch > 1 and v.length() < 0.25 and w.length() < (0.5 if half.length() > 0.16 else 2.5) else 0.0      # A small piece of tread would go on trembling
	q.vel = v; q.spin = w.limit_length(22.0); q.turn = b.orthonormalized(); q.mid = mid; q.n.transform = Transform3D(q.turn, mid - q.turn * (q.box as AABB).get_center())
