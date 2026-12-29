extends SceneTree
## The safety kart and the hand on the gear lever in a replay: godot -s test/safetytape.gd -- <folder>
var main: Node
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]; RenderingServer.render_loop_enabled = false; main = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	var o: Dictionary = main.opt; o.races = 9; o.cars = 5; o.quali = 0; o.kind = 0; o.laps = 5; o.sky = 0; o.safety = true; o.gears = 1; o.camera = 1; o.track = "mooresville"; main._learn = 9; seed(4); await main._solo(); var race: Race = main.race; race._make_ai(race.me); var R: Replay = main.replay
	while race.phase != Race.GREEN or race.time < 62.0:
		await physics_frame
		if race.safety_from == 0.0 and race.time > 27.0: race.guide.call_out()
	var car := race.guide.car; var real := car.sim; print("in at %.1f, gone %s, tape %.0f s" % [race.safety_in, race.guide._gone, R.tape.now()]); R.open("pause"); var g := R.tape.green / Tape.RATE; var k := 0
	var views: Array[KartView] = []; var reached := {}; for r in race.racers: reached[r] = 0
	for q: Array in [[g + 5.0, race.order[2]], [g + 44.0, race.order[0]], [g + 30.0, race.order[0]]]:
		R.seek(q[0]); R.watch(q[1]); R.use(R.AROUND); R.yaw = 2.6; R.pitch = 0.25; R.far = 3.2; R.play(true)
		for i in 150:
			await process_frame
			for r in race.racers: if r.view.reach > 0.9: reached[r] += 1
			if k == 0 and i % 6 == 0 and (q[1] as Racer).view.reach > 0.9 and i > 20: break
		if k > 0: R.play(false); R.yaw = 0.5 if k == 1 else 0.3; R.far = 9.0
		RenderingServer.render_loop_enabled = true; for i in 5: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/t%d.jpg" % [out, k], 0.92); RenderingServer.render_loop_enabled = false; print("shot %d: car %s at %.0f m/s" % [k, car.view.visible, car.sim.speed()]); k += 1
	print("frames with a hand on the lever: ", reached.values()); R.close(); print("back: ", car.sim == real, " ", car.view.visible == not race.guide._gone); quit()
