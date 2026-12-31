extends SceneTree
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 -s test/realstop.gd -- <folder> <what: fix, hot, tyre, long> [phone or phone_up]: a race from the grid, where I drive a lap and into the pits by the blue signs. I hit the green, but not for the fourth wheel. Pictures from the way in to the track, and how high the kart is over the ground all the way.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; seed(4); var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main)      # Needs --fixed-fps
	while main.state == "loading": await process_frame
	var shot := func(n: String) -> void:
		RenderingServer.render_loop_enabled = true
		for i in 5: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[0], n]); RenderingServer.render_loop_enabled = false
	if a.size() > 2: root.set_meta("dpr", 2.0); root.size = Vector2i(1864, 860) if a[2] == "phone" else Vector2i(860, 1864); DisplayServer.window_set_size(root.size); main.controls.device = Controls.TOUCH; await process_frame; main._window(); main.picture.resize()
	main.opt.races = 9; main.opt.laps = 3; main.opt.cars = 5; main.opt.kind = int(a[1] == "long"); main.opt.camera = 1; main._solo(); var race: Race = main.race; var T: Track = main.track; var me := race.me; race._make_ai(me); var low := {}; var names := ["TRACK", "LANE", "PARKING", "SERVICE", "LEAVING"]; var was := 0; var took := {}; var f := 0
	while f < 60 * 200:
		await process_frame; f += 1
		if race.phase == Race.GREEN and me.lap == 1 and race.time > 25.0 and me.stops == 0 and not me.wants_pit:
			me.wants_pit = true
			if a[1] != "tyre": me.sim.steering = 0.35; me.sim.bumper = 0.4
			else: me.sim.puncture[2] = 1.0
		if a[1] == "hot" and me.wants_pit and me.pit == Racer.TRACK and me.stops == 0: me.sim.temp.fill(112.0)
		if race.time < 5.0: continue
		var h: float = me.sim.pos.y - T.land(me.sim.pos.x, me.sim.pos.z) - KartSim.height(); var hv: float = me.view.global_position.y - me.sim.pos.y; var k: String = names[me.pit] + (" out" if me.pit_out else ""); var m: Array = low.get(k, [99.0, -99.0, 0.0]); low[k] = [minf(m[0], h), maxf(m[1], h), maxf(m[2], absf(hv))]
		if me.pit != was: was = me.pit; print("%.1f %s" % [race.time, k])
		for q: Array in [["1-in", me.pit == Racer.LANE and not me.pit_out and me.clock >= 0.0 and main.hud.note_for > 0.5 and main.hud.note_for < 4.0], ["2-ready", me.pit == Racer.PARKING and me.way_v < 2.0], ["2-wheel", me.pit == Racer.SERVICE and me.clock > (0.95 if a[1] != "long" else 2.2)], ["2-hit", me.pit == Racer.SERVICE and me.hits() > 0 and me.hits() == mini(me.fresh.size(), 3) and me.step_now().x > me.hits()], ["2-work", me.pit == Racer.SERVICE and me.clock > me.service - 1.3], ["2-free", me.pit == Racer.LEAVING and me.way_at > 2.0], ["3-out", me.pit == Racer.LANE and me.pit_out and me.way_at > me.way_box + 12.0], ["4-track", me.pit == Racer.TRACK and me.stops > 0]]:
			if q[1] and not took.has(q[0]): took[q[0]] = true; await shot.call("%s-%s" % [a[1] + ("-" + a[2] if a.size() > 2 else ""), q[0]])
		if me.pit == Racer.SERVICE:      # Hits the green, but not for the fourth wheel
			var at := me.step_now(); var w: Dictionary = me.steps[at.x] if at.x < me.steps.size() else {}; if w.get("what") == "wheel" and at.x < 4 and w.hit == 0 and absf(at.y / Race.SWEEP - w.green) < 0.05: main._pressed("tap")
		if took.has("4-track"): break
	print("jobs ", me.jobs, "  over the ground, metres, least and most, and most between the kart and its picture: "); for k: String in low: print("  ", k, " ", low[k])
	quit()
