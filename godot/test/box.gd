extends SceneTree
## xvfb godot --fixed-fps 60 -s test/box.gd -- <folder>: the pit lane from the seat and from beside it.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var dir := OS.get_cmdline_user_args()[0]; var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.world.sun.shadow_enabled = true; main.opt.cars = 7; main._solo(); for i in 30: await process_frame
	var P: PitLane = main.race.pits; main.set_process(false); main.set_physics_process(false); main.hud.hide(); var c := Camera3D.new(); c.fov = 70; c.near = 0.05; c.far = 900.0; main.picture.view.add_child(c); c.make_current(); var k := 0
	for i in 3: var q: Racer = main.race.racers[i * 2 + 1]; q.pit = Racer.SERVICE; q.service = 6.0; q.clock = [2.0, 5.8, 3.0][i]; q.jobs = ["tyres"] as Array[String]; var b := P.boxes[q.slot]; q.sim.reset(b.origin, 0.0); q.sim.basis = b.basis; q.sim.pos.y += 0.3; q.view.update(q.sim, 0.1, 0.0)
	var b1 := P.boxes[main.race.racers[1].slot]; var shots: Array = [[b1 * Vector3(0, 0.95, 0.3), b1 * Vector3(0.4, 0.7, -4)], [b1 * Vector3(1.1, 1.25, -0.4), b1 * Vector3(1.55, 1.2, -2.0)], [b1 * Vector3(3.0, 0.8, 1.6), b1 * Vector3(0.3, 0.4, -0.6)], [b1 * Vector3(2.6, 1.4, -4.4), b1 * Vector3(0.9, 0.9, -1.0)]]
	for f: float in [P.leaves + 8.0, P.box_at[0] - 14.0, P.box_at[3] + 0.0, P.box_at[-1] - 2.0]: var i := int(f); shots.append([P.path[i] + Vector3(0, 0.95, 0), P.path[i] + P.heads[i] * 6.0 + Vector3(0, 0.75, 0)])
	for f: float in [P.box_at[0] - P.box_at[0] + 4.0, P.out.size() * 0.35, P.out_joins - 22.0]: var i := int(f); shots.append([P.out[i] + Vector3(0, 0.95, 0), P.out[i] + P.out_heads[i] * 6.0 + Vector3(0, 0.75, 0)])
	for s: Array in shots:
		c.look_at_from_position(s[0], s[1]); for i in 20: main.boxes.update(1.0 / 60, c.global_position)
		RenderingServer.render_loop_enabled = true; for i in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/p%02d.png" % [dir, k]); RenderingServer.render_loop_enabled = false; k += 1
	quit()
