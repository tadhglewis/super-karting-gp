extends SceneTree
## godot --headless --fixed-fps 60 -s test/season_flow.gd: the campaign through the real menus: into a race, start again, leave, finish, count it once, on to the next. One lap a race. With a file name it keeps a picture of the street race, which needs a screen.
var main: Node
var bad := 0
var _hurry := false
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func wait(n: int) -> void: for i in n: await process_frame
func push(t: String) -> void:
	var b: Menu.Item = main.menu.find(t)
	if b:
		main.menu.press(b); await wait(3)
		if not _hurry: while main.state == "moving": await process_frame      # The next race can be on another track
		return
	check(false, "there is a row " + t)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	Season.file = "user://test_season_b.json"; DirAccess.remove_absolute(Season.file); seed(2); RenderingServer.render_loop_enabled = false      # Needs --fixed-fps. Only the picture is drawn
	main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.opt.damage = true; await push("CAMPAIGN"); await push("CLUB"); var s: Dictionary = main.season.career.series; check(main.menu.page == "season" and s.rounds.size() == 3, "the Club is on"); s.rounds[0].laps = 1; s.rounds[1].laps = 1
	await push("RACE"); check(main.state == "race" and main.race.racers.size() == 8 and main.race.me.slot == 4 and main.race.laps == 1, "on the grid"); await wait(600); var t: float = main.race.time
	main._pressed("again"); await wait(3); check(main.race.time < t and main.season.racing() and main.race.racers.size() == 8, "the same race again"); main._pressed("pause"); await push("LEAVE THE RACE"); check(main.state == "menu" and not main.season.racing() and s.results.is_empty(), "leaving counts nothing")
	await push("RACE"); check(not main.season.racing() and main.race.racers.size() != 0, "a normal race is not part of it"); main._out(); await push("CAMPAIGN"); await push("RACE"); main.race._make_ai(main.race.me)
	for i in 60 * 150:
		if main.state == "result": break
		await process_frame
	check(main.state == "result" and s.results.size() == 1, "finished and counted"); main.state = "race"; main._pressed("again"); check(main.season.scored() and s.results.size() == 1, "no second go"); main.state = "result"
	await push("GO ON"); check(main.state == "menu" and main.menu.page == "season" and Season.round_of(s) == 1, "back at the table"); s.harm = {steering = 0.3}; s.dents = [[0.6, 0.1, 0.05, 1.0]]
	await push("RACE"); check(absf(main.race.me.sim.steering - 0.3) < 0.01 and main.race.me.sim.dents.size() == 1, "carried damage is on the kart"); await wait(300); main._out(); await push("CAMPAIGN"); await push("GIVE UP"); await push("GIVE UP"); check(main.season.career.series.is_empty() and main.menu.page == "season", "given up")
	await push("YOUR OWN"); await push("START"); await push("RACE"); check(main.race.racers.size() == main.season.last_cup.cars + 1, "a championship of my own"); main._out()
	main.season.career.best = 2; await push("CAMPAIGN"); await push("STREET SERIES"); main.season.career.series.quali = 0; main.seasons.table(main.season.career.series); _hurry = true; await push("RACE"); _hurry = false; main.seasons._go(main.season.career.series)      # The second press comes while the track changes
	for i in 6000:
		if main.state == "race": break
		await process_frame
	await wait(5); check(main.track.id == main.season.career.series.rounds[0].track and main.track.id in Track.STREET and main.state == "race" and main.race.racers.size() == 12 and main.season.racing(), "the Street series goes to a city"); await wait(700); check(main.race.time > 1.0 and main.race.track == main.track, "and races there")
	if OS.get_cmdline_user_args():
		RenderingServer.render_loop_enabled = true; await wait(5)
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.9)
	main._out(); await push("RACE")
	for i in 6000:
		if main.state == "race": break
		await process_frame
	check(main.track.id == main.opt.track and not main.season.racing(), "a normal race goes back to its own track"); main._out()
	DirAccess.remove_absolute(Season.file)
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
