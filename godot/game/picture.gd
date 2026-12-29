class_name Picture
extends Node
## How the picture is made: four levels, one chosen by itself, and everything the graphics card has to prepare is prepared before you drive.
##
## Only the resolution may change during a race. Anything else (shadows, edges) makes the graphics card build its programs again, and in a browser that stands still for seconds.
## Godot's own `scaling_3d_scale` does that too: below 1 the web renderer moves the tone curve to a later step, so every program is built again, and highlights are cut off at 1 on the way.
## So the race is drawn in a viewport of its own, always at scale 1, and that viewport gets smaller.

const NAMES := ["Low", "Medium", "High", "Ultra"]
## Pixels in millions, edge smoothing, shadow map, how far shadows go, splits, how far the grass goes, glow, sharpening
const LEVELS := [
	{mp = 0.95, msaa = Viewport.MSAA_DISABLED, map = 1024, far = 36.0, split = 0, grass = 0.0, glow = 0.0, sharp = 0.35},
	{mp = 1.9, msaa = Viewport.MSAA_2X, map = 2048, far = 55.0, split = 1, grass = 32.0, glow = 1.0, sharp = 0.45},
	{mp = 3.7, msaa = Viewport.MSAA_4X, map = 4096, far = 80.0, split = 2, grass = 48.0, glow = 1.0, sharp = 0.38},
	{mp = 99.0, msaa = Viewport.MSAA_4X, map = 8192, far = 130.0, split = 2, grass = 75.0, glow = 1.0, sharp = 0.25}]
var world: World
var level := 2
var auto := true
var ease := 1.0            ## Automatic only: takes the resolution down a little when frames come late, and back up when they don't
var fps := 60.0
var tired := 0              ## How often this level was too much for the device in a race, with the fewest pixels already
var _times := PackedFloat32Array()
var _good := 0
var _first := 0.0         ## How long a frame took before the resolution went down
var _helps := true        ## Fewer pixels make it quicker. When the karts or the calls are what takes long, they only make it blurry
var view := SubViewport.new()
var _show := TextureRect.new()

func _init() -> void:
	view.size = Vector2i(320, 180); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.audio_listener_enable_3d = true; view.gui_disable_input = true; view.msaa_3d = Viewport.MSAA_DISABLED; add_child(view)
	var l := CanvasLayer.new(); l.layer = -10; add_child(l); _show.set_anchors_preset(Control.PRESET_FULL_RECT); _show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _show.stretch_mode = TextureRect.STRETCH_SCALE
	_show.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; _show.mouse_filter = Control.MOUSE_FILTER_IGNORE; _show.texture = view.get_texture(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/show.gdshader"); _show.material = m; l.add_child(_show)
func _ready() -> void: get_tree().root.disable_3d = true

## Where a place in the world is on the screen.
static func on_screen(cam: Camera3D, p: Vector3) -> Vector2: return cam.unproject_position(p) / Vector2(cam.get_viewport().size) * cam.get_tree().root.get_visible_rect().size

func use(l: int, by_itself: bool) -> void:
	level = clampi(l, 0, 3); auto = by_itself; ease = 1.0; tired = 0; var q: Dictionary = LEVELS[level]; var vp := view; var sun := world.sun
	_show.material.set_shader_parameter("smooth_edges", 1.0 if q.msaa == Viewport.MSAA_DISABLED else 0.0); vp.msaa_3d = q.msaa; RenderingServer.directional_shadow_atlas_set_size(q.map, q.map <= 2048); sun.shadow_enabled = not world.light
	sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][q.split]; sun.directional_shadow_max_distance = q.far
	if q.split == 1: sun.directional_shadow_split_1 = 0.16
	else: sun.directional_shadow_split_1 = 0.045 * 80.0 / q.far
	world.detail(level, q.grass); Effects.much = [0.5, 0.7, 1.0, 1.0][level]; KartView.plain_shadows = level == 0
	vp.mesh_lod_threshold = [2.0, 1.4, 1.0, 0.6][level]; world.grade.material.set_shader_parameter("cost", q.glow); resize()

## As many pixels as the level allows. A big, fine screen gets a little less than all of them, and the last step sharpens what is left.
func resize() -> void:
	var s := Vector2(get_window().size); var most := sqrt(LEVELS[level].mp * 1e6 / maxf(s.x * s.y, 1.0)); var k := clampf(minf(most, 1.0) * ease, 0.4, 1.0); var to := Vector2i((s * k).round()).max(Vector2i(64, 64))
	if view.size != to: view.size = to
	world.grade.material.set_shader_parameter("sharp", lerpf(LEVELS[level].sharp, 0.55 if level > 0 else 0.4, clampf((1.0 - k) * 1.4, 0.0, 1.0)))

func label() -> String: return "%s, %d × %d" % [NAMES[level], view.size.x, view.size.y]

## A new race can be a lighter one, so it gets another chance to look sharp.
func fresh() -> void: _times.clear(); _good = 0; _helps = true; ease = 1.0; resize()

## Called every frame of a race. One long frame says nothing about the graphics card, so it looks at the middle one of many.
func watch(delta: float) -> void:
	_times.append(delta)
	if _times.size() < 90: return
	_times.sort(); var mid := _times[45]; var late := _times[75]; _times.clear(); fps = 1.0 / maxf(mid, 0.0001)
	if not auto: return
	if mid > 1.0 / 50.0 and not _helps: tired += 1
	elif mid > 1.0 / 50.0 and ease < 0.72 and mid > _first * 0.92: _helps = false; ease = 0.9; _good = 0; resize()
	elif mid > 1.0 / 50.0:
		if ease == 1.0: _first = mid
		tired += int(ease <= 0.56); ease = maxf(ease * clampf(sqrt(1.0 / 56.0 / mid), 0.82, 0.96), 0.55); _good = 0; resize()
	elif late < 1.0 / 56.0 and ease < 1.0:
		_good += 1
		if _good >= 8: _good = 0; ease = minf(ease * 1.05, 1.0); resize()

## Shows the whole track, every effect and every kart once behind the yellow screen, so that nothing is new to the graphics card later on.
func warm(cam: Camera3D, race: Race, effects: Effects, step: Callable) -> void:
	var t := world.track; var was := cam.global_transform; var kinds: Array[Racer] = []
	var own := race.racers.is_empty()      # Not when a race is only paused
	if own:
		for i in 3: race.add(Racer.COMPUTER, "warm", i + 1, i, i)
		race.racers[0].view.with_screen(); race.line_up()
		var set_up := [race.laps, race.safety, race.practice, race.session]; race.laps = 5; race.safety = true; race.practice = false; race.session = 0; race.guide.ready(); race.laps = set_up[0]; race.safety = set_up[1]; race.practice = set_up[2]; race.session = set_up[3]
	kinds.assign(race.racers.slice(0, 2) if own else race.racers)
	var guide: KartView = race.guide.car.view if own and race.guide.car else null
	if guide: guide.visible = true; guide.update(race.guide.car.sim, 0.016); race.guide.lamps(0.1, true)
	if own: race.racers[2].view.visible = false; _hold(race)
	for r in kinds: r.view.visible = true; r.view.update(r.sim, 0.016)
	if own: kinds[1].sim.puncture[2] = 1.0; kinds[1].sim.wear[3] = 0.9; kinds[1].sim.bumper = 0.6; world.start_lights(5)
	for f in race.world.panels: f.mat.set_shader_parameter("flag", 3)
	world.air.warm(true)
	world.look_from(Vector3(0, 500, 0)); var spots := 16; view.size = Vector2i(384, 216)      # The programs are the same for a small picture
	for i in spots:
		var s := t.length * i / spots; var p := t.place(s, 0.0) + Vector3(0, 1.6, 0); cam.global_position = p; cam.look_at(t.place(s + 14.0, (3.0 if i % 2 else -3.0)) + Vector3(0, 1.0, 0)); cam.fov = 95.0
		if not own: await step.call(float(i) / spots); continue
		var k := kinds[i % 2]; k.sim.reset(t.place(s + 5.0, 0.6), t.heading(s + 5.0) + i); k.view.bare_head = i % 3 == 0; k.view.update(k.sim, 0.016, 5.0); k.view.transform = Transform3D(k.sim.basis, k.sim.pos)
		var at := k.sim.pos
		if guide: guide.transform = Transform3D(k.sim.basis, t.place(s + 7.0, -1.2))
		effects.puff(at, Vector3.UP, 0.4, 1.0, 1.0, Color(0.8, 0.8, 0.8, 0.4)); effects.sparks(at, 8.0); effects.shards(at, 8.0, kinds)
		if i == 2: effects._burst(at, k.sim, 1)
		effects.update(0.016, kinds, p); effects.dots.visible = true; await step.call(float(i) / spots)
	cam.global_transform = was; world.air.warm(false); resize()
	if not own: return
	for f in race.world.panels: f.mat.set_shader_parameter("flag", 0)
	effects.clear_marks(); effects.dots.visible = false; world.start_lights(0); race.clear()

## Godot throws a program away with the last material that uses it, and would build it again for the next race. So one of each kind stays.
var _held: Array[Material] = []
func _hold(all: Node) -> void:
	for n: Node in all.find_children("*", "GeometryInstance3D", true, false):
		var list: Array[Material] = [(n as GeometryInstance3D).material_override]
		if n is MeshInstance3D and n.mesh: for i in n.mesh.get_surface_count(): list.append(n.mesh.surface_get_material(i))
		for m in list:
			if not m is BaseMaterial3D: continue
			var one: BaseMaterial3D = m.duplicate(); one.albedo_texture = null
			if not _held.any(func(o: BaseMaterial3D) -> bool: return o.shading_mode == one.shading_mode and o.transparency == one.transparency and o.cull_mode == one.cull_mode and o.emission_enabled == one.emission_enabled and o.vertex_color_use_as_albedo == one.vertex_color_use_as_albedo and o.vertex_color_is_srgb == one.vertex_color_is_srgb and o.disable_receive_shadows == one.disable_receive_shadows and o.no_depth_test == one.no_depth_test): _held.append(one)

## Which level this machine can hold: draws the grid a few times and counts. The clock of a browser stops at 60 a second, so only slow ones show.
## A phone starts at Medium, and gets Low when it can't keep up.
func pick(step: Callable) -> int:
	var n := 0; var t := PackedFloat32Array(); var last := Time.get_ticks_usec()
	while n < 26: await step.call(1.0); var now := Time.get_ticks_usec(); t.append((now - last) / 1e6); last = now; n += 1
	t.sort(); var mid := t[13]; return level if mid < 0.021 else (1 if mid < 0.034 and level > 1 else 0)
