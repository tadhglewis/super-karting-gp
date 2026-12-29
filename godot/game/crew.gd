class_name Crew
extends Node3D
## The people in the pits. Each kart has a box in its own colour, with its number on the ground and on a board, two who change the wheels, and one who holds the board.

signal gun(r: Racer)      ## A wheel nut comes off or goes on

const HAND := Vector3(0.135, 0.54, -0.64)      ## Where the gun is held at work, from art/folk3.py
const TIP := 0.20                                ## From there to the nut
const HOLD := [Vector3(0.070, 1.347, -0.395), Vector3(0.112, 1.26, -0.489)]      ## The board holder's right hand, waiting and at work
const POLE := [Vector3(0.06, 1.0, -0.05), Vector3(0.71, -0.10, -0.70)]
const LONG := 1.36                               ## From the hand to the middle of the board
var race: Race
var light := false
var _key := 0
var _look := 0
var _teams: Array[Dictionary] = []

func setup(r: Race) -> void: race = r; light = r.world.light

static func livery(r: Racer) -> Array: return KartView.LIVERIES[r.livery % KartView.LIVERIES.size()]

func _mat(c: Color, rough := 0.6) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; return m

func _person(k: int, far: float) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = race.world.person(k); mm.instance_count = 1
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = race.world.mats.crew; n.visibility_range_end = far
	if light: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.lod_bias = 0.5
	add_child(n); return mm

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
		t.men = [_person(17, far), _person(16, far), _person(18, far)]
		var stick := Node3D.new(); add_child(stick); var ms := MeshInstance3D.new(); ms.mesh = pole; ms.material_override = steel; ms.position.y = (LONG - 0.40) * 0.5; stick.add_child(ms)
		var face := MeshInstance3D.new(); face.mesh = plate; face.material_override = _mat(c[0], 0.45); face.position = Vector3(0, LONG, 0.018); stick.add_child(face); var said: Array[Label3D] = []
		for i in 2: var l := _words(96, 0.40); l.position = Vector3(0, LONG, 0.027 if i == 0 else 0.009); l.rotation.y = 0.0 if i == 0 else PI; l.modulate = c[1]; stick.add_child(l); said.append(l)
		for n: GeometryInstance3D in [ms, face, said[0], said[1]]: n.visibility_range_end = 90.0
		t.stick = stick; t.face = face; t.words = said; t.rnd = fposmod(r.slot * 0.377 + 0.13, 1.0); _teams.append(t); _write(t, str(r.number), c[0], c[1])

func _write(t: Dictionary, words: String, back: Color, ink: Color) -> void:
	if t.say == words: return
	t.say = words; t.face.material_override.albedo_color = back
	for l: Label3D in t.words: l.text = words; l.modulate = ink; l.pixel_size = [0.44, 0.40, 0.25, 0.20, 0.165][mini(words.length(), 5) - 1 if words.length() < 5 else 4] / 96.0

## Which wheel each of the two is at, how far the arm reaches, and whether the gun turns, `u` of the way through the stop. Wheels: 0 front left, 1 front right, 2 rear left, 3 rear right.
static func job(man: int, u: float) -> Dictionary:
	var second := u > 0.52; var x := clampf((u - 0.06) / 0.42 if not second else (u - 0.54) / 0.40, 0.0, 1.0)
	return {wheel = [1, 3, 2, 0][man * 2 + int(second)], x = x, reach = smoothstep(0.0, 0.14, x) * (1.0 - smoothstep(0.88, 1.0, x)), gun = 1.0 if (x > 0.15 and x < 0.30) or (x > 0.68 and x < 0.84) else 0.0, out = smoothstep(0.30, 0.42, x) * (1.0 - smoothstep(0.54, 0.66, x)), fresh = x > 0.48}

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
		var stand := b * Vector3(1.50, 0, -1.92); stand.y = race.track.land(stand.x, stand.z); var turn := b.basis * Basis(Vector3.UP, PI / 2 + PI / 4 - 0.08 + lerpf(-0.75, 0.0, k)); var at := Transform3D(turn, stand)
		t.men[2].set_instance_transform(0, at); t.men[2].set_instance_custom_data(0, Color(k, 0, 0, t.rnd)); t.men[2].set_instance_color(0, c[0])
		var d := (turn * (POLE[0] as Vector3).normalized().slerp((POLE[1] as Vector3).normalized(), k)).normalized(); var n := (b.basis.z - d * b.basis.z.dot(d)).normalized(); t.stick.transform = Transform3D(Basis(d.cross(n), d, n), at * (HOLD[0] as Vector3).lerp(HOLD[1], k))
		for m in 2:
			var j := job(m, u); var i: int = j.wheel if works else [1, 2][m]; var s := 1.0 if m == 0 else -1.0; var lift := 0.0
			var hub := Vector3(s * (0.585 if i < 2 else 0.70), 0, -0.593 if i < 2 else 0.447)
			if here: hub = b.affine_inverse() * (r.view.global_transform * (r.view.kart.position + r.view.spots[i])); hub.x = s * (0.585 if i < 2 else 0.70); lift = maxf(hub.y - 0.36, -0.12)
			var goal := Vector3(hub.x + s * (TIP - HAND.z), 0, hub.z + s * HAND.x); var old: Vector3 = t.get("at%d" % m, goal); goal.x = lerpf(goal.x - s * 0.12, goal.x, float(j.reach) if works else 0.0); var p := old.move_toward(goal, delta * 2.4); if p.distance_to(goal) > 3.0: p = goal
			t["at%d" % m] = p; var g := b * p; g.y = race.track.land(g.x, g.z) + clampf(lift, 0.0, 0.10) * float(j.reach); var walks := clampf(p.distance_to(goal) * 3.0, 0.0, 1.0); g.y += absf(sin(t.since * 11.0)) * 0.03 * walks
			var reach: float = j.reach * (1.0 - walks) if works else 0.0
			t.men[m].set_instance_transform(0, Transform3D(b.basis * Basis(Vector3.UP, s * PI / 2), g)); t.men[m].set_instance_custom_data(0, Color(reach, j.gun if works else 0.0, 0, fposmod(t.rnd + m * 0.41, 1.0))); t.men[m].set_instance_color(0, c[0])
			if wheels:      # The old wheel comes off and a clean one goes on
				var w: Node3D = r.view.wheels[i]; w.position.x += s * 0.34 * float(j.out); w.position.y -= 0.10 * float(j.out)
				if j.out > 0.9 and i < 4: w.visible = false
				else: w.visible = true
			var on := "gun%d" % m
			if works and j.gun > 0.5 and not t.get(on, false): gun.emit(r)
			t[on] = works and j.gun > 0.5
		if here: t.last = r
		elif t.get("last") != null and is_instance_valid(t.last.view): for w: Node3D in t.last.view.wheels: w.visible = true
		if not here: t.last = null
