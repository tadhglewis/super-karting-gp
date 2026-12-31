class_name PitBoxes
extends Node3D
## The boxes in the pits. Each kart has one in its own colour, with its number on the ground, a lift in the floor, and a signal beside it: red while you are served, green when you may leave.
## Nobody works there: the lift does it. The signal and the lift are modelled in tools/blender/box_light.py.

signal gun(r: Racer)      ## A wheel nut comes off or goes on

const OFF := 0.34                                ## Metres a wheel comes off to the side
const RISE := 0.32                               ## How far the lift goes up, as in Race
var race: Race
var light := false
var _key := 0
var _look := 0
var _teams: Array[Dictionary] = []
static var _made := {}

func setup(r: Race) -> void: race = r; light = r.world.light

static func livery(r: Racer) -> Array: return KartView.LIVERIES[r.livery % KartView.LIVERIES.size()]

func _mat(c: Color, rough := 0.6) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; return m

func _thing(mesh: Mesh, m: Material, at: Transform3D, far := 90.0, own := Color.WHITE) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = 1; mm.set_instance_transform(0, at); mm.set_instance_custom_data(0, own)
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.visibility_range_end = far; add_child(n)

func _words(size: int, metres: float) -> Label3D:
	var l := Label3D.new(); l.font = load("res://fonts/BarlowCondensed-ExtraBoldItalic.ttf"); l.font_size = size; l.pixel_size = metres / size; l.outline_size = 0; l.shaded = true; l.double_sided = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; l.alpha_cut = Label3D.ALPHA_CUT_DISABLED; return l

## Everything of a box that belongs to its kart. `b` is where the kart stands, its nose to -z.
func _build() -> void:
	for n in get_children(): n.queue_free()
	if _made.is_empty(): var it: Node = Packed.model("signal").instantiate(); for w: String in ["signal", "frame", "bed", "arm"]: _made[w] = (it.get_node(w) as MeshInstance3D).mesh
	_teams.clear(); var far := 38.0 if light else 75.0; var T := race.track; var rear: Mesh = null
	for r in race.racers:
		if r.slot >= race.pits.boxes.size(): continue
		var b := race.pits.boxes[r.slot]; var up := T.normal(b.origin.x, b.origin.z); var c: Array = livery(r); var t := {r = r, box = b, since = 0.0, red = 0.0, green = 0.0}
		var on := func(x: float, z: float) -> Vector3: var p := b * Vector3(x, 0, z); p.y = T.land(p.x, p.z); return p
		var flat := Basis(b.basis.x.slide(up).normalized(), up, b.basis.x.slide(up).normalized().cross(up))
		for q: Array in [[0.0, 1.52, 1.90, 0.34, c[0]], [0.0, 1.30, 1.90, 0.07, c[1]], [0.0, -1.42, 1.90, 0.22, c[0]]]:      # Bands of paint behind the kart and before it
			var n := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(q[2], q[3]); n.mesh = pm; n.material_override = race.world.shader("pad", {tint = q[4], noise = race.world.noise}); n.transform = Transform3D(flat, on.call(q[0], q[1]) + Vector3(0, 0.014, 0)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = 90.0; add_child(n)
		var g := _words(160, 1.25); g.text = str(r.number); g.modulate = Color(0.80, 0.79, 0.75); g.transform = Transform3D(flat * Basis(Vector3.RIGHT, -PI / 2), on.call(0.0, 2.30) + Vector3(0, 0.018, 0)); g.visibility_range_end = 90.0; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.render_priority = -2; add_child(g)
		# A set of fresh wheels and a trolley between this box and the next, out of the way of every line (measured with the karts' own outlines)
		if rear == null: rear = r.view.whole(1)
		var stack: Vector3 = on.call(1.47, 1.02); var rub := KartView.rubber(false)
		for i in 4: var n := MeshInstance3D.new(); n.mesh = rear if i < 2 else r.view.whole(0); n.material_override = rub; n.transform = Transform3D(b.basis * Basis(Vector3.UP, i * 1.3) * Basis(Vector3.BACK, PI / 2), stack + Vector3(sin(i * 2.1) * 0.012, [0.108, 0.322, 0.500, 0.640][i], cos(i * 3.3) * 0.012)); n.visibility_range_end = far; add_child(n)
		_thing(race.world.kit.fuel, race.world.mats.props, Transform3D(b.basis * Basis(Vector3.UP, 1.1 + r.slot), on.call(1.47, -1.22)), far, Color(1.0, 0.55, 0.45, 0.0))
		for q: Array in [[1.47, 1.02, 0.62, 0.62], [1.47, -1.22, 0.62, 0.50], [1.50, -1.92, 0.74, 0.74]]:      # Everything stands on the ground, so the light under it is gone
			var n := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(q[2], q[3]); n.mesh = pm; n.material_override = r.view.blob.material_override; n.transform = Transform3D(flat, on.call(q[0], q[1]) + Vector3(0, 0.020, 0)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = far; add_child(n)
		if r.slot == 0: _thing(race.world.kit.cart, race.world.mats.props, Transform3D(b.basis * Basis(Vector3.UP, 0.2), on.call(-1.95, -0.9)), 90.0)
		var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/signal.gdshader"); paint.set_shader_parameter("noise", race.world.noise); paint.set_shader_parameter("numbers", World.tex("numbers")); paint.set_shader_parameter("paint", c[0]); paint.set_shader_parameter("ink", c[1]); paint.set_shader_parameter("number", r.number % 100); t.paint = paint
		var put := func(what: String) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = _made[what]; n.material_override = paint; add_child(n); n.visibility_range_end = far if what != "signal" else 110.0; return n
		var post: MeshInstance3D = put.call("signal"); post.transform = Transform3D(b.basis * Basis(Vector3.UP, -0.42), on.call(1.50, -1.92))
		for i in 2:      # The light hangs in the air round the lens that is on
			var g2 := ShaderMaterial.new(); g2.shader = load("res://shaders/glow.gdshader"); g2.set_shader_parameter("tone", Color(1.0, 0.10, 0.045) if i == 0 else Color(0.05, 1.0, 0.30)); var h := MeshInstance3D.new(); var hq := QuadMesh.new(); hq.size = Vector2(0.55, 0.55); h.mesh = hq; h.material_override = g2; h.position = post.transform * Vector3(0, 1.278 if i == 0 else 1.042, 0.20); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h.visibility_range_end = 110.0; add_child(h); t["glow%d" % i] = g2
		# The lift: a frame let into the ground, and a plate on two crossed pairs of arms
		var frame: MeshInstance3D = put.call("frame"); frame.transform = Transform3D(flat, on.call(0.0, 0.0) + Vector3(0, 0.012, 0)); frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.lift = {bed = put.call("bed"), legs = [put.call("arm"), put.call("arm"), put.call("arm"), put.call("arm")]}; _teams.append(t)

func update(delta: float, eye: Vector3) -> void:
	if race.pits == null: return
	_look -= 1
	if _look < 0:
		_look = 20; var k := hash(race.racers.map(func(r: Racer) -> Array: return [r.slot, r.livery, r.number, r.get_instance_id()]))
		if k != _key: _key = k; _build()
	for t in _teams:
		var last: Racer = t.get("pulled"); if last and (not is_instance_valid(last.view) or last.pit != Racer.SERVICE):
			t.pulled = null; if is_instance_valid(last.view): last.view.pulled.fill(0.0)
		var b: Transform3D = t.box; if b.origin.distance_squared_to(eye) > 8100.0: continue
		var r: Racer = null
		for o in race.racers: if o.pit in [Racer.PARKING, Racer.SERVICE] and race.pits.boxes[race.box_of(o)].origin.is_equal_approx(b.origin) and (r == null or o.pit == Racer.SERVICE): r = o
		var here := r != null and r.pit == Racer.SERVICE and is_instance_valid(r.view) and race.phase != Race.WAITING; t.since = t.since + delta if here else 0.0
		var known: bool = here and r.who != Racer.REMOTE; var now := r.step_now() if known else Vector2.ZERO; var ready: bool = here and (now.x >= r.steps.size() - 1 if known else t.since > 6.5)      # What a kart from elsewhere needs, only its own browser knows
		# Red as soon as a kart is on its way in, green when it may go
		var red := 1.0 if r != null and not ready else 0.0; var green := 1.0 if ready else 0.0; t.red = move_toward(t.red, red, delta * 9.0); t.green = move_toward(t.green, green, delta * 9.0)
		t.paint.set_shader_parameter("red", t.red); t.paint.set_shader_parameter("green", t.green); t.glow0.set_shader_parameter("on", t.red * 0.8); t.glow1.set_shader_parameter("on", t.green * 0.8)
		# The lift stands under the kart as high as the kart hangs
		var high := 0.0; if here: high = clampf(r.view.position.y - race.track.land(b.origin.x, b.origin.z) - KartSim.height(), 0.0, RISE)
		var bed: Node3D = t.lift.bed; var lie: Vector3 = b.origin; lie.y = race.track.land(b.origin.x, b.origin.z); var base := Basis(b.basis.x, Vector3.UP, b.basis.z); bed.transform = Transform3D(base, lie + Vector3(0, 0.030 + high, 0))
		for i in 4: var bar: Node3D = t.lift.legs[i]; bar.visible = high > 0.02; bar.transform = Transform3D(base * Basis(Vector3.RIGHT, asin(clampf(high / 0.83, 0.0, 0.9)) * (1.0 if i % 2 else -1.0)), lie + b.basis.x * (0.17 + 0.03 * (i % 2)) * (1.0 if i < 2 else -1.0) + Vector3(0, 0.012 + high * 0.5, 0))
		if not known: continue
		# One wheel after the other comes off to the side, and a new one goes on
		var wheel := -1; var off := false; if now.x < r.steps.size() and r.steps[now.x].what == "wheel": wheel = r.steps[now.x].which; off = now.y < r.steps[now.x].long - Race.ON
		var at := wheel * 2 + int(off) if wheel >= 0 else -1; if at != int(t.get("at", -1)): t.at = at; if at >= 0: gun.emit(r)
		t.pulled = r
		for i in 4: r.view.pulled[i] = move_toward(r.view.pulled[i], OFF if i == wheel and off else 0.0, absf(delta) * (1.6 if off else 2.8))
