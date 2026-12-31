extends SceneTree
## Every screen on phones and tablets of all sizes. STOP=tyre, fix or none shows other stops in the pits. godot -s test/phones.gd -- <folder> [size names, or all] [screens]. online and online_end show a public race. Pictures have two pixels per point.
const SIZES := {se = [667, 375], big = [932, 430], se_up = [375, 667], big_up = [430, 932], pad = [1180, 820], pad_up = [820, 1180], site = [844, 340], desk = [1280, 720]}
const EDGES := {big = Vector4(59, 0, 59, 21), big_up = Vector4(0, 59, 0, 34)}      ## A notch
var main: Node
var out := ""
func _init() -> void: _go.call_deferred()
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.save_jpg("%s/%s.jpg" % [out, n], 0.9); RenderingServer.render_loop_enabled = false
func wait(secs: float) -> void: for i in int(secs * 60): await process_frame
func _go() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; RenderingServer.render_loop_enabled = false; root.set_meta("dpr", 2.0); main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	var names: Array = SIZES.keys() if a.size() < 2 or a[1] == "all" else Array(a[1].split(",")); var want: String = a[2] if a.size() > 2 else "home,race,garage,settings,help,wait,room,start,drive,note,buttons,pits,pause,result"; main.opt.quality = 0; main.opt.races = 9
	for n: String in names:
		var z: Array = SIZES[n]; DisplayServer.window_set_size(Vector2i(z[0] * 2, z[1] * 2)); root.size = Vector2i(z[0] * 2, z[1] * 2); main.controls.device = Controls.TOUCH if n != "desk" else Controls.KEYS; root.set_meta("edges", EDGES.get(n, Vector4.ZERO)); await wait(0.2); main._window(); main.picture.resize(); await wait(0.1)
		main.race.clear(); main.home()
		for p: String in want.split(","):
			match p:
				"home": main.home()
				"race": main._race_page()
				"friends": main._friends_page()
				"garage": main._garage_page()
				"settings": main._settings_page()
				"help": main._help_page()
				"fresh", "campaign", "locked":
					main.season.career = {stage = 0, best = 0 if p == "fresh" else 1, won = [] if p == "fresh" else [0], top = [] if p == "fresh" else [0], cups = 0, minds = {}, series = {}}; main.season.cup = {}; main.seasons.campaign()
					if p == "locked": main.seasons._cup_page(2)
				"sure": main.seasons._sure(1)
				"cup": main.seasons.cup()
				"won": main.season.career.top = [0, 1, 2]; main.season.career.won = [0, 1]; main.season.career.cups = 1; main.opt.livery = 12; main.opt.helmet = 1; main.opt.plate = 2; main._garage_page(); main.show_kart.colour(12, 0, 79); main.show_kart.trophies(1, 2)
				"grid", "one", "table", "end", "after":
					var it: Season = main.season; seed(5); it.start_stage(0); var s: Dictionary = it.career.series; s.field = ["Dizzy Lindqvist", "Marge Overtaker", "Slick Ricky", "Nonna Turbo", "Bruno Brakes", "Two-Stroke Tina", "Wide Load Walt"]
					s.said = {name = "Marge Overtaker", line = Season.PEOPLE["Marge Overtaker"].hi}; var o: Array = [["Marge Overtaker", "", "Slick Ricky"], ["Nonna Turbo", "", "Marge Overtaker"], ["", "Nonna Turbo", "Marge Overtaker"]]
					for i in {grid = 0, one = 1, table = 2, end = 3, after = 1}[p]: s.results.append({order = o[i] + (s.field + [""]).filter(func(q: String) -> bool: return q not in o[i]), fast = ""})
					if p == "end": s.prizes = [0, 1]
					if p == "table": s.minds = {"Marge Overtaker": {sore = 1.0, heat = 3.0, met = 2, ahead = 1}, "Slick Ricky": {sore = 0.7, heat = 2.0, met = 2, ahead = 1}}; s.said = {name = "Marge Overtaker", line = Season.PEOPLE["Marge Overtaker"].sore}
					if p == "after": await main.seasons._go(s); for i in main.race.racers.size(): var r: Racer = main.race.racers[i]; r.finished = true; r.time = 180.0 + absi(i - 3) * 1.7; r.best_lap = 58.2 + i; main.race._sort()
					if p == "after": main._result_page()
					else: main.seasons.table(s)
				"wait": main._wait_page("Opening a room…")
				"room":
					# ROOM=<how many people>, HOST=0 for a guest's page. The room is made up: the add-on does nothing outside a browser
					var many := int(OS.get_environment("ROOM")) if OS.has_environment("ROOM") else 5; var dl: Node = main.net.dl; dl.players = []
					for i in many: dl.players.append({id = "p%d" % i, name = ["Sam", "Alex", "Grandpa Joe", "Maximilian Longname", "Bo", "Kim"][i % 6] + ("" if i < 6 else str(i)), isMe = i == 0, isHost = i == (0 if OS.get_environment("HOST") != "0" else 1), away = i == 4, t = main.track.id if i != 3 else "", v = Net.VERSION, look = {number = 7 + i * 11, livery = i * 2 % 12 if i != 2 else 0, style = i}})
					dl.me = dl.players[0]; dl.is_host = dl.me.isHost; dl.code = "QK7TD"; dl.shared = {cfg = main.net.cfg}; main.net.on = true; main.net.open_to_all = false; main.state = "menu"; main._room_page(); await wait(3.0)
				"start": main.opt.cars = 7; main.opt.laps = 3; main.opt.kind = 0; main.opt.camera = 0; main.opt.sky = int(OS.get_environment("SKY")); seed(4); main._solo(); await wait(2.4)
				"drive":
					if main.state != "race": seed(4); main._solo()
					main.race._make_ai(main.race.me); while main.race.time < 15.0: await process_frame
					main.controls._touch = {0: ["wheel", Vector2(150, 300), Vector2(120, 300)], 1: ["gas", Vector2.ZERO, Vector2.ZERO]}; main.controls.gas = 1.0
				"note": var me: Racer = main.race.me; main.opt.camera = 1; me.sim.puncture[3] = 1.0; main.race.flag_me = 2; main.race.flag_for = 4.0; main.hud.tell("TRACK LIMITS", "Warning 2 of 3. Then five seconds.", 1, 4.0); main.hud.said = "Yellow flag, slow down, no overtaking"; main.hud.said_for = 4.0; await wait(0.4)
				"buttons": main.controls.touch_steer = Controls.BUTTONS; main.controls.auto_gas = true; main.hud.note_for = 0.0; main.hud.said_for = 0.0; main.race.flag_for = 0.0; main.opt.camera = 0; await wait(0.3); main.controls._view.queue_redraw()
				"gears": var me: Racer = main.race.me; main.opt.camera = 1; me.sim.gears = true; me.sim.gear = 4; main.controls.touch_steer = Controls.SLIDE; main.controls.auto_gas = false; main.controls.own_gears = true; main.controls._gears = true; me.ai = null; main.race.flag_for = 0.0; main.hud.note_for = 0.0; await wait(0.3)
				"pits": main.controls.touch_steer = Controls.SLIDE; main.controls.auto_gas = false; var me: Racer = main.race.me; main.opt.camera = 0; me.jobs = []; me.jobs.assign({"tyre": ["tyres", "repairs"], "long": ["tyres", "repairs", "fuel"], "fix": ["repairs"], "none": []}[OS.get_environment("STOP") if OS.has_environment("STOP") else "long"]); me.fresh = []; me.fresh.assign([2] if OS.get_environment("STOP") == "tyre" else [0, 1, 2, 3]); me.why = "burst" if me.fresh.size() == 1 else "stop"; me.broken = []; me.broken.assign(["steering", "bumper"]); me.service = 9.0; me.clock = 2.2; me.nuts = 2; me.box = -1; me.from_pose = main.race._box_pose(me); me.pit = Racer.SERVICE; await wait(0.05)
				"trial": main._trial_page()
				"online", "online_end":      # A public race with three people and five bots
					if p == "online": seed(4); main.opt.camera = 0; main._solo(); var them := {2: "Sam", 5: "Priya"}; for r: Racer in main.race.racers: r.id = "c%d" % r.slot if r != main.race.me and r.slot not in them else "player-%d" % r.slot; r.name = them.get(r.slot, r.name)
					if p == "online": main.race._make_ai(main.race.me); while main.race.time < 9.0: await process_frame
					else:
						for i in main.race.order.size(): var r: Racer = main.race.order[i]; r.finished = true; r.time = 180.0 + i * 1.7; r.best_lap = 58.2
						main._result_page()
				"pause": main.race.me.pit = Racer.TRACK; main.state = "race"; main.controls.driving = true; main._pressed("pause")
				"result":
					main.race.clear(); main._solo(); for r: Racer in main.race.racers: r.finished = true; r.time = 180.0 + r.place * 1.7; r.best_lap = 58.2
					main.race.me.penalty = 5; for i in main.race.order.size(): main.race.order[i].time = 180.0 + i * 1.7
					main._result_page()
			await wait(0.3); await shot("%s-%s" % [n, p])
	quit()
