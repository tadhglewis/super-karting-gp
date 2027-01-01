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
	seed(2); RenderingServer.render_loop_enabled = false      # Needs --fixed-fps. Only the picture is drawn
	main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.opt.damage = true; check(main.menu._on.text == "RACE ONLINE", "the first page starts at racing online"); await push("CAMPAIGN"); check(main.season.career.series.is_empty() and main.menu.page == "season", "looking at it starts nothing"); await push("START THE CLUB CUP"); var s: Dictionary = main.season.career.series; check(s.rounds.size() == 3, "the Club Cup is on"); s.rounds[0].laps = 1; s.rounds[1].laps = 1
	var rest: Array = s.field; check(SeasonPages._start(s) == "You start 5th of 8, as nobody has points yet.", "why I start the first race there")
	s.results.append({order = [rest[0], ""] + rest.slice(1), fast = ""}); check(SeasonPages._start(s) == "You start 7th of 8. The leader starts last.", "and the second, when I am second"); s.results[0].order = [""] + rest; check(SeasonPages._start(s) == "You lead, so you start last.", "and when I lead"); s.results.clear()
	main._out(); await push("CAMPAIGN"); await push("START RACE 1"); check(main.state == "race" and main.race.racers.size() == 8 and main.race.me.slot == 4 and main.race.laps == 1, "on the grid"); await wait(600); var t: float = main.race.time
	main._pressed("again"); await wait(3); check(main.race.time < t and main.season.racing() and main.race.racers.size() == 8, "the same race again"); main._pressed("pause"); await push("LEAVE THE RACE"); check(main.state == "menu" and main.menu.find("START RACE 1") != null and not main.season.racing() and s.results.is_empty(), "leaving goes back to the cup and counts nothing")
	main.home(); await push("RACE BOTS"); await push("START"); check(not main.season.racing() and main.race.racers.size() != 0, "a normal race is not part of it"); main._pressed("pause"); await push("LEAVE THE RACE"); check(main.menu.page == "home", "leaving that one goes to the first page"); await push("CAMPAIGN"); await push("START RACE 1"); main.race._make_ai(main.race.me)
	for i in 60 * 150:
		if main.state == "result": break
		await process_frame
	check(main.state == "result" and s.results.size() == 1, "finished and counted"); main.state = "race"; main._pressed("again"); check(main.season.scored() and s.results.size() == 1, "no second go"); main.state = "result"
	await push("CONTINUE"); check(main.state == "menu" and main.menu.page == "season" and Season.round_of(s) == 1, "back at the table");
	check(main.menu.find("START RACE 2") != null, "and the next race is ready"); await push("START RACE 2"); check(main.race.me.sim.steering == 0.0 and main.race.me.sim.dents.is_empty(), "the kart is whole"); await wait(300); main._out()
	main.season.career.best = 1; await push("CAMPAIGN"); main.menu._change(main.menu.find("Cup") if main.menu.find("Cup") else main.menu._items.filter(func(i: Menu.Item) -> bool: return i.kind == "cups")[0], 1); await wait(3); await push("START THE NATIONAL CUP"); check(main.state == "menu" and s.results.size() == 1 and is_same(main.season.career.series, s), "another cup asks before the points go"); await push("KEEP MY POINTS"); check(main.menu.find("START RACE 2") != null, "and they can stay")
	await push("START THIS CUP AGAIN"); await push("START AGAIN"); s = main.season.career.series; check(s.results.is_empty() and main.menu.find("START RACE 1") != null, "started again"); main.season.career.series = {}; main.home()
	await push("CHAMPIONSHIP"); await push("START"); check(main.state == "race" and main.race.racers.size() == main.season.last_cup.cars + 1, "a championship of my own"); main._out()
	await push("SETTINGS"); var long: int = main.menu._items.size(); for i in 2: await push("Racing line")
	check(main.menu._items.size() == long, "a page stays as long as it was when something on it is changed"); main._trial_page(); await wait(5); check(main.opt.ghost == 1, "the time trial still races your best lap once there is one")
	main.season.start_stage(0); s = main.season.career.series; for r: Dictionary in s.rounds: s.results.append({order = [""] + s.field, fast = ""})
	s.prizes = [0, 1]; main.seasons.table(s); await wait(3); check(main.menu._title.text == "CHAMPION!", "the cup is won"); await push("YOUR KART"); check(main.menu.page == "garage", "what you won can be put on at once"); main.menu.press(main.menu._back); await wait(3); check(main.menu._title.text == "CHAMPION!", "and back leads to the cup again"); main.season.career.series = {}; main.home()
	main.season.career.best = 2; main.season.start_stage(2); main.season.career.series.quali = 0; main.seasons.table(main.season.career.series); _hurry = true; await push("START RACE"); _hurry = false; main.seasons._go(main.season.career.series)      # The second press comes while the track changes
	for i in 6000:
		if main.state == "race": break
		await process_frame
	await wait(5); check(main.track.id == main.season.career.series.rounds[0].track and main.track.id in Track.STREET and main.state == "race" and main.race.racers.size() == 12 and main.season.racing(), "the Street series goes to a city"); await wait(700); check(main.race.time > 1.0 and main.race.track == main.track, "and races there")
	if OS.get_cmdline_user_args():
		RenderingServer.render_loop_enabled = true; await wait(5)
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.9)
	main._out(); await push("RACE BOTS"); await push("START")
	for i in 6000:
		if main.state == "race": break
		await process_frame
	check(main.track.id == main.opt.track and not main.season.racing(), "a normal race goes back to its own track"); main._out()
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
