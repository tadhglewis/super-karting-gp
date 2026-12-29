class_name Menu
extends Control
## The menus: one column of big rows on the left, over the live picture. Works the same with arrow keys, a controller, a mouse and a thumb.
## A phone on its side is low, so pages with many rows get two columns there, and going back is an arrow beside the title, so nobody has to scroll for it. Upright, the menu takes the whole width and the kart stands below it.

signal picked(what: String, value: Variant)
const ROW := 58
const WIDE := {race = 640.0, cup = 640.0, home = 520.0, settings = 2000.0, season = 760.0, room = 2000.0, result = 620.0, help = 640.0}      ## How wide a page is on a phone on its side, and otherwise 440
var main: Node
var page := ""
var _col: Flow
var _back: Button
var _fade: TextureRect
var _low := false          ## A phone on its side
var _up := false           ## Upright
var _many := false         ## A result of more karts than fit below each other
var _scroll: ScrollContainer
var _title: Label
var _logo: TextureRect          ## In place of the title on the first page
var _sub: Label
var _panel: PanelContainer
var _bold: Font = load("res://fonts/BarlowCondensed-Bold.ttf")
var _head: Font = load("res://fonts/BarlowCondensed-ExtraBoldItalic.ttf")
var _text: Font = load("res://fonts/BarlowCondensed-SemiBold.ttf")
var _focus: Control
var _where := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade = TextureRect.new(); _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; _fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; var fade := GradientTexture2D.new(); fade.gradient = Gradient.new(); fade.gradient.offsets = PackedFloat32Array([0.0, 0.62, 0.86, 1.0]); fade.gradient.colors = PackedColorArray([Color(0.02, 0.022, 0.026, 0.86), Color(0.02, 0.022, 0.026, 0.74), Color(0.02, 0.022, 0.026, 0.28), Color(0.02, 0.022, 0.026, 0.0)]); fade.width = 256; fade.height = 256; _fade.texture = fade; add_child(_fade)
	_panel = PanelContainer.new(); _panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); add_child(_panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); _panel.add_child(v)
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 12); v.add_child(top); _back = _button("‹"); _back.custom_minimum_size = Vector2(56, 50); _back.alignment = HORIZONTAL_ALIGNMENT_CENTER; _back.add_theme_font_size_override("font_size", 46)
	for k: String in ["normal", "hover", "focus", "pressed"]:
		var q := (_back.get_theme_stylebox(k) as StyleBoxFlat).duplicate(); q.content_margin_left = 6; q.content_margin_right = 6; q.content_margin_bottom = 8; if k == "normal": q.bg_color.a = 0.14
		_back.add_theme_stylebox_override(k, q)
	_back.visible = false; top.add_child(_back)
	_title = _label("", _head, 50, Hud.YELLOW); top.add_child(_title); _logo = TextureRect.new(); _logo.texture = load("res://art/logo.svg"); _logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT; _logo.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(_logo); _sub = _label("", _text, 22, Color(0.86, 0.86, 0.84)); _sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_sub)
	_scroll = ScrollContainer.new(); _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _scroll.follow_focus = true; v.add_child(_scroll)
	_col = Flow.new(); _col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _scroll.add_child(_col); _col.minimum_size_changed.connect(_shade); resized.connect(fit); fit()

## Fits the page to the screen.
func fit() -> void:
	if not _col: return
	var touch: bool = Hud.small and main != null and main.controls != null and main.controls.device == Controls.TOUCH; _up = size.y > size.x; _low = touch and not _up; var e := Hud.safe
	var sb: StyleBoxEmpty = _panel.get_theme_stylebox("panel"); var side := 30.0 if not (_low or _up) else 20.0; var wide := 470.0
	if _up: wide = minf(size.x, 680.0)
	elif _many and not _low: wide = 760.0
	elif page in ["race", "cup"] and not _low: wide = 720.0
	elif _low: wide = minf(WIDE.get(page, 440.0) + 2 * side, size.x - e.x - e.z)
	sb.content_margin_left = side + e.x; sb.content_margin_right = side; sb.content_margin_top = (22.0 if not _low else 12.0) + e.y; sb.content_margin_bottom = (20.0 if not _low else 8.0) + e.w
	if _up: sb.content_margin_top = maxf(e.y, 0.0) + 62.0 * Hud.pt      # Below the button of Devs Listened and the camera
	_col.cols = 2 if (_low and page in ["home", "race", "cup", "settings", "room", "result", "season"]) or (_up and page in ["home", "result", "season"]) or _many or (page in ["race", "cup"] and not _up) else 1; _col.gap = 7.0 if not _low else 6.0; _title.get_parent().custom_minimum_size.y = 58.0 * Hud.pt - sb.content_margin_top + e.y if _low and not _sub.visible else 0.0
	var tall := 92.0 if not (_low or _up) else (62.0 if _low else 112.0); _logo.custom_minimum_size = Vector2(tall * _logo.texture.get_width() / _logo.texture.get_height(), tall)
	_panel.position = Vector2.ZERO; _panel.custom_minimum_size = Vector2(minf(wide + (e.x if _low else 0.0), size.x), size.y); _panel.size = _panel.custom_minimum_size; _col.queue_sort(); _shade()

## The dark behind the words: from the left, or from the top as far as they go.
func _shade() -> void:
	var g: GradientTexture2D = _fade.texture; g.fill_to = Vector2(0, 1) if _up else Vector2(1, 0); _fade.position = Vector2.ZERO
	_fade.size = Vector2(_panel.size.x + 210.0, size.y) if not _up else Vector2(size.x, minf(_scroll.position.y + _panel.get_theme_stylebox("panel").content_margin_top + _col.get_combined_minimum_size().y + 190.0, size.y * 1.4))

func _label(t: String, f: Font, s: int, c: Color) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", c); return l

func _style(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(3); s.content_margin_left = 16; s.content_margin_right = 14; return s

func row(text: String, run: Callable, main_one := false) -> Button:
	if text == "BACK" and (_low or _up):
		for c in _back.pressed.get_connections(): _back.pressed.disconnect(c.callable)
		_back.pressed.connect(func() -> void: main.sound.shot("click", 0.6); run.call()); _back.visible = true; if _focus == null: _focus = _back
		return _back
	var b := _button(text, main_one); if main_one and page in ["home", "race", "cup"]: b.set_meta("wide", true)
	b.pressed.connect(func() -> void: main.sound.shot("click", 0.6); run.call()); b.mouse_entered.connect(func() -> void: if not b.disabled and main.controls.device != Controls.TOUCH: b.grab_focus()); _col.add_child(b)
	if _focus == null: _focus = b
	return b

func _button(text: String, main_one := false) -> Button:
	var b := Button.new(); b.text = text; b.custom_minimum_size.y = ROW if not (_low or _up) else 54; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_override("font", _bold); b.add_theme_font_size_override("font_size", 30 if not (_low or _up) else 27); b.clip_text = true
	b.add_theme_stylebox_override("normal", _style(Color(1, 1, 1, 0.055) if not main_one else Color(0.80, 0.10, 0.06, 0.95))); b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1, 0.16) if not main_one else Color(0.92, 0.16, 0.10))); b.add_theme_stylebox_override("focus", _style(Hud.YELLOW)); b.add_theme_stylebox_override("pressed", _style(Hud.YELLOW)); b.add_theme_stylebox_override("disabled", _style(Color(0.1, 0.11, 0.12, 0.7)))
	b.add_theme_color_override("font_focus_color", Hud.INK); b.add_theme_color_override("font_pressed_color", Hud.INK); b.add_theme_color_override("font_hover_color", Color.WHITE); b.add_theme_color_override("font_color", Hud.WHITE); b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4)); b.add_theme_color_override("font_hover_pressed_color", Hud.INK)
	return b

## A row with a value that goes left and right. The last bit of its name says what it does.
func option(text: String, values: Array, now: int, set: Callable) -> Button:
	var b := row(text, func() -> void: pass); var v := _label("", _bold, 28, Hud.WHITE); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_right = -14; v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(v)
	var at := [clampi(now, 0, values.size() - 1)]; var show := func() -> void: v.text = "‹ %s ›" % str(values[at[0]])
	var move := func(d: int) -> void: at[0] = posmod(at[0] + d, values.size()); show.call(); main.sound.shot("click", 0.45, 1.2); set.call(at[0])
	b.focus_entered.connect(func() -> void: v.add_theme_color_override("font_color", Hud.INK)); b.focus_exited.connect(func() -> void: v.add_theme_color_override("font_color", Hud.WHITE))
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e.is_action_pressed("ui_left", true): move.call(-1); b.accept_event()
		elif e.is_action_pressed("ui_right", true): move.call(1); b.accept_event()
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed: _where[b] = e.position.x)
	b.pressed.connect(func() -> void: var x: float = _where.get(b, 9999.0); _where.erase(b); var w := v.get_theme_font("font").get_string_size(v.text, 0, -1, 28).x; move.call(-1 if x > b.size.x - w - 14 and x < b.size.x - w * 0.5 - 14 else 1))
	show.call(); return b

func words(t: String, c := Color(0.80, 0.80, 0.78), s := 21) -> Label: var l := _label(t, _text, s, c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.set_meta("wide", true); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _col.add_child(l); return l
func space(h := 6) -> void: var c := Control.new(); c.custom_minimum_size.y = h; c.set_meta("wide", true); _col.add_child(c)

func show_page(name: String, title: String, sub := "") -> void:
	page = name; _many = false; visible = true; _title.text = title; _logo.visible = name == "home"; _title.visible = not _logo.visible; _sub.text = sub; _sub.visible = sub != ""; _focus = null; _back.visible = false; _scroll.scroll_vertical = 0
	for c in _col.get_children(): _col.remove_child(c); c.queue_free()
	fit()

## Two columns of rows whose value changes with left and right: up and down go through them in reading order.
func _chain() -> void:
	if _col.cols < 2 or page in ["home", "result", "season"]: return
	var all := _col.get_children().filter(func(c: Node) -> bool: return c is Button and not c.disabled)
	for i in all.size(): all[i].focus_neighbor_bottom = all[i].get_path_to(all[(i + 1) % all.size()]); all[i].focus_neighbor_top = all[i].get_path_to(all[i - 1])

func focus() -> void:
	_chain()
	if _focus: grab.call_deferred(_focus)

func grab(c: Variant) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree(): c.grab_focus()

func _unhandled_input(e: InputEvent) -> void:
	if not visible: return
	if e.is_action_pressed("ui_cancel"): picked.emit("back", page); get_viewport().set_input_as_handled()
	elif get_viewport().gui_get_focus_owner() == null and (e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_accept")): focus()

## Results, on the right side of the picture.
func table(race: Race) -> void:
	_many = race.order.size() > 10 and not _up; if _many: fit()
	var thin := _low or _up; var pair := _many or (_low and race.order.size() > 6); var tight := 7 if thin and race.order.size() > 12 else 0; var half := ceili(race.order.size() * 0.5); var list := range(race.order.size())
	if pair: list.sort_custom(func(a: int, b: int) -> bool: return a % half * 2 + a / half < b % half * 2 + b / half)      # Down the left side first, then the right
	for i: int in list:
		var r := race.order[i]; var t := lap_of(race, i) if race.session else "did not finish" if r.out else (Hud.clock(r.time + r.penalty) if i == 0 else "+%.2f" % (r.time + r.penalty - race.order[0].time - race.order[0].penalty)); if r.penalty > 0 and not r.out: t += "  (+%ds)" % r.penalty
		entry(i + 1, r.name, t, r == race.me, not pair, tight)

## In qualifying: the best lap, or how much slower than the first.
func lap_of(race: Race, i: int) -> String:
	var b := race.order[i].best_lap; var t := "no time" if b == 0.0 else (Hud.clock(b) if i == 0 else "+%.3f" % (b - race.order[0].best_lap)); return t if race.session == race.parts or i < race.stay else t + "  OUT"

## One line of a table.
func entry(place: int, name: String, t: String, mine: bool, wide := true, tight := 0) -> void:
	var thin := _low or _up; var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _style(Hud.YELLOW if mine else Color(0.13, 0.15, 0.17, 0.92))); var h := HBoxContainer.new(); p.add_child(h); var c := Hud.INK if mine else Hud.WHITE
	var a := _label(str(place), _head, 26 - tight, c); a.custom_minimum_size = Vector2(30, 34 if not thin else 28 - tight); h.add_child(a); var n := _label(name, _text, 22 - tight / 2, c); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; n.clip_text = true; h.add_child(n)
	h.add_child(_label(t, _text, 21 - tight / 2, c)); if wide: p.set_meta("wide", true)
	_col.add_child(p)
