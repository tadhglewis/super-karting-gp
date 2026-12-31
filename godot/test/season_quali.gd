extends SceneTree
## godot --headless --fixed-fps 60 -s test/season_quali.gd [-- 3]: the qualifying before a race of the campaign, through the real menus. One part, or three.
var main: Node
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func wait(n: int) -> void: for i in n: await process_frame
func push(t: String) -> void:
	var b: Menu.Item = main.menu.find(t); if b: main.menu.press(b); await wait(3); return
	check(false, "there is a row " + t)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var parts := 3 if "3" in OS.get_cmdline_user_args() else 1; seed(4); main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.opt.damage = true; main.season.career.best = 1; main.season.start_stage(1); var s: Dictionary = main.season.career.series; check(int(s.quali) == 1, "National qualifies in one part"); s.quali = parts; var race: Race = main.race
	main.seasons.table(s); await push("START QUALIFYING")
	for part in range(1, parts + 1):
		check(race.session == part and race.parts == parts and not main.season.racing(), "part %d, %d karts" % [part, race.racers.size()]);
		var q: Racer = race.racers.filter(func(r: Racer) -> bool: return r != race.me)[0]; check(q.craft == Craft.ALL[q.name] and absf(q.talent - q.craft.pace) < 0.05, "they drive like themselves"); race._make_ai(race.me); race.me.talent = 0.03
		for i in 60 * 600:
			if main.state == "result" and race.phase == Race.OVER: break
			await process_frame
		check(main.state == "result" and s.results.is_empty(), "part %d is over and is no race" % part); print("  ", main.menu._title.text, " / ", main.menu._sub.text)
		if part == parts or race.me.place > race.stay: break
		await push("PART")
	var first: Racer = race.order[0]; var name := "" if first == race.me else first.name; var whole := race.parts == race.session; await push("TO THE GRID"); check(main.state == "race" and race.session == 0 and race.laps == 5 and race.racers.size() == 10 and main.season.racing(), "on to the race with everybody")
	check(not whole or race.racers[0].name == (name if name else race.me.name), "the fastest starts first"); var grid := Season.grid(s); check(grid[race.me.slot] == "", "I start where I qualified"); await wait(100); main._pressed("again"); await wait(3); check(race.session == 0 and Season.grid(s) == grid and race.racers.size() == 10, "starting again keeps the grid")
	main._out(); await push("CONTINUE CAMPAIGN"); check(main.menu._items.any(func(i: Menu.Item) -> bool: return "You start %s of 10, as you qualified." % SeasonPages._th(grid.find("") + 1) in i.text), "the table says where I start, and why"); await wait(2); check(Season.qualified(root.get_meta("save")[0].season.career.series), "and it is saved")
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
