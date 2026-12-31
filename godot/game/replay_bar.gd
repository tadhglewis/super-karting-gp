class_name ReplayBar
extends Control
## The controls of the replay and of the photo screen, drawn here like the race display: dark glass, white words, yellow for what matters. One bar at the bottom that goes away while you only watch.
## Every control works with a mouse, a finger, keys and a controller. With keys, the letter for it stands under its name.

const GAP := 6.0
var replay: Replay
var done := 0.0               ## How far a picture has developed
var _items: Array[Dictionary] = []    ## id, label, value, key, choice, wide
var _line := Rect2()          ## The timeline
var _bar := Rect2()
var _k := 1.0                 ## Units here to units of the screen
var _o := Vector2.ZERO
var _at := 0                  ## Which control the keys are on, on the photo screen
var _idle := 0.0
var _seen := 1.0
var _hidden := false
var _drag := ""               ## line, look, or nothing
var _moved := 0.0
var _from := -1               ## The control that is held down
var _fingers := {}
var _pinch := 0.0
var _mid := Vector2.ZERO
var _say := ""
var _say_for := 0.0
var _flash := 0.0
var _hold := {}               ## Buttons of a controller that repeat: seconds until the next time
var _was_playing := false
var _bold: Font = load("res://fonts/BarlowCondensed-Bold.ttf")
var _head: Font = load("res://fonts/BarlowCondensed-ExtraBoldItalic.ttf")
var _text: Font = load("res://fonts/BarlowCondensed-SemiBold.ttf")
var _sb := StyleBoxFlat.new()
var _sign: Photo.Sign

func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _sign = Photo.Sign.new(); _sign.visible = false; add_child(_sign)

func open() -> void: visible = true; _idle = 0.0; _hidden = false; _seen = 1.0; _drag = ""; _fingers.clear(); _say_for = 0.0; _at = 0; fill()
func tell(t: String) -> void: _say = t; _say_for = 2.6
func flash() -> void: _flash = 1.0
func _touch() -> bool: return replay.main.controls.device == Controls.TOUCH
func _pad() -> bool: return replay.main.controls.device == Controls.PAD

func fill() -> void:
	_items.clear(); _at = 0; var add := func(id: String, label: String, key: String, pad: String, choice := false, wide := 74.0) -> void: _items.append({id = id, label = label, key = key, pad = pad, choice = choice, wide = wide, rect = Rect2()})
	if not replay.photo.on:
		add.call("done", "DONE", "Esc", "B"); add.call("prev", "", "B", "LB", false, 50.0); add.call("play", "", "Space", "A", false, 58.0); add.call("next", "", "N", "RB", false, 50.0)
		add.call("speed", "SPEED", "– +", "Triggers", true, 98.0); add.call("kart", "KART", "↑ ↓", "Up, down", true, 188.0); add.call("camera", "CAMERA", "C", "Y", true, 142.0); add.call("photo", "PHOTO", "P", "X", false, 84.0)
	else:
		add.call("done", "BACK", "Esc", "B")
		for q: Array in [["zoom", "ZOOM", 112.0], ["lean", "TILT", 98.0], ["moving", "MOVEMENT BLUR", 126.0], ["depth", "BACKGROUND BLUR", 134.0], ["look", "LOOK", 148.0], ["shape", "SHAPE", 112.0], ["words", "WORDS", 92.0], ["kart", "KART", 188.0]]: add.call(q[0], q[1], "", "", true, q[2])
		add.call("take", "TAKE PHOTO", "Enter", "A", false, 128.0); _at = _items.size() - 1

func _value(id: String) -> String:
	var r := replay; var p := r.photo
	match id:
		"speed": return Replay.SPEED_NAMES[r.speed]
		"kart": return "%d  %s" % [r.focus.place, r.focus.name.left(15)]
		"camera": return Replay.CAMERAS[r.camera]
		"zoom": return "%d mm" % roundi(12.0 / tan(deg_to_rad(r.fov * 0.5)))
		"lean": return "%d°" % roundi(rad_to_deg(r.lean))
		"moving": return Photo.MOVES[p.moving]
		"depth": return Photo.DEPTHS[p.depth]
		"look": return Photo.LOOKS[p.look]
		"shape": return Photo.SHAPES[p.shape]
		"words": return "On" if p.words else "Off"
	return ""

func press(id: String, way := 1) -> void:
	var r := replay; var p := r.photo; _idle = 0.0
	if p.busy: return
	r.main.sound.shot("click", 0.4, 1.1)
	match id:
		"done":
			if p.on and not p.only: p.close()
			else: r.close()
		"play": r.play(not r.playing)
		"prev": r.jump(-1)
		"next": r.jump(1)
		"speed": r.speed = clampi(r.speed + way, 0, Replay.SPEEDS.size() - 1)
		"kart": r.next_kart(way)
		"camera": r.next_camera(way)
		"photo": p.open()
		"zoom": r.fov = clampf(r.fov * (0.9 if way > 0 else 1.0 / 0.9), 6.0, 90.0)
		"lean": r.lean = clampf(r.lean + deg_to_rad(3.0) * way, -PI / 4, PI / 4); if absf(r.lean) < 0.01: r.lean = 0.0
		"moving": p.moving = posmod(p.moving + way, Photo.MOVES.size())
		"depth": p.depth = posmod(p.depth + way, Photo.DEPTHS.size())
		"look": p.look = posmod(p.look + way, Photo.LOOKS.size())
		"shape": p.shape = posmod(p.shape + way, Photo.SHAPES.size())
		"words": p.words = not p.words
		"take": p.take()

# --- hands

func _handled() -> void: get_viewport().set_input_as_handled()

func _input(e: InputEvent) -> void:
	if not visible or not replay.on: return
	if e is InputEventKey and e.pressed: _key(e); return
	if e is InputEventJoypadButton and e.pressed: _button(e.button_index); _handled(); return
	if e is InputEventScreenTouch:
		if e.pressed: _fingers[e.index] = e.position
		else: _fingers.erase(e.index)
		_pinch = 0.0; if _fingers.size() > 1: _drag = "pinch"
		elif _fingers.is_empty() and _drag == "pinch": _drag = ""; return
		return
	if e is InputEventScreenDrag:
		_fingers[e.index] = e.position
		if _fingers.size() == 2 and not replay.photo.busy:
			var two: Array = _fingers.values(); var far: float = two[0].distance_to(two[1]); var mid: Vector2 = (two[0] + two[1]) * 0.5
			if _pinch > 0.0 and far > 1.0: replay.walk(clampf(_pinch / far, 0.8, 1.25)); replay.slide((mid - _mid) / size.y)
			_pinch = far; _mid = mid; _idle = 0.0
		return
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed and not replay.photo.busy: replay.walk(0.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.92); _idle = 0.0
		elif e.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]: _drag = "slide" if e.pressed else ""
		elif e.button_index == MOUSE_BUTTON_LEFT and _fingers.size() < 2: _pointer(e.position, e.pressed)
		_handled()
	elif e is InputEventMouseMotion:
		if e.relative.length() > 0.5: _idle = 0.0
		if _drag == "line": _scrub(e.position)
		elif _drag == "press": _moved += e.relative.length()
		elif _drag in ["look", "slide"] and not replay.photo.busy:
			_moved += e.relative.length(); if _moved > 5.0: if _drag == "look": replay.turn(e.relative / size.y * 3.2)
			else: replay.slide(e.relative / size.y)

func _pointer(p: Vector2, down: bool) -> void:
	var q := (p - _o) / _k
	if not down:
		if _drag == "press" and _moved <= 8.0 * Hud.pt and _from >= 0 and _from < _items.size() and (_items[_from].rect as Rect2).grow(GAP * 0.5).has_point(q): press(_items[_from].id, -1 if _items[_from].choice and q.x < _items[_from].rect.get_center().x else 1)
		if _drag == "line" and _was_playing: replay.play(true)
		elif _drag == "look" and _moved <= 5.0: _hidden = not _hidden if _seen > 0.5 else false; _idle = 0.0      # A tap on the picture
		_drag = ""; return
	_moved = 0.0; var was := _seen; _idle = 0.0
	if was > 0.5 and not _hidden:
		if _line.grow_individual(12, 12, 12, 9).has_point(q): _drag = "line"; _was_playing = replay.playing; replay.play(false); _scrub(p); return
		for it in _items:
			if (it.rect as Rect2).grow(GAP * 0.5).has_point(q): _at = _items.find(it); _from = _at; _drag = "press"; return      # Counts when it is let go there, so a finger that moves on presses nothing
		if _bar.has_point(q): return
	_drag = "look"

func _scrub(p: Vector2) -> void: _idle = 0.0; replay.seek(lerpf(replay.tape.start(), replay.tape.now(), clampf(((p.x - _o.x) / _k - _line.position.x) / maxf(_line.size.x, 1.0), 0.0, 1.0)))

func _key(e: InputEventKey) -> void:
	var r := replay; var code := e.physical_keycode; _handled(); _idle = 0.0; _hidden = _hidden and code == KEY_H
	if e.echo and code not in [KEY_LEFT, KEY_RIGHT, KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E, KEY_MINUS, KEY_EQUAL]: return
	if r.photo.busy: return
	match code:
		KEY_ESCAPE, KEY_BACKSPACE: press("done"); return
		KEY_H: _hidden = not _hidden; return
		KEY_A: r.turn(Vector2(-0.05, 0)); return
		KEY_D: r.turn(Vector2(0.05, 0)); return
		KEY_W: r.walk(0.95); return
		KEY_S: r.walk(1.0 / 0.95); return
		KEY_Q: r.turn(Vector2(0, -0.04)); return
		KEY_E: r.turn(Vector2(0, 0.04)); return
	if r.photo.on:
		match code:
			KEY_LEFT, KEY_RIGHT: if _items[_at].choice: press(_items[_at].id, 1 if code == KEY_RIGHT else -1)
			KEY_UP: _at = posmod(_at - 1, _items.size())
			KEY_DOWN, KEY_TAB: _at = posmod(_at + 1, _items.size())
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: press(_items[_at].id if not _items[_at].choice else "take")
			KEY_P: press("take")
		return
	match code:
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: press("play")
		KEY_LEFT: r.seek(r.t - (3.0 if r.playing else 0.1))
		KEY_RIGHT: r.seek(r.t + (3.0 if r.playing else 0.1))
		KEY_UP: press("kart", -1)
		KEY_DOWN: press("kart", 1)
		KEY_C, KEY_V: press("camera")
		KEY_N: press("next")
		KEY_B: press("prev")
		KEY_MINUS, KEY_COMMA: press("speed", -1)
		KEY_EQUAL, KEY_PERIOD: press("speed", 1)
		KEY_P: press("photo")
		KEY_HOME: r.seek(r.tape.start())
		KEY_END: r.seek(r.tape.now())

func _button(b: int) -> void:
	var r := replay; _idle = 0.0; _hidden = false
	if r.photo.busy: return
	if b == JOY_BUTTON_B: press("done"); return
	if r.photo.on:
		match b:
			JOY_BUTTON_A: press("take")
			JOY_BUTTON_DPAD_UP: _at = posmod(_at - 1, _items.size())
			JOY_BUTTON_DPAD_DOWN: _at = posmod(_at + 1, _items.size())
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT: if _items[_at].choice: press(_items[_at].id, 1 if b == JOY_BUTTON_DPAD_RIGHT else -1)
		return
	match b:
		JOY_BUTTON_A: press("play")
		JOY_BUTTON_X: press("photo")
		JOY_BUTTON_Y: press("camera")
		JOY_BUTTON_LEFT_SHOULDER: press("prev")
		JOY_BUTTON_RIGHT_SHOULDER: press("next")
		JOY_BUTTON_DPAD_UP: press("kart", -1)
		JOY_BUTTON_DPAD_DOWN: press("kart", 1)
		JOY_BUTTON_START: press("done")

func _sticks(delta: float) -> void:
	var c: Controls = replay.main.controls; if not _pad() or c.pad < 0 or replay.photo.busy: return
	var axis := func(a: int) -> float: var x := Input.get_joy_axis(c.pad, a); return signf(x) * maxf(absf(x) - 0.18, 0.0) / 0.82
	var look := Vector2(axis.call(JOY_AXIS_RIGHT_X), axis.call(JOY_AXIS_RIGHT_Y)); if look != Vector2.ZERO: replay.turn(look * delta * 2.0); _idle = 0.0
	var move := Vector2(axis.call(JOY_AXIS_LEFT_X), axis.call(JOY_AXIS_LEFT_Y))
	if replay.photo.on:
		if absf(move.y) > 0.0: replay.walk(1.0 + move.y * delta * 1.4)
		if absf(move.x) > 0.0: replay.slide(Vector2(-move.x * delta * 0.5, 0))
	else:
		if absf(move.x) > 0.0: replay.seek(replay.t + move.x * delta * (14.0 if replay.playing else 3.0)); _idle = 0.0
		if Input.is_joy_button_pressed(c.pad, JOY_BUTTON_DPAD_LEFT): replay.seek(replay.t - delta * 6.0); _idle = 0.0
		if Input.is_joy_button_pressed(c.pad, JOY_BUTTON_DPAD_RIGHT): replay.seek(replay.t + delta * 6.0); _idle = 0.0
		for q: Array in [[JOY_AXIS_TRIGGER_LEFT, -1], [JOY_AXIS_TRIGGER_RIGHT, 1]]:
			var down: bool = Input.get_joy_axis(c.pad, q[0]) > 0.5; if down and not _hold.get(q[0], false): press("speed", q[1])
			_hold[q[0]] = down

func _process(delta: float) -> void:
	if not visible: return
	_sticks(delta); _idle += delta; _say_for -= delta; _flash = move_toward(_flash, 0.0, delta * 3.0)
	var show := not _hidden and (not replay.playing or _idle < 3.5 or _drag == "line") and not (_drag in ["look", "slide", "pinch"] and (_moved > 5.0 or _drag == "pinch") and replay.photo.on)      # Out of the way while you move the camera
	_seen = move_toward(_seen, 1.0 if show else 0.0, delta * 6.0); queue_redraw()

# --- the picture of it

func _box(r: Rect2, c: Color, round_ := 4.0) -> void: _sb.bg_color = c; _sb.set_corner_radius_all(int(round_)); draw_style_box(_sb, r)
func _put(f: Font, p: Vector2, t: String, s: int, c: Color, align := 0) -> float: var w := f.get_string_size(t, 0, -1, s).x; draw_string(f, p - Vector2(w * align * 0.5, 0), t, 0, -1, s, c); return w

func _place(z: Vector2) -> void:
	var tall := 50.0; var tight := 0.76 if _touch() else 0.88; var wide := z.x - 2 * 18.0; var gap := GAP; var rows: Array = [[]]; var x := 0.0
	for it in _items:
		if x > 0.0 and x + it.wide * tight > wide - 16.0: rows.append([]); x = 0.0
		rows[-1].append(it); x += it.wide * tight + gap
	var h := 34.0 + rows.size() * (tall + gap) + 6.0; _bar = Rect2(18.0, z.y - 14.0 - h, wide, h); _line = Rect2(_bar.position.x + 62.0, _bar.position.y + 14.0, wide - 124.0, 8.0); var y := _bar.position.y + 34.0
	for row: Array in rows:      # Every row takes the whole width, up to a third more than it needs
		var sum := 0.0; for it: Dictionary in row: sum += it.wide
		var k := clampf((wide - 16.0 - gap * (row.size() - 1)) / sum, 0.5, 1.34); var at := _bar.get_center().x - (sum * k + gap * (row.size() - 1)) * 0.5
		for it: Dictionary in row: it.rect = Rect2(at, y, it.wide * k, tall); at += it.wide * k + gap
		y += tall + gap

func _draw() -> void:
	if not replay.on: return
	var touch := _touch(); var k := Hud.pt * (0.92 if Hud.small else 1.05) if touch else 1.0; _k = k; _o = Vector2(Hud.safe.x, Hud.safe.y) if touch else Vector2.ZERO; var z := (size - _o - (Vector2(Hud.safe.z, Hud.safe.w) if touch else Vector2.ZERO)) / k; var p := replay.photo
	if p.on:
		var f := p.frame(); var out := Color(0.02, 0.022, 0.026, 0.80)
		if p.shape != 0:
			for q: Rect2 in [Rect2(0, 0, size.x, f.position.y), Rect2(0, f.end.y, size.x, size.y - f.end.y), Rect2(0, f.position.y, f.position.x, f.size.y), Rect2(f.end.x, f.position.y, size.x - f.end.x, f.size.y)]: if q.has_area(): draw_rect(q, out)
			draw_rect(f, Color(1, 1, 1, 0.5), false, 1.5)
		_sign.visible = p.words and _seen < 0.1; _sign.position = f.position; _sign.size = f.size; _sign.unit = minf(f.size.x, f.size.y) / 720.0
		if _sign.text != p.caption(): _sign.text = p.caption()
		if _sign.visible: _sign.queue_redraw()
	else: _sign.visible = false
	draw_set_transform(_o, 0.0, Vector2(k, k)); _place(z)
	if _seen > 0.01: draw_set_transform(_o + Vector2(0, (1.0 - _seen) * 24.0 * k), 0.0, Vector2(k, k)); _bar_draw(z, touch); draw_set_transform(_o, 0.0, Vector2(k, k))
	if not p.on: _who(z)
	if _say_for > 0.0: var a := clampf(_say_for * 3.0, 0.0, 1.0); var w := minf(_bold.get_string_size(_say, 0, -1, 24).x + 36.0, z.x - 36.0); var y := 84.0 if z.x < z.y else 22.0; _box(Rect2(z.x * 0.5 - w * 0.5, y, w, 42), Color(Hud.GLASS, 0.75 * a)); draw_rect(Rect2(z.x * 0.5 - w * 0.5, y + 39, w, 3), Color(Hud.YELLOW, a)); draw_string(_bold, Vector2(z.x * 0.5 - w * 0.5 + 18, y + 29), _say, HORIZONTAL_ALIGNMENT_LEFT, w - 30.0, 24, Color(Hud.WHITE, a))
	if p.busy and done > 0.0: _box(Rect2(z.x * 0.5 - 90, z.y * 0.5 - 24, 180, 48), Hud.DARK); _put(_text, Vector2(z.x * 0.5, z.y * 0.5 - 3), "TAKING THE PHOTO", 16, Hud.WHITE, 1); draw_rect(Rect2(z.x * 0.5 - 74, z.y * 0.5 + 8, 148, 4), Color(1, 1, 1, 0.2)); draw_rect(Rect2(z.x * 0.5 - 74, z.y * 0.5 + 8, 148 * done, 4), Hud.YELLOW)
	if _flash > 0.0: draw_set_transform(Vector2.ZERO); draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, _flash * 0.6))

## Whom you watch, top left where the place stands in a race.
func _who(_z: Vector2) -> void:
	var r := replay.focus; var y := 18.0; _box(Rect2(18, y, 250, 50), Hud.GLASS); var w := _put(_head, Vector2(31, y + 41), str(maxi(r.place, 1)), 44, Hud.WHITE); var x := 31 + w + 12
	draw_rect(Rect2(x, y + 10, 3, 30), KartView.LIVERIES[r.livery % KartView.LIVERIES.size()][0]); draw_string(_bold, Vector2(x + 10, y + 23), r.name + ("  (bot)" if r.bot() else ""), 0, 250 - x + 4, 20, Hud.WHITE); var lap := "On the grid" if r.lap < 1 else ("Finished" if r.finished else "Lap %d" % r.lap); _put(_text, Vector2(x + 10, y + 42), "%s   %d km/h" % [lap, roundi(r.sim.speed() * 3.6)], 17, Hud.SOFT)
	if replay.playing and replay.speed != 3: _box(Rect2(274, y, 62, 50), Hud.GLASS); _put(_bold, Vector2(305, y + 34), Replay.SPEED_NAMES[replay.speed], 26, Hud.YELLOW, 1)

func _bar_draw(_z: Vector2, touch: bool) -> void:
	var a := _seen; var tape := replay.tape; var white := Color(Hud.WHITE, a); var soft := Color(Hud.SOFT, 0.62 * a); _box(_bar, Color(Hud.GLASS, 0.72 * a), 6.0)
	# The timeline: a line for each lap, a dot for each thing worth seeing
	var whole := maxf(tape.now() - tape.start(), 0.1); var x := func(t: float) -> float: return _line.position.x + _line.size.x * clampf((t - tape.start()) / whole, 0.0, 1.0)
	var zero := tape.green / Tape.RATE if tape.green >= 0 else 0.0; _put(_text, Vector2(_bar.position.x + 34, _line.position.y + 10), _short(replay.t - zero), 17, white, 1); _put(_text, Vector2(_bar.end.x - 34, _line.position.y + 10), _short(tape.now() - zero), 17, soft, 1)
	_box(Rect2(_line.position + Vector2(0, 2), Vector2(_line.size.x, 4)), Color(1, 1, 1, 0.22 * a), 2.0); _box(Rect2(_line.position + Vector2(0, 2), Vector2(x.call(replay.t) - _line.position.x, 4)), Color(Hud.YELLOW, a), 2.0)
	for m in tape.moments:
		var mx: float = x.call(m.at)
		if m.kind == "lap": draw_rect(Rect2(mx - 1, _line.position.y - 3, 2, 14), Color(1, 1, 1, 0.55 * a))
		else: draw_circle(Vector2(mx, _line.position.y + 4), 4.0, Color({"pass": Hud.GREEN, "crash": Hud.RED, "burst": Hud.RED, "spin": Color(1.0, 0.55, 0.15)}.get(m.kind, Hud.WHITE), a))
	draw_circle(Vector2(x.call(replay.t), _line.position.y + 4), 8.0, Color(Hud.INK, a)); draw_circle(Vector2(x.call(replay.t), _line.position.y + 4), 6.5, Color(Hud.YELLOW, a))
	var keys := not touch
	for i in _items.size():
		var it := _items[i]; var q: Rect2 = it.rect; var main_one: bool = it.id == "take"; var here := replay.photo.on and i == _at and keys; var ink := Color(Hud.INK, a) if main_one else white
		_box(q, Color(Hud.YELLOW, a) if main_one else Color(1, 1, 1, (0.20 if here else 0.075) * a), 4.0); if here: draw_rect(q.grow(1.5), Color(Hud.WHITE if main_one else Hud.YELLOW, a), false, 2.0)
		var c := q.get_center(); var hint: String = (it.pad if _pad() else it.key) if keys else ""
		if it.choice:
			_put(_text, Vector2(c.x, q.position.y + 17), it.label, 13, soft, 1); var v := _value(it.id); var s := 20; while s > 13 and _bold.get_string_size(v, 0, -1, s).x > q.size.x - 34.0: s -= 1
			_put(_bold, Vector2(c.x, q.position.y + 39), v, s, white, 1); _put(_bold, Vector2(q.position.x + 9, q.position.y + 38), "‹", 24, soft, 1); _put(_bold, Vector2(q.end.x - 9, q.position.y + 38), "›", 24, soft, 1)
			if hint: _put(_text, Vector2(q.end.x - 5, q.position.y + 14), hint, 12, Color(Hud.YELLOW, 0.8 * a), 2)
		else:
			var up := 6.0 if hint else 0.0
			match it.id:
				"play": _icon("pause" if replay.playing else "play", c - Vector2(0, up), white)
				"prev", "next": _icon(it.id, c - Vector2(0, up), white)
				_: _put(_bold, Vector2(c.x, c.y + 8 - up), it.label, 21, ink, 1)
			if hint: _put(_text, Vector2(c.x, q.end.y - 5), hint, 12, Color(Hud.INK if main_one else Hud.YELLOW, 0.8 * a), 1)

func _icon(what: String, c: Vector2, col: Color) -> void:
	match what:
		"play": draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -11), c + Vector2(12, 0), c + Vector2(-8, 11)]), col)
		"pause": draw_rect(Rect2(c + Vector2(-9, -10), Vector2(6, 20)), col); draw_rect(Rect2(c + Vector2(3, -10), Vector2(6, 20)), col)
		"next", "prev": var d := 1.0 if what == "next" else -1.0; draw_colored_polygon(PackedVector2Array([c + Vector2(-8 * d, -9), c + Vector2(5 * d, 0), c + Vector2(-8 * d, 9)]), col); draw_rect(Rect2(c + Vector2(6 * d - 1.5, -9), Vector2(3, 18)), col)

static func _short(t: float) -> String: return "%s%d:%02d" % ["-" if t < -0.5 else "", int(absf(t)) / 60, int(absf(t)) % 60]
