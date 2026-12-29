class_name Backfire
extends Node3D
## Shut the gas at high revs and what is left of the fuel burns in the pipe: pops, a tongue of flame, a wisp of smoke.
## Everything follows from throttle, revs and speed, so karts driven elsewhere do it too. The pipe must fill up again first, so it does not happen in every corner.

signal pop(r: Racer, hard: float)

const TIP := Vector3(-0.200, 0.025, 0.600)      ## The end of the silencer, in the kart's axes
const WAY := Vector3(-0.80, 0.16, 0.56)         ## Where it blows, bent back by the wind
const REVS := 7000.0      ## Small pops from here on
const HIGH := 11000.0     ## and flames from here
const FILL := 2.4        ## Seconds of full gas until it can happen again
const MANY := 24
var _at: MultiMesh
var _fires: Array[Dictionary] = []
var _k := 0
var _of := {}            ## Per kart: how full the pipe is, the gas a moment ago, and the pops still to come
var fx: Effects

func setup(e: Effects) -> void:
	fx = e; var q := QuadMesh.new(); q.size = Vector2.ONE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/flame.gdshader"); m.set_shader_parameter("noise", World.tex("noise")); m.render_priority = 3
	_at = MultiMesh.new(); _at.transform_format = MultiMesh.TRANSFORM_3D; _at.use_custom_data = true; _at.mesh = q; _at.instance_count = MANY
	for i in MANY: _at.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0))); _fires.append({t = 9.0, life = 0.1})
	var n := MultiMeshInstance3D.new(); n.multimesh = _at; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-400, -60, -400), Vector3(800, 120, 800)); add_child(n)

func clear() -> void: _of.clear()

func _fire(r: Racer, hard: float, glow: bool, way: Vector3) -> void:
	_fires[_k] = {t = 0.0, life = randf_range(0.09, 0.13) + 0.07 * hard, r = r, hard = hard, glow = glow, seed = randf(), way = way}; _k = (_k + 1) % MANY

## One bang, 0 to 1.
func bang(r: Racer, hard: float) -> void:
	pop.emit(r, hard); var s := r.sim
	if not is_instance_valid(r.view): return
	for i in 1 + int(hard > 0.5): _fire(r, hard * randf_range(0.8, 1.1), false, (WAY + Vector3(randfn(0, 0.10), randfn(0, 0.07), randfn(0, 0.10))).normalized())
	_fire(r, hard, true, WAY); var tip := s.pos + s.basis * TIP; var blow := s.basis * WAY
	for i in 1 + int(hard * 2.5): fx.puff(tip + blow * 0.12 * i, s.vel * 0.72 + blow * randf_range(1.2, 2.6), 0.09, 0.75, randf_range(0.4, 0.8), Color(0.34, 0.33, 0.32, 0.10 + 0.14 * hard))
	if hard > 0.7: fx.glow(tip, s.vel * 0.85 + blow * 3.5, int(hard * 6.0))

func update(delta: float, racers: Array[Racer], eye: Vector3) -> void:
	for r in racers:
		var s := r.sim; var o: Dictionary = _of.get_or_add(r, {full = 0.0, gas = 0.0, next = [], had = 0.0, shut = -1.0, revs = 0.0, gear = 1}); var revs := s.revs(); var gas := s.throttle
		if r.pit != Racer.TRACK or s.held or s.pos.distance_squared_to(eye) > 4900.0: o.full = 0.0; o.next = []; o.gas = gas; o.shut = -1.0; continue
		if gas > 0.7 and revs > REVS: o.full = minf(o.full + delta / FILL * (0.6 + 0.8 * clampf((revs - REVS) / 7000.0, 0.0, 1.0)), 1.0)
		if gas > 0.6: o.next = []
		# The gas goes from open to shut, quickly
		o.had = maxf(o.had - delta * 1.8, gas)
		if gas < 0.12 and o.gas >= 0.12 and o.had > 0.35 and revs > REVS and o.full > 0.40: o.shut = 0.09; o.revs = revs
		# A moment later it is clear whether you braked or only lifted. Braking hard is what makes it bang
		if o.shut >= 0.0:
			o.shut -= delta
			if gas > 0.3: o.shut = -1.0
			elif o.shut < 0.0: _plan(o, s, o.revs)
		o.gas = gas
		# A gear down under braking: now and then the pipe answers
		if s.gear < o.gear and s.brake > 0.2 and o.full > 0.35 and randf() < 0.05: o.next.append([0.03, randf_range(0.25, 0.6)]); o.full *= 0.3
		o.gear = s.gear
		# An engine that was hit misses now and then with the gas on
		if s.engine > 0.35 and gas > 0.5 and revs > 7000.0 and randf() < delta * 0.7 * s.engine: o.next.append([0.0, randf_range(0.2, 0.55)])
		var i := 0
		while i < o.next.size():
			o.next[i][0] -= delta
			if o.next[i][0] <= 0.0: bang(r, o.next[i][1]); o.next.remove_at(i)
			else: i += 1
	for i in MANY:
		var f := _fires[i]
		if f.t >= f.life: continue
		f.t += delta; var r: Racer = f.r; var a: float = f.t / f.life
		if a >= 1.0 or not is_instance_valid(r.view): f.t = 9.0; _at.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0))); continue
		var v := r.view.global_transform; var l: float = (0.13 + 0.34 * f.hard) * (0.55 + 0.45 * minf(a * 5.0, 1.0)); var w: float = 0.09 + 0.13 * f.hard
		var x: Vector3 = v.basis * f.way * l; var y: Vector3 = Vector3.UP * (w if not f.glow else 0.35 + 0.75 * f.hard); _at.set_instance_transform(i, Transform3D(Basis(x, y, x.cross(y).normalized() * 0.1), v * (TIP + (WAY * 0.10 if f.glow else Vector3.ZERO)))); _at.set_instance_custom_data(i, Color(a, f.seed, 0.45 + 0.55 * f.hard, 1.0 if f.glow else 0.0))

## How it goes this time: mostly one or two soft pops, sometimes a rattle, and now and then a real bang.
func _plan(o: Dictionary, s: KartSim, revs: float) -> void:
	var force: float = o.full * (0.55 + 0.45 * smoothstep(REVS, 14500.0, revs)); var high := smoothstep(HIGH - 1500.0, HIGH + 2500.0, revs); var braked := clampf(s.brake / 0.5, 0.0, 1.0)
	if randf() > 0.08 + 0.12 * force + (0.28 + 0.26 * force) * braked * (1.0 if not s.gears else 0.5): o.full *= 0.6; return
	var t := randf_range(0.0, 0.05); var n := 1 + int(randf() * (1.3 + 2.0 * force)); var big := randf() < (0.22 + 0.30 * braked) * force * high
	for i in n:
		var hard := randf_range(0.18, 0.50) * (0.6 + 0.6 * force) * lerpf(0.62, 1.0, high); if big and i == (0 if n < 3 else 1): hard = randf_range(0.75, 1.0)
		o.next.append([t, hard]); t += randf_range(0.05, 0.13) if randf() < 0.65 else randf_range(0.16, 0.34)
	o.full = 0.0
