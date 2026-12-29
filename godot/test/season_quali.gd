extends SceneTree
## godot --headless --fixed-fps 60 -s test/season_quali.gd [-- 3]: the qualifying before a race of the campaign, through the real menus. One part, or three.
var main: Node
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func wait(n: int) -> void: for i in n: await process_frame
func push(t: String) -> void:
	for b: Node in main.menu._col.get_children(): if b is Button and b.text.begins_with(t): b.pressed.emit(); await wait(3); return
	check(false, "there is a row " + t)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var parts := 3 if "3" in OS.get_cmdline_user_args() else 1; Season.file = "user://test_season_q%d.json" % parts; DirAccess.remove_absolute(Season.file); seed(4); main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.opt.damage = true; main.season.career.best = 1; await push("CAMPAIGN"); await push("NATIONAL"); var s: Dictionary = main.season.career.series; check(int(s.quali) == 1, "National qualifies in one part"); s.quali = parts; s.harm = {steering = 0.2}; var race: Race = main.race
	main.seasons.table(s); await push("QUALIFYING")
	for part in range(1, parts + 1):
		check(race.session == part and race.parts == parts and not main.season.racing(), "part %d, %d karts" % [part, race.racers.size()]); check(absf(race.me.sim.steering - 0.2) < 0.01, "what was bent still is")
		var q: Racer = race.racers.filter(func(r: Racer) -> bool: return r != race.me)[0]; check(absf(q.talent - Season.PEOPLE[q.name].talent) < 0.0001, "they drive like themselves"); race._make_ai(race.me); race.me.talent = 0.03; race.me.sim.steering = 0.0
		for i in 60 * 600:
			if main.state == "result" and race.phase == Race.OVER: break
			await process_frame
		check(main.state == "result" and s.results.is_empty(), "part %d is over and is no race" % part); print("  ", main.menu._title.text, " / ", main.menu._sub.text)
		if part == parts or race.me.place > race.stay: break
		await push("PART")
	var first: Racer = race.order[0]; var name := "" if first == race.me else first.name; var whole := race.parts == race.session; await push("TO THE GRID"); check(main.state == "race" and race.session == 0 and race.laps == 5 and race.racers.size() == 10 and main.season.racing(), "on to the race with everybody")
	check(not whole or race.racers[0].name == (name if name else race.me.name), "the fastest starts first"); var grid := Season.grid(s); check(grid[race.me.slot] == "", "I start where I qualified"); await wait(100); main._pressed("again"); await wait(3); check(race.session == 0 and Season.grid(s) == grid and race.racers.size() == 10, "starting again keeps the grid")
	main._out(); await push("CAMPAIGN"); check("You start from P%d" % (grid.find("") + 1) in main.menu._sub.text, "the table says where I start"); var b := Season.new(); check(Season.qualified(b.career.series), "and it is saved")
	DirAccess.remove_absolute(Season.file); print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
