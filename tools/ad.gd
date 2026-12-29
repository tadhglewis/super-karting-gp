extends SceneTree
## godot --fixed-fps 60 -s test/ad.gd -- plan.json
## plan: {out, size:[w,h], level, seed, cars, laps, long, livery, style, number, lvl, hud, shots:[{t, n, cam, ...}]}
var main: Node
var p: Dictionary
func _init() -> void: _go.call_deferred()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [p.out, n]); RenderingServer.render_loop_enabled = false
func who(k: Variant) -> Racer:
	if k is String and k == "me": return main.race.me
	return main.race.order[clampi(int(k), 0, main.race.order.size() - 1)]
func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _go() -> void:
	p = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])); RenderingServer.render_loop_enabled = false
	root.size = Vector2i(p.size[0], p.size[1]); main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	print("loaded ", Time.get_ticks_msec()/1000)
	main.picture.use(int(p.get("level", 3)), false); main.world.sun.shadow_enabled = true; main.opt.races = 9
	for k: String in p.get("opt", {}): main.opt[k] = type_convert(p.opt[k], typeof(main.opt[k]))
	if p.has("page"):
		await process_frame; main.show_kart.colour(main.opt.livery, main.opt.style, main.opt.number)
		for q: Dictionary in p.shots:
			main.call(p.page); main._orbit = q.orbit
			for i in 40: main._orbit = q.orbit; await process_frame
			await snap(q.n)
		quit(); return
	seed(int(p.get("seed", 1))); main._solo(); var me: Racer = main.race.me; main.race._make_ai(me)
	if p.has("skill"): me.ai.skill = p.skill
	if p.get("pit", false):
		while main.race.time < 1.0: await process_frame
		var k := 0; main.race.laps = 6; main.race.long = true
		for r: Racer in main.race.racers:
			var at: float = main.race.pits.from - 45.0 - k * 9.0 - (30.0 if r == me else 0.0); if r != me: k += 1
			r.sim.reset(main.track.place(at, main.track.at(main.track.line, at)), main.track.heading(at)); r.sim.vel = r.sim.forward() * 17.0; r.sim.axle = 17.0 / KartSim.RADIUS_R; r.s = fposmod(at, main.track.length); r.wants_pit = k < 5 or r == me; r.told_stop = 9
	var shots: Array = p.shots; shots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	for q: Dictionary in shots:
		if q.has("s"):      # When the kart gets to this place on the lap, after q.t seconds
			while main.race.phase != Race.GREEN or main.race.time < q.t or absf(who(q.get("who", "me")).s - float(q.s)) > 3.0: await process_frame
		while (main.race.time if main.race.phase == Race.GREEN else (main.race.clock - 100.0 if main.race.phase == Race.LIGHTS else -200.0)) < q.t: await process_frame
		if q.has("burst"): var b := who(q.get("who", "me")); b.sim.strain[int(q.burst)] = 1.5; continue      # A tyre goes, as in a crash
		if q.has("bang"): main.backfire.bang(who(q.get("who", "me")), q.bang); continue      # A backfire, as under braking
		if q.has("camera"): main.opt.camera = int(q.camera); main.hud.visible = true; for i in 12: await process_frame
		if q.has("hud"): main.hud.visible = q.hud
		if q.has("eye"):      # a free camera, held by a kart: eye and target in metres right, up, ahead of it, along the track
			main.opt.camera = 1; main.hud.visible = false; main.set_process(false); main.set_physics_process(false); var r := who(q.get("who", "me")); r.view.bare_head = false; r.view.update(r.sim, 0.001, 3.0)
			for z: Racer in main.race.racers: z.view.update(z.sim, 0.001, 3.0); z.view.transform = Transform3D(z.sim.basis, z.sim.pos)
			var f := Basis(Vector3.UP, main.track.heading(r.s)) if q.get("by", "kart") == "track" else Basis.looking_at(Vector3(-r.sim.basis.z.x, 0, -r.sim.basis.z.z).normalized())
			var c: Camera3D = main.cam; var e := v3(q.eye) * Vector3(1, 1, -1); var at := v3(q.at) * Vector3(1, 1, -1); c.h_offset = 0; c.v_offset = 0
			c.global_position = r.sim.pos + f * e; c.global_position.y = maxf(c.global_position.y, main.track.land(c.global_position.x, c.global_position.z) + 0.12); c.look_at(r.sim.pos + f * at); if main.world.has_method("look_from"): main.world.look_from(c.global_position)
			c.fov = q.get("fov", 40.0); c.rotate_object_local(Vector3.BACK, q.get("roll", 0.0)); main.effects.update(0.0001, main.race.racers, c.global_position)
			if main.effects.has_method("line"): main.effects.line(me, false)
			if q.has("blur"):     # The shutter stays open for a moment: the same instant, drawn many times along the way the karts go
				var n := int(q.blur[1]); var sh: float = q.blur[0]; var c0 := c.global_position; await snap(q.n + "_warm")
				for i in n:
					var dt := (i + 0.5) / n * sh - sh * 0.5
					for z: Racer in main.race.racers: z.view.update(z.sim, sh / n, 3.0); var a := Vector3.ZERO if q.has("steady") else z.sim.spin * dt; z.view.transform = Transform3D((Basis(a.normalized(), a.length()) if a.length() > 1e-6 else Basis()) * z.sim.basis, z.sim.pos + z.sim.vel * dt)
					c.global_position = c0 + r.sim.vel * dt; RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_s%02d.png" % [p.out, q.n, i]); RenderingServer.render_loop_enabled = false
			else: await snap(q.n)
			main.set_process(true); main.set_physics_process(true)
		elif q.get("skip", false):
			for i in 3: await process_frame
		else: await snap(q.n)
		print(Time.get_ticks_msec()/1000, "s ", q.n, " t ", snappedf(main.race.time, 0.01), " ", main.race.order.map(func(z: Racer) -> String: return "%s%.0f/%.1f" % ["*" if z == me else "", z.s, z.lat]))
	quit()
