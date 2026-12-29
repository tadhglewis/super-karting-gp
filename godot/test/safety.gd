extends SceneTree
## godot --headless --fixed-fps 60 -s test/safety.gd -- <karts> <when, 0: never by hand> <races> [folder for pictures] [camera]: a computer drives my kart. Says how the field closes up behind the safety kart, who passed whom, and how often it comes by itself.
var main: Node
func _init() -> void: _go.call_deferred()
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(n, 0.9); RenderingServer.render_loop_enabled = false
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[3] if a.size() > 3 else ""; if out: RenderingServer.render_loop_enabled = false
	main = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	var o: Dictionary = main.opt; o.races = 9; o.cars = int(a[0]) - 1; o.quali = 0; o.kind = 0; o.laps = 5; o.sky = 0; o.camera = int(a[4]) if a.size() > 4 else 1; o.level = 2; o.safety = true; o.track = "mooresville"; o.gears = int(OS.get_environment("GEARS")); main._learn = 9
	var came := 0; var race: Race = main.race; var heard := []; race.said.connect(func(w: String, _m: Dictionary) -> void: if w.begins_with("safety"): heard.append("%s %.1f" % [w, race.time]))
	for n in int(a[2]):
		seed(100 + n); heard.clear(); await main._solo(); race._make_ai(race.me); var order := []; var passed := 0; var last := 0.0; var when := float(a[1])
		for f in 60 * 420:
			await physics_frame
			if when > 0.0 and race.time > when and race.safety_from == 0.0: when = 0.0; race.guide.call_out()
			if race.guide.on:
				var now := race.order.filter(func(r: Racer) -> bool: return r.pit == Racer.TRACK)
				if race.time - race.safety_from > 3.0:
					for i in order.size(): for k in range(i + 1, order.size()): if order[i] in now and order[k] in now and now.find(order[i]) > now.find(order[k]): passed += 1
				order = now
				if race.time - last > 4.0:
					last = race.time; var first := race.guide.leader()
					if int(a[2]) == 1: print("%5.1f car %.0f m/s, leader %.0f m behind at %.0f | %s" % [race.time, race.guide.car.sim.speed(), race.guide._on(first.s, race.guide.car.s), first.sim.speed(), " ".join(now.map(func(r: Racer) -> String: return "%d:%.0f" % [first.done - r.done, r.sim.speed()]))])
					if out: await shot("%s/s%d.jpg" % [out, int(race.time)])
			elif race.safety_in > 0.0 and race.time < race.safety_in + 8.0 and out and f % 120 == 0: await shot("%s/z%d.jpg" % [out, int(race.time)])
			if race.phase == Race.OVER or main.state == "result": break
		if race.safety_from > 0.0: came += 1
		print("race %d: %s, passed %d, car gone %s, finish %.0f s" % [n, heard, passed, race.guide._gone, race.time])
	print("came out in %d of %d" % [came, int(a[2])]); quit()
