extends SceneTree
## A race, its replay and a photo, with pictures: xvfb-run godot --audio-driver Dummy --fixed-fps 60 -s test/replay.gd -- <folder> <what> [WxH] [track] [wet: rain at night]
## what: check (no pictures needed, says what is wrong), look, spots, parts, still, photo-plain, photo-blur, photo-square, photo-story, phone (with a size)
var main: Node
var out := ""
var bad := 0
func _init() -> void: _go.call_deferred()
func say(ok: bool, what: String) -> void: if not ok: bad += 1; print("FAIL  " + what)
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true; for i in 5: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); RenderingServer.render_loop_enabled = false      # needs --fixed-fps 60
func bright() -> float: var i := root.get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.resize(1, 1, Image.INTERPOLATE_LANCZOS); return i.get_pixel(0, 0).get_luminance()
func wait(secs: float) -> void: for i in int(secs * 60): await process_frame
func key(code: int) -> void: for down in [true, false]: var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; Input.parse_input_event(e); await process_frame
func _go() -> void:
	var a := Array(OS.get_cmdline_user_args()); var where := "mooresville"; for id: String in Track.ALL: if id in a: where = id; a.erase(id)
	var wet := "wet" in a; a.erase("wet"); out = a[0]; RenderingServer.render_loop_enabled = false
	if a.size() > 2: var z: PackedStringArray = a[2].split("x"); root.size = Vector2i(int(z[0]), int(z[1])); root.set_meta("dpr", 1.0)
	main = load("res://game/main.tscn").instantiate(); root.add_child(main); var patience := 0; while main.state == "loading":
		await process_frame; patience += 1
		if patience > 900: print("NEVER LOADED"); quit(1); return
	main.light = false; main.picture.use(2, false); if a.size() > 2: main.controls._use(Controls.TOUCH); main._window()
	seed(7); main.opt.races = 9; main.opt.cars = 7; main.opt.laps = 3; main.opt.level = 2; main.opt.camera = 1; main.opt.track = where; if wet: main.opt.sky = 2; main.opt.hour = 4
	await main._solo(); var race: Race = main.race; var me := race.me; race._make_ai(me); var R: Replay = main.replay; var secs := 60.0 if a[1] == "check" else (14.0 if a[1].begins_with("ph") else 24.0)
	var true_ := {}; var spent := 0; var lost_at := 0.0
	while race.phase != Race.GREEN or race.time < secs:
		await physics_frame; var n := R.tape.count
		if n > 0 and n != spent and n % 20 == 0: spent = n; true_[n - 1] = race.racers.map(func(r: Racer) -> Array: return [r.sim.pos, r.sim.basis, r.sim.rpm, r.place])
		if race.phase == Race.GREEN and absf(race.time - 13.0) < 0.01: lost_at = R.tape.now(); me.sim.tail = 1.0; me.sim.bumper = 1.0
		if race.phase == Race.GREEN and absf(race.time - 15.0) < 0.01: race.hit.emit(me.sim.pos + Vector3(0.4, 0, 0), 7.0, 4, true)
	print("tape: %d moments, %.1f MB" % [R.tape.count, R.tape.karts.reduce(func(n: int, k: Dictionary) -> int: return n + k.parts.size() * Tape.PART * Tape.SIZE, 0) / 1048576.0], "  ", R.tape.moments.map(func(m: Dictionary) -> String: return "%.1f %s" % [m.at, m.text]))
	main._pressed("pause"); await process_frame; var sims := race.racers.map(func(r: Racer) -> KartSim: return r.sim); var here := me.sim.pos; var places := race.racers.map(func(r: Racer) -> int: return r.place)
	if a[1] == "check":
		var began := Time.get_ticks_usec(); R.open("pause"); print("opens in %.0f ms, %d TV cameras" % [(Time.get_ticks_usec() - began) / 1000.0, R._spots.size()]); say(main.state == "replay", "opens"); var worst := 0.0; var tilt := 0.0; var cost := 0
		R.play(false)
		for f: int in true_:
			R.seek(f / Tape.RATE); began = Time.get_ticks_usec(); R.pose(0.0); cost = maxi(cost, Time.get_ticks_usec() - began)
			for i in race.racers.size(): worst = maxf(worst, race.racers[i].sim.pos.distance_to(true_[f][i][0])); tilt = maxf(tilt, race.racers[i].sim.basis.get_rotation_quaternion().angle_to(true_[f][i][1].get_rotation_quaternion())); say(race.racers[i].place == true_[f][i][3], "place at %d" % f)
		print("off by %.4f m and %.4f rad, %.2f ms a frame" % [worst, tilt, cost / 1000.0]); say(worst < 0.01 and tilt < 0.01, "karts stand where they stood")
		var lying: Array = main.effects.wreck._all; R.seek(lost_at - 1.0); R.play(true); await wait(0.2); say(lying.is_empty() and me.sim.tail < 0.5, "nothing is off yet"); R.seek(lost_at + 3.0); await wait(0.2); say(lying.is_empty() and me.sim.tail > 0.97, "nothing comes off where you jump to")
		R.seek(lost_at - 1.0); R.play(true); await wait(1.6); say(lying.size() >= 2, "it comes off as you watch"); R.seek(lost_at - 1.0); await wait(0.05); say(lying.is_empty() and me.sim.tail < 0.5, "and is back on when you go back"); R.play(false)
		R.seek(10.0); var was := R.focus; R.play(true); await wait(2.0); say(R.t > 11.8 and R.t < 12.2, "plays in time: %.2f" % R.t)
		for c in 6: await key(KEY_C); await wait(0.1); say(main.cam.position.is_finite() and main.cam.position.distance_to(R.focus.sim.pos) < 60.0, "camera %s" % Replay.CAMERAS[R.camera])
		await key(KEY_DOWN); say(R.focus != was and race.me == R.focus, "watches another kart"); await key(KEY_N); await key(KEY_B); await key(KEY_MINUS); say(R.speed == 2, "slower")
		await key(KEY_P); say(R.photo.on and not R.playing, "photo screen"); await key(KEY_ESCAPE); say(not R.photo.on and R.on, "back to the replay"); R.seek(R.tape.now()); R.play(true); await wait(0.2); await key(KEY_ESCAPE)
		say(main.state == "paused" and race.me == me and me.sim.pos == here and race.racers.map(func(r: Racer) -> KartSim: return r.sim) == sims and race.racers.map(func(r: Racer) -> int: return r.place) == places, "the race is as it was"); main._resume(); await wait(3.0); say(me.sim.pos.distance_to(here) > 5.0, "the race goes on")
		main._pressed("pause"); R.open("pause", true); await wait(0.2); main._solo(); await wait(0.2); say(not R.on and not R.bar.visible and main.state == "race", "a new race takes over"); print("all fine" if bad == 0 else "%d wrong" % bad)
	if a[1] == "look":
		await shot("0-pause"); R.open("pause"); await wait(0.5); await shot("1-start"); R.seek(14.5); R.play(true); await wait(0.7)
		for c in 6: R.use(c); await wait(0.6); await shot("2-%s" % Replay.CAMERAS[c].to_lower().replace(" ", "-"))
		R.use(0); R.bar._idle = 9.0; await wait(0.6); await shot("3-only-watching")
	if a[1] == "spots":
		R.open("pause"); R.play(false); R.use(0); var i := 0; for q in range(4, 24, 4): R.seek(float(q)); await wait(0.05); R.bar.visible = false; await shot("s%02d" % i); i += 1
	if a[1] == "parts":      # Bodywork that comes off
		R.open("pause"); R.use(1); R.seek(lost_at - 0.6); R.play(true); for k in 4: await shot("parts-%d" % k); await wait(0.3)
	if a[1] == "still":      # Holding still blurs the picture on the screen, and must not make it darker
		R.open("pause", true); R.photo.moving = 0; R.photo.depth = 0; R.seek(17.0); R.bar.visible = false; await wait(0.2); await shot("still-sharp"); var was := bright(); R.photo.times = 16; R.photo.moving = 1; R.photo.depth = 1; R.bar.visible = false
		RenderingServer.render_loop_enabled = true; for i in 42: await process_frame
		await shot("still-blurred"); var now := bright(); print("still: ", was, " then ", now); say(R.photo._show.visible and absf(now - was) < maxf(was * 0.02, 0.004), "holding still keeps it as bright")
	if a[1].begins_with("photo"):      # photo-plain, photo-blur, photo-square or photo-story: small ones, because this machine has no graphics card
		R.open("pause", true); var P: Photo = R.photo; R.seek(17.0); P.long = 960; P.times = 16; P.moving = 0; P.depth = 0; await wait(0.1); var began := Time.get_ticks_msec()
		var q: Array = {plain = [0, 0, 0, 0], blur = [3, 3, 0, 1], square = [2, 2, 1, 2], story = [1, 1, 4, 4]}[a[1].get_slice("-", 1)]; P.moving = q[0]; P.depth = q[1]; P.look = q[2]; P.shape = q[3]
		if q[0] == 0: await shot("photo-screen-plain")
		RenderingServer.render_loop_enabled = true; for i in 12: await process_frame      # The light of the sky comes over some frames
		P.take(); while P.last == null or P.busy: await process_frame
		P.last.save_png("%s/%s.png" % [out, a[1]]); print(a[1], " ", P.last.get_size(), " ", Time.get_ticks_msec() - began, " ms  ", P.file); R.bar._flash = 0.0; await shot("photo-screen-" + a[1].get_slice("-", 1))
	if a[1] == "phone":
		R.open("pause"); R.seek(17.0); R.play(false); await wait(0.2); await shot("phone-%s-replay" % a[2]); R.photo.open(); R.photo.shape = 1; R.photo.moving = 0; R.photo.depth = 0; await wait(0.2)
		await shot("phone-%s-photo" % a[2])
	quit(bad)
