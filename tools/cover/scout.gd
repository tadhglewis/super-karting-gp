extends SceneTree
## Prints what the kart does during a race, ten times a second. plan.json with opt, seed
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])); RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60
	var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.opt.races = 9
	for k: String in p.opt: main.opt[k] = type_convert(p.opt[k], typeof(main.opt[k]))
	seed(int(p.seed)); await main._solo(); var R: Race = main.race; var r: Racer = R.me; R._make_ai(r)
	if p.has("skill"): r.ai.skill = p.skill
	print("BEGIN ", r.livery, " ", r.style, " ", r.number)
	while R.phase != Race.GREEN: await process_frame
	var n := 0
	while R.time < p.get("until", 45.0):
		await process_frame; n += 1
		if n % 6: continue
		var near := []; for z in R.racers: if z != r: var d: Vector3 = r.sim.basis.inverse() * (z.sim.pos - r.sim.pos); if absf(d.z) < 14: near.append("%.1f/%.1f/%.1f" % [-d.z, d.x, z.sim.brake])
		print("D %.2f s%.0f lat%.1f v%.0f a%.3f g%.1f rain%.1f p%d %s" % [R.time, r.s, r.lat, r.sim.speed() * 3.6, r.view.steered, r.sim.g_force.x, R.weather.rain if R.weather else 0.0, r.place, " ".join(near)])
	quit()
