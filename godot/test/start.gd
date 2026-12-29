extends SceneTree
## godot --headless --fixed-fps 60 --audio-driver Dummy -s test/start.gd -- <level>: everybody off the line, me with the gas down before the lights go out. Metres done by each after some seconds.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var o := OS.get_cmdline_user_args(); var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	seed(3); main.opt.races = 9; main.opt.cars = 7; main.opt.laps = 3; main.opt.kind = 0; main.opt.level = int(o[0]); main._solo(); var race: Race = main.race; var me: Racer = race.me; var c: Controls = main.controls; c.help = 1; c.device = 0
	var e := InputEventKey.new(); e.physical_keycode = KEY_UP; e.keycode = KEY_UP; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events(); var from := {}
	race.hit.connect(func(_p: Vector3, h: float, k: int, mine: bool) -> void: if mine: print("%.2f HIT %.1f kind %d" % [race.time, h, k]))
	for f in 60 * 14:
		await physics_frame
		if race.phase != Race.GREEN: for r in race.racers: from[r] = r.done
		elif int(race.time * 60.0 + 0.5) % 30 == 0 and race.time < 6.1:
			var t := "%.1f " % race.time; for r in race.racers: t += " %s%d %4.1fm %4.1f thr%.1f sl%.1f |" % ["ME" if r == me else "", r.slot, r.done - from[r], r.sim.speed(), r.sim.throttle, maxf(r.sim.slip[2], r.sim.slip[3])]
			print(t)
	quit()
