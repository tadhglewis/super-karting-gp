class_name Effects
extends Node3D
## Tyre marks, smoke, dust, grass and sparks, and the dots that show the racing line.

const MARKS := 700
const PUFFS := 90
var track: Track
var _marks: MultiMesh
var _mk := 0
var _last := {}
var _puffs: MultiMesh
var _pk := 0
var _p: Array = []
var _dots: MultiMesh
var dots: MultiMeshInstance3D

func setup(t: Track) -> void:
	track = t
	var q := PlaneMesh.new(); q.size = Vector2.ONE; _marks = _many(q, MARKS, Color.WHITE, false); var pq := QuadMesh.new(); pq.size = Vector2.ONE; _puffs = _many(pq, PUFFS, Color.WHITE, true)
	for i in PUFFS: _p.append({t = 9.0, life = 1.0, pos = Vector3.ZERO, vel = Vector3.ZERO, size = 0.1, grow = 1.0, c = Color.WHITE})
	var d := PlaneMesh.new(); d.size = Vector2(0.24, 1.1); _dots = _many(d, 34, Color.WHITE, false); dots = get_child(get_child_count() - 1)

func _many(m: Mesh, n: int, _c: Color, soft: bool) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m; mm.instance_count = n
	for i in n: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0))); mm.set_instance_color(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-400, -60, -400), Vector3(800, 120, 800))
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if soft:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mat.billboard_keep_scale = true; var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32: for x in 32: im.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - Vector2(x - 15.5, y - 15.5).length() / 15.5, 0, 1), 1.4)))
		mat.albedo_texture = ImageTexture.create_from_image(im)
	mi.material_override = mat; add_child(mi); return mm

func puff(pos: Vector3, vel: Vector3, size: float, grow: float, life: float, c: Color) -> void:
	_p[_pk] = {t = 0.0, life = life, pos = pos, vel = vel, size = size, grow = grow, c = c}; _pk = (_pk + 1) % PUFFS

func sparks(pos: Vector3, hard: float) -> void:
	for i in mini(int(hard * 2.0), 12): puff(pos + Vector3(0, 0.1, 0), Vector3(randfn(0, 2.4), randf_range(0.5, 3.0), randfn(0, 2.4)), 0.035, 0.0, randf_range(0.15, 0.45), Color(1.0, 0.75, 0.35, 1.0))

func update(delta: float, racers: Array[Racer], eye: Vector3) -> void:
	for i in PUFFS:
		var q: Dictionary = _p[i]
		if q.t >= q.life: continue
		q.t += delta; q.pos += q.vel * delta; q.vel *= 1.0 - 1.6 * delta
		if q.grow == 0.0: q.vel.y -= 9.0 * delta
		var f: float = q.t / q.life; var s: float = q.size + q.grow * q.t; var c: Color = q.c; c.a *= (1.0 - f) * minf(q.t * 14.0 + 0.2, 1.0); _puffs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (s if f < 1.0 else 0.0001)), q.pos)); _puffs.set_instance_color(i, c)
	for r in racers:
		var s := r.sim; var v := s.speed()
		if s.pos.distance_squared_to(eye) > 3600.0: _last.erase(r); continue
		for i in 4:
			var half := (s.width_f if i < 2 else s.width_r) * 0.5; var at := s.pos + s.basis.x * (-half if i % 2 == 0 else half) - s.basis.z * (KartSim.A if i < 2 else -KartSim.B); at.y = track.land(at.x, at.z)
			var hard := s.ground[i] in [Track.ASPHALT, Track.KERB, Track.PAVED]; var slide := s.slip[i] if s.load[i] > 60.0 and v > 3.0 else 0.0; var key := [r, i]
			if hard and slide > 1.35:
				var from: Variant = _last.get(key)
				if from == null: _last[key] = at
				elif at.distance_to(from) > 0.42:
					var d: Vector3 = at - from; var l := d.length()
					if l < 2.5:
						var mid: Vector3 = (at + from) * 0.5 + Vector3(0, 0.014 + 0.0004 * (_mk % 9), 0); _marks.set_instance_transform(_mk, Transform3D(Basis.looking_at(d / l) * Basis.from_scale(Vector3(0.11 if i < 2 else 0.17, 1, l * 1.05)), mid)); _marks.set_instance_color(_mk, Color(0.02, 0.02, 0.02, clampf((slide - 1.2) * 0.6, 0.12, 0.55))); _mk = (_mk + 1) % MARKS
					_last[key] = at
				if i > 1 and slide > 2.2 and randf() < delta * 26.0: puff(at + Vector3(0, 0.08, 0), s.vel * 0.25 + Vector3(randfn(0, 0.3), 0.5, randfn(0, 0.3)), 0.22, 1.5, 0.9, Color(0.86, 0.87, 0.88, 0.32))
			else: _last.erase(key)
			if not hard and v > 4.0 and s.load[i] > 60.0 and randf() < delta * v * 1.1:
				var dry := randf() < 0.55; puff(at + Vector3(0, 0.05, 0), s.vel * 0.35 + Vector3(randfn(0, 0.8), randf_range(0.6, 2.0), randfn(0, 0.8)), 0.16 if dry else 0.05, 1.1 if dry else 0.0, 0.8, Color(0.46, 0.40, 0.29, 0.34) if dry else Color(0.18, 0.25, 0.07, 1.0))
		if s.engine > 0.35 and randf() < delta * 16.0 * s.engine: puff(s.pos + s.basis * Vector3(0.45, 0.1, 0.45), s.vel * 0.3 + Vector3(0, 0.9, 0), 0.18, 1.3, 1.3, Color(0.35, 0.36, 0.38, 0.36))
		if s.bumper > 0.55 and v > 9.0 and randf() < delta * 14.0: puff(s.pos + s.basis * Vector3(0.0, -0.2, -0.95), s.vel * 0.5 + Vector3(randfn(0, 0.8), 1.2, randfn(0, 0.8)), 0.03, 0.0, 0.3, Color(1.0, 0.7, 0.3, 1.0))

## Green where you can stay on the gas, amber and red where to slow down.
func line(me: Racer, on: bool) -> void:
	dots.visible = on
	if not on: return
	var v := me.sim.speed(); var first := ceilf((me.s + 5.0) / 2.6) * 2.6
	for i in _dots.instance_count:
		var s := first + i * 2.6; var p := track.place(s, track.at(track.line, s)); var next := track.place(s + 0.8, track.at(track.line, s + 0.8)); var room := s - me.s; var could := sqrt(maxf(v * v - 2.0 * 7.5 * room, 0.0)); var limit := track.at(track.speed, s) * 0.98; var over := clampf((could - limit) / 3.0 + (0.35 if v > limit and could > limit - 2.5 else 0.0), 0.0, 1.0)
		var c := Color(0.12, 0.85, 0.25).lerp(Color(1.0, 0.70, 0.05), minf(over * 2.0, 1.0)).lerp(Color(0.95, 0.10, 0.05), maxf(over * 2.0 - 1.0, 0.0)); c = c * 1.7; c.a = 0.85 * clampf((i + 1) / 4.0, 0.0, 1.0) * clampf((_dots.instance_count - i) / 10.0, 0.0, 1.0)
		var d := (next - p).normalized(); _dots.set_instance_transform(i, Transform3D(Basis.looking_at(d), p + Vector3(0, 0.02, 0))); _dots.set_instance_color(i, c)
