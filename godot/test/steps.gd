extends SceneTree
## godot --headless --fixed-fps 60 -s test/steps.gd -- <other karts>: how long the steps of a race take, the usual one and the slow ones, and which part is slow. PHONE=1: as on a phone. GEARS=1: with gears
var main: Node
func _init() -> void: _go.call_deferred()
func _go() -> void:
	main = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	main.opt.races = 9; main.opt.cars = int(OS.get_cmdline_user_args()[0]); main.opt.laps = 5; main.opt.kind = 0; main.opt.quali = 0; main.opt.level = 2; main.opt.gears = int(OS.get_environment("GEARS")); main.opt.camera = 1; seed(5); main._solo(); var race: Race = main.race
	while race.racers.is_empty() or race.me == null or main.state != "race": await process_frame
	race._make_ai(race.me); main.set_physics_process(false); main.set_process(false); var t := []; var tape: Array = []; var note := []
	while race.time < 45.0:
		await physics_frame; var a := Time.get_ticks_usec(); main._physics_process(1.0 / 60.0); var b := Time.get_ticks_usec(); var full := race.racers.filter(func(r: Racer) -> bool: return not r.short).size()
		if race.phase == Race.GREEN: t.append([b - a, snappedf(race.time, 0.01), race._frame % 60, full, main.replay.tape.count])
	var u := t.duplicate(); u.sort(); u.reverse(); var sum := 0; for q: Array in u: sum += q[0]
	print("%d karts: %.2f ms a step, half are under %.2f, one in ten over %.2f, one in a hundred over %.2f, worst %.2f" % [race.racers.size(), sum / 1000.0 / u.size(), u[u.size() / 2][0] / 1000.0, u[u.size() / 10][0] / 1000.0, u[u.size() / 100][0] / 1000.0, u[0][0] / 1000.0])
	print("whole karts on average: ", t.reduce(func(x: int, q: Array) -> int: return x + q[3], 0) / float(t.size()), "; slow ones [us, race time, frame of 60, whole karts]: ", u.slice(0, 12).map(func(q: Array) -> Array: return q.slice(0, 4)))
	var by := {}; for q: Array in t: var k: int = q[2] % 15; by[k] = by.get(k, []) + [q[0]]
	print("by frame of 15: ", range(15).map(func(k: int) -> int: return by[k].reduce(func(x: int, y: int) -> int: return x + y, 0) / by[k].size())); quit()
