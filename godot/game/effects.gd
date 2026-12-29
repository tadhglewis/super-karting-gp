class_name Effects
extends Node3D
## Tyre marks, smoke, dust, grass, bits of rubber and sparks, what the tyres look like, and the dots that show the racing line.
## Marks begin where a kart tyre really starts to draw a line: well before it lets go. They stay for the whole race.

const PUFFS := 340
const SEE := 95.0           ## Karts further away than this leave nothing
const WIND := Vector3(0.9, 0.0, 0.35)
const BEGIN := 0.56         ## Slip where a faint mark starts. 1 is the most grip
var marks_max := 14000
var track: Track
var _marks: MultiMesh
var _mk := 0
var _last := {}             ## Per kart and tyre: where its mark is now
var _puffs: MultiMesh
var haze: ShaderMaterial    ## What smoke, dust and spray are drawn with
var _pk := 0
var _p: Array = []
var _dots: MultiMesh
var dots: MultiMeshInstance3D
var _kick := {}             ## Per kart: when it may smoke, spark or throw rubber again
var _dirt := {}
var _slow := 0
var _flat := {}             ## Per kart: which tyres had burst already

var wreck := Wreck.new()

func setup(t: Track, light := false) -> void:
	track = t; add_child(wreck)
	if light: marks_max = 5000
	var strip := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(-0.5, 0, 1), Vector3(0.5, 0, 1)]); a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]); a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]); a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 1, 2, 3]); strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/skid.gdshader"); sm.set_shader_parameter("noise", World.tex("noise")); sm.render_priority = -2; _marks = _many(strip, marks_max, sm)
	var pq := QuadMesh.new(); pq.size = Vector2.ONE; var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/smoke.gdshader"); pm.set_shader_parameter("noise", World.tex("noise")); pm.set_shader_parameter("sun_way", World.SUN_FROM.normalized()); haze = pm; _puffs = _many(pq, PUFFS, pm)
	for i in PUFFS: _p.append({t = 9.0, life = 1.0, pos = Vector3.ZERO, vel = Vector3.ZERO, size = 0.1, grow = 1.0, c = Color.WHITE, seed = randf(), solid = false, floor = 0.0})
	var d := PlaneMesh.new(); d.size = Vector2(0.24, 1.1); var dm := StandardMaterial3D.new(); dm.vertex_color_use_as_albedo = true; dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _dots = _many(d, 34, dm); dots = get_child(get_child_count() - 1)

func _many(m: Mesh, n: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = n
	for i in n: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0))); mm.set_instance_color(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-400, -60, -400), Vector3(800, 120, 800)); mi.material_override = mat; add_child(mi); return mm

static var much := 1.0      ## How much smoke and spray there is. A phone makes do with half: it is slow to work out and slow to draw. Picture sets it
## A soft puff, or a solid bit when it does not grow.
func puff(pos: Vector3, vel: Vector3, size: float, grow: float, life: float, c: Color) -> void:
	if much < 1.0 and grow > 0.0 and randf() > much: return
	_p[_pk] = {t = 0.0, life = life, pos = pos, vel = vel, size = size, grow = grow, c = c, seed = randf(), solid = grow == 0.0, floor = track.land(pos.x, pos.z)}; _pk = (_pk + 1) % PUFFS

func sparks(pos: Vector3, hard: float, vel := Vector3.ZERO) -> void:
	# Bumpers are plastic: most knocks only rub off some dust. Steel meets steel or concrete when it is hard, and that throws thin glowing streaks along the way it was going
	var going := vel * 0.55
	for i in clampi(int((hard - 3.5) * 6.0), 0, 32):
		puff(pos + Vector3(randfn(0, 0.05), randf_range(0.03, 0.12), randfn(0, 0.05)), going + Vector3(randfn(0, 2.3), absf(randfn(0.9, 1.5)), randfn(0, 2.3)), randf_range(0.0022, 0.0045), 0.0, randf_range(0.2, 0.75), Color(1, 1, 1, 1)); _p[(_pk - 1 + PUFFS) % PUFFS].hot = true
	for i in clampi(int(hard * 0.8), 1, 5): puff(pos + Vector3(randfn(0, 0.12), 0.12, randfn(0, 0.12)), going * 0.7 + Vector3(randfn(0, 0.5), 0.4, randfn(0, 0.5)), 0.10, 0.9, randf_range(0.35, 0.8), Color(0.62, 0.60, 0.58, 0.20))

## Glowing crumbs of soot out of the exhaust.
func glow(pos: Vector3, vel: Vector3, n: int, wide := 0.7) -> void:
	for i in n: puff(pos, vel + Vector3(randfn(0, wide), randfn(0.3, 0.6), randfn(0, wide)), randf_range(0.002, 0.0035), 0.0, randf_range(0.15, 0.4), Color.WHITE); _p[(_pk - 1 + PUFFS) % PUFFS].hot = true

## How dark a mark is at this slip: a grey smear in a hard corner, black when it locks or spins.
static func darkness(slip: float, weight: float) -> float: return (0.42 * smoothstep(BEGIN, 1.0, slip) + 0.50 * smoothstep(0.95, 1.9, slip)) * clampf(weight / 420.0, 0.25, 1.15)

var _goes := Vector3.ZERO      ## How the eye moves
var _eye := Vector3.ZERO
func _draw_puffs(delta: float) -> void:
	for i in PUFFS:
		var q: Dictionary = _p[i]
		if q.t >= q.life: continue
		q.t += delta; q.pos += q.vel * delta
		if q.solid:
			q.vel.y -= 9.0 * delta
			if q.pos.y < q.floor + 0.01: q.pos.y = q.floor + 0.01; q.vel = Vector3(q.vel.x * 0.5, absf(q.vel.y) * 0.3, q.vel.z * 0.5)
		else: q.vel = q.vel.lerp(WIND + Vector3(0, 0.30, 0), minf(1.9 * delta, 1.0))
		var f: float = q.t / q.life; var s: float = q.size + q.grow * (q.t if q.solid else sqrt(q.t * 1.2)); var c: Color = q.c; c.a *= (1.0 - f if not q.solid else 1.0) * minf(q.t * 16.0 + 0.2, 1.0)
		var b := Basis.from_scale(Vector3.ONE * (s if f < 1.0 else 0.0001))
		if q.get("hot", false) and f < 1.0: b.x = (q.vel - _goes) * 0.024 + q.vel * 0.006 + Vector3(0, 0.0001, 0)      # As long as it flies past the eye while that is open
		_puffs.set_instance_transform(i, Transform3D(b, q.pos)); _puffs.set_instance_color(i, c); _puffs.set_instance_custom_data(i, Color(minf(f, 1.0), q.seed, (2.0 if q.get("hot", false) else 1.0) if q.solid else 0.0, (q.pos.y - q.floor) / maxf(s, 0.01) + 0.5))

func update(full: float, racers: Array[Racer], eye: Vector3) -> void:
	if full > 0.0: var to := (eye - _eye) / full; _eye = eye; _goes = _goes.lerp(to, 0.4) if to.length() < 60.0 else Vector3.ZERO      # A cut to another camera is no speed
	_draw_puffs(full); _roll(full, racers); wreck.track = track; wreck.update(full, racers, eye); _slow += 1
	for r in racers:
		var s := r.sim; var v := s.speed(); var away := s.pos.distance_to(eye); var delta := full
		if not _kick.has(r): _kick[r] = 0.0; _dirt[r] = [0.0, 0.0, 0.0, 0.0]
		if away > SEE: _lift(r); continue
		if away > (26.0 if much == 1.0 else 8.0):      # Further off, every second picture is enough
			delta = full * 2.0; if (_slow + r.slot) & 1: continue
		if (_slow + r.slot) % 6 == 0: _tyres(r, delta * 6.0)
		var up := track.normal(s.pos.x, s.pos.z) if absf(r.lat) < 7.5 else Vector3.UP; var dirt: Array = _dirt[r]
		var water: float = 0.0 if s.weather == null or s.weather.dry() else (s.water if r.who != Racer.REMOTE else (s.weather.line if absf(r.lat - track.at(track.line, r.s)) < 1.8 else s.weather.film)); var dry := 1.0 - smoothstep(0.05, 0.35, water)
		if water > 0.06 and v > 5.0 and away < 75.0: _spray(s, v, water, away, delta)
		var side_slip := absf(s.vel.dot(s.basis.x)) / maxf(v, 3.0) / 0.115 if r.who == Racer.REMOTE else 0.0
		for i in 4:
			var half := (s.width_f if i < 2 else s.width_r) * 0.5; var at := s.pos + s.basis.x * (-half if i % 2 == 0 else half) - s.basis.z * (KartSim.A if i < 2 else -KartSim.B); at.y = track.land(at.x, at.z) + 0.006
			var hard := s.ground[i] in [Track.ASPHALT, Track.KERB, Track.PAVED]; var weight := s.load[i]; var slip := s.slip[i]
			if r.who == Racer.REMOTE: weight = 420.0; slip = side_slip
			# The outside front one washes out before it slides: steering a lot at speed scrubs it
			if i < 2: slip += clampf(absf(s.angle) - 0.10, 0.0, 0.3) * clampf(v / 14.0, 0.0, 1.0) * 1.3
			else: slip += s.brake * clampf(v / 12.0, 0.0, 1.0) * 0.30
			var down := weight > 60.0 and v > 2.0; var dark := 0.0; var mud := 0.0
			if hard:
				dark = darkness(slip, weight) * clampf(v / 5.0, 0.0, 1.0) * dry if down else 0.0
				if dirt[i] > 0.04: mud = clampf(float(dirt[i]) * 1.6, 0.0, 1.0); dark = maxf(dark, float(dirt[i]) * 0.55) if down else 0.0
				dirt[i] = maxf(dirt[i] - v * delta * 0.022, 0.0)
			else:
				if down: dark = 0.42 + 0.3 * smoothstep(0.6, 1.5, slip); mud = 1.0; dirt[i] = minf(dirt[i] + v * delta * 0.10, 1.0)
			if s.puncture[i] > 0.5:
				if not _flat.has([r, i]): _flat[[r, i]] = 0.0; _burst(at, s, i)
				_flat[[r, i]] += delta; var since: float = _flat[[r, i]]
				if hard and v > 4.0 and away < 75.0 and (weight > 15.0 or s.load[i ^ 1] > 60.0): _rim(at, s, 1.0 if i & 1 else -1.0, v, delta * (1.0 if away < 35.0 else 0.5))
				if hard and down:
					dark = maxf(dark, 0.30); mud = 0.0     # The rim scratches a line
					var smoke := 34.0 * exp(-since * 0.9) + 5.0      # Rubber that burns off the rim, most of it right after the bang
					if away < 75.0 and v > 3.0 and randf() < delta * smoke: puff(at + Vector3(randfn(0, 0.05), 0.08, randfn(0, 0.05)), s.vel * randf_range(0.25, 0.5) + Vector3(randfn(0, 0.4), randf_range(0.3, 0.9), randfn(0, 0.4)), 0.22, 1.5, randf_range(0.8, 1.5), Color(0.46, 0.45, 0.44, 0.16 + 0.26 * exp(-since * 0.7)))
					if away < 30.0 and v > 4.0 and randf() < delta * 4.0: puff(at + Vector3(0, 0.08, 0), s.vel * 0.5 + Vector3(randfn(0, 1.0), randf_range(1.0, 2.6), randfn(0, 1.0)), randf_range(0.02, 0.05), 0.0, 1.2, Color(0.012, 0.012, 0.013, 1.0))
			else:
				if _flat.has([r, i]): _flat.erase([r, i])
				if s.strain[i] > KartSim.WARN and down and away < 40.0 and randf() < delta * 7.0: puff(at + Vector3(0, 0.12, 0), s.vel * 0.45 + Vector3(randfn(0, 0.8), randf_range(0.8, 2.0), randfn(0, 0.8)), randf_range(0.015, 0.035), 0.0, 0.8, Color(0.012, 0.012, 0.013, 1.0))
			_mark([r, i], at, up, dark, mud, (0.092 if i < 2 else 0.150) * (0.80 + 0.25 * minf(weight / 500.0, 1.0)))
			if away > 70.0: continue
			if hard and down:
				var hot := clampf((slip - 1.15) * 0.75, 0.0, 1.0) * clampf(v / 8.0, 0.0, 1.0) * dry
				if hot > 0.03 and randf() < delta * (14.0 + 34.0 * hot): puff(at + Vector3(randfn(0, 0.05), 0.07, randfn(0, 0.05)), s.vel * randf_range(0.18, 0.42) + Vector3(randfn(0, 0.35), 0.35, randfn(0, 0.35)), 0.20, 0.85 + 0.9 * hot, 0.7 + 1.3 * hot, Color(0.80, 0.81, 0.83, 0.10 + 0.34 * hot))
				if away < 25.0 and slip > 0.75 and randf() < delta * 7.0 * slip: puff(at + Vector3(0, 0.05, 0), s.vel * 0.55 + Vector3(randfn(0, 0.9), randf_range(0.8, 2.4), randfn(0, 0.9)), randf_range(0.012, 0.026), 0.0, 0.6, Color(0.012, 0.012, 0.013, 1.0))
				if dirt[i] > 0.15 and randf() < delta * 22.0 * dirt[i] * dry: puff(at + Vector3(0, 0.06, 0), s.vel * 0.35 + Vector3(randfn(0, 0.4), 0.4, randfn(0, 0.4)), 0.16, 0.9, 0.8, Color(0.52, 0.45, 0.33, 0.20))
			elif down and v > 3.0 and randf() < delta * v * 1.6:
				if randf() < 0.5 * dry: puff(at + Vector3(0, 0.06, 0), s.vel * 0.35 + Vector3(randfn(0, 0.7), randf_range(0.5, 1.4), randfn(0, 0.7)), 0.20, 1.3, 1.2, Color(0.50, 0.43, 0.31, 0.32))
				else: puff(at + Vector3(0, 0.05, 0), s.vel * 0.45 + Vector3(randfn(0, 0.9), randf_range(1.0, 3.2), randfn(0, 0.9)), randf_range(0.03, 0.07), 0.0, 0.8, Color(0.10, 0.16, 0.035, 1.0) if randf() < 0.7 else Color(0.13, 0.09, 0.05, 1.0))
		if away < 30.0:
			# Two-stroke oil in the exhaust: a thin blue haze, most when it gets on the gas
			var gas := s.throttle * clampf(s.rpm / 9000.0, 0.3, 1.0); var tail := s.pos + s.basis * Backfire.TIP
			if gas > 0.25 and randf() < delta * 13.0 * gas: puff(tail, s.vel * 0.62 + s.basis * Backfire.WAY * 1.5, 0.10, 0.65, 0.55 + 0.4 * randf(), Color(0.52, 0.60, 0.74, 0.085 + 0.05 * float(s.rpm < 8000.0)))
			# The floor tray hits the kerb
			_kick[r] -= delta
			if s.kerb > 0.9 and v > 13.0 and absf(s.g_force.y) > 0.55 and _kick[r] < 0.0 and randf() < delta * 9.0:
				_kick[r] = 0.35
				glow(s.pos + s.basis * Vector3(randf_range(-0.3, 0.3), -0.19, randf_range(-0.2, 0.4)), s.vel * randf_range(0.5, 0.75) + Vector3(0, 0.7, 0), randi_range(5, 9), 1.6)
		if s.engine > 0.35 and randf() < delta * 16.0 * s.engine: puff(s.pos + s.basis * Vector3(0.45, 0.1, 0.45), s.vel * 0.3 + Vector3(0, 0.9, 0), 0.18, 1.1, 1.5, Color(0.30, 0.31, 0.33, 0.40))
		if s.bumper > 0.55 and s.bumper < KartSim.OFF and v > 9.0 and away < 60.0 and s.ground[0] != Track.GRASS and s.ground[1] != Track.GRASS and sin(Time.get_ticks_msec() * 0.011 + r.slot) > -0.2 and randf() < delta * 34.0: glow(s.pos + s.basis * Vector3(0.38 * s.steering_side + randfn(0, 0.05), -0.17, -0.90), s.vel * 0.5 + s.basis.x * s.steering_side * 1.2 + Vector3(0, 0.8, 0), randi_range(2, 5), 1.4)     # What holds it is steel, and drags along in fits and starts

## Water that the tyres throw up: a veil behind the back wheels, and drops when you are close. It hides what is in front of whoever follows.
func _spray(s: KartSim, v: float, water: float, away: float, delta: float) -> void:
	var much := water * clampf((v - 4.0) / 16.0, 0.0, 1.3)
	for side: float in [-1.0, 1.0]:
		var at := s.pos + s.basis.x * side * s.width_r * 0.5 + s.basis.z * (KartSim.B + 0.12); at.y = track.land(at.x, at.z) + 0.05
		if randf() < delta * (22.0 if away < 30.0 else 12.0) * much: puff(at + Vector3(randfn(0, 0.05), randf_range(0.0, 0.10), randfn(0, 0.05)), s.vel * randf_range(0.45, 0.72) + s.basis.x * side * randf_range(0.0, 0.9) + Vector3(randfn(0, 0.3), randf_range(0.7, 1.7), randfn(0, 0.3)), 0.16, 1.25 + 0.6 * much, randf_range(0.55, 1.05), Color(0.74, 0.78, 0.83, 0.17 + 0.24 * much))
		if away < 16.0 and randf() < delta * 26.0 * much: puff(at + Vector3(0, 0.08, 0), s.vel * randf_range(0.5, 0.8) + s.basis.x * side * randf_range(0.0, 1.6) + Vector3(randfn(0, 0.5), randf_range(1.0, 3.4), randfn(0, 0.5)), randf_range(0.007, 0.018), 0.0, randf_range(0.3, 0.6), Color(0.80, 0.86, 0.92, 0.55))

## Bits of bodywork in the colours of whoever was there, and a slap of dust.
func shards(where: Vector3, hard: float, racers: Array[Racer]) -> void:
	for r in racers:
		if r.sim.pos.distance_to(where) > 2.2: continue
		var c: Color = KartView.LIVERIES[r.livery % KartView.LIVERIES.size()][0].srgb_to_linear()
		for n in clampi(int((hard - 4.5) * 1.2), 0, 7): puff(where + Vector3(randfn(0, 0.15), 0.15, randfn(0, 0.15)), r.sim.vel * randf_range(0.3, 0.9) + Vector3(randfn(0, 2.0), randf_range(1.0, 4.5), randfn(0, 2.0)), randf_range(0.012, 0.038), 0.0, randf_range(0.8, 1.8), Color(c * randf_range(0.6, 0.9), 1.0) if n % 3 else Color(0.02, 0.02, 0.022))
	for n in 6: puff(where + Vector3(randfn(0, 0.2), 0.08, randfn(0, 0.2)), Vector3(randfn(0, 1.2), 0.6, randfn(0, 1.2)), 0.22, 1.2, randf_range(0.6, 1.1), Color(0.56, 0.52, 0.45, 0.30))

## What is left of a burst tyre goes its own way: it rolls on down the track, bounces off things, wobbles and falls over.
var _rings: Array = []
var _ring_mesh: TorusMesh
func _loose(at: Vector3, s: KartSim, out: Vector3) -> void:
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new(); _ring_mesh.inner_radius = 0.082; _ring_mesh.outer_radius = 0.139; _ring_mesh.rings = 28; _ring_mesh.ring_segments = 10; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.030, 0.030, 0.032); m.roughness = 0.82; _ring_mesh.material = m
	var n := MeshInstance3D.new(); n.mesh = _ring_mesh; add_child(n); _rings.append({n = n, pos = at + out * 0.22 + Vector3(0, 0.12, 0), vel = s.vel * 1.04 + out * randf_range(0.8, 1.8) + Vector3(0, randf_range(2.6, 3.8), 0), roll = 0.0, lean = 0.0, t = 0.0, bend = randf_range(-0.25, 0.25), hits = 0})
	if _rings.size() > 4: _rings.pop_front().n.queue_free()

func _roll(delta: float, racers: Array[Racer]) -> void:
	for i in range(_rings.size() - 1, -1, -1):
		var q: Dictionary = _rings[i]; q.t += delta; var flat := Vector3(q.vel.x, 0, q.vel.z); var v := flat.length(); var ground := track.land(q.pos.x, q.pos.z); var lying: bool = q.lean > 1.45
		if q.t > 25.0: q.n.queue_free(); _rings.remove_at(i); continue
		q.vel.y -= 9.8 * delta; q.pos += q.vel * delta; var rest := ground + lerpf(0.139, 0.035, clampf(q.lean / 1.5, 0, 1))
		if q.pos.y < rest: q.pos.y = rest; q.vel.y = -q.vel.y * 0.52 if q.vel.y < -0.7 else 0.0; q.vel -= flat * minf(delta * (4.0 if lying else (0.22 if track.surface(q.pos.x, q.pos.z) in [Track.ASPHALT, Track.KERB, Track.PAVED] else 1.1)), 1.0)
		q.vel = q.vel.rotated(Vector3.UP, q.bend * delta * (1.0 + q.lean * 3.0)); q.roll += v / 0.139 * delta
		if v < 3.4: q.lean = move_toward(q.lean, 1.5, delta * (0.5 + q.lean * 3.0))
		for r in racers:      # Karts knock it on
			var d: Vector3 = q.pos - r.sim.pos; if d.length() < 0.95 and q.t > 0.4 and q.t - float(q.get("hit", 0.0)) > 0.4: q.hit = q.t; q.vel = r.sim.vel * 0.9 + Vector3(d.x, 0, d.z).normalized() * 3.0 + Vector3(0, randf_range(1.5, 3.5), 0); q.lean = 0.0; q.bend = randf_range(-0.5, 0.5)
		var ahead := flat / v if v > 0.05 else Vector3.FORWARD; var side := ahead.cross(Vector3.UP); var axis := side.rotated(ahead, q.lean + 0.10 * sin(q.t * 9.0) * clampf(1.5 - q.lean, 0, 1)); var up := axis.cross(ahead).rotated(axis, -q.roll)
		q.n.transform = Transform3D(Basis(axis.cross(up), axis, -up).orthonormalized().scaled_local(Vector3(1, 1.5, 1)), q.pos)

## Steel on asphalt: a stream of sparks that leaves the rim backwards, bounces and glows out.
func _rim(at: Vector3, s: KartSim, side: float, v: float, delta: float) -> void:
	var n := delta * minf(v * 11.0, 190.0) * (0.62 + 0.38 * sin(Time.get_ticks_msec() * 0.013)); var k := int(n) + int(randf() < fposmod(n, 1.0)); var out := s.basis.x * side
	for i in k: puff(at + Vector3(randfn(0, 0.03), 0.02, randfn(0, 0.03)), s.vel * randf_range(0.42, 0.98) + out * randf_range(-0.2, 1.8) + Vector3(randfn(0, 0.5), absf(randfn(0.8, 1.0)), randfn(0, 0.5)), randf_range(0.0035, 0.0065), 0.0, randf_range(0.25, 0.70), Color.WHITE); _p[(_pk - 1 + PUFFS) % PUFFS].hot = true

## The bang: a ball of dust and rags of rubber in all directions.
func _burst(at: Vector3, s: KartSim, i: int) -> void:
	var out := s.basis.x * (-1.0 if i % 2 == 0 else 1.0); _loose(at, s, out)
	for n in 9: puff(at + Vector3(randfn(0, 0.05), 0.10, randfn(0, 0.05)), s.vel * randf_range(0.92, 1.05) + out * randf_range(0.6, 3.2) + Vector3(randfn(0, 0.8), randf_range(0.4, 2.2), randfn(0, 0.8)), 0.24, 1.7, randf_range(0.5, 1.0), Color(0.60, 0.59, 0.57, 0.46))      # Some of it goes along with the kart, so that you see it from the seat
	for n in 24: puff(at + Vector3(randfn(0, 0.10), 0.12, randfn(0, 0.06)), s.vel * randf_range(0.35, 0.7) + out * randf_range(0.2, 3.0) + Vector3(randfn(0, 0.9), randf_range(0.2, 1.6), randfn(0, 0.9)), 0.30, 1.9, randf_range(0.9, 2.1), Color(0.58, 0.57, 0.55, 0.50))
	for n in 26: puff(at + Vector3(0, 0.12, 0), s.vel * randf_range(0.4, 1.0) + out * randf_range(-0.6, 4.0) + Vector3(randfn(0, 1.6), randf_range(0.8, 5.0), randfn(0, 1.6)), randf_range(0.02, 0.085), 0.0, randf_range(1.2, 3.0), Color(0.014, 0.014, 0.015, 1.0))

## The kart is too far away or gone: its marks end where they are.
func _lift(r: Racer) -> void:
	for i in 4: _last.erase([r, i])

## Adds to one tyre's mark. Pieces share their edges, so that it bends with the kart, and it fades in and out.
func _mark(key: Array, at: Vector3, up: Vector3, dark: float, mud: float, wide: float) -> void:
	var l: Variant = _last.get(key)
	if l == null:
		if dark > 0.02: _last[key] = {at = at, side = Vector3.ZERO, dark = 0.0, along = randf() * 50.0, seed = randf(), mud = mud, slot = -1}
		return
	var d: Vector3 = at - l.at; var far := d.length()
	if far > 4.0: _last.erase(key); return
	var least := 0.28 if absf(dark - l.dark) > 0.12 else 0.62
	if far < least: return
	var side := (d / far).cross(up).normalized() * wide; var first: Vector3 = l.side if l.side != Vector3.ZERO else side
	if l.side != Vector3.ZERO and first.normalized().dot(side.normalized()) < 0.2: first = side
	_marks.set_instance_transform(_mk, Transform3D(Basis(first, side, d), l.at)); _marks.set_instance_color(_mk, Color(l.dark, dark, maxf(mud, l.mud), l.seed)); _marks.set_instance_custom_data(_mk, Color(l.along, l.along + far, 0, 0)); _mk = (_mk + 1) % marks_max
	if dark <= 0.02: _last.erase(key)
	else: l.at = at; l.side = side; l.dark = dark; l.along += far; l.mud = mud

func clear_marks() -> void:
	for i in marks_max: _marks.set_instance_color(i, Color(0, 0, 0, 0))
	for q: Dictionary in _rings: q.n.queue_free()
	_rings.clear(); _last.clear(); _mk = 0; _dirt.clear(); _kick.clear(); _flat.clear(); wreck.clear()

## Shows each tyre's wear, heat, dirt and speed on the tyre itself.
func _tyres(r: Racer, delta: float) -> void:
	if r.view == null or r.view.tyre_paint.size() < 4: return
	var s := r.sim; var dirt: Array = _dirt[r]
	for i in 4:
		var m: ShaderMaterial = r.view.tyre_paint[i]; var over := clampf((s.temp[i] - 98.0) / 25.0, 0.0, 1.0); var b: float = m.get_meta("blister", 0.0)
		b = minf(b + over * delta * 0.06, 1.0); 
		# A new tyre is scrubbed dull within a lap, and grains a bit even in a short race that hardly costs any rubber
		var km: float = m.get_meta("km", 0.0) + s.speed() * delta * 0.001
		if s.wear[i] < float(m.get_meta("had", 0.0)) - 0.0001: b = 0.0; km = 0.0
		m.set_meta("km", km); m.set_meta("had", s.wear[i]); var shown := maxf(s.wear[i], 0.16 * (1.0 - exp(-km / 0.35)) + minf(km * 0.045, 0.26))
		m.set_meta("blister", b); m.set_shader_parameter("worn", shown); m.set_shader_parameter("hot", clampf((s.temp[i] - 50.0) / 60.0, 0.0, 1.0)); m.set_shader_parameter("blister", maxf(b, smoothstep(0.55, 0.9, s.wear[i]) * 0.75)); m.set_shader_parameter("dirt", dirt[i]); m.set_shader_parameter("burst", s.puncture[i]); m.set_shader_parameter("grooved", 1.0 if s.wets else 0.0); m.set_shader_parameter("soaked", s.water); m.set_shader_parameter("spin", (s.wheel_l if i < 2 else s.axle) / 60.0)

## Green where you can stay on the gas, amber and red where to slow down.
func line(me: Racer, on: bool) -> void:
	dots.visible = on
	if not on: return
	var v := me.sim.speed(); var first := ceilf((me.s + 5.0) / 2.6) * 2.6; var sky := me.sim.weather; var g := 1.0 if sky == null else minf(sky.here(true, me.sim.wets), 1.0); var pace := track.pace(me.sim.gears); var stops := 7.5 if not me.sim.gears else 10.5
	for i in _dots.instance_count:
		var s := first + i * 2.6; var p := track.place(s, track.at(track.line, s)); var next := track.place(s + 0.8, track.at(track.line, s + 0.8)); var room := s - me.s; var could := sqrt(maxf(v * v - 2.0 * stops * g * room, 0.0)); var limit := (track.at(pace, s) if g > 0.999 else sky.speed(s, g)) * 0.98; var over := clampf((could - limit) / 3.0 + (0.35 if v > limit and could > limit - 2.5 else 0.0), 0.0, 1.0)
		var c := Color(0.12, 0.85, 0.25).lerp(Color(1.0, 0.70, 0.05), minf(over * 2.0, 1.0)).lerp(Color(0.95, 0.10, 0.05), maxf(over * 2.0 - 1.0, 0.0)); c = c * 1.7; c.a = 0.85 * clampf((i + 1) / 4.0, 0.0, 1.0) * clampf((_dots.instance_count - i) / 10.0, 0.0, 1.0)
		var d := (next - p).normalized(); _dots.set_instance_transform(i, Transform3D(Basis.looking_at(d), p + Vector3(0, 0.02, 0))); _dots.set_instance_color(i, c)
