class_name SpeedTest
extends Node
## Drives the heaviest races by itself and tells how many pictures a second this device makes. The computer drives, so every device gets the same work.

const SECS := 10.0
const CASES := [
	{says = "8 karts, afternoon", track = Track.FIRST, cars = 7, sky = Weather.DRY, hour = 0},
	{says = "20 karts, rain at night", track = Track.FIRST, cars = 19, sky = Weather.WET, hour = 4},
	{says = "20 karts, rain at night", track = "new_orleans", cars = 19, sky = Weather.WET, hour = 4}]
var main: Node
var results: Array[Dictionary] = []
var on := false
var _times := PackedFloat32Array()
var _sums := Vector3.ZERO      ## What a step of the race, the rest of the scripts, and preparing the picture take, in ms
var _last := 0
var _measuring := false

## Notes when the scripts of a frame or a step begin, and the test itself when they end. Godot's own monitors only tell the worst of each second.
class Clock extends Node:
	var from := 0
	func _init() -> void: process_priority = -1000; process_physics_priority = -1000
	func _process(_d: float) -> void: from = Time.get_ticks_usec()
	func _physics_process(_d: float) -> void: from = Time.get_ticks_usec()
var _clock := Clock.new()
var _steps := 0

func _init(m: Node) -> void: main = m; process_priority = 1000; process_physics_priority = 1000; add_child(_clock)

func run() -> void:
	if on: return
	on = true; results.clear(); var was: Dictionary = main.opt.duplicate(true)
	for c: Dictionary in CASES:
		if not Track.here(c.track): continue
		main.opt.merge({track = c.track, cars = c.cars, sky = c.sky, hour = c.hour, laps = 5, kind = 0, level = 1, camera = 0, quali = 0}, true); var t := Time.get_ticks_msec(); await main._solo()
		if main.state != "race": break
		var ready_in := (Time.get_ticks_msec() - t) / 1000.0; main.race._make_ai(main.race.me); main.hud.tell("SPEED TEST", "The computer drives. Just watch", 0, 4.0)
		var word := "window.kwDrives=" + JSON.stringify("%s, %s" % [c.track, c.says])
		if not "grid" in main._debug_word:
			if not await _wait(func() -> bool: return main.race.phase == Race.GREEN): break
			_say(word)
			if not await _wait_secs(4.0): break      # Tests on a computer without a graphics card only look at the grid
		_times.clear(); _sums = Vector3.ZERO; _steps = 0; RenderingServer.viewport_set_measure_render_time(main.picture.view.get_viewport_rid(), true); _last = Time.get_ticks_usec(); _measuring = true; RenderingServer.render_loop_enabled = not "blind" in main._debug_word; var whole := await _wait_secs(SECS); _measuring = false; RenderingServer.render_loop_enabled = true; RenderingServer.viewport_set_measure_render_time(main.picture.view.get_viewport_rid(), false)
		_say("window.kwDrives=''")
		if not whole or _times.size() < 3: break
		_times.sort(); var n := _times.size(); results.append({says = c.says, track = Track.ALL[c.track], fps = 1.0 / _times[n / 2], slow = 1.0 / _times[int(n * 0.95)], worst = _times[-1] * 1000.0, step = _sums.x / maxi(_steps, 1), scripts = _sums.y / n, drawing = _sums.z / n, draws = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), triangles = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			pictures = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, shapes = Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, look = main.picture.label(), start = ready_in})
	main.opt.clear(); main.opt.merge(was); main.save(); on = false
	main.race.clear(); main.home(); page()

## For tools/builds.py: which race is on.
func _say(js: String) -> void: if main._tests: JavaScriptBridge.eval(js)

func page() -> void:
	var menu: Menu = main.menu; menu.show_page("speed", "SPEED TEST", "How many pictures a second this device makes. 60 is as smooth as it gets, and below 30 it stutters.")
	for r in results:
		menu.words("%s, %s" % [r.track, r.says], Hud.YELLOW, 18.0)
		menu.words("%d a second, %d in the slowest moments, longest wait %d ms" % [roundi(r.fps), roundi(r.slow), roundi(r.worst)], Hud.WHITE, 18.0)
		menu.words("%s, %.1f + %.1f + %.1f ms, %d draws, %d thousand triangles, %d MB of pictures and %d of shapes, started in %.1f s" % [r.look, r.step, r.scripts, r.drawing, r.draws, r.triangles / 1000.0, r.pictures, r.shapes, r.start])
	if results.size() < CASES.size(): menu.words("The test stopped early.")
	menu.act("RUN IT AGAIN", run, true); menu.row("BACK", main._settings_page); menu.focus()
	if main._tests: JavaScriptBridge.eval("window.kwSpeed=" + JSON.stringify(results))

func _process(_delta: float) -> void:
	if not _measuring: return
	var now := Time.get_ticks_usec(); _times.append((now - _last) / 1e6); _last = now; _sums.y += (now - _clock.from) / 1000.0; _sums.z += RenderingServer.viewport_get_measured_render_time_cpu(main.picture.view.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
func _physics_process(_delta: float) -> void:
	if _measuring: _sums.x += (Time.get_ticks_usec() - _clock.from) / 1000.0; _steps += 1

## False when someone left the race.
func _wait(done: Callable) -> bool:
	while main.state == "race" and not done.call(): await get_tree().process_frame
	return main.state == "race"
func _wait_secs(secs: float) -> bool: var until := Time.get_ticks_msec() + int(secs * 1000.0); return await _wait(func() -> bool: return Time.get_ticks_msec() >= until)
