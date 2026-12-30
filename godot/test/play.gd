extends SceneTree
## Plays the game itself and takes pictures. godot -s test/play.gd -- <folder> <what>
var main: Node
var out := ""
func _init() -> void: _go.call_deferred()
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60
func wait(secs: float) -> void: for i in int(secs * 60): await process_frame
func _go() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; RenderingServer.render_loop_enabled = false; main = load("res://game/main.tscn").instantiate(); root.add_child(main); 
	var patience := 0
	while main.state == "loading":
		await process_frame; patience += 1
		if patience > 900: print("NEVER LOADED"); quit(1); return
	if a.size() > 2: main.light = false; main.picture.use({low = 0, medium = 1, full = 2, ultra = 3}[a[2]], false)
	if a.size() > 3: main.controls._use(Controls.TOUCH)
	main.world.sun.shadow_enabled = true
	await wait(0.3)
	if "menu" in a[1]: await shot("k1"); main._race_page(); await shot("k2"); main._garage_page(); await shot("k3"); main._settings_page(); await shot("k4")
	if "race" in a[1]:
		main.opt.cars = 7; main.opt.laps = 3; main.opt.camera = 0; main._solo(); await wait(2.6); await shot("k1")
		var me: Racer = main.race.me; main.race._make_ai(me)    # Lets a computer drive my kart
		me.wait = 0.0; while main.race.phase != Race.LIGHTS or main.race._lamps < 3: await process_frame
		await shot("k0"); main.opt.camera = 1; await wait(0.2); await shot("k00"); main.opt.camera = 0
		while main.race.phase != Race.GREEN: await process_frame
		await wait(1.2); await shot("k2"); main.opt.camera = 1; await wait(14); await shot("k3"); main.opt.camera = 0; await wait(6); me.sim.wear[2] = 0.8; me.sim.temp[1] = 118.0; me.sim.bumper = 0.5; me.sim.bent_axle = 0.3; me.sim.wear[3] = 0.55; main.race.flag_me = 2; main.race.flag_for = 3.0; await shot("k4")
	if "flow" in a[1]:     # A first race from start to end, as a new player sees it
		main.opt.races = 0; main.opt.laps = 1; main.opt.cars = 7; main._solo(); await wait(0.6); await shot("f0"); var me: Racer = main.race.me; main.race._make_ai(me); me.ai.nerve = 1.0
		var was := ""; var n := 1
		while main.state == "race":
			await process_frame
			if main.hud.note != was: was = main.hud.note; print("%.1f  %s / %s" % [main.race.time, was, main.hud.note_sub]); if n < 7: await wait(0.3); await shot("f%d" % n); n += 1
		print(main._story()); await wait(0.5); await shot("f7")
	if "rain" in a[1]:     # Env TRACK, SKY, HOUR, SEED, and AT: when to look, in seconds of the race
		var env := func(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
		main.opt.track = env.call("TRACK", Track.FIRST); main.opt.races = 9; main.opt.cars = 7; main.opt.laps = 5; main.opt.sky = int(env.call("SKY", "2")); main.opt.hour = int(env.call("HOUR", "0")); main.opt.camera = 1; seed(int(env.call("SEED", "1"))); await main._solo(); main.race.seed_ = int(env.call("SEED", "1")); main.race.begin_weather(); main.world.air.look(main.race.hour, main.race.weather); var me: Racer = main.race.me; main.race._make_ai(me); var n := 0
		for t: String in env.call("AT", "9,20").split(","):
			while main.race.time < float(t): await process_frame
			n += 1; main.opt.camera = 1; await wait(0.3); await shot("r%d" % n); main.opt.camera = 0; await wait(0.3); await shot("r%d_in" % n); var w: Weather = main.race.weather; print("%.0f rain %.2f film %.2f line %.2f cloud %.2f wets %s" % [main.race.time, w.rain, w.film, w.line, w.cloud, me.sim.wets])
	if "feel" in a[1]:     # A burst tyre, a crash and a slide
		main.opt.races = 9; main.opt.cars = 5; main.opt.camera = 1; main._solo(); var me: Racer = main.race.me; main.race._make_ai(me); while main.race.time < 13.0: await process_frame
		me.sim.puncture[3] = 1.0; await wait(0.12); await shot("e1"); await wait(0.35); await shot("e2"); await wait(0.8); await shot("e3")
		main.effects.shards(me.sim.pos + me.sim.basis.x * 0.6, 8.0, main.race.racers); main._hit(me.sim.pos + me.sim.basis.x * 0.6, 8.0, 4, true); await wait(0.1); await shot("e4")
		main._jolt = 0.0; me.sim.new_tyre(3); me.ai = null; me.sim.hang = 1.0; me.sim.hang_way = 1.0; for i in 50: me.sim.hang = 1.0; me.sim.hang_way = 1.0; me.sim.steer = 0.5; me.sim.throttle = 0.8; me.sim.calm = 0.6; await process_frame
		await shot("e5"); print(Engine.time_scale)
		me.sim.reset(main.track.place(60.0, -2.0), main.track.heading(60.0)); me.sim.vel = me.sim.forward() * 17.0; me.sim.axle = 17.0 / KartSim.RADIUS_R; main.hud.note_for = 0.0; main.controls.help = 1; main.controls.device = Controls.TOUCH; main.controls.touch_steer = Controls.BUTTONS; var top := 0.0
		for f in 170:      # Turn in, brake, gas, let go
			var c: Dictionary = {}; if f < 84: c[1] = ["right", Vector2.ZERO, Vector2.ZERO]
			c[2] = ["brake" if f >= 16 and f < 34 else "gas", Vector2.ZERO, Vector2.ZERO]; main.controls._touch = c; main.hud.note_for = 0.0; main.hud.note = ""; await process_frame; top = maxf(top, main._slid)
			if main.hud.note: break
		main.controls._touch = {}; main.controls.device = Controls.KEYS; main.race.me.sim.reset(main.track.place(main.race.me.s, 0.0), main.track.heading(main.race.me.s)); main.race.me.sim.vel = main.race.me.sim.forward() * 15.0; await wait(0.2); main._slid = 1.3; main.hud.note_for = 0.0; for i in 5: await process_frame; print(main._slid, " ", main._caught, me.sim.ground, me.pit, main.race.phase, " ", main.hud.note_for)
		await wait(0.6)
		print("slid ", top, " note ", main.hud.note, " / ", main.hud.note_sub); await shot("e6")
	if "turn" in a[1]:     # Through corners, from the seat and from behind, a picture every third of a second
		main.opt.races = 9; main.opt.cars = 7; main.opt.camera = 1 if "behind" in a[1] else 0; seed(5); main._solo(); var me: Racer = main.race.me; main.race._make_ai(me); while main.race.time < 9.0: await process_frame
		for i in 12: await shot("u%02d" % i); await wait(0.32)
	if "temper" in a[1]:   # They break, limp, pit and pay it back, as I would see it
		main.opt.races = 9; main.opt.cars = 7; main.opt.laps = 3; main.opt.camera = 1; seed(106); main._solo(); var me: Racer = main.race.me; main.race._make_ai(me); var R: Race = main.race; var n := {}
		R.said.connect(func(k: String, m: Dictionary) -> void: if k in ["grudge", "payback", "even", "justice", "rival_pits", "cracked"]: print("%.1f %s %s" % [R.time, k, m]); n[k] = -0.35)
		while R.time < 14.0: await process_frame
		var by := R.racers.filter(func(q: Racer) -> bool: return q != me); by.sort_custom(func(x: Racer, y: Racer) -> bool: return Temper.spite(x) > Temper.spite(y)); var foe: Racer = by[0]; var broke: Racer = by[-1]
		R.temper.struck(me, foe, 6.0); await wait(0.3); await shot("t0"); broke.sim.engine = 0.7; broke.sim.steering = 0.5; broke.sim.bumper = 0.8; me.ai.skill = 0.9; var i := 1; var seen_box := false
		while R.phase != Race.OVER and i < 16 and R.time < 190.0:
			await process_frame
			for k: String in n.keys():
				n[k] += 1.0 / 60
				if n[k] > 0.35 and n[k] < 0.367 or (k == "payback" and n[k] > 1.2 and n[k] < 1.217): await shot("t%d_%s" % [i, k]); i += 1
			if broke.pit != Racer.TRACK and not seen_box and me.sim.pos.distance_to(broke.sim.pos) < 30.0: seen_box = true; await shot("t%d_pitting" % i); i += 1
	if "pit" in a[1]:      # The way into the pits with a burst tyre
		main.opt.races = 9; main.opt.cars = 7; main.opt.camera = 1; main._solo(); var me: Racer = main.race.me; main.race._make_ai(me); while main.race.time < 5.0: await process_frame
		await shot("q0"); me.sim.puncture[2] = 1.0; me.wants_pit = false; me.ai.top = 14.0; var L: float = main.track.length; var i := 1
		for back: float in [150.0, 60.0, 14.0]:
			var at: float = main.race.pits.from - back; me.sim.reset(main.track.place(at, main.track.at(main.track.line, at)), main.track.heading(at)); me.sim.vel = me.sim.forward() * 11.0; me.sim.puncture[2] = 1.0; me.s = fposmod(at, L); await wait(0.5); await shot("q%d" % i); i += 1
	if "stop" in a[1]:     # A whole pit stop behind some others: seat and outside, no hand on the wheel once in the lane
		main.opt.races = 9; main.opt.cars = 7; main.opt.long = true; main.opt.camera = 1; main._solo(); var me: Racer = main.race.me; main.race._make_ai(me); while main.race.time < 1.0: await process_frame
		var n := 0; main.race.laps = 6; main.race.long = true
		for r: Racer in main.race.racers:
			var at: float = main.race.pits.from - 45.0 - n * 9.0 - (30.0 if r == me else 0.0); if r != me: n += 1
			r.sim.reset(main.track.place(at, main.track.at(main.track.line, at)), main.track.heading(at)); r.sim.vel = r.sim.forward() * 17.0; r.sim.axle = 17.0 / KartSim.RADIUS_R; r.s = fposmod(at, main.track.length); r.wants_pit = n < 5 or r == me; r.told_stop = 9
		var was := -1; var i := 0; var since := 0.0; var plan := {1: [0.1, 1.6, 4.0, 6.0], 2: [0.5, 1.3, 2.2], 3: [1.0, 3.6, 5.2], 4: [0.6, 1.2, 1.8, 2.3], 11: [0.6, 3.0, 6.0, 9.0], 0: [0.4, 1.5]}
		while i < 40:
			await process_frame; var now: int = me.pit + (10 if me.pit == 1 and me.pit_out else 0); if now != was: since = 0.0; was = now; if now == 1: me.ai = null
			var b := since; since += 1.0 / 60
			for q: float in plan.get(now, []) if me.pit_out or now != 0 or i > 6 else []:
				if b < q and since >= q: for c in 2: main.opt.camera = c; await shot("s%02d%s" % [i, "ab"[c]]); if c == 1: i += 1; print(i, " state ", now, " at ", q, " speed ", me.sim.speed())
			if now == 0 and i > 8 and since > 1.6: break
	if "colours" in a[1]:  # All karts on the grid from the front, and cones that fly
		main.opt.races = 9; main.opt.cars = 11; main.opt.camera = 1; main._solo(); await wait(1.0); var f: Vector3 = -main.race.racers[0].view.global_basis.z; main.set_process(false); var c := Camera3D.new(); c.fov = 38; main.picture.view.add_child(c); c.make_current()
		var p0: Vector3 = main.race.racers[0].view.global_position; c.look_at_from_position(p0 + f * 7.0 + Vector3(0, 3.4, 0) + f.cross(Vector3.UP) * 3.0, p0 - f * 9.0 + f.cross(Vector3.UP) * -1.0); main.hud.hide(); await shot("c1"); c.queue_free(); main.hud.show(); main.set_process(true)
		var me: Racer = main.race.me; while main.race.phase != Race.GREEN: await process_frame
		me.sim.bumper = 1.0; me.sim.reset(me.sim.pos, 0.0); var way := me.sim.forward(); var best := 1e9; var near := Vector3.ZERO
		for q: Dictionary in main.world.loose._all:
			if q.wide == 0.17 and q.home.origin.distance_to(me.sim.pos) < best: best = q.home.origin.distance_to(me.sim.pos); near = q.home.origin
		me.sim.reset(near - way * 7.0 + Vector3(0.2, 0.1, 0), 0.0); me.sim.vel = way * 16.0; await wait(0.42); await shot("c2"); await wait(0.25); await shot("c3")
	if "screen" in a[1]:
		main._solo(); await wait(2.0); RenderingServer.render_loop_enabled = true; for i in 4: await process_frame
		var v: SubViewport = main.race.me.view.find_children("*", "SubViewport", true, false)[0]; v.get_texture().get_image().save_png(out + "/v.png"); await shot("k1"); main.opt.camera = 1; await shot("k2")
	quit()
