extends SceneTree
## godot --headless --fixed-fps 60 -s test/ghost.gd [-- <folder for pictures>]: drives time trials and checks what the ghost kept, how long its link is, that it drives where the kart drove, and that broken links do nothing.
var main: Node
var bad := 0
func _init() -> void: _go.call_deferred()
func ok(what: String, yes: bool, more := "") -> void: print("%s  %s %s" % ["ok " if yes else "BAD", what, more]); bad += int(not yes)
func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else ""; var kept := FileAccess.get_file_as_string(Ghost.KEPT); DirAccess.remove_absolute(ProjectSettings.globalize_path(Ghost.KEPT))
	if out: RenderingServer.render_loop_enabled = false
	main = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	main.opt.races = 9; main.opt.ghost = 1; main.opt.camera = 1; main.opt.name = "Sam"; main.opt.gears = int(OS.get_environment("GEARS") == "1"); main._apply(); var race: Race = main.race; var trail: Array = []; print("starts %.0f m before the line" % race.run_up())
	main._time_trial(); race._make_ai(race.me); race.me.ai.skill = 0.90
	while race.me.lap < 2:
		await physics_frame
		if race.me.lap == 1: trail.append([race.time - race.me.lap_from, race.me.sim.pos, atan2(-race.me.sim.forward().x, -race.me.sim.forward().z), race.me.done])
	var l: Ghost.Lap = main.ghost.best(); ok("a lap is kept", l != null); if l == null: quit(1); return
	print("laps ", race.me.best_lap, " kept ", l.time, " by ", l.name); var code := Ghost.text(l); ok("the link is short", code.length() < 1500, str(code.length()))
	var again := Ghost.read("https://x.y/z#lap=" + code, main.track); ok("the link gives the same lap", again and again.x == l.x and again.yaw == l.yaw and again.time == l.time and again.name == "Sam")
	var far := 0.0; var turn := 0.0; var off := 0.0
	for q: Array in trail: var a := l.at(q[0]); far = maxf(far, Vector2(a.x - q[1].x, a.z - q[1].z).length()); turn = maxf(turn, absf(angle_difference(a.y, q[2]))); off = maxf(off, absf(l.when(q[3]) - q[0]))
	ok("it drives where the kart drove", far < 0.12 and turn < 0.06, "%.3f m, %.1f degrees" % [far, rad_to_deg(turn)]); ok("the gap to yourself is nothing", off < 0.08, "%.3f s" % off)
	for q: String in ["", "lap=", code.left(700), "A".repeat(900), code.replace(code[300], "Q"), code.insert(200, "é")]: var r := Ghost.read(q, main.track); if r and q != code.replace(code[300], "Q"): ok("a broken link is refused", false, q.left(30))
	ok("broken links did no harm", true)
	main._challenged(l); ok("a friend's lap opens its page", main.menu.page == "trial")
	if out: await shot(out + "/page.jpg")
	main._time_trial(); race._make_ai(race.me); race.me.ai.skill = 0.86; var shown := 0
	for f in 60 * 150:
		await physics_frame
		if main.ghost.showing: shown += 1
		if out and race.me.lap == 1 and not race.me.has_meta("late"): race.me.set_meta("late", 1); race.me.lap_from -= 0.42      # So that there is something to see ahead
		if out and race.me.lap == 1 and f % 3 == 0 and int(race.time * 20) % 160 < 3 and main.ghost.visible: await shot("%s/%03d.jpg" % [out, int(race.time)])
		if race.me.lap == 2: break
	print("shown for %.1f s, behind by %.2f, my lap %.3f" % [shown / 60.0, main.ghost.gap, race.me.last_lap]); ok("the ghost was on the track", shown > 1500)
	# A lap of another track opens that track
	var other := "elsewhere"; for id: String in Track.ALL: if id != main.track.id and Track.loaded(id): other = id; break
	if other != "elsewhere":
		var home_: String = main.track.id; var t := Track.new(other); var z := Ghost.Lap.new(); z.track = other; z.long = roundi(t.length); z.time = snappedf(t.length / 20.0, 0.25); z.name = "Kim"
		for i in int(z.time / Ghost.STEP) + 1: var p := t.place(minf(i * Ghost.STEP * 20.0, t.length - 0.1), 0.0); z.x.append(roundi(p.x / Ghost.UNIT)); z.z.append(roundi(p.z / Ghost.UNIT)); z.yaw.append(roundi(t.heading(fposmod(i * 5.0, t.length)) / Ghost.ANGLE))
		main.race.clear(); main.state = "menu"; var sent := "https://x.y/z#lap=" + Ghost.text(z); ok("the link names its track", Ghost.track_of(sent) == other, other); var went: bool = await main._open_lap(sent)
		ok("a lap of another track opens that track", went and main.track.id == other and main.rival != null and main.rival.name == "Kim" and main.menu.page == "trial", main.track.id); if out: await shot(out + "/other.jpg")
		main.rival = null; await main.use_track(home_)
	ok("no lap is no track", Ghost.track_of("hello") == "" and Ghost.track_of("lap=" + "B".repeat(500)) == "")
	if kept: FileAccess.open(Ghost.KEPT, FileAccess.WRITE).store_string(kept)
	quit(bad)
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(n, 0.9); RenderingServer.render_loop_enabled = false
