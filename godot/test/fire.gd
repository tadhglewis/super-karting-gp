extends SceneTree
## xvfb godot --fixed-fps 60 -s test/fire.gd -- <folder>: backfires of three strengths, from behind, from the side and close by.
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; var dir := OS.get_cmdline_user_args()[0]; var t := Track.new(); var w := World.new(); root.add_child(w); await w.build(t, false, func() -> void: await process_frame)
	var fx := preload("res://game/effects.gd").new(); root.add_child(fx); fx.setup(t); var bf := Backfire.new(); root.add_child(bf); bf.setup(fx); var c := Camera3D.new(); root.add_child(c); c.near = 0.06; c.far = 900.0; c.current = true; c.fov = 62.0
	var r := Racer.new(); r.sim = KartSim.new(); r.sim.track = t; r.sim.reset(t.place(300, 0), t.heading(300)); r.view = KartView.new(); root.add_child(r.view); r.livery = 1; r.view.setup(1, 1, 20); r.view.update(r.sim, 0.016); var b := r.sim.basis; seed(4)
	for hard: float in [0.3, 0.6, 1.0]:
		bf.bang(r, hard)
		for k in 10:
			bf.update(1.0 / 60, [r] as Array[Racer], c.global_position); fx._draw_puffs(1.0 / 60)
			if k in [1, 5]:
				for z in 3:
					c.global_position = r.sim.pos + b * [Vector3(0, 1.0, 2.95), Vector3(-1.9, 0.6, 1.5), Vector3(-0.7, 0.35, 1.5)][z]; c.look_at(r.sim.pos + b * [Vector3(0, 0.4, -2), Vector3(0, 0.1, 0.3), Vector3(-0.2, 0.05, 0.6)][z]); RenderingServer.render_loop_enabled = true
					for y in 3: await process_frame
					await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/b%d_%d_%d.png" % [dir, int(hard * 10), k, z]); RenderingServer.render_loop_enabled = false
		for k in 200: fx._draw_puffs(1.0 / 60)
	quit()
