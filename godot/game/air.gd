class_name Air
extends Node3D
## The hour and the weather as you see them: where the sun stands, the sky, floodlights at night, clouds, falling rain. How wet it is comes from Weather.
##
## Only numbers change during a race. The one costly thing is the light that comes from the sky, so that follows the clouds in a few steps.

const STEPS := 6
## The sun's glow in the fog never goes below this, which nobody can see. Up to 0.001 Godot counts it as off and changes to programs without it, so it builds every one again: more than a second of standing still on a phone. tools/builds.py finds such things
const GLOW_ON := 0.002
## One for each of Weather.HOURS. at: where the photo has its sun; from: where ours stands; lit: how bright what has no lighting of its own is, next to the afternoon; opacity: how dark shadows are
const HOURS: Array[Dictionary] = [
	{photo = "sky", at = 0.607, from = World.SUN_FROM, colour = Color(1.0, 0.82, 0.60), power = 2.35, gain = 0.62, ambient = 3.6, exposure = 1.55, fog = Color(0.80, 0.70, 0.58), thick = 0.30, cold = Vector3(0.98, 0.93, 0.88), warm = Vector3(1.45, 1.12, 0.78), lit = Vector3.ONE, opacity = 0.84},
	{photo = "sky_morning", at = 0.601, from = Vector3(0.80, 0.27, -0.34), colour = Color(1.0, 0.78, 0.58), power = 1.75, gain = 0.66, ambient = 3.6, exposure = 1.60, fog = Color(0.72, 0.68, 0.70), thick = 0.52, cold = Vector3(0.72, 0.74, 0.82), warm = Vector3(1.50, 1.05, 0.72), lit = Vector3(0.86, 0.85, 0.88), opacity = 0.84},
	{photo = "sky_midday", at = 0.595, from = Vector3(0.30, 0.86, 0.42), colour = Color(1.0, 0.95, 0.87), power = 2.25, gain = 0.86, ambient = 3.2, exposure = 1.34, fog = Color(0.66, 0.72, 0.80), thick = 0.22, cold = Vector3(0.82, 0.90, 1.02), warm = Vector3(0.95, 0.97, 1.0), lit = Vector3(1.05, 1.06, 1.10), opacity = 0.86},
	{photo = "sky_sunset", at = 0.605, from = Vector3(-0.90, 0.135, -0.10), colour = Color(1.0, 0.54, 0.27), power = 2.0, gain = 0.62, ambient = 3.5, exposure = 1.65, fog = Color(0.72, 0.46, 0.36), thick = 0.42, cold = Vector3(0.62, 0.48, 0.56), warm = Vector3(1.70, 0.86, 0.38), lit = Vector3(0.80, 0.66, 0.60), opacity = 0.80},
	{photo = "sky_night", at = 0.599, from = Vector3(-0.30, 0.90, 0.32), colour = Color(0.90, 0.95, 1.0), power = 1.75, gain = 0.075, ambient = 3.8, exposure = 1.85, fog = Color(0.030, 0.036, 0.052), thick = 0.80, cold = Vector3(0.035, 0.042, 0.062), warm = Vector3(0.05, 0.055, 0.07), lit = Vector3(0.30, 0.32, 0.36), opacity = 0.62}]
var world: World
var hour := 0
var weather: Weather
var _sky: ShaderMaterial
var _rain: MultiMeshInstance3D
var _drops: ShaderMaterial
var _lamps: MultiMeshInstance3D       ## The glare of the floodlights
var _step := -1
var _clock := 0.0         ## Rain goes by this
var _held := -1.0
var _was := Vector3.ZERO

func setup(w: World, masts: Array) -> void:
	world = w; _sky = w.env.sky.sky_material
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = w._tree(); mm.instance_count = 2200 if w.light else 7000; var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_drops = w.shader("rain"); _rain = MultiMeshInstance3D.new(); _rain.multimesh = mm; _rain.material_override = _drops; _rain.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 400, 1800)); _rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_rain)
	_floods(masts); look(0, null)

## Everything on, so that the graphics card sees it before the race.
func warm(on: bool) -> void: _rain.visible = on or (weather != null and not weather.dry()); _lamps.visible = on or hour == 4

## Drops and the rings they make go by the time of a replay. Below 0: on with the race, as always.
func hold(t: float) -> void: _held = t

## Sets the hour, and the weather to follow. Without weather it is dry.
func look(what: int, sky: Weather) -> void:
	hour = clampi(what, 0, HOURS.size() - 1); weather = sky; var h := HOURS[hour]; var from: Vector3 = h.from; var sun := world.sun; var env := world.env; if hour == 4 and not world.street.is_empty(): from = Vector3(-0.20, 1.0, 0.16)
	from = from.normalized(); _mirror(from)
	sun.look_at_from_position(from, Vector3.ZERO); sun.light_color = (h.colour as Color).lerp(HOURS[2].colour, _white()) if hour != 4 or world.street.is_empty() else Color(1.0, 0.80, 0.58); env.ambient_light_energy = h.ambient; env.tonemap_exposure = h.exposure
	var way := atan2(from.x, -from.z) / TAU + 0.5; _sky.set_shader_parameter("photo", Packed.picture("res://art/%s.png" % h.photo)); _sky.set_shader_parameter("clouds", World.tex("sky_rain")); _sky.set_shader_parameter("turn", h.at - way); _sky.set_shader_parameter("turn2", 0.254 - way); _sky.set_shader_parameter("gain", h.gain); _sky.set_shader_parameter("sun_at", from)
	_sky.set_shader_parameter("lit", 1.0 if hour != 4 else 1.6); _sky.set_shader_parameter("grey", _grey()); _sky.set_shader_parameter("haze_cold", (h.cold as Vector3).lerp(HOURS[2].cold, _white())); _sky.set_shader_parameter("haze_warm", (h.warm as Vector3).lerp(HOURS[2].warm, _white()))
	var wet: PackedVector4Array = PackedVector4Array(); wet.resize(12)
	if sky: for i in mini(sky.pools.size(), 12): wet[i] = sky.pools[i]
	for m: String in ["track", "ground"]: world.mats[m].set_shader_parameter("pools", wet)
	for m: ShaderMaterial in world.sunny: m.set_shader_parameter("sun_at", from); m.set_shader_parameter("sun_way", from)
	_step = -1; warm(false); update(0.0, null)

## How far the afternoon goes towards midday on this circuit
func _white() -> float: return world.track.white if hour == 0 else 0.0

func _grey() -> Vector3:
	match hour:
		1: return Vector3(0.62, 0.62, 0.64)
		3: return Vector3(0.50, 0.43, 0.42)
		4: return Vector3(0.060, 0.066, 0.080)
	return Vector3(0.84, 0.84, 0.86)

## Nobody calls this while a race is paused, so the rain stands still in the air. That is why it doesn't go by TIME, which runs on.
func update(delta: float, cam: Camera3D) -> void:
	_clock = fmod(_clock + delta, 3600.0) if _held < 0.0 else _held; RenderingServer.global_shader_parameter_set("rain_clock", _clock)
	if cam: world.look_from(cam.global_position)
	var h := HOURS[hour]; var c := 0.0; var rain := 0.0; var film := 0.0; var line := 0.0; var env := world.env
	if weather and not weather.dry(): c = weather.cloud; rain = weather.rain; film = weather.film; line = weather.line
	var night := 1.0 if hour == 4 else 0.0; var g := _grey()
	world.sun.light_energy = lerpf(h.power, h.power * (0.92 if night > 0.5 else 0.0), c); world.sun.shadow_opacity = h.opacity * (1.0 - 0.45 * c * (1.0 - night))      # Floodlights don't care about clouds
	RenderingServer.global_shader_parameter_set("night", night); RenderingServer.global_shader_parameter_set("sky_wet", Vector4(line, film, rain, smoothstep(0.02, 0.35, film))); RenderingServer.global_shader_parameter_set("sky_day", Vector4(1.0 if hour == 0 else 0.0, night, c, 0.0))
	RenderingServer.global_shader_parameter_set("daylight", (h.lit as Vector3).lerp((h.lit as Vector3) * (1.0 if night > 0.5 else 0.62), c))
	var grey := Color(g.x, g.y, g.z) * 0.80; env.fog_light_color = (h.fog as Color).lerp(HOURS[2].fog, _white()).lerp(grey, c); env.fog_density = lerpf(h.thick * world.track.haze, 0.62, c * 0.5) + 0.22 * rain * (1.0 - night); env.fog_depth_end = lerpf(900.0, 420.0, rain); env.fog_sun_scatter = maxf(0.25 * (1.0 - c) * (1.0 - night), GLOW_ON)
	env.tonemap_exposure = h.exposure * (1.0 + (0.22 if night < 0.5 else 0.30) * c)      # The eye opens up when it gets dark
	var to := roundi(c * STEPS)
	if to != _step: _step = to; _sky.set_shader_parameter("covered", float(to) / STEPS)
	if cam and _rain.visible: var p := cam.global_position; if delta > 0.0: var v := (p - _was) / delta; _drops.set_shader_parameter("going", v if v.length() < 60.0 else Vector3.ZERO)
	if cam: _was = cam.global_position; _wait -= delta; if night > 0.5 and _wait <= 0.0: _wait = 0.4; _mirror(_was)

## The twelve lamps nearest to the camera, for their streaks on a wet road.
var _wait := 0.0
func _mirror(at: Vector3) -> void:
	var near := _heads.duplicate(); near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(at) < b.distance_squared_to(at)); var heads := PackedVector4Array(); heads.resize(12)
	for i in mini(near.size(), 12): heads[i] = Vector4(near[i].x, near[i].y, near[i].z, 1.0)
	world.mats.track.set_shader_parameter("heads", heads); world.mats.track.set_shader_parameter("lamp_tone", Vector3(0.85, 0.92, 1.0) if world.street.is_empty() else Vector3(1.5, 0.92, 0.42))

## How much light the masts throw where, as a small picture for the shaders, and a glare at each. Without masts of its own a track gets lamps along the road.
func _floods(masts: Array) -> void:
	var t := world.track; var box := t.window; var size := Vector2i(ceili(box.z / 2.5), ceili(box.w / 2.5)); var img := Image.create(size.x, size.y, false, Image.FORMAT_L8); var at: Array[Vector3] = []; var reach := 46.0
	for p in world.street: at.append(p)
	if not at.is_empty(): reach = 15.0
	for p: Array in masts: at.append(Vector3(p[0], t.land(p[0], -p[1]) + p[2], -p[1]))
	_heads = at.duplicate(); var town := not world.street.is_empty()
	if at.is_empty():
		reach = 26.0
		for i in int(t.length / 30.0): at.append(t.place(i * 30.0, 0.0) + Vector3(0, 7, 0))
	var sum := PackedFloat32Array(); sum.resize(size.x * size.y)
	for p in at:
		var u := (p.x - box.x) / 2.5; var v := (-p.z - box.y) / 2.5; var far := ceili(reach * 1.6 / 2.5)
		for y in range(maxi(int(v) - far, 0), mini(int(v) + far, size.y)): for x in range(maxi(int(u) - far, 0), mini(int(u) + far, size.x)):
			var d := Vector2(x - u, y - v).length() * 2.5 / reach; sum[y * size.x + x] += maxf(1.0 / (1.0 + 3.2 * d * d) - 0.11, 0.0)
	# The road itself is never quite dark: that is what the lamps are aimed at
	for i in range(0, t.n, 3):
		var x := int((t.points[i].x - box.x) / 2.5); var y := int((-t.points[i].z - box.y) / 2.5)
		for a in range(-3, 4): for b in range(-3, 4): var q := Vector2i(x + a, y + b); if q.x > 0 and q.y > 0 and q.x < size.x - 1 and q.y < size.y - 1: sum[q.y * size.x + q.x] = maxf(sum[q.y * size.x + q.x], (0.36 if world.street.is_empty() else 0.40) * smoothstep(4.6, 1.5, Vector2(a, b).length()))
	var bytes := PackedByteArray(); bytes.resize(sum.size())
	for i in sum.size(): bytes[i] = int(255.0 * minf(1.0 - exp(-sum[i] * 1.5), 1.0))
	for x in size.x: bytes[x] = 0; bytes[(size.y - 1) * size.x + x] = 0
	for y in size.y: bytes[y * size.x] = 0; bytes[y * size.x + size.x - 1] = 0
	img.set_data(size.x, size.y, false, Image.FORMAT_L8, bytes); _picture = ImageTexture.create_from_image(img)
	RenderingServer.global_shader_parameter_set("flood", _picture); RenderingServer.global_shader_parameter_set("flood_box", Vector4(box.x, box.y, size.x * 2.5, size.y * 2.5))
	var card := QuadMesh.new(); card.size = Vector2(7.0, 7.0) if not town else Vector2(2.6, 2.6); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = card; mm.instance_count = _heads.size()
	for i in _heads.size(): mm.set_instance_transform(i, Transform3D(Basis(), _heads[i]))
	_lamps = MultiMeshInstance3D.new(); _lamps.multimesh = mm; _lamps.material_override = world.shader("glow", {on = 1.0, tone = Vector3(1.6, 1.7, 1.85) if not town else Vector3(1.7, 1.05, 0.48)}); _lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_lamps)
var _picture: ImageTexture
var _heads: Array[Vector3] = []
