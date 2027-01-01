extends SceneTree
## xvfb godot --fixed-fps 60 -s test/stop.gd -- <folder> <touch 0/1>: a short race, across the grass into the pits with a burst rear left tyre, and a tap in the green for the new one. Checks that the marker waits for the lift and then moves in every picture.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	var shot := func(n: String) -> void:
		RenderingServer.render_loop_enabled = true
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[0], n]); RenderingServer.render_loop_enabled = false
	main.world.sun.shadow_enabled = true; main.opt.races = 9; main.opt.laps = 3; main.opt.cars = 5; main.opt.camera = 1; main._solo(); var me: Racer = main.race.me; var P: PitLane = main.race.pits; var touch := a[1] == "1"
	if touch: main.controls._use(Controls.TOUCH)
	while main.race.time < 3.0: await process_frame
	var h := P.heads[122]; me.sim.reset(P.path[122] + h.cross(Vector3.UP) * -4.0, atan2(-h.x, -h.z)); me.sim.puncture[2] = 1.0; me.sim.vel = me.sim.forward() * 13.0; me.sim.axle = 13.0 / KartSim.RADIUS_R; me.s = main.track.locate(me.sim.pos, main.track.nearest(me.sim.pos.x, me.sim.pos.z)).x; await process_frame; await shot.call("in%s" % a[1])
	var f := 0; var hand: Control = main.hud._hand; var early := false; var heard := [""]; main.sound.speaking.connect(func(t: String, _s: float) -> void: if "green" in t.to_lower(): heard[0] = "%d, step %d" % [me.pit, me.step_now().x])
	while me.pit != Racer.SERVICE and f < 1200:
		await process_frame; f += 1; early = early or hand.visible
		if me.pit == Racer.PARKING and me.way_v < 2.0 and not me.has_meta("shot"): me.set_meta("shot", true); await shot.call("park%s" % a[1])
	print("in the box ", me.pit == Racer.SERVICE, " jobs ", me.jobs, " service ", me.service); var was := me.service; var hit := false; var x := -1.0; var moved := 0; var stood := 0; var up := false
	while me.pit == Racer.SERVICE:
		await process_frame; var now := me.step_now(); if now.x >= me.steps.size(): continue
		var q := me.steps[now.x]; if q.what == "up": early = early or hand.visible
		if q.what == "up" and now.y > 0.25 and not up: up = true; await shot.call("up%s" % a[1])
		if q.what == "wheel" and not hit and hand.visible: moved += int(hand.position.x > x); stood += int(hand.position.x <= x); x = hand.position.x
		if q.what == "wheel" and not hit and absf(now.y / Race.SWEEP - q.green) < 0.05:
			hit = true; await shot.call("green%s" % a[1])
			if touch: main.controls._finger(0, Vector2(900, 400)); main.controls._touch.clear()
			else: var e := InputEventKey.new(); e.physical_keycode = KEY_SPACE; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events()
	print("ok  " if me.hits() == 1 and me.saved > 0.2 and me.service < was else "FAIL  ", "hits ", me.hits(), " saved ", me.saved, " from ", was, " to ", me.service)
	print("ok  " if not early else "FAIL  ", "no marker before the lift is up"); print("ok  " if moved > 20 and stood == 0 else "FAIL  ", "the marker moved in %d pictures and stood still in %d" % [moved, stood])
	print("ok  " if heard[0] == "%d, step 1" % Racer.SERVICE else "FAIL  ", "race control calls the green when it is there: ", heard[0])
	f = 0
	while me.pit != Racer.TRACK and f < 2400: await process_frame; f += 1
	print("back on the track ", me.pit == Racer.TRACK); quit()
