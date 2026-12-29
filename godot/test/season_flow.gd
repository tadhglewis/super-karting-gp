extends SceneTree
## godot --headless --fixed-fps 60 -s test/season_flow.gd: the campaign through the real menus: into a race, start again, leave, finish, count it once, on to the next. One lap a race.
var main: Node
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func wait(n: int) -> void: for i in n: await process_frame
func push(t: String) -> void:
	for b: Node in main.menu._col.get_children(): if b is Button and b.text.begins_with(t): b.pressed.emit(); await wait(3); return
	check(false, "there is a row " + t)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var keep := FileAccess.get_file_as_string(Season.SAVE) if FileAccess.file_exists(Season.SAVE) else ""; DirAccess.remove_absolute(Season.SAVE); seed(2)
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
	DirAccess.remove_absolute(Season.SAVE)
	if keep: var f := FileAccess.open(Season.SAVE, FileAccess.WRITE); f.store_string(keep); f.close()
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
