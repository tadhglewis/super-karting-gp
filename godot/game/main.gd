extends Node3D
## Holds it all together: loading, menus, the camera, and the steps of a race.

var opt := {track = "mooresville", name = "", number = 7, livery = 0, style = 0, laps = 3, kind = 0, cars = 7, level = 1, damage = true, safety = true, sky = 0, hour = 0, camera = 0, volume = 8, voice = true, line = true, help = 1, sense = 5, touch_steer = 0, auto_gas = false, swap = false, rumble = true, shake = 5, quality = -1, most = 3, helmet = 0, plate = 0, pressure = 5, sprocket = 78, best = 0.0, races = 0, wins = 0, last = 0, slide = 0.0, ghost = 1, quali = 0, gears = 0, own_gears = false}
var _gear := 0               ## Gear changes I heard
var ghost := Ghost.new()
var season := Season.new()
var seasons := SeasonPages.new(self)      ## The pages of the campaign and the championships
var rival: Ghost.Lap         ## The lap a friend sent
var _trial := false          ## Alone against the clock
var quali := Qualifying.new(self)
var _grid: Array = []        ## The order that the qualifying gave, for racing again
var _sent := ""
var _beaten := false
var track: Track
var world: World
var race: Race
var controls: Controls
var hud: Hud
var menu: Menu
var sound: Sound
var boxes: PitBoxes
var effects: Effects
var backfire: Backfire
var net: Net
var cam: Camera3D
var show_kart: KartView
var lineup := Lineup.new()
var show_sim: KartSim
var state := "loading"       ## loading, menu, race, paused, result, replay
var light := false
var _ui: CanvasLayer
var _load: ColorRect
var _bar: ColorRect
var _basis := Basis.IDENTITY
var _look := 0.0
var _count := 0.0
var _said := {}
var _orbit := 0.0
var _slow := 0.0
var _place := 0
var _passes := 0          ## Places I took back or won in this race
var _worst := 0
var _began_at := 1
var _learn := 99          ## The next thing the first races teach
var _done_once := false   ## Counted this race as driven
var _wait_place := 0.0
var _last_page := "home"
var _sheet_tell: JavaScriptObject
var _sheet_done: Callable
var _end_cam := 0.0
var _next: Menu.Item              ## When the next public race starts
var _by_myself := true        ## This race is mine alone
var _drift := 0.0
var _notice := ""
var _tests := false
var _debug_word := ""
var picture: Picture
var replay := Replay.new()
var speed := SpeedTest.new(self)
var packs: Packs
var _fetching := false

var _test_speed := false
var _show_race := false     # #watch in the address: a computer drives my kart, to see and measure a race without touching anything
func _ready() -> void:
	_tested = get_tree().get_script() != null; _take(_device()); _loading(); _open_save(); await get_tree().process_frame; await get_tree().process_frame
	light = _is_slow()
	if OS.has_feature("web"):
		var q := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('kw-debug')??({'#speed':'1','#watch':'watch','#tracks':'tracks'}[location.hash]??'')"))
		_debug_word = q
		if q: _tests = true; light = q in ["plain", "blind", "speed-blind"] or (light and not "full" in q)
		if "watch" in q: _show_race = true
		if "tracks" in q: Track.all_of_them = true
		if "speed" in q: _test_speed = true
		if "level" in q: opt.quality = int(q.substr(q.find("level") + 5, 1))
		if "karts" in q: opt.cars = int(q.substr(q.find("karts") + 5, 2))
		if "quick" in q: Engine.max_physics_steps_per_frame = 200; Engine.time_scale = 3.0; Engine.physics_ticks_per_second = 180      # A whole race in a third of the time, on a slow computer too
	packs = Packs.new(); add_child(packs); var first: String = opt.track if Track.here(opt.track) else Track.FIRST; if not await packs.fetch(first, func(f: float) -> void: _progress(0.1 * f)): first = Track.FIRST
	while not _opened: await get_tree().process_frame      # The site may have to ask which save they want
	track = Track.new(first); _progress(0.12); await get_tree().process_frame
	world = World.new(); add_child(world); var steps := [0]
	await world.build(track, light, func() -> void: steps[0] += 1; _progress(0.12 + 0.4 * minf(steps[0] / 34.0, 1.0)); await get_tree().process_frame)
	race = Race.new(); add_child(race); race.setup(track, world); boxes = PitBoxes.new(); add_child(boxes); boxes.setup(race); boxes.gun.connect(func(r: Racer) -> void: if r == race.me: sound.shot("gun", 0.55)); effects = Effects.new(); effects.wreck.off.connect(_lost); add_child(effects); effects.setup(track, light); world.sunny.append(effects.haze); effects.dots.visible = false; backfire = Backfire.new(); add_child(backfire); backfire.setup(effects); backfire.pop.connect(_popped)
	cam = Camera3D.new(); cam.near = 0.06; cam.far = 1000.0; picture = Picture.new(); picture.world = world; add_child(picture); world.eye = picture.view; picture.view.disable_3d = "blind" in _debug_word; picture.view.add_child(cam); cam.current = true
	ghost.setup(track); add_child(ghost); sound = Sound.new(); sound.race = race; add_child(sound); controls = Controls.new(); add_child(controls)
	_ui = CanvasLayer.new(); _ui.layer = 4; add_child(_ui); hud = Hud.new(); hud.race = race; hud.controls = controls; hud.ghost = ghost; hud.visible = false; _ui.add_child(hud)
	var top := CanvasLayer.new(); top.layer = 8; add_child(top); menu = Menu.new(); menu.main = self; menu.visible = false; top.add_child(menu)
	add_child(replay); add_child(speed); replay.setup(self, _ui); net = Net.new(); net.race = race; net.track = track.id; add_child(net); _progress(0.54); await get_tree().process_frame
	_wire(); _apply(); picture.level = (1 if "tired" in _debug_word else 0) if light else (1 if OS.has_feature("web_android") or OS.has_feature("web_ios") else 2); picture.level = mini(picture.level, opt.most); _quality()
	if not "cold" in _debug_word: await _prepare(0.55)
	if opt.quality < 0 and not light and picture.level > 0:
		var best: int = await picture.pick(func(_f: float) -> void: await get_tree().process_frame)
		if best < picture.level: picture.level = best; _quality(); await _prepare(0.75)
	_showroom(); await get_tree().process_frame; _progress(1.0)
	for i in 3: await get_tree().process_frame
	_load.get_parent().queue_free(); home(); if OS.has_feature("web"): _page_ready()
	sound.hush(true)
	var sent := str(JavaScriptBridge.eval("/^#lap=/.test(location.hash)?location.hash:''")) if OS.has_feature("web") else ""
	if sent: await _open_lap(sent)
	var room := str(JavaScriptBridge.eval("window.Sheet?window.Sheet.invited():''")) if OS.has_feature("web") else ""
	if _test_speed: speed.run()
	elif "probe" in _debug_word: var probe := Probe.new(self); add_child(probe); probe.run()
	elif _show_race: _solo(); race._make_ai(race.me)
	elif Site.online(): _meet(room if room != "null" else "")

## Takes the page's loading screen away, once the menu has been drawn under it.
func _page_ready() -> void: await get_tree().process_frame; await get_tree().process_frame; JavaScriptBridge.eval("window.kwReady&&kwReady()")

func _loading() -> void:
	var c := CanvasLayer.new(); c.layer = 20; add_child(c); _load = ColorRect.new(); _load.color = Hud.YELLOW; _load.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.add_child(_load)
	var z := get_viewport().get_visible_rect().size; var l := TextureRect.new(); l.texture = load("res://art/logo_ink.svg"); l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; l.size = Vector2(minf(z.x * 0.72, z.y * 1.1), z.y); l.position.x = (z.x - l.size.x) * 0.5; _load.add_child(l)
	var b := ColorRect.new(); b.color = Color(0, 0, 0, 0.18); b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); b.offset_top = -18; _load.add_child(b); _bar = ColorRect.new(); _bar.color = Hud.INK; _bar.size = Vector2(0, 18); b.add_child(_bar)

## On the web the page shows this same picture on top, from the download on, and this only moves its bar.
func _progress(f: float) -> void:
	if OS.has_feature("web") and state == "loading": JavaScriptBridge.eval("window.kwLoad&&kwLoad(%.3f)" % (0.6 + 0.4 * f))
	_bar.size.x = get_viewport().get_visible_rect().size.x * f

## Without a real graphics card, or on an old phone, the plain look from the start.
func _is_slow() -> bool:
	var g := RenderingServer.get_video_adapter_name().to_lower()
	if OS.has_feature("web"): g += str(JavaScriptBridge.eval("(()=>{try{const g=document.createElement('canvas').getContext('webgl'),e=g.getExtension('WEBGL_debug_renderer_info');return String(g.getParameter(e?e.UNMASKED_RENDERER_WEBGL:g.RENDERER))}catch{return ''}})()")).to_lower()
	return "swiftshader" in g or "llvmpipe" in g or "software" in g or "basic render" in g

var _opened := false      ## The save is here
var _saving := false
var _save_was := ""
var _device_was := ""
var _tested := false      ## A script in test/ runs the game. It leaves the player's files alone, unless it has a folder of its own

func _device() -> Dictionary: return {} if _tested and Saves.folder == "user://" else Saves.device()

func _take(it: Dictionary) -> void: for k: String in opt: if it.has(k): opt[k] = type_convert(it[k], typeof(opt[k]))

func _open_save() -> void:
	var it: Variant = get_window().get_meta("save", [{}])[0] if _tested else await Site.load_save()
	if it is Dictionary:
		if it.get("kart") is Dictionary: _take(Saves.mine(it.kart))
		if it.get("season") is Dictionary: season.take(it.season)
		if it.get("laps") is Dictionary: ghost.laps = it.laps
	else: opt.number = randi_range(2, 98); opt.livery = randi() % 12; opt.style = randi() % 5
	_save_was = JSON.stringify(_save()); season.changed.connect(save); _opened = true

func _save() -> Dictionary: return {kart = Saves.mine(opt), season = season.kept(), laps = ghost.laps}

## Call it after any change in `opt`, the season or the laps. Only what is new goes anywhere, so a setting never makes a new save.
func save() -> void:
	var text := JSON.stringify(Saves.here(opt)); if text != _device_was and not (_tested and Saves.folder == "user://"): _device_was = text; Saves.keep_device(text)
	if not _saving: _saving = true; _send_save.call_deferred()      # The end of a race changes several things at once

func _send_save() -> void:
	_saving = false; var it := _save(); var text := JSON.stringify(it); if text == _save_was: return
	_save_was = text; var where := season.where(); if where == "" and opt.races > 0: where = "%d race%s driven" % [opt.races, "" if opt.races == 1 else "s"]
	if _tested: get_window().set_meta("save", [JSON.parse_string(text), where])
	else: Site.save(it, where)

func _apply() -> void:
	sound.volume = opt.volume / 10.0; sound.voice_on = opt.voice; controls.help = opt.help; controls.sense = 0.6 + opt.sense * 0.08; controls.touch_steer = opt.touch_steer; controls.auto_gas = opt.auto_gas; controls.own_gears = opt.own_gears; ghost.gears = opt.gears == 1; controls.swap = opt.swap; controls.rumble = opt.rumble

func _quality() -> void:
	picture.use(opt.quality if opt.quality >= 0 else picture.level, opt.quality < 0); _window()
	if not get_window().size_changed.is_connected(_window): get_window().size_changed.connect(func() -> void: _window(); picture.resize())

## Changing the picture makes the graphics card prepare everything again: that happens here, behind the yellow screen, and never in a race.
func _look_soon() -> void:
	_asked += 1; var n := _asked; await get_tree().create_timer(0.8).timeout
	if n == _asked: _new_look()

var _asked := 0
func _new_look() -> void:
	_loading(); await get_tree().process_frame; await get_tree().process_frame; _quality(); await _prepare(0.0); _load.get_parent().queue_free(); if menu.visible and menu.page == "settings": _settings_page()

## The last race was too much for this device even with the fewest pixels, so the next one is simpler, and it stays that way here.
func _lighter() -> void:
	if not picture.auto or picture.tired < 3 or picture.level == 0 or state == "moving": return
	var was := state; state = "moving"; net.track = ""; picture.level -= 1; opt.most = picture.level; save()
	_loading(); for i in 2: await get_tree().process_frame
	_quality(); await _prepare(0.0); _load.get_parent().queue_free(); world.start_lights(3); state = was; net.loaded(track.id)

func _prepare(from: float) -> void:
	await picture.warm(cam, race, effects, func(f: float) -> void: _progress(from + (1.0 - from) * f); await get_tree().process_frame)

## How many pixels the screen has to a point. A test says it itself.
func _dots() -> float: return maxf(get_window().get_meta("dpr", DisplayServer.screen_get_scale()), 1.0)

## A phone gets bigger letters than a desk, but no bigger than it needs: about 520 units over its short side. Everything else that has to fit a thumb goes by Hud.pt.
func _window() -> void:
	var w := get_window(); var css := Vector2(w.size) / _dots(); var one := minf(css.x / 1280.0, css.y / 720.0); var side := minf(css.x, css.y); var touch := controls and controls.device == Controls.TOUCH
	w.content_scale_factor = clampf(side / 520.0, 0.66, 0.95) / one if touch else (clampf(620.0 / maxf(css.y, 200.0), 1.0, 1.45) if css.y < 560.0 else 1.0)
	Hud.pt = 1.0 / (one * w.content_scale_factor); Hud.small = side < 600.0; Hud.safe = Vector4.ZERO
	if touch: Hud.safe = _edges() * Hud.pt
	Hud.words = _words() if touch else 1.0
	if menu: menu.fit()

## How much bigger the player likes to read than usual, from the text size of the phone: on an iPhone the font of the system tells, on Android the browser.
func _words() -> float:
	if get_window().has_meta("words"): return get_window().get_meta("words")
	if not OS.has_feature("web"): return 1.0
	return clampf(float(JavaScriptBridge.eval("(()=>{const d=document.createElement('div');d.style.cssText='position:fixed;visibility:hidden;font-size:calc(17px*env(preferred-text-scale,1))';d.style.font='-apple-system-body';document.body.append(d);const s=parseFloat(getComputedStyle(d).fontSize)/17;d.remove();return s||1})()")), 0.9, 1.35)

## What the notch and the round corners take, in points: left, top, right, bottom.
func _edges() -> Vector4:
	if get_window().has_meta("edges"): return get_window().get_meta("edges")
	if not OS.has_feature("web"): return Vector4.ZERO
	var it: Variant = JSON.parse_string(str(JavaScriptBridge.eval("(()=>{const d=document.createElement('div');d.style.cssText='position:fixed;visibility:hidden;padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)';document.body.append(d);const c=getComputedStyle(d),r=[c.paddingLeft,c.paddingTop,c.paddingRight,c.paddingBottom].map(parseFloat);d.remove();return JSON.stringify(r)})()")))
	return Vector4(it[0], it[1], it[2], it[3]) if it is Array and it.size() == 4 else Vector4.ZERO

func _wire() -> void:
	controls.pressed.connect(_pressed); controls.used.connect(func(_d: int) -> void: _window()); race.said.connect(_heard); race.hit.connect(_hit); race.lamp.connect(func(_on: int) -> void: sound.shot("beep", 0.55, 0.8)); race.lap_done.connect(_lap); race.ended.connect(func() -> void: if net.on: net.over() elif state == "result": _result_again())
	sound.speaking.connect(func(t: String, secs: float) -> void: hud.said = t; hud.said_for = secs); menu.picked.connect(_picked)
	net.changed.connect(_net_changed); net.problem.connect(_problem); net.race_on.connect(_net_race); net.news.connect(func(what: String, more: String) -> void: if state in ["race", "paused"]: hud.tell(what, more, 0, 3.0))
	net.race_over.connect(func() -> void: if state == "result": _result_again() elif state == "paused": _resume())
	if OS.has_feature("web"): _sheet_tell = JavaScriptBridge.create_callback(func(a: Array) -> void: _sheet(str(a[0]))); JavaScriptBridge.eval("window.Sheet&&(window.kartSheet=0)"); var s := JavaScriptBridge.get_interface("Sheet"); if s: s.listen(_sheet_tell)

## Goes to another track, behind the yellow screen, and forgets the race there was. False when this device doesn't have it. Everything that is about a track is set up again here.
func use_track(id: String) -> bool:
	while state == "moving": await get_tree().process_frame
	if id == track.id: return true
	if not Track.here(id): return false
	var was := state; state = "moving"; _loading(); for i in 2: await get_tree().process_frame
	if not await packs.fetch(id, func(f: float) -> void: _progress(0.1 * f)): _load.get_parent().queue_free(); state = was; return false
	sound.hush(true); sound.quiet(); sound.forget(); race.clear(); effects.clear_marks(); hud.visible = false; cam.reparent(self); var same := World.kept; World.kept = {}; world.queue_free(); await get_tree().process_frame
	track = Track.new(id); _progress(0.12); await get_tree().process_frame; var steps := [0]
	world = World.new(); add_child(world); world.eye = picture.view; await world.build(track, light, func() -> void: steps[0] += 1; _progress(0.12 + 0.5 * minf(steps[0] / 34.0, 1.0)); await get_tree().process_frame)
	race.setup(track, world); effects.track = track; world.sunny.append(effects.haze); net.track = ""; ghost.setup(track); picture.world = world; cam.reparent(picture.view); cam.current = true; _stand(); _quality(); await _prepare(0.65); same.clear()
	_load.get_parent().queue_free(); world.start_lights(3); state = was; net.loaded(id); return true

## Back to the menu, because the track that was asked for can't be had.
func no_track(id: String) -> void: net.leave(); _notice = "%s couldn't be downloaded. Check your connection and try again." % Track.ALL.get(id, "That track"); home()

## The cards that pick one of the tracks on this device.
func track_row(changed: Callable) -> void:
	var ids := Track.ALL.keys().filter(Track.here); if ids.size() > 1: menu.maps(ids.map(func(i: String) -> String: return Track.ALL[i]), ids, maxi(ids.find(opt.track), 0), func(i: int) -> void: opt.track = ids[i]; save(); packs.soon(ids[i]); changed.call())

# --- the showroom behind the menus

func _stand() -> void:
	show_sim = KartSim.new(); show_sim.track = track; show_sim.gears = opt.gears == 1; var s := track.length - 12.0; show_sim.reset(track.place(s, track.at(track.lane, s)), track.heading(s)); show_sim.held = true; for i in 40: show_sim.advance(1.0 / 60, 4)

func _showroom() -> void:
	lineup.main = self; add_child(lineup); _stand(); show_kart = KartView.new(); add_child(show_kart); show_kart.setup(opt.livery, opt.style, opt.number); show_kart.fine(); show_kart.trophies(opt.helmet, opt.plate); show_kart.update(show_sim, 0.016); world.start_lights(3)

func _show_cam(delta: float) -> void:
	world.look_from(cam.global_position); var room: bool = net.on and menu.page == "room"
	if room: lineup.stand(delta)
	else: lineup.clear()
	_orbit += delta * 0.10; var a := 0.9 + 0.55 * sin(_orbit); var p := show_sim.pos; var seen := get_viewport().get_visible_rect().size; var up := seen.y > seen.x; var near: bool = menu.page == "garage"; var d := (3.6 if not near else 3.1) * (1.0 if not up else clampf(1.05 * seen.y / seen.x, 1.2, 2.0))
	if room:
		a = 0.10 * sin(_orbit) - (0.0 if up else atan(tan(deg_to_rad(21.0)) * seen.x / seen.y * menu.covers() * 0.86))      # From straight ahead, although the karts are not in the middle of the screen
		d = d * (1.15 if up else clampf(0.95 / ((1.0 - menu.covers()) * seen.x / seen.y), 1.0, 1.4)) + lineup.out(); p += lineup.middle()
	cam.fov = 42.0; var at := p + show_sim.basis * Vector3(sin(a) * d, 0.62 + 0.18 * sin(_orbit * 1.7) + (lineup.high() if room else 0.0), -cos(a) * d); cam.position = at; cam.look_at(p + Vector3(0, 0.12, 0))
	# The kart stands in the room that the page leaves: to the right of it, or on an upright screen below it, and above it where you change the kart
	var half := d * tan(deg_to_rad(21.0)); cam.h_offset = 0.0 if up else -half * seen.x / seen.y * menu.covers() * 0.86; cam.v_offset = half * (menu.below() * 2.0 - 1.0) if up and not near and not room else (-half * 0.24 if room and not up else 0.0)
	if up and (near or room): cam.rotate_object_local(Vector3.RIGHT, -0.145 if near else -0.17)
	show_sim.steer = 0.5 * sin(_orbit * 3.0); show_sim.angle = show_sim.steer * 0.4; show_kart.update(show_sim, delta); if room: lineup.names()

# --- menus

func home() -> void:
	season.leave(); seasons.leave()
	state = "menu"; hud.visible = false; controls.driving = false; show_kart.visible = true; world.air.look(0, null); race.clear(); effects.dots.visible = false; sound.hush(true); sound.quiet(); world.start_lights(3)
	menu.show_page("home", "", _notice); _notice = ""
	if _others():      # First what most people come for, and always who you race against
		menu.head("MULTIPLAYER")
		_online = menu.row("RACE ONLINE", _race_online, true, _online_says(), 0.6); _online.upright = 1.0
		menu.row("RACE FRIENDS", _friends_page, false, "Send a link, or type a code", 0.4).upright = 1.0; _count_in = 0.0
		menu.head("SINGLE PLAYER")
	var go := seasons.tile(); menu.row(go[0], seasons.campaign, not _others(), go[1], 0.6); menu.row("RACE BOTS", _race_page, false, "%s, %d laps" % [Track.ALL.get(opt.track, Track.ALL[Track.FIRST]), opt.laps], 0.4)
	menu.row("CHAMPIONSHIP", seasons.own, false, seasons.own_says(), 0.6); menu.row("TIME TRIAL", _trial_page, false, "Against the clock", 0.4)
	menu.act("YOUR KART", _garage_page); menu.act("SETTINGS", _settings_page); menu.focus()

func _race_online() -> void: _name_then(func() -> void: _wait_page("Looking for a race…"); await use_track(Track.FIRST); net.open(true))
func _friends_page() -> void:
	menu.show_page("friends", "RACE FRIENDS", "One room for all of you. Pick the track, and add bots if you like."); menu.row("OPEN A ROOM", func() -> void: _name_then(func() -> void: _wait_page("Opening a room…"); net.open(false)), true, "You get a link and a code to send")
	menu.row("JOIN WITH A CODE", _code, false, "A friend has opened a room"); menu.row("BACK", home); menu.focus()

var _online: Menu.Item
var _racing := 0             ## People in public races now
var _count_in := 0.0
var _counting := false
func _online_says() -> String: return "Bots fill the empty places" if _racing == 0 else "%d %s racing now" % [_racing, "person is" if _racing == 1 else "people are"]
## How many people race in public now, while the first page is open.
func _count_people(delta: float) -> void:
	_count_in -= delta
	if _count_in > 0.0 or _counting or not Site.online(): return
	_counting = true; var n := 0
	for r: Dictionary in await Site.public_rooms(): n += int(r.get("players", 0))
	_counting = false; _count_in = 20.0; _racing = n
	if menu.page == "home" and _online and _online.sub != _online_says(): _online.sub = _online_says(); menu._paint()

func _picked(what: String, value: Variant) -> void:
	if what != "back": return
	match value:
		"home": pass
		"pause": _resume()
		"settings": if race.me: _pause_page()
		else: home()
		"room": net.leave(); home()
		"result": pass
		"help": _settings_page()
		_: home()

const LAPS := [3, 5, 8, 10, 12, 20]
const KINDS := ["Sprint", "Endurance"]
const KIND_SAYS := ["Tyres and fuel last the whole race. No stop needed.", "Tyres and fuel run down fast. You must stop once."]
const LEVELS := Race.LEVELS
const DRIVING := ["Arcade", "Realistic", "Simulator"]
const DRIVING_SAYS := ["Arcade: it steers and brakes along with you.", "Realistic: a light hand on the wheel, and brakes that don't lock.", "Simulator: the bare kart. Too much brake and it spins."]

func _race_page() -> void:
	menu.show_page("race", "RACE BOTS", KIND_SAYS[opt.kind]); menu.act("START", _solo, true); track_row(func() -> void: pass)
	menu.option("Kind", KINDS, opt.kind, func(i: int) -> void: opt.kind = i; save(); menu._sub.text = KIND_SAYS[i])
	menu.option("Laps", LAPS, LAPS.find(opt.laps), func(i: int) -> void: opt.laps = LAPS[i]; save()); menu.option("Bots", range(1, 20), opt.cars - 1, func(i: int) -> void: opt.cars = i + 1; save()); menu.option("Bot speed", LEVELS, opt.level, func(i: int) -> void: opt.level = i; save())
	menu.option("Qualifying", ["Off", "One part", "Three parts"], opt.quali, func(i: int) -> void: opt.quali = i; save())
	menu.option("Weather", Weather.KINDS, opt.sky, func(i: int) -> void: opt.sky = i; save()); menu.option("Time of day", Weather.HOURS, opt.hour, func(i: int) -> void: opt.hour = i; save())
	menu.option("Damage", ["Off", "On"], int(opt.damage), func(i: int) -> void: opt.damage = i == 1; save()); menu.option("Safety kart", ["Off", "On"], int(opt.safety), func(i: int) -> void: opt.safety = i == 1; save()); menu.row("BACK", home); menu.focus()

## Alone against the clock, your own best lap or the one a friend sent.
func _trial_page() -> void:
	var on: String = rival.track.trim_suffix(Ghost.GEARS) if rival else opt.track
	if not await use_track(on): no_track(on); return
	var mine := ghost.best(); menu.show_page("trial", "TIME TRIAL" if rival == null else "BEAT %s" % _their_name().to_upper(), _trial_says(mine)); menu.act("START", _time_trial, true); if rival == null: track_row(_trial_soon)
	var names := ["Nobody"]; if mine: names.append("Your best lap")
	if rival: names.append(_their_name() + "  " + Hud.clock(rival.time))
	if rival: opt.ghost = 0 if opt.ghost == 0 else names.size() - 1
	if names.size() > 1: menu.option("Race against", names, mini(opt.ghost, names.size() - 1), func(i: int) -> void: opt.ghost = i; save())
	menu.option("Damage", ["Off", "On"], int(opt.damage), func(i: int) -> void: opt.damage = i == 1; save())
	if mine and _others(): menu.row("SEND YOUR LAP TO A FRIEND", _send_lap)
	if _others(): menu.row("RACE A FRIEND'S LAP", _paste_lap)
	menu.row("BACK", home); menu.focus()

## Your best lap of a track is there once the track is, so its page comes again when you have stopped going through them.
var _trial_asked := 0
func _trial_soon() -> void:
	_trial_asked += 1; var n := _trial_asked; await get_tree().create_timer(0.7).timeout
	if n == _trial_asked and state == "menu" and menu.page == "trial": _trial_page()

func _their_name() -> String: return rival.name if rival.name else "your friend"

func _trial_says(mine: Ghost.Lap) -> String:
	if rival: return "%s did %s here. %s" % [rival.name if rival.name else "Your friend", Hud.clock(rival.time), "You never set a lap." if mine == null else ("Your best is %s." % Hud.clock(mine.time) if mine.time > rival.time else "You already have %s." % Hud.clock(mine.time))]
	return "Your best is %s." % Hud.clock(mine.time) if mine else "Set a lap, and from then on you race against it."

func _time_trial() -> void: _trial = true; await _start_alone()

func _send_lap() -> void:
	if not my_name(): _ask({title = "Your name", text = "Your friend sees it over your ghost.", fields = [{name = "name", label = "Name", value = "", max = 16}], ok = "Go on"}, func(a: Dictionary) -> void: opt.name = a.name; save(); _send_lap()); return
	var l := ghost.best(); l.name = my_name(); ghost.keep(l); save(); JavaScriptBridge.eval("Sheet.challenge(%s,%s)" % [JSON.stringify(Ghost.text(l)), JSON.stringify("%s did %s in Super Karting GP. Beat it." % [my_name(), Hud.clock(l.time)])])

func _paste_lap() -> void:
	_ask({title = "Race a friend's lap", text = "Paste the link or the code they sent you.", fields = [{name = "lap", label = "Link or code", max = 12000}], ok = "Race it"}, func(a: Dictionary) -> void:
		if not await _open_lap(str(a.lap)) and menu.page == "trial": menu._sub.text = "That isn't a lap. Copy the whole link and try again.")

## Opens a lap that somebody sent, on the track it was driven on.
func _open_lap(from: String) -> bool:
	var on := Ghost.track_of(from)
	if not on: return false
	if not await use_track(on): no_track(on); return false
	var l := Ghost.read(from, track)
	if l: _challenged(l)
	return l != null

func _challenged(l: Ghost.Lap) -> void:
	rival = l; opt.gears = int(l.gears()); _apply()
	if show_sim: show_sim.gears = l.gears(); show_kart.update(show_sim, 0.016)
	opt.ghost = 1; _trial_page()

## `back`: the page it was opened from.
func _garage_page(back := home) -> void:
	menu.show_page("garage", "YOUR KART"); var look := func() -> void: show_kart.colour(opt.livery, opt.style, opt.number); show_kart.trophies(opt.helmet, opt.plate); save()
	var paints := KartView.OPEN + season.yours("livery").slice(1); var helmets := season.yours("helmet"); var plates := season.yours("plate"); var left := Season.PRIZES.size() - season.prizes().size()
	menu.paints("Colours", ["Red and white", "Blue and yellow", "Orange and black", "Green and white", "White and red", "Lime and black", "Purple and gold", "Teal and white", "Yellow and blue", "Black and orange", "Pink and white", "Sky blue", "Maroon and gold", "Silver and red", "Navy and orange", "Mint and pink", "Brown and cream", "Lavender", "Coral and navy", "Olive and yellow"] + paints.slice(KartView.OPEN.size()).map(func(i: int) -> String: return ["Midnight and lime", "Candy red", "Gold and black"][i - KartView.FREE]), paints.map(func(i: int) -> Array: return KartView.LIVERIES[i]), paints.find(opt.livery), func(i: int) -> void: opt.livery = paints[i]; look.call()); menu.option("Pattern", ["Stripes", "Split", "Racing stripe", "Checks", "Half and half"], opt.style, func(i: int) -> void: opt.style = i; look.call()); menu.option("Number", range(0, 100), opt.number, func(i: int) -> void: opt.number = i; look.call())
	if helmets.size() > 1: menu.option("Helmet", helmets.map(func(i: int) -> String: return ["Painted", "Chrome", "Gold"][i]), helmets.find(opt.helmet), func(i: int) -> void: opt.helmet = helmets[i]; look.call())
	if plates.size() > 1: menu.option("Number plates", plates.map(func(i: int) -> String: return ["Yellow", "White", "Black", "Red"][i]), plates.find(opt.plate), func(i: int) -> void: opt.plate = plates[i]; look.call())
	if left > 0: menu.words("%d more paints, helmets and number plates to win in the campaign." % left if left < Season.PRIZES.size() else "Win new paint, helmets and number plates in the campaign.", Hud.YELLOW)
	menu.head("HOW IT DRIVES"); menu.option("Tyre pressure", range(0, 11).map(func(i: int) -> String: return "%.2f bar" % (0.52 + i * 0.02)), opt.pressure, func(i: int) -> void: opt.pressure = i; save()); menu.option("Rear sprocket", range(72, 85), opt.sprocket - 72, func(i: int) -> void: opt.sprocket = 72 + i; save())
	menu.option("Kart", ["One gear", "Six gears"], opt.gears, func(i: int) -> void: opt.gears = i; rival = null; _apply(); show_sim.gears = i == 1; show_kart.update(show_sim, 0.016); save())
	menu.option("Gears change", ["By themselves", "When you say"], int(opt.own_gears), func(i: int) -> void: opt.own_gears = i == 1; _apply(); save())
	menu.words("More pressure warms the tyres sooner, and overheats them sooner. A bigger sprocket pulls harder but tops out earlier."); menu.row("BACK", back); menu.focus()

var _driving_says: Menu.Item
func _settings_page() -> void:
	menu.show_page("settings", "SETTINGS"); menu.head("DRIVING")
	var done := func() -> void: _apply(); save()
	menu.option("Driving style", DRIVING, 2 - opt.help, func(i: int) -> void: opt.help = 2 - i; _driving_says.text = DRIVING_SAYS[i]; done.call()); _driving_says = menu.words(DRIVING_SAYS[2 - opt.help], Color(0.80, 0.80, 0.78), 15.0)
	menu.option("Steering strength", range(1, 11), opt.sense - 1, func(i: int) -> void: opt.sense = i + 1; done.call()); menu.option("Racing line", ["Off", "On"], int(opt.line), func(i: int) -> void: opt.line = i == 1; done.call()); menu.row("HOW TO DRIVE", _help_page)
	if controls.device == Controls.TOUCH or DisplayServer.is_touchscreen_available():
		menu.head("TOUCH"); menu.option("Steer with", ["Slide", "Buttons", "Tilt"], opt.touch_steer, func(i: int) -> void: opt.touch_steer = i; if i == 2: controls.ask_tilt(); done.call()); menu.option("Pedals on the", ["Left", "Right"], 0 if opt.swap else 1, func(i: int) -> void: opt.swap = i == 0; done.call()); menu.option("Gas by itself", ["Off", "On"], int(opt.auto_gas), func(i: int) -> void: opt.auto_gas = i == 1; done.call())
	menu.head("PICTURE"); menu.option("View", ["Helmet", "Behind", "Nose"], opt.camera, func(i: int) -> void: opt.camera = i; done.call()); menu.option("Shaking", range(0, 11), opt.shake, func(i: int) -> void: opt.shake = i; done.call())
	menu.option("Graphics", ["Automatic", "Low", "Medium", "High", "Ultra"], opt.quality + 1, func(i: int) -> void: opt.quality = i - 1; opt.most = 3; save(); _look_soon()); menu.words("Now: " + picture.label(), Color(0.70, 0.70, 0.68), 14.0)
	if race.me == null and not net.on: menu.row("SPEED TEST", speed.run)
	menu.head("SOUND"); menu.option("Volume", range(0, 11), opt.volume, func(i: int) -> void: opt.volume = i; done.call()); menu.option("Race control speaks", ["Off", "On"], int(opt.voice), func(i: int) -> void: opt.voice = i == 1; done.call()); menu.option("Vibration", ["Off", "On"], int(opt.rumble), func(i: int) -> void: opt.rumble = i == 1; done.call())
	menu.row("BACK", func() -> void: _pause_page() if race.me else home()); menu.focus()

## What to press on what you are holding, and the few things that make you quick.
func _help_page() -> void:
	menu.show_page("help", "HOW TO DRIVE"); menu.head("CONTROLS"); var keys: Array = [
		[["WASD", "Gas, brake and steer. The arrows do the same"], ["SPACE", "Hit the green in the pits"], ["R", "Back on the track"], ["T", "Start the race again"], ["C", "Change the view"], ["SHIFT", "Look back"], ["ESC", "Pause"], ["E  Q", "Gear up and down, with six gears"]],
		[["RT", "Gas"], ["LT", "Brake"], ["STICK", "The left one steers"], ["A", "Hit the green in the pits"], ["VIEW", "Back on the track"], ["Y", "Change the view"], ["RB", "Look back"], ["MENU", "Pause"]] + ([["RB  LB", "Gear up and down. The right stick looks back"]] if opt.gears else []),
		[["STEER", _steer_says()], ["GAS", "The tall pedal" if not opt.auto_gas else "It does that by itself"], ["BRAKE", "The wide pedal"]]][controls.device]
	if opt.gears and controls.device == Controls.PAD: keys = keys.filter(func(k: Array) -> bool: return k[0] != "RB")
	for k: Array in keys: menu.goal(k[0], k[1], false)
	menu.words("Stuck? Hold the brake when you stand still, and you roll back." if controls.device != Controls.TOUCH else "The round arrow puts you back on the track, and the eye changes the view. Settings has other ways to steer.")
	menu.head("QUICK LAPS"); menu.words("Brake in a straight line, turn once, and let it roll. A kart that slides is a slow kart.")
	menu.head("TYRES"); menu.words("Sliding heats them. Hot tyres hold less and wear faster, and they only cool when you ease off for a while. Grass and the hump behind the kerbs wear them too.")
	menu.head("PITS"); menu.words("Follow the blue signs into the lane near the last corner. The kart steers and parks by itself. Only what needs it gets fixed, and good tyres stay on. Hit the green to be quicker.\n\nIn a sprint you only stop when something is broken or it rains. In an endurance race you must stop once, or you get 40 seconds.")
	menu.head("RULES"); menu.words("Keep a wheel inside the white lines. You get three warnings, then 5 seconds. Pushing people off, jumping the start and finishing with a hanging front bumper cost time too.")
	menu.head("THE TRACKS"); menu.words("They are real places, from the public laser scans of the USGS. Buildings, roads and railway: © OpenStreetMap contributors (Open Database License), Overture Maps, Microsoft and Esri Community Maps contributors. Scanned things: Poly Haven. Made with Godot Engine.", Color(1, 1, 1, 0.6), 14.0)
	menu.row("BACK", _settings_page); menu.focus()

func _wait_page(t: String) -> void: menu.show_page("wait", "ONE MOMENT", t); menu.row("BACK", func() -> void: net.leave(); home()); menu.focus()

func _room_says() -> String:
	var wait := net.loading().map(func(p: Dictionary) -> String: return "you" if p.isMe else str(p.name))
	if net.starts_by > 0.0 and wait: return "Starts as soon as %s got %s ready." % [" and ".join(wait) + (" have" if wait.size() > 1 or wait[0] == "you" else " has"), Track.ALL.get(str(net.cfg.track), "the track")]
	if net.lined_up(): return "The race starts in %d" % ceili(net.next_in()) if net.next_in() > 0.0 else "The race is about to start."
	if not net.open_to_all: return "A race is on. You are in the next one." if net.busy() else "Friends open your link, or pick JOIN WITH A CODE and type %s." % net.code()
	return "Next race in %d" % ceili(net.next_in()) if net.next_in() > 0.0 else "Your race is about to start."

var _bot_speed: Menu.Item
const GRIDS := [0, 4, 6, 8, 12, 16, 20]
func _room_page() -> void:
	var mine: bool = net.host() and not net.open_to_all and not net.lined_up(); var c := net.cfg.duplicate(); var kind := 1 if c.long else 0; var full := int(c.cars)
	menu.slim = not mine; menu.show_page("room", "RACE ONLINE" if net.open_to_all else "ROOM  " + net.code(), _room_says())
	if mine and not net.busy(): menu.act("START THE RACE", func() -> void: net.start(); _room_track(), true)
	elif not net.open_to_all and not net.busy() and not net.lined_up(): menu.words("Waiting for the host to start.", Hud.YELLOW, 18.0)
	menu.act("SEND THE LINK", func() -> void: JavaScriptBridge.eval("Sheet.share(%s,%s)" % [JSON.stringify(net.code()), JSON.stringify(net.dl.link)]))
	lineup.cards(menu)
	if mine:
		var ids := Track.ALL.keys().filter(Track.here); if ids.size() > 1: menu.maps(ids.map(func(id: String) -> String: return Track.ALL[id]), ids, maxi(ids.find(c.track), 0), func(k: int) -> void: c.track = ids[k]; net.set_cfg(c); _room_track_soon())
		menu.option("Bots", ["None"] + GRIDS.slice(1).map(func(n: int) -> String: return "Fill up to %d" % n), maxi(GRIDS.find(full), 0), func(k: int) -> void: c.cars = GRIDS[k]; _bot_speed.visible = k > 0; net.set_cfg(c)); _bot_speed = menu.option("Bot speed", LEVELS, int(c.level), func(k: int) -> void: c.level = k; net.set_cfg(c)); _bot_speed.visible = full > 1
		menu.option("Kind", ["Sprint", "Endurance"], kind, func(k: int) -> void: c.long = k == 1; net.set_cfg(c)); menu.option("Laps", LAPS, maxi(LAPS.find(int(c.laps)), 0), func(k: int) -> void: c.laps = LAPS[k]; net.set_cfg(c)); menu.option("Damage", ["Off", "On"], int(c.damage), func(k: int) -> void: c.damage = k == 1; net.set_cfg(c))
		menu.option("Safety kart", ["Off", "On"], int(c.safety), func(k: int) -> void: c.safety = k == 1; net.set_cfg(c))
		menu.option("Qualifying", ["Off", "On"], int(c.quali), func(k: int) -> void: c.quali = k == 1; net.set_cfg(c))
		if Season.rains: menu.option("Weather", Weather.KINDS, int(c.sky), func(k: int) -> void: c.sky = k; net.set_cfg(c)); menu.option("Time of day", Weather.HOURS, int(c.hour), func(k: int) -> void: c.hour = k; net.set_cfg(c))
	else: menu.words("%s, %s, %d laps, %s" % [Track.ALL.get(str(c.track), "A track that this page doesn't have. Load it again"), ["Sprint", "Endurance"][kind], int(c.laps), ("no bots" if full < 2 else "bots fill up to %d" % full) + ["", ", weather that changes", ", rain"][clampi(int(c.sky), 0, 2)] + (", with qualifying" if c.quali else "")])
	if mine: menu.option("Karts", ["One gear", "Six gears"], int(c.get("gears", false)), func(k: int) -> void: c.gears = k == 1; net.set_cfg(c))
	menu.act("LEAVE", func() -> void: net.leave(); home()); menu.focus()

## Someone came or went, or the host changed something. A room can also open by itself: from an invite, from the site's menu, or after the page was loaded again.
func _net_changed() -> void:
	if not net.on or state in ["moving", "loading"]: return
	if state != "menu" and _by_myself: _to_room()
	elif state == "menu" and menu.page in ["room", "wait", "home"]:
		if menu.page == "room" and menu.busy(_net_changed): return      # Not while you are choosing something
		_room_page(); if not net.host() or net.busy(): _room_track()

## Gets the track that the host picked. A second after the last change, as the host may go past a few.
var _track_asked := 0
func _room_track_soon() -> void:
	_track_asked += 1; var n := _track_asked; await get_tree().create_timer(1.2).timeout
	if n == _track_asked: _room_track()
func _room_track() -> void:
	if not net.on or state != "menu" or str(net.cfg.track) == track.id or not Track.here(str(net.cfg.track)): return
	var id := str(net.cfg.track)
	if not Track.loaded(id):      # The page stays while it comes in
		if _fetching: return
		_fetching = true; var ok := await packs.fetch(id); if not ok: await get_tree().create_timer(4.0).timeout
		_fetching = false; _room_track(); return
	await use_track(id); if net.on and state == "menu": _room_page(); _room_track()

func _pause_page() -> void:
	menu.show_page("pause", "PAUSED" if not net.on else "MENU", "The race goes on. Your kart drives itself meanwhile." if net.on else "The pit lane is on the left before the last corner." if race.long or race.me.orange_lap >= 0 else ""); menu.row("CARRY ON", _resume, true)
	if not net.on: menu.row("START AGAIN", _again)
	if race.practice and ghost.best() and _others(): menu.row("SEND YOUR LAP TO A FRIEND", _send_lap)
	if replay.ready_to_watch(): menu.row("TAKE A PHOTO", func() -> void: replay.open("pause", true)); menu.row("WATCH THE REPLAY", func() -> void: replay.open("pause"))
	menu.row("SETTINGS", _settings_page); menu.row("LEAVE THE RACE", _out if net.on else seasons.out); menu.focus()

func _result_page() -> void:
	state = "result"; controls.driving = false; hud.visible = false; var me := race.me
	if race.session and not net.on: quali.page(); return
	if race.session: menu.show_page("result", "POLE POSITION!" if me.place == 1 else "P%d ON THE GRID" % me.place, "" if me.best_lap > 0.0 else "You have no lap that counts.")
	else: season.score(race); var place := race.homecoming().find(me) + 1; menu.show_page("result", "YOU WON!" if place == 1 else ("P%d" % place), _story())
	menu.table(race)
	if net.on and race.phase != Race.OVER: menu.words("Some are still on a lap." if race.session else "The others are still racing.", Hud.YELLOW, 18.0)
	elif season.racing(): seasons.after()
	elif net.on: _next = menu.words("", Hud.YELLOW, 18.0); _next.visible = net.open_to_all or net.lined_up(); menu.act("BACK TO THE ROOM", _to_room, true)
	else:
		menu.act("RACE AGAIN", _again, true)
		if race.homecoming()[0] == me and opt.level < LEVELS.size() - 1: menu.act("FASTER RIVALS", func() -> void: opt.level += 1; save(); _solo())
	if replay.ready_to_watch(): menu.act("WATCH THE REPLAY", func() -> void: replay.open("result"))
	menu.act("MENU", _out); menu.focus()

## The same again with what has changed, once nobody is reading down the page with a finger.
func _result_again() -> void: if not menu.busy(_result_page): _result_page()

## What there is to tell about the race, and why you should go again.
func _story() -> String:
	var me := race.me; var t := ""; var list := race.homecoming(); var place := list.find(me) + 1
	if race.practice or race.racers.size() < 2: return "Your best lap: %s" % Hud.clock(me.best_lap)
	if me.penalty > 0 and place > 1:
		var front: Racer = list[place - 2]
		if not front.finished or me.time < front.time: return "You crossed the line before %s, but %d seconds of penalties cost you the place." % [front.name, me.penalty]
	if place == 1:
		var second: Racer = list[1]; t = "%.1f seconds ahead of %s" % [second.time + second.penalty - me.time - me.penalty, second.name] if second.finished and not second.out else "Nobody else is even here yet"
	else:
		var front: Racer = list[place - 2]; t = "%.1f seconds behind %s" % [me.time + me.penalty - front.time - front.penalty, front.name]
	if place < _began_at: t += ". Up %d from the grid" % (_began_at - place)
	elif _worst >= place + 2: t += ". You were P%d at one point" % _worst
	return t + ". Best lap %s." % Hud.clock(me.best_lap)

func _out() -> void:
	if net.on: net.leave()
	home()

func _to_room() -> void: net.done(); world.air.look(0, null); race.clear(); state = "menu"; show_kart.visible = true; sound.hush(true); sound.quiet(); effects.dots.visible = false; _lighter(); _room_page()

func _problem(why: String) -> void:
	_notice = {full = "That room is full.", offline = "Can't reach the server. Playing alone always works.", removed = "You were taken out of the room.", idle = "Nobody was driving your kart, so it left the race.", ended = "The room has closed.", moved = "You are playing in another window."}.get(why, "That didn't work." if why != "not-found" else "There is no room with that code."); home()

# --- names and codes are typed on the page

func _ask(what: Dictionary, then: Callable) -> void:
	if not OS.has_feature("web"): then.call({name = "Racer", code = "ABCDE"}); return
	_sheet_done = then; JavaScriptBridge.eval("Sheet.ask(%s)" % JSON.stringify(JSON.stringify(what)))

func _sheet(answer: String) -> void:
	var f := _sheet_done; _sheet_done = Callable()
	if answer and f.is_valid(): f.call(JSON.parse_string(answer))

## What others call me. The site's name comes first: the game asks for one only when there is none.
func my_name() -> String: var n := Site.player(); return n if n else str(opt.name)
func _look_now() -> Dictionary: return {name = my_name(), number = opt.number, livery = opt.livery, style = opt.style, helmet = opt.helmet, plate = opt.plate}
## With an invite, or a room from before the page was loaded again, this goes straight there. It also makes "Play with friends" in the site's menu work.
func _meet(room: String) -> void:
	var go := func() -> void: net.look = _look_now(); if room: _wait_page("Joining room %s…" % room)
	if not room or my_name(): go.call(); net.welcome(); return
	_ask({title = "Your friends are racing", text = "Room " + room, fields = [{name = "name", label = "Your name", value = "", max = 16}], ok = "Join them"}, func(a: Dictionary) -> void: opt.name = a.name; save(); go.call(); net.welcome())

## A desktop app has no rooms, and no page to type names and codes on, so it doesn't offer them. The tests look at all of it.
func _others() -> bool: return OS.has_feature("web") or _tested
func _alone() -> bool:
	if Site.online() or not OS.has_feature("web"): return false
	_notice = "This preview can't reach other players. Racing with friends works at super-karting-gp.tadhglewis.com."; home(); return true

func _name_then(go_on: Callable) -> void:
	if _alone(): return
	if my_name(): net.look = _look_now(); go_on.call()
	else: _ask({title = "What do we call you?", fields = [{name = "name", label = "Your name", max = 16}], ok = "Go"}, func(a: Dictionary) -> void: opt.name = a.name; save(); net.look = _look_now(); go_on.call())
func _code() -> void:
	if _alone(): return
	var fields: Array[Dictionary] = [{name = "code", label = "Their code, or the link", max = 300, caps = true}]; if not Site.player(): fields.append({name = "name", label = "Your name", value = opt.name, max = 16})
	_ask({title = "Join a friend", fields = fields, ok = "Join"}, func(a: Dictionary) -> void: opt.name = a.get("name", opt.name); save(); net.look = _look_now(); _wait_page("Joining room %s…" % a.code); net.enter(a.code))

# --- a race

func _solo() -> void: _trial = false; await _start_alone()
## A race of a season that has been counted cannot be driven again.
func _again() -> void:
	if race.session: quali.again()
	elif not season.racing(): _start_alone(_grid)
	elif not season.scored(): seasons.race()

## `grid`: who starts, from the front. Empty: draw one up, and qualify for it if that is wanted.
func _start_alone(grid: Array = []) -> void:
	var on: String = rival.track.trim_suffix(Ghost.GEARS) if _trial and rival else opt.track
	if not await use_track(on): no_track(on); return
	season.leave(); seasons.leave(); _beaten = false; _by_myself = true; if not "quick" in _debug_word: Engine.max_physics_steps_per_frame = 4
	race.clear(); await _lighter(); race.judge = true; race.practice = _trial; race.long = opt.kind == 1 and not _trial; race.laps = opt.laps if not race.practice else 999; race.level = opt.level; race.ease = 0.0; race.damage = opt.damage; race.safety = opt.safety; race.gears = opt.gears == 1; ghost.gears = race.gears; race.sky = opt.sky; race.hour = opt.hour; race.seed_ = randi() % 100000
	if grid: _grid = grid; put(grid); _begin(false); return
	_grid = []; var names := Race.NAMES.duplicate(); names.shuffle(); var n: int = 0 if race.practice else opt.cars; var mine := n / 2 + 1 if n > 1 else n     # In the middle, with karts to catch and to hold off
	for i in n + 1:
		if i == mine: grid.append({who = Racer.ME, name = my_name() if my_name() else "You", number = opt.number, livery = opt.livery, style = opt.style})
		else: grid.append({who = Racer.COMPUTER, name = names[i % names.size()], number = (opt.number + 7 + i * 13) % 100, livery = KartView.OPEN[(maxi(KartView.OPEN.find(opt.livery), 0) + 1 + i) % KartView.OPEN.size()], style = i % 5})
	if opt.quali > 0 and n > 0: quali.start(grid, [1, 3][opt.quali - 1], func(g: Array) -> void: _start_alone(g)); return
	put(grid); _begin(false)

## Puts these on the grid: {who, name, number, livery, style}.
func put(grid: Array) -> void:
	for g: Dictionary in grid:
		var r := race.add(g.who, g.name, g.number, g.livery, g.style); r.set_meta("entry", g)

func _net_race(grid: Array, late: bool) -> void:
	season.leave(); seasons.leave(); _by_myself = false; Engine.max_physics_steps_per_frame = Net.STEPS; race.clear(); race.judge = net.host(); race.practice = false; race.long = net.cfg.long; race.laps = int(net.cfg.laps); race.sky = int(net.cfg.sky); race.hour = int(net.cfg.hour); race.seed_ = net.seed_; race.level = clampi(int(net.cfg.level), 0, LEVELS.size() - 1); race.ease = 0.0; race.damage = net.cfg.damage; race.safety = bool(net.cfg.get("safety", false)); race.gears = bool(net.cfg.get("gears", false)); ghost.gears = race.gears
	if net.part: race.session = 1; race.parts = 1; race.stay = grid.size(); race.laps = 999; race.long = false
	for g: Dictionary in grid:
		var r := race.add(Racer.ME if g.id == net.dl.me.id else (Racer.COMPUTER if str(g.id).begins_with("c") and net.host() else Racer.REMOTE), str(g.name), int(g.number), int(g.livery), int(g.style), str(g.id)); r.view.trophies(int(g.get("helmet", 0)), int(g.get("plate", 0)))
	_begin(late)

func _begin(late: bool) -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("window.Sheet&&Sheet.close()")
	get_tree().paused = false; state = "race"; menu.visible = false; get_viewport().gui_release_focus(); show_kart.visible = false; lineup.clear(); hud.visible = true; controls.driving = true; controls.steer = 0.0; race.free_run = false; race.record = 0.0; picture.fresh(); _end_cam = 0.0; replay.begin(); ghost.forget(); ghost.show_lap(null if not race.practice or opt.ghost == 0 else (rival if rival else ghost.best())); race.line_up(); world.air.look(race.hour, race.weather); effects.clear_marks(); backfire.clear(); _head = Vector3.ZERO; _count = 1.8 if not race.practice else 1.6; _place = race.me.place; _said = {}; _passes = 0; _worst = 0; _began_at = race.me.slot + 1; _learn = 0 if opt.races < 2 and not race.practice else 99; _done_once = false
	race.me.view.trophies(opt.helmet, opt.plate); var s := race.me.sim; s.pressure_f = 0.52 + opt.pressure * 0.02; s.pressure_r = s.pressure_f; s.sprocket = opt.sprocket; cam.h_offset = 0.0; cam.v_offset = 0.0; _basis = s.basis; hud.note_for = 0.0; hud.big_for = 0.0; hud.watch = ""; sound.begin(); controls.centre_tilt()
	if not _by_myself: net.begin(late); _basis = s.basis; _place = race.me.place; _began_at = _place if late else _began_at
	for r in race.racers: r.set_meta("was", Transform3D(r.sim.basis, r.sim.pos)); r.view.update(r.sim, 0.016)
	if late: pass
	elif race.practice: hud.tell("TIME TRIAL", ("%s's lap: %s" % [_their_name().capitalize() if not rival.name else rival.name, Hud.clock(rival.time)] if ghost.lap and ghost.lap == rival else ("Your best lap: %s" % Hud.clock(ghost.lap.time) if ghost.lap else "The clock starts at the line")), 0, 4.0)
	elif race.session: hud.tell("QUALIFYING" if race.parts == 1 else "QUALIFYING, PART %d OF %d" % [race.session, race.parts], "Your best lap decides where you start" if race.session == race.parts else "The slowest %d go no further" % (race.racers.size() - race.stay), 0, 5.0)
	else: sound.say("lights", true); hud.tell("%s, %d LAP%s" % [["SPRINT", "ENDURANCE"][int(race.long)], race.laps, "S" if race.laps > 1 else ""], ("You must stop once. " if race.long else "") + ("" if not race.me.sim.wets else "You start on rain tyres. ") + "Go when the red lights go out", 0, 5.5)
	if opt.camera == 0: race.me.view.bare_head = true
	race.whole = 4 if light or OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.get_environment("PHONE") else 7

func _physics_process(delta: float) -> void:
	if state not in ["race", "result"] and not (state == "paused" and net.on): return
	for r in race.racers: r.set_meta("was", r.pose())
	if race.guide.car: race.guide.car.set_meta("was", Transform3D(race.guide.car.sim.basis, race.guide.car.sim.pos))
	if net.on:
		net.tick(delta)
		if race.me and state != "result": net.hands_off(delta, controls, state == "paused")
		if race.me == null: return
	elif race.phase == Race.WAITING:
		_count -= delta
		if _count <= 0.0: race.go()
	var me := race.me
	if me.ai == null and state == "race": controls.read(delta, me.sim)
	elif me.ai == null and state == "paused": me.sim.throttle = 0.0; me.sim.brake = 0.4; me.sim.steer = 0.0
	race.step(delta); if net.on: net.draw(delta)
	replay.take(delta); if race.me: ghost.note(race.me, race.time)
	if _learn < 6 and not me.finished and state == "race" and Engine.get_physics_frames() % 12 == 0 and hud.note_for < 0.4: _teach()
	if me.finished and not race.session and not _done_once and me.sim.speed() > 0.0 and state == "race": _done_once = true; opt.races += 1; opt.wins += int(me.place == 1 and not race.practice); opt.last = me.place; save(); season.score(race)
	if race.phase == Race.GREEN and not me.finished and not race.timed():
		if me.pit != Racer.TRACK: _place = me.place; _wait_place = 2.0; _worst = maxi(_worst, me.place)      # Places mean little while you stand in the pits
		elif me.place != _place:
			_wait_place -= delta
			if _wait_place <= 0.0:
				if me.place < _place and race.time > 5.0:
					var p := me.place; _passes += _place - p; _passed(me); sound.say("lead" if p == 1 else ("pass" if randf() < 0.45 else "p_%d" % p), false, func() -> bool: return race.me == me and me.place == p and me.pit == Racer.TRACK and not me.finished)
				_worst = maxi(_worst, me.place); _place = me.place; _wait_place = 2.5; _ahead = race.order.slice(0, me.place - 1)
		else: _wait_place = 1.2; if Engine.get_physics_frames() % 30 == 0: _ahead = race.order.slice(0, me.place - 1)
	if (me.finished or race.phase == Race.OVER) and state == "race":
		_end_cam += delta
		if _end_cam > 3.2 and (race.phase == Race.OVER or _end_cam > 9.0 or not net.on): _result_page()
	elif state == "result" and Engine.get_physics_frames() % 60 == 0 and race.phase != Race.OVER: _result_again()

func _process(delta: float) -> void:
	if state in ["loading", "moving"]: return
	if _tests and Engine.get_process_frames() % 10 == 0: _debug()
	if "quick" in _debug_word and race.me and race.time > 50.0: _debug_word = "watched"; race.me.sim.hurt(Vector3(1, 0, 0.1), 7.0)
	if net.on and state == "menu" and menu.page == "room": menu._sub.text = _room_says()
	if net.on and state == "result" and is_instance_valid(_next): _next.visible = net.open_to_all or net.lined_up(); _next.text = _room_says()
	if state == "replay": replay.frame(delta); return
	if state == "menu" and menu.page == "home" and _others(): _count_people(delta)
	if state == "menu": _show_cam(delta); sound.update(delta, false); return
	var f := Engine.get_physics_interpolation_fraction(); var moving := not (state == "paused" and not net.on); var me := race.me
	hud.set_process(moving)      # Its messages wait too
	if moving:
		for r in race.racers:
			var is_ := r.pose(); var was: Transform3D = r.get_meta("was", is_); r.view.update(r.sim, delta, r.sim.pos.distance_to(cam.position)); r.view.transform = Transform3D(Basis(was.basis.get_rotation_quaternion().slerp(is_.basis.get_rotation_quaternion(), f)), was.origin.lerp(is_.origin, f))
		race.guide.show(delta, f, cam.position); _crowd_sees(); world.air.update(delta, cam)
		boxes.update(delta, cam.position); _camera(delta); ghost.update(race.time - me.lap_from - (1.0 - f) / 60.0, me.done - (me.lap - 1) * track.length, race.practice and me.lap > 0 and me.pit == Racer.TRACK, me.sim.pos, cam.position, delta); effects.update(delta, race.racers, cam.position); backfire.update(delta, race.racers, cam.position); effects.line(me, opt.line and state == "race" and not me.finished and me.pit == Racer.TRACK)
		hud.inside = opt.camera == 0 and not me.finished; me.view.set_revs(me.sim.revs()); me.view.show_gear(me.sim); me.view.show_speed(me.sim.speed() * 3.6, maxi(me.lap, 1), delta)
	if me.view.clicks != _gear:      # When the lever reaches its end
		_gear = me.view.clicks
		if me.sim.gears and moving and me.pit == Racer.TRACK: sound.shot("click", 0.30, 0.62); controls.shake(0.18, 0.0, 0.05)
	sound.update(delta, opt.camera == 0); _rumble(delta); picture.watch(delta); _slides(delta)

## With ?kw-debug in the address, tests can read what goes on, and pick the graphics.
func _debug() -> void:
	if net.on and net.host():      # A test chooses what is raced: tools/friends.py
		var want: Variant = JSON.parse_string(str(JavaScriptBridge.eval("(()=>{const c=window.kwCfg;window.kwCfg=null;return JSON.stringify(c??null)})()")))
		if want is Dictionary: net.set_cfg(want); _room_page(); _room_track()
	var me := race.me; var it := {state = state, track = track.id, page = menu.page, fps = roundf(picture.fps), look = picture.label(), ease = picture.ease, light = light, device = controls.device, msaa = picture.view.msaa_3d, scale = snappedf(float(picture.view.size.x) / get_window().size.x, 0.01), physics = snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1), process = snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), draws = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}
	if net.on: it.net = {track = net.cfg.track, code = net.code(), host = net.host(), run = net.run, part = net.part, racing = net.racing, here = net.here().size(), auto = net.auto, next = roundf(net.next_in())}
	if race.weather and me: it.sky = {kind = race.weather.kind, hour = race.hour, rain = snappedf(race.weather.rain, 0.01), film = snappedf(race.weather.film, 0.001), wets = race.racers.map(func(r: Racer) -> int: return int(r.sim.wets))}
	if me: it.merge({kmh = roundf(me.sim.speed() * 3.6), steer = snappedf(me.sim.steer, 0.01), gas = me.sim.throttle, brake = snappedf(me.sim.brake, 0.01), s = roundf(me.s), lat = snappedf(me.lat, 0.1), place = me.place, lap = me.lap, phase = race.phase, time = snappedf(race.time, 0.1), pit = me.pit, penalty = me.penalty, camera = opt.camera, all = race.racers.map(func(r: Racer) -> Array: return [r.name, r.who, roundf(r.done), roundf(r.sim.pos.x * 10) / 10, roundf(r.sim.pos.z * 10) / 10, r.finished, r.place])})
	if menu.visible: it.menu = menu.tell()
	JavaScriptBridge.eval("window.kw=" + JSON.stringify(it))

var _ride := 0.0
var _hum := 0.0
var _head := Vector3.ZERO
var _tip := Vector2.ZERO
var _lift := 0.0
var _jolt := 0.0          ## A knock throws your head about, for a third of a second
var _jolt_t := 0.0

const BEHIND := Vector3(0, 0.04, 0.30)     ## Looking back, the view is just behind your own shoulders. From inside the collar you would see loose bits of it

func _camera(delta: float) -> void:
	var me := race.me; var v := me.view; var s := me.sim; var speed := s.speed(); var cam_kind: int = opt.camera; var shake: float = opt.shake / 5.0
	if me.finished and _end_cam > 1.2 or race.phase == Race.OVER: cam_kind = 3
	v.bare_head = cam_kind == 0; var look_back := controls.back and cam_kind != 3; var kart := v.global_transform.basis
	_look = lerpf(_look, clampf(s.spin.y, -2.0, 2.0) * 0.085, minf(delta * 5.0, 1.0)); _basis = _basis.slerp(kart.orthonormalized(), 1.0 - exp(-delta * (18.0 if cam_kind != 1 else 6.0))).orthonormalized()
	# Eyes and neck even out what the kart does: the view turns with the kart at once, but tips and rises with it slowly
	var flat := Basis.looking_at(Vector3(-_basis.z.x, 0, -_basis.z.z).normalized()); var tip := (flat.inverse() * kart.orthonormalized()).get_euler(); _tip = _tip.lerp(Vector2(tip.x, tip.z), 1.0 - exp(-delta * 5.0)); var calm := flat * Basis.from_euler(Vector3(_tip.x, 0, _tip.y * 0.6))
	var lift := v.position.y - track.land(v.position.x, v.position.z); _lift = lift if absf(lift - _lift) > 0.25 else lerpf(_lift, lift, 1.0 - exp(-delta * 9.0)); var still := Vector3(0, _lift - lift, 0)
	# No springs under you: the road shakes the kart, the engine makes it hum, and your head is a weight on a neck
	_ride += delta * (3.0 + speed * 1.35); _hum += delta * minf(s.rpm / 60.0, 47.0)
	var road := Vector3(sin(_ride * 5.3) + 0.6 * sin(_ride * 8.9 + 1.0), sin(_ride * 6.7 + 2.0) + 0.7 * sin(_ride * 11.3), 0) * (0.00010 * clampf(speed / 14.0, 0.0, 1.5) + s.kerb * s.kerb * clampf(speed / 12.0, 0.0, 1.0) * 0.0021)
	var slide := clampf(maxf(s.slip[2], s.slip[3]) - 0.95, 0.0, 1.0) * clampf(speed / 8.0, 0.0, 1.0); var buzz := (road + Vector3(sin(_hum * TAU), cos(_hum * TAU * 0.5), 0) * 0.00004 + Vector3(sin(_ride * 7.0), sin(_ride * 9.0), 0) * slide * 0.0005) * shake
	var g := Vector3(clampf(s.g_force.x, -2.6, 2.6), clampf(s.g_force.y, -2.0, 2.0), clampf(s.g_force.z, -1.6, 1.6)); _head = _head.lerp(g, 1.0 - exp(-delta * 7.0)); var sway := minf(shake, 1.5)
	match cam_kind:
		0:
			cam.global_basis = calm * Basis(Vector3.UP, _look + (PI if look_back else 0.0)) * Basis(Vector3.RIGHT, -0.10 + (_head.z * 0.012 + road.y * 1.0) * sway) * Basis(Vector3.BACK, (_head.x * 0.022 + road.x * 0.7) * sway * (-1.0 if look_back else 1.0)); cam.position = v.eye() + still + buzz + kart * (Vector3(-_head.x * 0.012, 0, _head.z * 0.012) * sway + (BEHIND if look_back else Vector3.ZERO)); cam.fov = 80.0 + clampf(speed * 0.30, 0.0, 10.0) + _head.z * 2.2 * sway
		1:
			# Halfway between where the kart points and where it goes, so you see the back hanging out when it slides
			var points := Vector3(-_basis.z.x, 0, -_basis.z.z).normalized(); var goes := Vector3(s.vel.x, 0, s.vel.z); var out := points.signed_angle_to(goes.normalized(), Vector3.UP) if speed > 5.0 and goes.dot(points) > 0.0 else 0.0
			_drift = lerpf(_drift, clampf(out, -0.7, 0.7) * smoothstep(0.06, 0.16, absf(out)) * 0.65, 1.0 - exp(-delta * 3.5)); var b := Basis.looking_at(points.rotated(Vector3.UP, _drift)); if look_back: b = b * Basis(Vector3.UP, PI)
			var p := v.position + b * Vector3(0, 1.15, 2.9 + speed * 0.018); p.y = maxf(p.y, track.land(p.x, p.z) + 0.5); cam.position = p + still + buzz * 0.8 + b * Vector3(0, 0, -_head.z * 0.10) * sway; cam.look_at(v.position + still + Vector3(0, 0.42, 0) - b.z * 2.0); cam.rotate_object_local(Vector3.BACK, _head.x * 0.010 * sway); cam.fov = 62.0 + clampf(speed * 0.45, 0.0, 16.0) + _head.z * 2.6 * sway
		2: cam.global_basis = calm * Basis(Vector3.UP, _look * 0.6 + (PI if look_back else 0.0)); cam.position = v.position + kart * Vector3(0, 0.30, -0.62 if not look_back else 1.0) + still + buzz; cam.fov = 86.0
		3: _jolt = 0.0; _orbit += delta * 0.35; var p := v.position + Vector3(sin(_orbit) * 4.2, 1.3, cos(_orbit) * 4.2); p.y = maxf(p.y, track.land(p.x, p.z) + 0.5); cam.position = p; cam.look_at(v.position + Vector3(0, 0.3, 0)); cam.fov = 52.0

	_lurch_v -= (_lurch * SPRING + _lurch_v * 2.0) * SPRING * minf(delta, 0.03); _lurch += _lurch_v * minf(delta, 0.03)
	if cam_kind < 3: cam.position += _lurch * minf(shake, 1.6) * (1.0 if cam_kind == 1 else 0.35)
	if _jolt > 0.01: _jolt_t += delta; _jolt *= exp(-delta * 8.0); var j := _jolt * minf(shake, 1.6); cam.rotate_object_local(Vector3.BACK, sin(_jolt_t * 41.0) * 0.050 * j); cam.rotate_object_local(Vector3.RIGHT, -absf(sin(_jolt_t * 29.0)) * 0.045 * j)

## A slide that you hold and catch counts for something.
var _slid := 0.0
var _caught := 0.0
func _slides(delta: float) -> void:
	var s := race.me.sim; var out := absf(atan2(s.vel.dot(s.basis.x), s.vel.dot(-s.basis.z))) if s.speed() > 3.0 else 0.0; var road := s.ground[2] != Track.GRASS and s.ground[3] != Track.GRASS
	if race.phase != Race.GREEN or race.me.finished or race.me.pit != Racer.TRACK: _slid = 0.0; return
	if s.speed() > 7.0 and out > 0.17 and out < 0.9 and road: _slid += delta; _caught = 0.0; return
	if _slid <= 0.0: return
	if out >= 0.9 or s.speed() < 6.0 or not road: _slid = 0.0; return
	_caught += delta
	if _caught < 0.35: return
	var held := _slid; _slid = 0.0
	if held < 0.7 or hud.note_for > 0.0: return
	var best: float = opt.slide; hud.tell("SLIDE %.1f s" % held, "Your longest yet" if held > best else "Your best is %.1f s" % best, 2, 1.9)
	if held > best: opt.slide = snappedf(held, 0.1); save()

func _rumble(delta: float) -> void:
	_slow -= delta
	if _slow > 0.0 or state != "race": return
	_slow = 0.1; var s := race.me.sim; var weak := clampf(s.shake * 0.5 + maxf(maxf(s.slip[2], s.slip[3]) - 1.1, 0.0) * 0.4, 0.0, 0.8) if s.speed() > 3.0 else 0.0; var strong := s.kerb * s.kerb * 0.85 * clampf(s.speed() / 12.0, 0, 1)
	if weak > 0.12 or strong > 0.05: controls.shake(weak, strong, 0.12)

var _ahead: Array[Racer] = []      ## Who was in front of me a moment ago
## Says whom I went past, and gives a little push in the back.
func _passed(me: Racer) -> void:
	sound.shot("good", 0.45, 1.15)
	for r in race.racers:
		if r.place == me.place + 1 and r in _ahead and r.pit == Racer.TRACK and _learn > 3 and _cool("pass", 6.0): hud.tell("PAST " + r.name.to_upper(), "Now the lead is yours to lose" if me.place == 1 else ("%s is next, %.1f s ahead" % [race.order[me.place - 2].name, _gap(race.order[me.place - 2], me)]), 2, 2.4)

static func _gap(front: Racer, back: Racer) -> float: return maxf(front.done - back.done, 0.0) / maxf(back.sim.speed(), 8.0)

## How you steer on a touchscreen, as it is set.
func _steer_says() -> String: return ["Slide your %s thumb" % ("right" if opt.swap else "left"), "The two arrows", "Tilt your phone"][opt.touch_steer]

## The first two races teach by doing: one short line, just before you need it.
func _teach() -> void:
	var me := race.me; var s := me.sim; var v := s.speed(); var d := controls.device; var t := ""; var more := ""
	if race.phase == Race.WAITING or race.phase == Race.LIGHTS:
		if _learn == 0: _learn = 1; var self_ := d == Controls.TOUCH and controls.auto_gas; t = "GET READY" if self_ else "HOLD %s" % ["UP OR W", "THE RIGHT TRIGGER", "THE TALL PEDAL"][d]; more = "It goes by itself when the red lights go out" if self_ else "That is the gas. Go when the red lights go out"
	elif _learn <= 1 and race.time > 0.9: _learn = 2; t = "STEER"; more = ["Left and right, or A and D. Short presses", "Left stick, gently", _steer_says()][d]
	elif _learn == 2 and v > 13.0 and track.at(track.pace(me.sim.gears), me.s + maxf(v * 2.2, 22.0)) < v - 2.0: _learn = 3; t = "BRAKE"; more = "Straight first, then turn. " + ["Down or S", "Left trigger", "The wide pedal"][d]
	elif _learn == 3 and s.tow > 0.45 and v > 12.0: _learn = 4; t = "YOU ARE IN THE TOW"; more = "Less wind here. Stay close, then pull out and go past"
	elif _learn == 4 and me.lap > 1: _learn = 5; t = "USE THE KERBS"; more = "The flat part is quicker. The hump behind it throws you off"
	elif _learn == 3 and me.lap > 1: _learn = 4
	elif _learn == 5 and me.lap > 1 and v > 12.0 and me.s > track.length * 0.45: _learn = 6; t = "HANG THE BACK OUT"; more = "Turn in first, then tap the brake. Gas and steering hold it"
	if t: hud.tell(t, more, 0, 2.2 if _learn == 2 else 3.6)

func _pressed(what: String) -> void:
	if state == "race" and what == "again" and not net.on: _again(); return
	if state == "race" and race.me.finished and what == "tap" and _end_cam > 0.8: _end_cam = 9.0; return
	if state != "race": return
	match what:
		"camera": opt.camera = (opt.camera + 1) % 3; save()
		"rescue": if race.phase == Race.GREEN and not race.me.finished and (race.me.sim.speed() < 6.0 or race.me.off_for > 0.0): race.rescue(race.me)
		"pause": state = "paused"; hud.visible = false; controls.driving = false; if not net.on: sound.hush(true)
		"tap":
			var hit := race.tap(); if hit: sound.shot("good" if hit == 1 else "bad", 0.8); if hit == 1: controls.shake(0.30, 0.10, 0.07)
	if what == "pause": _pause_page()

func _resume() -> void: state = "race"; hud.visible = true; controls.driving = true; menu.visible = false; get_viewport().gui_release_focus(); controls._touch.clear(); sound.hush(false); if net.on and net.auto: hud.tell("DRIVING ITSELF", "Press the gas to take the wheel", 0, 4.0)

func _popped(r: Racer, hard: float) -> void:
	var near := 1.0 if r == race.me else clampf(5.0 / maxf(r.sim.pos.distance_to(cam.position), 1.0), 0.0, 0.75)
	if near > 0.10: sound.backfire(hard, near)
	if r == race.me and hard > 0.6: _jolt = maxf(_jolt, 0.10 * hard); controls.shake(0.35 * hard, 0.25 * hard, 0.07)

## A piece of somebody's bodywork has come off.
func _lost(where: Vector3, part: int, r: Racer) -> void:
	var near := clampf(1.0 - where.distance_to(cam.position) / 45.0, 0.0, 1.0); if near > 0.0: sound.shot("hit_hard", 0.55 * near, 1.25)
	if r != race.me or state != "race": return
	_jolt = maxf(_jolt, 0.35); _jolt_t = 0.0; controls.shake(0.5, 0.4, 0.15); hud.tell(["LEFT SIDE POD GONE", "RIGHT SIDE POD GONE", "REAR BUMPER GONE", "FRONT BUMPER GONE"][part], "It turns in worse now. The pits have a new one" if part == 3 else "The pits have a new one", 1, 3.5)

## The kart is stopped or pushed by a hit, and you aren't: for a moment your head goes on to where the hit came from. This is how far, in metres, for the hardest.
const LURCH := 0.22
const SPRING := 22.0
var _lurch := Vector3.ZERO
var _lurch_v := Vector3.ZERO
var _bang := 0.0           ## How loud the last hit was, and until which step lighter ones are part of it
var _bang_till := 0
func _hit(where: Vector3, hard: float, kind: int, mine: bool) -> void:
	if hard > 4.5: world.react(where, 2)
	var near := clampf(1.0 - where.distance_to(cam.position) / 45.0, 0.0, 1.0)
	var loud := clampf(hard / 9.0, 0.08, 1.0) * near; var now := Engine.get_physics_frames(); var again := now < _bang_till and loud < _bang * 1.5      # Two karts that lean on each other touch again in every step. That's one hit to hear
	if near > 0.0 and not again: _bang = loud; _bang_till = now + 8; sound.shot(["hit_soft", "hit_soft", "hit_hard", "hit_hard", "hit_kart"][kind], loud, randf_range(0.9, 1.15))
	var by := race.me; for r in race.racers: if r.sim.pos.distance_to(where) < by.sim.pos.distance_to(where): by = r
	if hard > 2.5 and near > 0.0: effects.sparks(where, hard, by.sim.vel)
	if hard > 5.0 and near > 0.0: effects.shards(where, hard, race.racers)
	if mine:
		var jolt := clampf((hard - 1.0) / 8.0, 0.0, 1.0)
		if jolt > _jolt:      # A light touch right after a hard one doesn't start it again, or you'd see none of it
			_jolt = jolt; _jolt_t = 0.0; var to := where - race.me.sim.pos; to.y = 0.0; _lurch_v = to.normalized() * jolt * LURCH * SPRING * exp(1.0)
		if hard > 4.5 and not net.on and _cool("stop", 2.5): Engine.time_scale = 0.25; get_tree().create_timer(0.045 + 0.05 * clampf(hard / 12.0, 0.0, 1.0), true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)     # Everything holds its breath for a blink
		controls.shake(clampf(hard / 6.0, 0.2, 1.0), clampf(hard / 8.0, 0.2, 1.0), 0.25)
		if hard > 5.0 and _cool("crash", 14.0): sound.say("crash", true)

func _cool(k: String, secs: float) -> bool:
	var t := Time.get_ticks_msec() / 1000.0; if t - float(_said.get(k, -999.0)) < secs: return false
	_said[k] = t; return true

func _lap(r: Racer) -> void:
	if r != race.me: return
	var l := ghost.finished(r); var mine := ghost.best(); var clean: bool = r.off_for == 0.0 and not r.last_foul and race.weather.dry()
	if not clean and race.timed(): hud.tell(Hud.clock(r.last_lap), "This one doesn't count", 1, 3.4); return
	var better: bool = clean and l and (mine == null or l.time < mine.time)
	if better:
		ghost.keep(l); opt.best = l.time; save()
		if race.practice and opt.ghost > 0 and rival == null: ghost.show_lap(l)      # From now on you race this one
	if race.practice and rival and ghost.lap == rival and l and clean and l.time < rival.time and not _beaten: _beaten = true; hud.tell("YOU BEAT %s" % _their_name().to_upper(), "%s, %.3f quicker. Pause to send yours back" % [Hud.clock(l.time), rival.time - l.time], 2, 6.0); sound.say("best"); return
	if not better and not race.timed() and (r.pit != Racer.TRACK or r.lap > race.laps): return      # The stop, or where you ended, says more
	hud.tell(Hud.clock(r.last_lap), "Your best lap ever" if better else (("Best lap of all so far" if race.session else "Best lap of this race") if r.last_lap == r.best_lap else "%+.3f on your best" % (r.last_lap - r.best_lap)), 2 if r.last_lap == r.best_lap else 0, 3.4)
	if race.practice and r.last_lap == r.best_lap and r.lap > 2: sound.say("best")

func _heard(what: String, more: Dictionary) -> void:
	var n := int(more.get("n", 0))
	match what:
		"go": hud.big = "GO!"; hud.big_for = 1.1; sound.say("go", true); sound.shot("beep", 0.7, 1.3); hud.note_for = 0.0
		"timed_out": hud.big = "P%d" % int(more.place); hud.big_for = 3.0; hud.tell("TIME IS UP", "Your best lap: %s" % Hud.clock(race.me.best_lap) if race.me.best_lap > 0.0 else "No lap that counts", 0, 3.5)
		"to_go": sound.say("to_go_%d" % n)
		"last_lap": sound.say("last_lap", true); hud.big = "LAST LAP"; hud.big_for = 1.8
		"finish":
			var p: int = more.place; hud.big = "P%d" % p; hud.big_for = 3.0; sound.say("finish_%d" % p if p <= 3 else ("finish_last" if p == more.of else "finish_mid"), true)
		"limits": hud.tell("TRACK LIMITS", "Warning %d of 3" % n, 1); sound.say("limits_%d" % n)
		"limits_last": hud.tell("TRACK LIMITS", "Last warning. The next one is 5 seconds", 1); sound.say("limits_last")
		"penalty": hud.tell("+%d SECONDS" % n, {limits = "Track limits", early = "Too early at the start", lane = "Out of your lane at the start", cut = "You took a shortcut", contact = "You pushed someone off", safety = "You hit the safety kart", fairing = "Front bumper hanging off", orange = "You ignored the black and orange flag"}[more.why], 1, 4.5); sound.say("pen_" + ("contact" if more.why == "safety" else str(more.why)), true)
		"pit_in": hud.tell("PIT LANE", "It steers itself. " + Hud.plan_words(race.me), 0, 4.5); sound.say("pit_in")
		"pit_step":
			if more.what in ["repair", "fuel"]: sound.shot("click", 0.7, 0.8)
			elif more.what == "up" and "tyres" in race.me.jobs: sound.say("service", false, func() -> bool: return race.me and race.me.pit == Racer.SERVICE and race.me.steps.any(func(q: Dictionary) -> bool: return q.get("hit", -1) == 0))      # Not before the lift is up: there is nothing to hit until then
		"pit_go":
			var me := race.me; sound.say("pit_go"); if me.jobs.is_empty(): return
			var all := me.fresh.size(); var hits := me.hits(); hud.tell("%.1f SECONDS" % me.service, "All done" if all == 0 else (("%d of %d in the green" % [hits, all] if all > 1 else ("Right in the green" if hits else "You missed the green")) + (", %.1f s saved" % me.saved if hits else "")), 2 if hits == all else 0, 4.0)
		"pit_out": var me := race.me; hud.tell("ALL YOURS", "You steer again" if race.practice or race.session or race.phase != Race.GREEN else ("P%d. " % me.place + ("You are in the lead" if me.place == 1 else "%s is %.1f s ahead" % [race.order[me.place - 2].name, _gap(race.order[me.place - 2], me)])), 0, 3.6); sound.say("pit_out")
		"foul": hud.tell("OFF THE TRACK", "This lap won't count", 1, 2.6)
		"cut": hud.tell("NOT THAT WAY", "Back to where you left the track", 1, 3.0); sound.say("rescue")
		"no_stop": hud.tell("+%d SECONDS" % n, "You never made your pit stop", 1, 5.0); sound.say("no_stop", true)
		"orange": hud.tell("YOUR KART IS BROKEN", "Follow the blue signs to the pits", 1, 6.0); sound.say("orange", true)
		"tyre_hot": hud.tell("YOUR TYRES ARE HOT", "Ease off until they cool. Pushing keeps them hot", 0, 4.0)
		"tyre_warn": hud.tell("%s TYRE IS GOING" % ["FRONT LEFT", "FRONT RIGHT", "REAR LEFT", "REAR RIGHT"][more.tyre], "Go easy on it, or get a new one in the pits", 1, 4.0); if _cool("tyre_warn", 12.0): sound.say("tyre_warn")
		"tyre_burst": hud.tell("BLOWOUT", "Nearly there, bring it home on the rim" if race.laps - race.me.lap < 1 else "Limp to the pits for a new one. Follow the blue signs", 1, 5.0); sound.say("tyre_burst", true)
		"rain_soon": hud.tell("RAIN IS COMING", "In about %d seconds" % n if n > 9 else "Any moment now", 0, 4.0); sound.say("rain_soon")
		"rain": hud.tell("RAIN", "Brake sooner. The dark rubber on the line is the slippery part now", 0, 4.5); sound.say("rain")
		"rain_over": hud.tell("THE RAIN HAS STOPPED", "The racing line dries first. Stay on it", 2, 4.0); sound.say("rain_over")
		"wets": hud.tell("TIME FOR RAIN TYRES", "They are ready in the pits. Follow the blue signs", 0, 5.0); sound.say("wets")
		"slicks": hud.tell("DRY ENOUGH FOR SLICKS", "They are ready in the pits. Follow the blue signs", 0, 5.0); sound.say("slicks")
		"tyres": hud.tell("YOUR TYRES ARE NEARLY GONE", "New ones are in the pits. Follow the blue signs", 0, 5.0); sound.say("tyres")
		"fuel": hud.tell("FUEL IS LOW", "Fill up in the pits. Follow the blue signs", 1, 5.0)
		"must_stop": hud.tell("PIT STOP STILL TO DO", "%d laps left. Follow the blue signs" % n, 0, 5.0); sound.say("must_stop")
		"spin": if _cool("spin", 9.0): sound.say("spin")
		"bumped": var late := Time.get_ticks_msec() + 1200; if _cool("bumped", 20.0): sound.say("bumped", false, func() -> bool: return Time.get_ticks_msec() < late)      # Not about a hit that is long over
		"safety": hud.tell("SAFETY KART", "Line up behind it. Nobody passes", 0, 4.5); sound.say("safety", true); sound.shot("beep", 0.5, 0.7)
		"safety_last": sound.say("safety_last", true)
		"safety_green": hud.big = "GREEN!"; hud.big_for = 1.1; hud.note_for = 0.0; sound.say("safety_green", true); sound.shot("beep", 0.7, 1.3)
		"yellow", "blue": if _cool(what, 16.0): sound.say(what)
		"grudge": if _cool("grudge" + str(more.name), 20.0): hud.tell(("%s WILL REMEMBER THAT" if more.long else "%s IS ANGRY WITH YOU") % str(more.name).to_upper(), "This one holds a grudge" if more.long else "Keep away for a bit and it passes", 1, 2.8); sound.say("grudge")
		"payback": hud.tell("%s IS COMING FOR YOU" % str(more.name).to_upper(), "You started it" if int(more.lap) >= race.me.lap else "That's for lap %d" % int(more.lap), 1, 2.8); sound.say("payback", true)
		"calm": hud.tell("%s HAS CALMED DOWN" % str(more.name).to_upper(), "", 2, 1.8)
		"even": hud.tell("NOW YOU'RE EVEN", "%s feels much better" % str(more.name), 0, 2.4); sound.say("even")
		"justice": hud.tell("+%d SECONDS FOR %s" % [n, str(more.name).to_upper()], "Race control saw that", 2, 3.4); sound.say("justice")
		"rival_pits": if _cool("rival_pits", 4.0): hud.tell("%s IS IN THE PITS" % str(more.name).to_upper(), {tyre = "Blown tyre", engine = "You broke the engine" if more.mine else "Engine trouble", steering = "You bent the steering" if more.mine else "Bent steering", axle = "You bent the axle" if more.mine else "Bent axle", bumper = "Bumper hanging off", stop = "New tyres and fuel", swap = "New tyres"}[more.why], 2, 3.0); if more.mine or more.why not in ["stop", "swap"]: sound.say("rival_pits")
		"cracked": if _cool("cracked", 12.0): hud.tell("%s IS CRACKING" % str(more.name).to_upper(), "Your pressure did that. Get in there!", 2, 2.4); sound.say("cracked")
		_: sound.say(what)

## People by the track cheer when karts change places in front of them, and at the flag.
func _crowd_sees() -> void:
	var p := race.me.sim.pos; world.star = Vector4(p.x, p.z, race.me.sim.speed() if race.phase == Race.GREEN else 0.0, 0.0)
	if race._frame % 12 != 0: return
	for r in race.racers:
		var was: int = r.get_meta("stood", r.place); r.set_meta("stood", r.place)
		if race.phase == Race.GREEN and race.time > 4.0 and r.place < was and r.pit == Racer.TRACK and r.sim.speed() > 7.0: world.react(r.sim.pos, 1)
		if r.finished and not r.has_meta("cheered"): r.set_meta("cheered", true); world.react(r.sim.pos, 1)
