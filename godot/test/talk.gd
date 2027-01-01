extends SceneTree
## godot --headless --fixed-fps 60 -s test/talk.gd -- [laps] [long 0/1] [cars] [level] [sky] [seed]: a whole race in which a computer driver has your kart, and everything that is said in it, with the time. Lines without a clip are said too, as long as they would take.
## Checks that nobody talks over somebody else, that nothing is said too late or too often, and that there is enough silence. OFTEN=1 makes your driver slower and wilder, so that more goes wrong, MISS=1 makes them drive past the pits when they are called in, and with CLIPS=1 only lines that have a clip are said. Says FAIL when something is wrong.
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var o := OS.get_cmdline_user_args(); var arg := func(i: int, or_: int) -> int: return int(o[i]) if o.size() > i else or_
	RenderingServer.render_loop_enabled = false; Saves.folder = "user://test_talk%d/" % OS.get_process_id(); DirAccess.make_dir_absolute(Saves.folder); Talk.rehearse = not OS.get_environment("CLIPS"); seed(arg.call(5, 1))
	var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	main.opt.merge({laps = arg.call(0, 4), kind = arg.call(1, 0), cars = arg.call(2, 7), level = arg.call(3, 2), sky = arg.call(4, 0), races = 5}, true); main._start_alone(); while main.state != "race": await process_frame
	var race: Race = main.race; var talk: Talk = main.sound.talk; var me := race.me; race._make_ai(me); me.ai.skill = race.skill_of(me)
	if OS.get_environment("OFTEN"): me.ai.steady = 0.0; me.ai.nerve = 1.0; me.talent = 0.02
	var said: Array = []; var was := talk.play; var over := [0]; var ends := [0.0]; var last := {}; var twice := []
	talk.play = func(line: Dictionary, from: Racer) -> void:
		if talk.now < ends[0] - 0.001 and said and said[-1][2].rank == talk.saying.rank: over[0] += 1
		if last.get(talk.saying.key) == line.id and talk.lines[talk.saying.key].size() > 1: twice.append(line.id)
		last[talk.saying.key] = line.id; was.call(line, from); ends[0] = talk.until; said.append([race.time, talk.until - talk.now, talk.saying, line, me.sim.brake, me.place])
		print("%6.1f  P%-2d %-5s %-12s %s" % [race.time, me.place, ["chat", "info", "news", "SHOUT"][talk.saying.rank], from.name if from else str(line.who), line.text])
	while main.state == "race":
		if OS.get_environment("MISS"): me.told_tyres = true; me.wants_pit = false
		await process_frame
	for i in 60 * 10: await process_frame
	var all := 0.0; for s: Array in said: all += s[1]
	var share := all / (talk.now); print("%d lines in %.0f s, somebody talks %.0f%% of the time" % [said.size(), race.time, share * 100.0])
	check(said.size() > 8, "there is something to hear"); check(over[0] == 0, "nobody talks over somebody else"); check(twice.is_empty(), "no line twice in a row %s" % [twice]); check(share < 0.35, "and there is silence too")
	check(said.any(func(s: Array) -> bool: return s[3].id.begins_with("go_")), "the start is called"); check(said.any(func(s: Array) -> bool: return str(s[2].key).begins_with("finish_")), "and the flag")
	check(said.all(func(s: Array) -> bool: return s[2].rank > Talk.CHAT or s[4] < 0.2), "no small talk on the brakes")
	for f in DirAccess.get_files_at(Saves.folder): DirAccess.remove_absolute(Saves.folder + f)
	DirAccess.remove_absolute(Saves.folder); print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
