class_name Minimap
extends Control
## The map in the corner while you race. It goes along with you and turns with the track, so what comes next is always up. Karts are where they really are.
##
## The road is drawn once and every kart once: after that they are only moved, in every picture. That costs less than drawing them again, and nothing here waits for the turn of something else.

const AHEAD := 0.70                   ## How far down the map you are: most of it is for what comes
const SEEN := 118.0                   ## Metres from the bottom of it to the top
const EDGE := Color(0.93, 0.94, 0.95)
const ROAD := Color(0.13, 0.14, 0.155)
const RIM := Color(0.02, 0.02, 0.02, 0.95)
var race: Race
var ghost: Ghost
var scale_ := 1.25                    ## Units of the picture to a metre
var _window := Control.new()          ## Nothing gets out of here
var _land := Node2D.new()             ## Everything that turns
var _road := Node2D.new()
var _flags := Node2D.new()
var _dots: Array[Node2D] = []         ## One for each kart in the race, yours too, though it stays hidden
var _guide := Node2D.new()
var _ghost := Node2D.new()
var _me := Node2D.new()
var _drawn := []
var _lit := PackedInt32Array()
var _turn := 0.0
var _at := Vector3.INF
var _glass := StyleBoxFlat.new()

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; _window.mouse_filter = MOUSE_FILTER_IGNORE; _window.clip_contents = true; add_child(_window); _window.add_child(_land)
	_glass.bg_color = Color(Hud.GLASS, 0.62); _glass.set_corner_radius_all(4)
	for q: Node2D in [_road, _flags, _ghost, _guide]: _land.add_child(q)
	_window.add_child(_me); _road.draw.connect(_draw_road); _flags.draw.connect(_draw_flags)
	_ghost.draw.connect(func() -> void: _ghost.draw_circle(Vector2.ZERO, 4.2, Color(1, 1, 1, 0.85), false, 1.8, true))
	_guide.draw.connect(func() -> void: _guide.draw_circle(Vector2.ZERO, 6.5, Color(0.98, 0.62, 0.04), true, -1.0, true); _guide.draw_circle(Vector2.ZERO, 2.8, Hud.INK, true, -1.0, true))
	_me.draw.connect(func() -> void: for q: Array in [[1.35, RIM], [1.0, Hud.YELLOW]]: var u: float = q[0]; var p := PackedVector2Array([Vector2(0, -9) * u, Vector2(5.8, 6) * u, Vector2(0, 3) * u, Vector2(-5.8, 6) * u]); _me.draw_colored_polygon(p, q[1]); p.append(p[0]); _me.draw_polyline(p, q[1], 1.0, true))

func _draw() -> void: draw_style_box(_glass, Rect2(Vector2.ZERO, size))

## Where it goes and how big one unit of it is. `need`: you have to go to the pits.
func put(r: Rect2, from: Vector2, k: float, need: bool) -> void:
	var now := [r, from, k, need, race.track]; if now == _drawn: return
	_drawn = now; scale_ = r.size.y / SEEN; position = from + r.position * k; scale = Vector2(k, k); size = r.size; _window.position = Vector2.ONE; _window.size = r.size - Vector2(2, 2); _road.queue_redraw(); _flags.queue_redraw(); queue_redraw()

func _flat(p: Vector3) -> Vector2: return Vector2(p.x, p.z) * scale_

func _process(delta: float) -> void:
	if not is_visible_in_tree() or race == null or race.me == null or _drawn.is_empty(): return
	var me := race.me; var at := me.view.position; var way := race.track.heading(me.s + 5.0)
	if at.distance_to(_at) > 12.0: _turn = way      # A new race, or put back on the track
	_turn = lerp_angle(_turn, way, 1.0 - exp(-delta * 5.0)); _at = at
	var mid := _window.size * Vector2(0.5, AHEAD); _land.transform = Transform2D(_turn, mid) * Transform2D(0.0, -_flat(at))
	var on := -me.view.basis.z; _me.position = mid; _me.rotation = Vector2(on.x, on.z).angle() + PI * 0.5 + _turn
	_fit(race.racers.size())
	for i in _dots.size(): var r: Racer = race.racers[i] if i < race.racers.size() else null; _move(_dots[i], r != null and r != me and not (r.out and not r.finished), r.view.position if r else at); if r and _dots[i].get_meta("colour") != r.livery: _dots[i].set_meta("colour", r.livery); _dots[i].queue_redraw()
	var car: Racer = race.guide.car; _move(_guide, car != null and car.view.visible, car.view.position if car else at); _move(_ghost, ghost != null and ghost.visible, ghost._sim.pos if ghost and ghost.visible else at)
	if _lit != race.flags: _lit = race.flags.duplicate(); _flags.queue_redraw()
	_flags.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.01)

## What is outside the window isn't drawn at all.
func _move(n: Node2D, on: bool, p: Vector3) -> void:
	n.position = _flat(p); n.visible = on and Rect2(Vector2.ZERO, _window.size).grow(8.0).has_point(_land.transform * n.position)

func _fit(many: int) -> void:
	while _dots.size() < many:
		var n := Node2D.new(); n.set_meta("colour", -1); _land.add_child(n); _dots.append(n)
		n.draw.connect(func() -> void: n.draw_circle(Vector2.ZERO, 5.0, RIM, true, -1.0, true); n.draw_circle(Vector2.ZERO, 3.8, Hud._seen(KartView.LIVERIES[maxi(n.get_meta("colour"), 0) % KartView.LIVERIES.size()][0]), true, -1.0, true))

func _draw_road() -> void:
	if race == null or race.track == null or _drawn.is_empty(): return
	var t := race.track; var line := PackedVector2Array(); for i in range(0, t.n, 3): line.append(_flat(t.points[i]))
	line.append(line[0]); line.append(line[1]); var way := PackedVector2Array(); for i in range(0, race.pits.path.size(), 4): way.append(_flat(race.pits.path[i]))
	var need: bool = _drawn[3]; _road.draw_polyline(way, Hud.PIT, 7.0 if need else 4.5, true); _road.draw_polyline(line, EDGE, 15.0, true); _road.draw_polyline(line, ROAD, 11.0, true)
	var side := _flat(t.lefts[0]).normalized() * 7.0; _road.draw_line(line[0] - side, line[0] + side, Hud.WHITE, 3.0, true)

## Where a yellow flag is out, or the safety kart's.
func _draw_flags() -> void:
	if race == null or race.track == null: return
	for f in race.flags.size(): if race.flags[f] in [2, 3]: _flags.draw_circle(_flat(race.track.points[int(float(race.world.panels[f].s)) % race.track.n]), 9.0, Color(Hud.YELLOW, 0.6), true, -1.0, true)
