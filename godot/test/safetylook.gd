extends SceneTree
## Pictures of the safety kart by itself, standing on the track with its lamps on: godot -s test/safetylook.gd -- <folder>
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]; var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	var o: Dictionary = main.opt; o.races = 9; o.cars = 3; o.quali = 0; o.kind = 0; o.laps = 5; o.sky = 0; o.safety = true; o.track = "mooresville"; main._learn = 9; seed(4); await main._solo(); var race: Race = main.race; main.hud.visible = false
	for r in race.racers: r.view.visible = false
	race.phase = Race.GREEN; race.time = 40.1; race.safety_at = 30.0; race.safety_from = 40.0; race.guide.step(0.016); main.state = "photo"; main.set_process(false); main.set_physics_process(false)
	var c: Racer = race.guide.car; for i in 90: c.sim.advance(1.0 / 60.0, 2)
	c.set_meta("was", Transform3D(c.sim.basis, c.sim.pos)); var k := 0
	for q: Array in [[Vector3(1.6, 1.1, 3.0), 40.0], [Vector3(-2.4, 0.8, -2.2), 40.0], [Vector3(0, 1.0, 7.0), 30.0], [Vector3(0.3, 0.9, 24.0), 40.0]]:
		race.time = 40.15 + k * 0.29; main.cam.fov = q[1]; main.cam.position = c.sim.pos + c.sim.basis * (q[0] as Vector3); main.cam.look_at(c.sim.pos + Vector3(0, 0.55, 0)); race.guide.show(0.016, 1.0, main.cam.position)
		for i in 12: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/l%d.jpg" % [out, k], 0.92); k += 1
	quit()
