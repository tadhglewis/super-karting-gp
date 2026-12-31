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
	main.opt.damage = true; main.season.career.best = 1; main.season.start_stage(1); var s: Dictionary = main.season.career.series; check(int(s.quali) == 1, "National qualifies in one part"); s.quali = parts; s.last_quali = parts; var race: Race = main.race
	main.seasons.table(s); await push("START QUALIFYING")
	for part in range(1, parts + 1):
		check(race.session == part and race.parts == parts and not main.season.racing(), "part %d, %d karts" % [part, race.racers.size()]);
		var q: Racer = race.racers.filter(func(r: Racer) -> bool: return r != race.me)[0]; check(q.craft == Craft.ALL[q.name] and absf(q.talent - q.craft.pace) < 0.05, "they drive like themselves"); race._make_ai(race.me); race.me.talent = 0.03
		var promised := false
		for i in 60 * 600:
			if main.state == "result" and "THROUGH" in main.menu._title.text: promised = true
			if main.state == "result" and race.phase == Race.OVER: break
			await process_frame
		check(main.state == "result" and s.results.is_empty(), "part %d is over and is no race" % part); check(not promised or race.me.place <= race.stay, "who is told they are through is through"); print("  ", main.menu._title.text, " / ", main.menu._sub.text)
		if part == parts or race.me.place > race.stay: break
		await push("PART")
	var first: Racer = race.order[0]; var name := "" if first == race.me else first.name; var whole := race.parts == race.session; await push("TO THE GRID"); check(main.state == "race" and race.session == 0 and race.laps == 5 and race.racers.size() == 10 and main.season.racing(), "on to the race with everybody")
	check(not whole or race.racers[0].name == (name if name else race.me.name), "the fastest starts first"); var grid := Season.grid(s); check(grid[race.me.slot] == "", "I start where I qualified"); await wait(100); main._pressed("again"); await wait(3); check(race.session == 0 and Season.grid(s) == grid and race.racers.size() == 10, "starting again keeps the grid")
	# I am home with a penalty, one is just behind me on the road and the rest a lap away
	race.phase = Race.GREEN; race.time = 300.0; for r in race.racers: r.best_lap = 60.0; r.done = race.laps * race.track.length - (30.0 if r == race.racers[0 if race.me != race.racers[0] else 1] else race.track.length)
	race.me.finished = true; race.me.time = 300.0; race.me.penalty = 10; race._sort(); main._result_page(); var rows: Array = main.menu._items.map(func(i: Menu.Item) -> String: return "%s %s" % [i.text, i.more]); print("  ", main.menu._title.text, " / ", main.menu._sub.text, " / ", rows)
	check(main.menu._title.text == "P2" and rows.any(func(t: String) -> bool: return t.begins_with("12 point")), "the place on the page is the one that brings the points"); check(rows.any(func(t: String) -> bool: return "still racing" in t) and not rows.any(func(t: String) -> bool: return "+-" in t), "who is not home has no time yet")
	await push("CONTINUE"); s.results.clear(); main.season.save()
	main._out(); await push("CAMPAIGN"); check(main.menu._items.any(func(i: Menu.Item) -> bool: return "You start %s of 10, as you qualified." % SeasonPages._th(grid.find("") + 1) in i.text), "the table says where I start, and why"); await wait(2); check(Season.qualified(root.get_meta("save")[0].season.career.series), "and it is saved")
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
