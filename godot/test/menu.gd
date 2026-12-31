extends SceneTree
## godot --headless --fixed-fps 60 -s test/menu.gd [-- sizes, and hands for taps, mouse and keys]: the menus with real touches, a mouse, keys and a controller, on phones both ways up, a tablet and a computer. What a swipe must never do is press something.
const SIZES := {phone = [932, 430, Vector4(59, 0, 59, 21)], small = [667, 375, Vector4.ZERO], upright = [390, 844, Vector4(0, 47, 0, 34)], little = [320, 568, Vector4.ZERO], tablet = [1180, 820, Vector4.ZERO], tablet_up = [820, 1180, Vector4.ZERO], desk = [1280, 720, Vector4.ZERO], narrow = [480, 900, Vector4.ZERO]}
var main: Node
var menu: Menu
var bad := 0
var count := 0
var where := ""
func check(ok: bool, what: String) -> void:
	count += 1; if not ok: bad += 1; print("FAIL  ", where, ": ", what)
func wait(n: int) -> void: for i in n: await process_frame
func real(secs: float) -> void: var until := Time.get_ticks_usec() + int(secs * 1e6); while Time.get_ticks_usec() < until: await process_frame      # The menu counts taps by the real clock, and --fixed-fps runs ahead of it
func rest() -> void: await real(0.25)
const IDS := [0, -1500000000, -1, 1842013]      ## What browsers call a finger. An iPhone takes any number, also below zero
var turn := 0
func touch(p: Vector2, down: bool, id := 0, cancelled := false) -> void:
	if down and id == 0: turn += 1
	var e := InputEventScreenTouch.new(); e.index = IDS[turn % IDS.size()] + id; e.position = p; e.pressed = down; e.canceled = cancelled; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func drag(p: Vector2, by: Vector2, id := 0) -> void: var e := InputEventScreenDrag.new(); e.index = IDS[turn % IDS.size()] + id; e.position = p; e.relative = by; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func to_window(p: Vector2) -> Vector2: return root.get_final_transform() * p
func tap(p: Vector2) -> void: p = to_window(p); await touch(p, true); await wait(3); await touch(p, false)
func swipe(a: Vector2, b: Vector2, steps := 8) -> void:
	a = to_window(a); b = to_window(b); await touch(a, true)
	for i in range(1, steps + 1): await real(0.008); await drag(a.lerp(b, float(i) / steps), (b - a) / steps)
	await touch(b, false)
func mouse(p: Vector2, by := Vector2(1, 1)) -> void: var e := InputEventMouseMotion.new(); e.position = to_window(p); e.global_position = e.position; e.relative = by; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func click(p: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]: var e := InputEventMouseButton.new(); e.position = to_window(p); e.global_position = e.position; e.button_index = button; e.pressed = down; e.factor = 1.0; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func key(k: Key) -> void:
	for down in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func button(b: JoyButton) -> void:
	for down in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events(); await wait(2)
## Where an item is on the screen, and the middle of one of its values
func at(i: Menu.Item, k := -1) -> Vector2:
	var r := i.rect; if not (i.docked or i == menu._back): r.position += menu._view.position - Vector2(0, menu._pos)
	return r.get_center() if k < 0 else r.position + i.parts[k].get_center() - Vector2(maxf(i.slid, 0.0) if i.kind == "maps" else 0.0, 0)
func values() -> Array: return menu._items.map(func(i: Menu.Item) -> int: return i.at)
func still() -> void:
	for i in 400:
		if menu._down.is_empty() and menu._speed == 0.0 and is_nan(menu._goal) and menu._pos >= 0.0 and menu._pos <= menu._most(): return
		await process_frame

func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	menu = main.menu; main.season.career.best = 2; main.opt.races = 9
	var pages := {home = main.home, friends = main._friends_page, race = main._race_page, garage = main._garage_page, settings = main._settings_page, help = main._help_page, trial = main._trial_page, campaign = main.seasons.campaign, cup = main.seasons.cup, table = _table, end = _over, room = _room}
	var a := OS.get_cmdline_user_args(); var only := a[0].split(",") if a else PackedStringArray()
	for n: String in SIZES:
		if only and n not in only: continue
		var z: Array = SIZES[n]; var finger: bool = n not in ["desk", "narrow"]; root.size = Vector2i(z[0], z[1]); root.set_meta("edges", z[2]); main.controls.device = Controls.TOUCH if finger else Controls.KEYS
		for big: float in ([1.0, 1.35] if finger else [1.0]):
			root.set_meta("words", big); await wait(3); main._window(); await wait(2)
			for p: String in pages: where = "%s %s%s" % [n, p, " with big letters" if big > 1.0 else ""]; pages[p].call(); await wait(12); _fits(finger); if finger: await _swipes(pages[p])
	if only and "hands" not in only: _done(); return
	where = "taps"; root.set_meta("words", 1.0); root.size = Vector2i(932, 430); root.set_meta("edges", SIZES.phone[2]); main.controls.device = Controls.TOUCH; await wait(2); main._window(); await _taps()
	where = "mouse"; root.size = Vector2i(1280, 720); root.set_meta("edges", Vector4.ZERO); main.controls.device = Controls.KEYS; await wait(2); main._window(); await _mouse(); await _wheel()
	where = "race cards"; await _race_cards()
	where = "keys"; await _keys()
	_done()
func _table() -> void:
	main.season.start_stage(0); var s: Dictionary = main.season.career.series; s.results.append({order = s.field + [""], fast = ""}); s.minds = {s.field[0]: {sore = 1.0, heat = 3.0, met = 2, ahead = 1}}; main.seasons.table(s)
func _over() -> void:
	_table(); var s: Dictionary = main.season.career.series; while not Season.over(s): s.results.append({order = [""] + s.field, fast = ""})
	s.prizes = [0, 1]; main.seasons.table(s)
func _room() -> void:
	menu.show_page("room", "ROOM  QK7TD", "Friends open your link, or pick JOIN WITH A CODE and type QK7TD."); menu.act("START THE RACE", func() -> void: pass, true); menu.act("SEND THE LINK", func() -> void: pass); menu.act("LEAVE", func() -> void: pass)
	menu.head("PLAYERS  20/20"); menu.lineup(range(20).map(func(k: int) -> Dictionary: return {name = ["Bo", "Maximilian Longname"][k % 2], number = k, livery = k, me = k == 0, said = ["Host", "Loading", ""][k % 3]}))
	for k in 7: menu.option("Choice %d" % k, ["a", "b", "c"], 0, func(_i: int) -> void: pass)
	menu.focus()
func _done() -> void: print("%d checks, %s" % [count, "all fine" if bad == 0 else "FAIL %d" % bad]); quit(int(bad > 0))

## Everything is on the screen, big enough for a thumb, and nothing lies over something else.
func _fits(finger: bool) -> void:
	var whole := Rect2(Vector2.ZERO, menu.size).grow(1.0); var pt := Hud.pt; var all := menu._all()
	check(menu._view.size.y > 90.0 * pt, "the list has only %d points" % (menu._view.size.y / pt))
	for i in all:
		var r := i.rect
		if i.docked or i == menu._back: check(whole.encloses(r) and not r.intersects(menu._view.grow(-1.0)), "%s is off the screen or over the list" % i.text)
		else: check(r.position.x >= -1.0 and r.end.x <= menu._view.size.x + 1.0 and r.end.y <= menu._tall + 1.0, "%s is outside of the list" % i.text)
		if finger: check(r.size.y >= 43.5 * pt and r.size.x >= 43.5 * pt, "%s is only %d x %d points" % [i.text, r.size.x / pt, r.size.y / pt])
		for o in all: if o != i and o.docked == i.docked and o != menu._back and i != menu._back: check(not o.rect.grow(-1.0).intersects(r), "%s lies over %s" % [i.text, o.text])
		if i.kind != "maps": for q in i.parts: check(Rect2(Vector2.ZERO, r.size).grow(1.0).encloses(q), "a value of %s sticks out" % i.text)
		if finger and i.kind in ["choice", "steps", "paint"]: for q in i.parts: check(q.size.x >= 27.5 * pt and q.size.y >= 39.5 * pt, "a value of %s is only %d x %d" % [i.text, q.size.x / pt, q.size.y / pt])

func _swipes(again: Callable) -> void:
	var before := values(); var page := menu.page; var title := menu._title.text; var opt := str(main.opt); var v := menu._view; await rest()
	for i in menu._all():      # From the middle of every button and row, up and down, slowly and as a flick
		if i.docked or i == menu._back or not v.grow(-4.0).has_point(at(i)): continue
		for way: float in [-1.0, 1.0]: for steps: int in [3, 9]: await swipe(at(i), at(i) + Vector2(6, way * 120.0 * Hud.pt), steps); check(menu.page == page and menu._title.text == title and values() == before and str(main.opt) == opt and main.state == "menu", "a swipe from %s pressed something" % i.text)
		if menu.page != page or main.state != "menu": main._out(); again.call(); await wait(5); return
		await still()
		if menu._most() > 60.0 * Hud.pt:      # Wherever a finger lands, on a slider or a button too, the page goes with it
			var up: bool = menu._pos < menu._most() * 0.5; var was := menu._pos; var p := at(i); if v.grow(-4.0).has_point(p): await swipe(p, p + Vector2(4, (-50.0 if up else 50.0) * Hud.pt), 6); check((menu._pos - was) * (1.0 if up else -1.0) > 25.0 * Hud.pt, "a finger on %s moves the page only %d" % [i.text, absf(menu._pos - was) / Hud.pt]); await still()
	if menu._most() > 60.0 * Hud.pt:      # It moves as far as the finger, and rolls on
		menu._pos = 0.0; var c := v.get_center(); await swipe(c + Vector2(0, 40) * Hud.pt, c - Vector2(0, 40) * Hud.pt, 3); check(menu._pos > 45.0 * Hud.pt, "a swipe moved the page only %d" % (menu._pos / Hud.pt)); await still()
		check(menu._pos >= 0.0 and menu._pos <= menu._most() + 0.5, "it rests in between"); menu._pos = menu._most(); await swipe(c, c - Vector2(0, 90) * Hud.pt, 4); await still(); check(absf(menu._pos - menu._most()) < 1.0, "it springs back at the end %s" % [[menu._pos, menu._most(), menu._speed, menu._goal]])
		var last := menu._items.filter(func(i: Menu.Item) -> bool: return i.picks()); if last: menu._show(last[-1]); await still(); check(v.has_point(at(last[-1])), "%s can be reached" % last[-1].text)
		menu._pos = 0.0
	check(menu._hot == null and menu._by == Menu.FINGER, "nothing stays lit after a finger")

func _taps() -> void:
	main._race_page(); await rest(); await wait(10); var o: Dictionary = main.opt; o.laps = 3; o.cars = 7; o.kind = 0; main._race_page(); await rest(); await wait(10)
	await tap(at(menu.find("Laps"), 2)); check(o.laps == 8, "a tap on 8 laps gives %d" % o.laps); await tap(at(menu.find("Kind"), 1)); check(o.kind == 1, "endurance")
	var s := menu.find("Other karts"); var t := s.parts[0]; var p := at(s, 0); var x0 := p.x - t.size.x * 0.5; await swipe(Vector2(x0 + t.size.x * 0.34, p.y), Vector2(x0 + t.size.x, p.y + 4.0)); check(o.cars == 19, "the slider goes to the end: %d" % o.cars)
	await tap(Vector2(x0 + 1.0, p.y)); check(o.cars == 1, "a tap on the start of the slider: %d" % o.cars); await swipe(p, p + Vector2(0, -80) * Hud.pt); check(o.cars == 1, "an upward swipe over the slider leaves it alone"); await still()
	menu._pos = 0.0; var m := menu.find("Track"); var was := m.at; await swipe(at(m), at(m) - Vector2(200, 5) * Hud.pt); check(m.slid > 100.0 * Hud.pt and m.at == was, "the maps slide and none is picked: %s" % [[m.slid, m.at, was, m.rect, menu._speed]]); m.slid = 0.0; await tap(at(m, 1)); check(o.track == Track.ALL.keys().filter(Track.here)[1], "a tap picks a track"); o.track = Track.FIRST
	var b := menu.find("Damage"); menu._show(b); await still(); var d: bool = o.damage; await tap(at(b)); check(o.damage != d, "a switch"); await tap(at(b))
	# A finger that stays, that is taken away by the phone, that slides off, and a second one
	await swipe(at(menu.find("START")), at(menu.find("START")) - Vector2(0, 100) * Hud.pt); check(main.state == "menu", "sliding off START"); var q := to_window(at(menu.find("START"))); await touch(q, true); await touch(q, false, 0, true); check(main.state == "menu", "a touch that the phone takes back"); 
	menu._pos = 0.0; q = to_window(at(menu.find("Laps"), 0)); await touch(q, true); await touch(to_window(at(menu.find("START"))), true, 1); await touch(to_window(at(menu.find("START"))), false, 1); check(main.state == "menu" and o.laps == 8, "a second finger does nothing"); await touch(q, false); check(o.laps == 3, "and the first still counts")
	menu._speed = 900.0 * Hud.pt; await tap(at(menu.find("Laps"), 3)); check(o.laps == 3 and absf(menu._speed) < 1.0, "a tap on a rolling page only stops it")
	main._garage_page(); await rest(); await wait(10); var no := menu.find("Number"); menu._show(no); await still(); o.number = 42; no.at = 42; q = to_window(at(no, 1)); await tap(at(no, 1)); check(o.number == 43, "one further"); await touch(q, true); await real(1.2); await touch(q, false); check(o.number != 43, "holding the arrow goes on: %d" % o.number)
	var c := menu.find("Colours"); menu._show(c); await still(); await tap(at(c, 5)); check(o.livery == 5, "a colour"); menu._pos = 0.0; await tap(at(menu._back)); check(menu.page == "home", "back"); await tap(at(menu.find("SETTINGS"))); check(menu.page == "home", "the second half of a double tap is left out"); await rest(); await tap(at(menu.find("SETTINGS"))); check(menu.page == "settings", "settings")
	# A room is built again while a finger is on it
	var built := [0]; var build := func() -> void: menu.show_page("room", "ROOM  X"); built[0] += 1; for i in 12: menu.option("Row %d" % i, ["a", "b"], 0, func(_k: int) -> void: pass)
	build.call(); menu.focus(); await rest(); await wait(10); await touch(to_window(menu._view.get_center()), true); check(menu.busy(func() -> void: build.call(); menu.focus()) and built[0] == 1, "it waits for the finger"); await drag(to_window(menu._view.get_center() - Vector2(0, 70) * Hud.pt), Vector2(0, -70)); await touch(to_window(menu._view.get_center() - Vector2(0, 70) * Hud.pt), false); await still(); await wait(3); check(built[0] == 2 and menu._pos > 30.0 * Hud.pt, "and stays where it was: %d %d" % [built[0], menu._pos])
	main.home(); await rest(); await wait(10); o.cars = 3; await tap(at(menu.find("RACE BOTS"))); await rest(); await wait(5); await tap(at(menu.find("START"))); await wait(5); check(main.state == "race", "a race"); main._pressed("pause"); await rest(); await wait(12); check(menu._on.text == "CARRY ON", "pause starts at CARRY ON"); await tap(at(menu.find("SETTINGS"))); check(menu.page == "settings", "settings in a race"); await rest(); await swipe(at(menu.find("Steering")), at(menu.find("Steering")) - Vector2(0, 80) * Hud.pt); check(menu._pos > 30.0 * Hud.pt, "and they scroll there too"); await still(); await tap(at(menu._back)); check(menu.page == "pause", "and back"); await rest(); await tap(at(menu.find("CARRY ON"))); check(main.state == "race" and not menu.visible, "carry on"); main._out()

func _mouse() -> void:
	main._race_page(); await wait(12); var o: Dictionary = main.opt; o.laps = 3; main._race_page(); await wait(3); await mouse(at(menu.find("Laps"))); check(menu._hot == menu.find("Laps") and menu._by == Menu.MOUSE, "the mouse lights it up"); await mouse(menu.size - Vector2(5, 300)); check(menu._hot == null, "and no longer when it has gone")
	await mouse(at(menu.find("Laps"), 1)); await click(at(menu.find("Laps"), 1)); check(o.laps == 5, "a click"); await click(menu._view.get_center(), MOUSE_BUTTON_WHEEL_DOWN); await wait(20); check(menu._pos > 20.0 or menu._most() < 20.0, "the wheel"); menu._pos = 0.0
	await rest(); await tap(at(menu.find("Laps"), 0)); check(o.laps == 3 and menu._hot == null and menu._by == Menu.FINGER, "a finger on the same computer leaves nothing lit: %s" % [[o.laps, menu._hot, menu._by]]); main.controls.device = Controls.KEYS; main._window()

## Two fingers on a trackpad: many small steps that never go quite straight
func push(d: Vector2, steps := 12) -> void:
	for k in steps: menu.wheel(d + Vector2(0, [0, 1, -1][k % 3]) if absf(d.x) > absf(d.y) else d + Vector2([0, 1, -1][k % 3], 0)); await process_frame
func _wheel() -> void:
	main._race_page(); await wait(12); await real(0.3); var i := menu.find("Track"); var v := i.values[i.at] as String; var laps: int = main.opt.laps; menu._pos = 0.0; await wait(2); var over := Vector2(menu._view.position.x + i.rect.size.x * 0.4, at(i).y); await mouse(over); i.slid = 0.0; i.goal = NAN; var far := menu._far(i)
	check(far > 200.0 and menu._most() > 40.0, "there is something to push: %s" % [[far, menu._most()]]); await push(Vector2(8, 3)); check(i.slid > 60.0 * Hud.pt and menu._pos == 0.0, "right shows the maps at the right, and the page stays: %s" % [[i.slid, menu._pos]])
	await push(Vector2(-20, 6)); check(i.slid == 0.0 and menu._pos == 0.0, "left goes back, and further left changes nothing"); await push(Vector2(6, 5)); check(i.slid > 40.0 and menu._pos == 0.0, "nearly diagonal, still only the maps"); var was := i.slid
	await real(0.2); await push(Vector2(1, 6)); check(menu._pos > 30.0 and i.slid == was, "down scrolls the page, not the maps: %s" % [[menu._pos, i.slid, was]]); await push(Vector2(1, -9)); await push(Vector2(1, -9)); check(menu._pos == 0.0, "and up again")
	await mouse(over); await push(Vector2(-9, 1), 30); check(i.slid == 0.0, "turning in the middle of a push works too"); await real(0.2); await mouse(at(menu.find("Laps"))); await push(Vector2(9, 1)); check(i.slid == 0.0 and menu._pos < 20.0, "sideways elsewhere does nothing"); menu._pos = 0.0; await wait(2)
	await real(0.2); await mouse(over); await click(over, MOUSE_BUTTON_WHEEL_RIGHT); await wait(30); check(i.slid > 50.0, "a wheel to the right"); await real(0.2); await click(over, MOUSE_BUTTON_WHEEL_LEFT); await wait(30); check(i.slid == 0.0, "and to the left"); await real(0.2); await click(over, MOUSE_BUTTON_WHEEL_DOWN); await wait(30); check(menu._pos > 20.0 and i.slid == 0.0, "a wheel down is for the page"); menu._pos = 0.0; await wait(3)
	var right := Vector2(menu._view.position.x + i.rect.size.x - 18.0 * menu._u, at(i).y); var left := Vector2(menu._view.position.x + 18.0 * menu._u, at(i).y); await mouse(left); await rest(); var n := 0
	while i.slid < far - 1.0 and n < 12: await click(right); await wait(40); n += 1
	check(n > 0 and n < 8 and absf(i.slid - far) < 1.0, "the arrow gets to the last map: %d" % n); while i.slid > 1.0 and n < 24: await click(left); await wait(40); n += 1
	await real(0.2); await mouse(right); await click(right); menu.wheel(Vector2(0, 100)); await wait(30); check(menu._pos > 20.0, "a wheel right after the arrow"); await real(0.2); menu.wheel(Vector2(0, -200)); await wait(30); await mouse(left); while i.slid > 1.0 and n < 24: await click(left); await wait(40); n += 1
	check(i.slid < 1.0 and i.values[i.at] == v and main.opt.laps == laps, "and back, and picked nothing"); await click(left); await wait(20); check(i.values[i.at] == i.values[0], "without an arrow a click there picks the map")

## After each race of a cup the next one has the ring. Pressing it starts it, and the others do nothing. With a mouse, a finger and keys.
func _race_cards() -> void:
	for n in 3:
		main.season.start_stage(0); var s: Dictionary = main.season.career.series; for k in n: s.results.append({order = s.field + [""], fast = ""})
		s.rounds[n].track = main.track.id
		for how: String in ["mouse", "finger", "keys"]:
			main.controls.device = Controls.TOUCH if how == "finger" else Controls.KEYS; main._window(); main.home(); main.seasons.campaign(); await rest(); await wait(12); var i: Menu.Item = menu._items.filter(func(q: Menu.Item) -> bool: return q.kind == "rounds")[0]
			check(i.at == n and i.ids[n].state == "next" and i.ids.filter(func(e: Dictionary) -> bool: return e.state == "next").size() == 1, "race %d is the next one" % (n + 1))
			for k in 3:
				if k == n or how == "keys": continue
				if how == "mouse": await mouse(at(i, k)); await click(at(i, k))
				else: await tap(at(i, k))
				await wait(3); check(main.state == "menu", "%s: race %d can't be started after %d" % [how, k + 1, n])
			match how:
				"mouse": await mouse(at(i, n)); check(menu._lit(i) == 1, "the mouse lights it up"); await click(at(i, n))
				"finger": await tap(at(i, n))
				"keys": await key(KEY_UP); menu._on = i; await key(KEY_ENTER)
			await wait(5); check(main.state == "race" and main.season.racing() and Season.round_of(s) == n, "%s: race %d starts from its card" % [how, n + 1]); main._out(); await rest()
	main.season.career.series = {}; main.season.career.best = 0; main.controls.device = Controls.KEYS; main._window(); main.seasons._cup_page(1); check(not menu._items.any(func(q: Menu.Item) -> bool: return q.kind == "rounds" and q.picks()), "nothing to start in a locked cup"); main.season.career.best = 2
func _keys() -> void:
	main.season.career.series = {}
	for p: Callable in [main.home, main._race_page, main._garage_page, main._settings_page, main.seasons.campaign, main.seasons.cup]:      # Down alone gets to every line, and around
		p.call(); await wait(4); var seen := {}; var all := menu._all().size()
		for i in all * 2: await key(KEY_TAB); seen[menu._on] = true
		check(seen.size() == all, "%s: Tab finds %d of %d" % [menu.page, seen.size(), all]); seen.clear()
		for i in all * 2: await key(KEY_DOWN); seen[menu._on] = true; await wait(8); check(menu._on.docked or menu._on == menu._back or menu._view.grow(2.0).encloses(Rect2(menu._on.rect.position + menu._view.position - Vector2(0, menu._pos if is_nan(menu._goal) else menu._goal), menu._on.rect.size)), "%s can be seen when the keys are there" % menu._on.text)
		if menu.page != "home": check(seen.size() == all - int(not menu._dock.is_empty()), "%s: down finds %d of %d" % [menu.page, seen.size(), all])
	main._race_page(); await wait(3); check(menu._on.text == "START", "keys begin at START"); await key(KEY_DOWN); check(menu._on.kind == "maps", "then the first row"); await key(KEY_DOWN); await key(KEY_DOWN); var o: Dictionary = main.opt; o.laps = 3; menu._on.at = 0; await key(KEY_RIGHT); check(o.laps == 5, "right"); await key(KEY_LEFT); check(o.laps == 3, "left"); await key(KEY_ESCAPE); check(menu.page == "home", "escape")
	await button(JOY_BUTTON_DPAD_DOWN); main.home(); await wait(3); menu._on = menu.find("SETTINGS"); await button(JOY_BUTTON_A); check(menu.page == "settings" and main.controls.device == Controls.PAD, "A on a controller"); await button(JOY_BUTTON_B); check(menu.page == "home", "and B")
	menu._on = menu.find("RACE BOTS"); await key(KEY_ENTER); await wait(3); await key(KEY_ENTER); await wait(5); check(main.state == "race", "Enter races"); main._out()
