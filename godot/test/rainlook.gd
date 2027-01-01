extends SceneTree
## Films the rain from the seat and from behind at racing speed, then pauses. godot --fixed-fps 60 -s test/rainlook.gd -- <folder> <low, medium, full or ultra>, with env TRACK, HOUR, SEED, AT (when to look, in seconds of the race), FRAMES and WAYS (in, out). Says FAIL if a drop, a ring, spray or a sound moves while the race waits. Look at the pictures, too
var main: Node
var out := ""
var bad := 0
func _init() -> void: _go.call_deferred()
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func env(k: String, or_: String) -> String: return OS.get_environment(k) if OS.get_environment(k) else or_
func film(n: String, frames: int) -> Image:
	RenderingServer.render_loop_enabled = true; for i in 3: await process_frame
	var img: Image
	for i in frames: await RenderingServer.frame_post_draw; img = root.get_texture().get_image(); img.save_jpg("%s/%s_%03d.jpg" % [out, n, i], 0.93)
	RenderingServer.render_loop_enabled = false; return img      # Only what is filmed gets drawn, because drawing is slow without a graphics card. Needs --fixed-fps 60
func _go() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; RenderingServer.render_loop_enabled = false; Saves.folder = "user://test_rainlook_%d/" % OS.get_process_id(); DirAccess.make_dir_absolute(Saves.folder); main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	if a.size() > 1: main.light = false; main.picture.use({low = 0, medium = 1, full = 2, ultra = 3}[a[1]], false)
	var dice := int(env("SEED", "1")); main.opt.track = env("TRACK", Track.FIRST); main.opt.races = 9; main.opt.cars = 7; main.opt.laps = 5; main.opt.sky = Weather.WET; main.opt.hour = int(env("HOUR", "0")); seed(dice); await main._solo(); main.race.seed_ = dice; main.race.begin_weather(); main.world.air.look(main.race.hour, main.race.weather); var me: Racer = main.race.me; main.race._make_ai(me); main.hud.visible = false
	while main.race.time < float(env("AT", "16")): await process_frame
	var w: Weather = main.race.weather; var many := int(env("FRAMES", "12"))
	for way in env("WAYS", "in,out").split(","):
		main.opt.camera = 0 if way == "in" else 1; for i in 30: await process_frame
		print("%s: %.1f s, %.0f km/h, rain %.2f, film %.2f" % [way, main.race.time, me.sim.speed() * 3.6, w.rain, w.film]); await film(way, many)
	main._pressed("pause"); main.menu.visible = false; var one := await film("still", 1); var two := await film("still2", 20); one.convert(Image.FORMAT_L8); two.convert(Image.FORMAT_L8); var x := one.get_data(); var y := two.get_data(); var moved := 0; var h := one.get_height() / 2 * one.get_width()
	for i in range(h, x.size()): moved += int(absi(x[i] - y[i]) > 6)
	check(moved < (x.size() - h) / 400, "nothing falls on the road while the race waits: %d of %d points differ" % [moved, x.size() - h])
	for f in DirAccess.get_files_at(Saves.folder): DirAccess.remove_absolute(Saves.folder + f)
	DirAccess.remove_absolute(Saves.folder); print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
