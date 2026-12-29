class_name PitBoxes
extends Node3D
## The boxes in the pits. Each kart has one in its own colour, with its number on the ground, a lift in the floor, and a board on an arm that comes down in front of it and goes up when it may leave.
## Nobody works there: the lift does it.

signal gun(r: Racer)      ## A wheel nut comes off or goes on

const POLE := [Vector3(0.04, 1.0, 0.0), Vector3(0.94, 0.02, -0.34)]      ## Which way the arm points, waiting and at work
const LONG := 1.36                               ## From the hinge to the middle of the board
const HINGE := 0.62
const RISE := 0.32                               ## How far the lift goes up, as in Race
var race: Race
var light := false
var _key := 0
var _look := 0
var _teams: Array[Dictionary] = []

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
	_teams.clear(); var far := 38.0 if light else 75.0; var T := race.track; var paint := PlaneMesh.new(); var rear: Mesh = null
	var pole := CylinderMesh.new(); pole.top_radius = 0.014; pole.bottom_radius = 0.014; pole.height = LONG + 0.40; pole.radial_segments = 8; pole.rings = 1; var plate := BoxMesh.new(); plate.size = Vector3(0.50, 0.50, 0.014); var steel := _mat(Color(0.75, 0.75, 0.74), 0.4); steel.metallic = 0.6
	for r in race.racers:
		if r.slot >= race.pits.boxes.size(): continue
		var b := race.pits.boxes[r.slot]; var up := T.normal(b.origin.x, b.origin.z); var c: Array = livery(r); var t := {r = r, box = b, work = 0.0, board = 0.0, yaw = 0.0, since = 0.0, was = 0, side = [0.0, 0.0], done = 0, say = ""}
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
		if r.slot == 0: _thing(race.world.kit.cart, race.world.mats.props, Transform3D(b.basis * Basis(Vector3.UP, 0.2), on.call(-1.95, -0.9)), 90.0)
		var post := Node3D.new(); add_child(post); post.transform = Transform3D(b.basis, on.call(1.50, -1.92)); t.post = post
		var leg := MeshInstance3D.new(); var lm := BoxMesh.new(); lm.size = Vector3(0.11, HINGE + 0.10, 0.11); leg.mesh = lm; leg.material_override = _mat(c[0], 0.45); leg.position.y = lm.size.y * 0.5; post.add_child(leg)
		var foot := MeshInstance3D.new(); var fm := BoxMesh.new(); fm.size = Vector3(0.24, 0.02, 0.24); foot.mesh = fm; foot.material_override = _mat(Color(0.20, 0.20, 0.21), 0.7); foot.position.y = 0.01; post.add_child(foot)
		# The lift: a plate in the floor on two crossed pairs of legs
		var lift := {}; var bed := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.44, 0.022, 0.92); bed.mesh = bm; bed.material_override = steel; add_child(bed); lift.bed = bed; lift.legs = []
		for i in 4: var bar := MeshInstance3D.new(); var xm := BoxMesh.new(); xm.size = Vector3(0.026, 0.035, 0.86); bar.mesh = xm; bar.material_override = leg.material_override; add_child(bar); lift.legs.append(bar)
		t.lift = lift; for n: GeometryInstance3D in [leg, foot, bed] + lift.legs: n.visibility_range_end = far
		var stick := Node3D.new(); add_child(stick); var ms := MeshInstance3D.new(); ms.mesh = pole; ms.material_override = steel; ms.position.y = (LONG - 0.40) * 0.5; stick.add_child(ms)
		var face := MeshInstance3D.new(); face.mesh = plate; face.material_override = _mat(c[0], 0.45); face.position = Vector3(0, LONG, 0.018); stick.add_child(face); var said: Array[Label3D] = []
		for i in 2: var l := _words(96, 0.40); l.position = Vector3(0, LONG, 0.027 if i == 0 else 0.009); l.rotation.y = 0.0 if i == 0 else PI; l.modulate = c[1]; stick.add_child(l); said.append(l)
		for n: GeometryInstance3D in [ms, face, said[0], said[1]]: n.visibility_range_end = 90.0
		t.stick = stick; t.face = face; t.words = said; t.rnd = fposmod(r.slot * 0.377 + 0.13, 1.0); _teams.append(t); _write(t, str(r.number), c[0], c[1])

func _write(t: Dictionary, words: String, back: Color, ink: Color) -> void:
	if t.say == words: return
	t.say = words; t.face.material_override.albedo_color = back
	for l: Label3D in t.words: l.text = words; l.modulate = ink; l.pixel_size = [0.44, 0.40, 0.25, 0.20, 0.165][mini(words.length(), 5) - 1 if words.length() < 5 else 4] / 96.0

func update(delta: float, eye: Vector3) -> void:
	if race.pits == null: return
	_look -= 1
	if _look < 0:
		_look = 20; var k := hash(race.racers.map(func(r: Racer) -> Array: return [r.slot, r.livery, r.number, r.get_instance_id()]))
		if k != _key: _key = k; _build()
	for t in _teams:
		var b: Transform3D = t.box; if b.origin.distance_squared_to(eye) > 8100.0: continue
		var r: Racer = null
		for o in race.racers: if o.pit in [Racer.PARKING, Racer.SERVICE] and race.pits.boxes[o.slot % race.pits.boxes.size()].origin.is_equal_approx(b.origin) and (r == null or o.pit == Racer.SERVICE): r = o
		var here := r != null and r.pit == Racer.SERVICE and is_instance_valid(r.view) and race.phase != Race.WAITING; t.since = t.since + delta if here else 0.0
		var u: float = 0.0 if not here else clampf(t.since / 7.0, 0.0, 1.0) if r.who == Racer.REMOTE else clampf(r.clock / maxf(r.service, 0.1), 0.0, 1.0)
		var wheels: bool = here and (r.who == Racer.REMOTE or "tyres" in r.jobs); var works: bool = here and (wheels or not r.jobs.is_empty()); var ready: bool = here and (u > 0.93 or not works)
		# The board comes down in front of a kart that rolls in, and up when it may go
		var down := 1.0 if r != null and not ready else 0.0; t.board = move_toward(t.board, down, delta * 2.6); var c: Array = livery(t.r)
		if here and ready: _write(t, "GO", Color(0.02, 0.36, 0.06), Color.WHITE)
		elif t.board > 0.35 and r != null: _write(t, "STOP", Color(0.62, 0.02, 0.02), Color.WHITE)
		elif t.board <= 0.05 and r == null: _write(t, str(t.r.number), c[0], c[1])
		var k := smoothstep(0.0, 1.0, float(t.board))
		for i in 2: t.words[i].rotation.z = (-PI / 2 if i == 0 else PI / 2) * k
		var d := (b.basis * Vector3(-lerpf(POLE[0].x, POLE[1].x, k), lerpf(1.0, 0.02, k), lerpf(POLE[0].z, POLE[1].z, k) * k)).normalized()
		var n := (b.basis.z - d * b.basis.z.dot(d)).normalized(); t.stick.transform = Transform3D(Basis(d.cross(n), d, n), (t.post as Node3D).position + Vector3(0, HINGE, 0) + b.basis.z * 0.075)
		# The lift stands under the kart as high as the kart hangs
		var high := 0.0; if here: high = clampf(r.view.position.y - race.track.land(b.origin.x, b.origin.z) - KartSim.height(), 0.0, RISE)
		var bed: Node3D = t.lift.bed; var lie: Vector3 = b.origin; lie.y = race.track.land(b.origin.x, b.origin.z); var base := Basis(b.basis.x, Vector3.UP, b.basis.z); bed.transform = Transform3D(base, lie + Vector3(0, 0.012 + high, 0))
		for i in 4: var bar: Node3D = t.lift.legs[i]; bar.visible = high > 0.02; bar.transform = Transform3D(base * Basis(Vector3.RIGHT, asin(clampf(high / 0.86, 0.0, 0.9)) * (1.0 if i % 2 else -1.0)), lie + b.basis.x * (0.17 + 0.03 * (i % 2)) * (1.0 if i < 2 else -1.0) + Vector3(0, 0.012 + high * 0.5, 0))
		var at := int(u * 5.0) if wheels else 0      # One wheel after the other
		if at != int(t.get("nuts", 0)): t.nuts = at; if at in [1, 2, 3, 4]: gun.emit(r)
