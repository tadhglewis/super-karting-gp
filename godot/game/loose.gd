class_name Loose
extends RefCounted
## Cones, chairs, bins and other things that stand about loose. Hit one and it flies, tumbles and comes to rest. They stand up again for the next race.

## How heavy each is, how wide and how high its middle is
const KINDS := {cone = [1.2, 0.17, 0.16], prop3 = [6.0, 0.20, 0.16], prop4 = [6.0, 0.20, 0.22], prop5 = [5.0, 0.28, 0.17], prop9 = [2.6, 0.34, 0.42], prop10 = [7.0, 0.35, 0.45], prop16 = [5.0, 0.28, 0.25], prop17 = [3.0, 0.28, 0.22], prop18 = [2.0, 0.24, 0.13]}
var _all: Array[Dictionary] = []
var _grid := {}
var _awake: Array[Dictionary] = []

func take(kind: String, mm: MultiMesh) -> void:
	var k: Array = KINDS[kind]
	for i in mm.instance_count:
		var t := mm.get_instance_transform(i); var it := {mm = mm, i = i, home = t, t = t, vel = Vector3.ZERO, spin = Vector3.ZERO, mass = k[0], wide = k[1], mid = k[2], hit = 0.0, still = 0.0, up = false}; _all.append(it); _place(it)

func _cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / 6.0), floori(p.z / 6.0))
func _place(it: Dictionary) -> void:
	var c := _cell(it.t.origin); it.cell = c
	if not _grid.has(c): _grid[c] = []
	_grid[c].append(it)

func tidy() -> void:
	for it in _all:
		if it.t == it.home: continue
		_grid[it.cell].erase(it); it.t = it.home; it.vel = Vector3.ZERO; it.up = false; _place(it); it.mm.set_instance_transform(it.i, it.t)
	_awake.clear()

func step(delta: float, racers: Array[Racer], track: Track, told: Callable, me: Racer) -> void:
	for r in racers:
		var p := r.sim.pos; var v := r.sim.vel; if v.length_squared() < 1.0: continue
		var c := _cell(p)
		for x in range(c.x - 1, c.x + 2): for z in range(c.y - 1, c.y + 2):
			if not _grid.has(Vector2i(x, z)): continue
			for it: Dictionary in _grid[Vector2i(x, z)]:
				if it.hit > 0.0: continue
				var d: Vector3 = it.t.origin - p; if absf(d.y) > 1.2: continue
				var l := d.dot(r.sim.basis.z); var s := d.dot(r.sim.basis.x)
				if absf(l) > 0.95 + it.wide or absf(s) > 0.66 + it.wide: continue
				var out := (Vector3(d.x, 0, d.z).normalized() + r.sim.forward() * 0.8).normalized(); var hard := maxf(v.dot(out), 0.0); if hard < 0.8: continue
				it.hit = 0.35; it.still = 0.0; it.vel = v * 0.75 + out * hard * randf_range(0.25, 0.5) + Vector3(0, hard * randf_range(0.14, 0.30), 0); it.spin = Vector3.UP.cross(it.vel).normalized() * hard * randf_range(0.5, 1.1) + Vector3(randfn(0, 1), randfn(0, 3), randfn(0, 1))
				if r.who != Racer.REMOTE: r.sim.vel -= out * hard * float(it.mass) / r.sim.mass()
				told.call(it.t.origin, 1.0 + hard * minf(it.mass, 5.0) * 0.045, r == me)
				if not it.up: it.up = true; _awake.append(it)
	for n in range(_awake.size() - 1, -1, -1):
		var it := _awake[n]; it.hit = maxf(it.hit - delta, 0.0); it.vel.y -= 9.8 * delta; var t: Transform3D = it.t; var mid := t.origin + t.basis.y.normalized() * float(it.mid); mid += it.vel * delta
		var w: float = it.spin.length(); if w > 0.01: t.basis = Basis(it.spin / w, w * delta) * t.basis
		var lying := absf(t.basis.y.normalized().y); var low := track.land(mid.x, mid.z) + lerpf(float(it.wide) * 0.75, float(it.mid), lying)
		if mid.y < low:
			mid.y = low; var down: float = it.vel.y; it.vel.y = -down * 0.32 if down < -0.8 else 0.0; var drag := minf(delta * 5.0 + 0.10 * float(down < -0.8), 1.0); it.vel.x *= 1.0 - drag; it.vel.z *= 1.0 - drag
			var flat := Vector3(it.vel.x, 0, it.vel.z); it.spin = it.spin.lerp(Vector3.UP.cross(flat) / maxf(it.wide, 0.1) * 0.5, minf(delta * 7.0, 1.0))
			if lying > 0.25 and lying < 0.9: it.spin += t.basis.y.normalized().cross(Vector3.UP * signf(t.basis.y.y) if lying > 0.7 else Vector3(t.basis.y.x, 0, t.basis.y.z).normalized()) * delta * 26.0      # Falls over, or back on its foot
			it.still = it.still + delta if it.vel.length() < 0.25 and it.spin.length() < 0.8 else 0.0
		t.origin = mid - t.basis.y.normalized() * float(it.mid); it.t = t; it.mm.set_instance_transform(it.i, t)
		var c := _cell(t.origin); if c != it.cell: _grid[it.cell].erase(it); _place(it)
		if it.still > 0.3: it.up = false; _awake.remove_at(n)
