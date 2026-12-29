extends SceneTree
## godot --headless --fixed-fps 60 -s test/quali.gd -- <karts> <parts 1 or 2> [pictures]: a whole qualifying with a computer in my kart, up to the grid of the race.
var main: Node
func _init() -> void: _go.call_deferred()
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(n, 0.9); RenderingServer.render_loop_enabled = false
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[2] if a.size() > 2 else ""; if out: RenderingServer.render_loop_enabled = false
	main = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	main.opt.races = 9; main.opt.cars = int(a[0]) - 1; main.opt.quali = int(a[1]); main.opt.kind = 0; main.opt.laps = 3; main.opt.sky = 0; main.opt.camera = 1; main.opt.level = 2; main.opt.track = "mooresville"; seed(3); await main._solo(); var race: Race = main.race; var hits := [0]
	race.hit.connect(func(_p: Vector3, h: float, k: int, _m: bool) -> void: if h > 2.0: hits[0] += 1)
	var part := 0
	for f in 60 * 900:
		await physics_frame
		if race.session == 0: break
		if race.session != part: part = race.session; race._make_ai(race.me); print("part %d of %d, %d karts, %d stay, until %.0f s" % [part, race.parts, race.racers.size(), race.stay, race.until])
		if out and f % 1800 == 900 and main.state == "race": await shot("%s/q%d-%d.jpg" % [out, part, f])
		if main.state == "result" and (race.phase == Race.OVER or part == 2):
			print("%.0f s, hits %d" % [race.time, hits[0]]); for r in race.order: print("  P%d %s %.3f %s%s" % [r.place, r.name, r.best_lap, "me" if r == race.me else "", " foul" if r.last_foul else ""])
			await create_timer(0.1).timeout; if out: await shot("%s/p%d.jpg" % [out, part])
			var rows: Array = main.menu._col.get_children().filter(func(c: Node) -> bool: return c is Button); print("  ", main.menu._title.text, " / ", main.menu._sub.text, " / ", rows.map(func(b: Button) -> String: return b.text)); rows[0].pressed.emit(); await process_frame
	print("race: session %d laps %d long %s grid %s" % [race.session, race.laps, race.long, race.racers.map(func(r: Racer) -> String: return r.name + ("*" if r == race.me else ""))]); quit()
