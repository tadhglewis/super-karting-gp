extends SceneTree
## xvfb godot --fixed-fps 60 -s test/hit.gd -- <folder>: two karts touch at three strengths, some hundredths of a second after it.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var dir := OS.get_cmdline_user_args()[0]; var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var fx := preload("res://game/effects.gd").new(); root.add_child(fx); fx.setup(t); var c := Camera3D.new(); root.add_child(c); c.near = 0.06; c.far = 900.0; c.current = true; c.fov = 70.0; var rs: Array[Racer] = []
	for i in 2:
		var r := Racer.new(); r.sim = KartSim.new(); r.sim.track = t; r.sim.reset(t.place(300 + i * 1.95, 0.35 * i), t.heading(300)); r.view = KartView.new(); root.add_child(r.view); r.livery = 1 + i * 4; r.view.setup(r.livery, i, 20 + i); r.view.update(r.sim, 0.016); rs.append(r)
	var fwd := rs[0].sim.forward(); var at := rs[0].sim.pos + fwd * 0.95; at.y = t.land(at.x, at.z) + 0.12; seed(4)
	for hard: float in [3.0, 5.5, 9.0]:
		for r in rs: r.sim.vel = fwd * 14.0
		fx.sparks(at, hard, fwd * 5.0); if hard > 5.0: fx.shards(at, hard, rs)
		for r in rs: r.sim.vel = Vector3.ZERO
		for k in 12:
			fx._draw_puffs(1.0 / 60)
			if k in [3, 9]:
				c.global_position = rs[0].sim.pos + rs[0].sim.basis * Vector3(1.7, 0.75, 0.9); c.look_at(at + Vector3(0, 0.1, 0)); RenderingServer.render_loop_enabled = true
				for z in 3: await process_frame
				await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/h%d_%d.png" % [dir, int(hard), k]); RenderingServer.render_loop_enabled = false
		for k in 200: fx._draw_puffs(1.0 / 60)
	quit()
