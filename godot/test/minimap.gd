extends SceneTree
## godot --headless --fixed-fps 60 -s test/minimap.gd: the map has to go along with you in every picture, turn the way the track goes, and show the others where they are.
## With a folder, and a screen, it takes pictures too: xvfb-run godot --fixed-fps 60 -s test/minimap.gd -- <folder>. TRACK=<name> for another track.
var bad := 0
func check(ok: bool, what: String) -> void: print("  ", "ok    " if ok else "FAIL  ", what); bad += int(not ok)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	# Only the last pictures before a photo are drawn. That needs --fixed-fps
	var out := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; Season.file = "user://test_season_m.json"; var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.opt.races = 9; main.opt.cars = 7; main.opt.kind = 0; main.opt.track = OS.get_environment("TRACK") if OS.has_environment("TRACK") else Track.FIRST; seed(4); await main._solo(); var race: Race = main.race; race._make_ai(race.me); var map: Minimap = main.hud._map
	while race.time < 8.0: await process_frame
	# The words are drawn in every second picture. Whichever half that is, the map must not stand still
	for half in 2:
		var still := 0; var was := map._land.transform; var most := 0.0; var up := 0; var from: float = race.me.done
		for i in 300:
			await process_frame; if map._land.transform == was: still += 1
			was = map._land.transform; var mid := map._me.position; most = maxf(most, (was * map._flat(race.me.view.position)).distance_to(mid))
			var next := was * map._flat(race.track.place(race.me.s + 12.0, 0.0)); up += int(next.y < mid.y)
		check(race.me.done - from > 40.0, "you drove %d m" % (race.me.done - from)); check(still == 0, "it moves in every picture while you drive (%d of 300 stood still)" % still); check(most < 0.1, "you stay in your place on it"); check(up == 300, "what comes next is above you (%d of 300)" % up)
		await process_frame; main.hud._odd = not main.hud._odd
	var off := 0.0; for i in race.racers.size(): if race.racers[i] != race.me: off = maxf(off, map._dots[i].position.distance_to(map._flat(race.racers[i].view.position)))
	check(map._dots.size() == race.racers.size() and off < 0.01, "the others are where they are")
	if out:
		for i in 4:
			for j in 240: await process_frame
			RenderingServer.render_loop_enabled = true; for j in 3: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%d.png" % [out[0], i]); RenderingServer.render_loop_enabled = false
	print("all fine" if bad == 0 else "%d wrong" % bad); quit(bad)
