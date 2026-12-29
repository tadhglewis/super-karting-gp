extends SceneTree
## godot -s test/gearlook.gd -- <folder>: pictures of the kart with gears, from the seat, from behind and up close, and of its rows in the garage.
var main: Node
var out := ""
func _init() -> void: _go.call_deferred()
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.92); RenderingServer.render_loop_enabled = false
func _go() -> void:
	out = OS.get_cmdline_user_args()[0]; RenderingServer.render_loop_enabled = false; main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.opt.gears = 1; main.opt.races = 9; main.opt.level = 1; main._apply(); main._garage_page(); await shot("garage")
	main.opt.cars = 7; main.opt.kind = 0; main.opt.camera = 1; seed(3); main._solo(); var race: Race = main.race; race._make_ai(race.me)
	while race.time < 24.0: await physics_frame
	await shot("behind"); main.opt.camera = 0; race.me.view.bare_head = true; for i in 40: await physics_frame
	await shot("inside"); main.opt.camera = 1; race.me.view.bare_head = false; main.set_process(false); main.hud.visible = false; main.set_physics_process(false); var c: Camera3D = main.cam
	for q: Array in [["left", Vector3(0.9, 1.25, 0.75), Vector3(0.12, 0.35, 0.0)], ["right", Vector3(1.5, 0.75, -0.7), Vector3(0.1, 0.3, 0.05)]]: c.h_offset = 0.0; c.v_offset = 0.0; c.fov = 38.0; c.global_position = race.me.view.global_transform * (q[1] - Vector3(0, 0.235, 0)); c.look_at(race.me.view.global_transform * (q[2] - Vector3(0, 0.235, 0))); await shot(q[0])
	quit()
