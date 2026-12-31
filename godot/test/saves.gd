extends SceneTree
## godot --headless --fixed-fps 60 -s test/saves.gd: starts the game with the files of a player from before there were saves on accounts, and looks at what comes along, what goes in the save and what stays on the device. Says FAIL when something is wrong.
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func wait(n: int) -> void: for i in n: await process_frame
func put(file: String, it: Dictionary) -> void: FileAccess.open(Saves.folder + file, FileAccess.WRITE).store_string(JSON.stringify(it))
func start() -> Node:
	var m: Node = load("res://game/main.tscn").instantiate(); root.add_child(m); while m.state == "loading": await process_frame
	return m
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; Saves.folder = "user://test_saves/"; DirAccess.make_dir_absolute(Saves.folder); for f in DirAccess.get_files_at(Saves.folder): DirAccess.remove_absolute(Saves.folder + f)
	check(Saves.before() == null and Saves.device().is_empty(), "a new player has nothing from before")
	var a := Season.new(); a.start_stage(0); a.career.top = [0]; a.career.best = 1; a.career.series.results = [{order = [""] + a.career.series.field, fast = ""}]
	var t := Track.new(); var l := Ghost.Lap.new(); l.track = t.id; l.long = roundi(t.length); l.time = snappedf(t.length / 20.0, 0.25); l.number = 42
	for i in int(l.time / Ghost.STEP) + 1: var p := t.place(minf(i * Ghost.STEP * 20.0, t.length - 0.1), 0.0); l.x.append(roundi(p.x / Ghost.UNIT)); l.z.append(roundi(p.z / Ghost.UNIT)); l.yaw.append(0)
	var old := {track = t.id, name = "Ada", number = 42, livery = 5, style = 3, plate = 1, races = 12, wins = 4, slide = 2.5, volume = 3, quality = 1, sense = 9, laps = 8, level = 3, version = 2}
	put("kart.json", old); put("season.json", a.kept()); put("ghosts.json", {t.id: Ghost.text(l)}); var was := FileAccess.get_file_as_string(Saves.folder + "kart.json")
	var main := await start(); var o: Dictionary = main.opt
	check(o.number == 42 and o.livery == 5 and o.style == 3 and o.plate == 1 and o.name == "Ada", "my number, paint and name came along"); check(o.races == 12 and o.wins == 4 and o.slide == 2.5, "and what I have done")
	check(o.volume == 3 and o.quality == 1 and o.sense == 9 and o.laps == 8 and o.level == 3, "the settings are as they were"); check(main.season.career.best == 1 and Season.round_of(main.season.career.series) == 1, "the campaign goes on"); check(main.ghost.best() != null and main.ghost.best().time == l.time, "so does my best lap")
	o.volume = 7; main.save(); await wait(2); check(not root.has_meta("save") and Saves.device().volume == 7, "a setting stays on the device, and makes no new save")
	o.livery = 8; main.save(); main.season.repair(main.season.career.series); await wait(2); var it: Array = JSON.parse_string(JSON.stringify(root.get_meta("save", [{}, ""])))
	check(it[0].get("kart", {}).get("livery") == 8 and it[1] == "Club, race 2 of 3", "new paint goes in the save, which says: " + it[1]); check(it[0].size() == 3 and it[0].has_all(["kart", "season", "laps"]) and it[0].kart.keys().all(func(k: String) -> bool: return k in Saves.MINE), "with nothing of this device in it")
	check(it[0].laps.has(t.id) and it[0].season.career.best == 1, "and all the rest with it"); check(not Saves.read(Saves.DEVICE).has("livery"), "the device's file has none of the save"); check(FileAccess.get_file_as_string(Saves.folder + "kart.json") == was, "the old file is as it was")
	for f in DirAccess.get_files_at(Saves.folder): DirAccess.remove_absolute(Saves.folder + f)
	DirAccess.remove_absolute(Saves.folder); print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
