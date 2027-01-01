extends SceneTree
## Pictures of tyre marks, smoke and worn tyres: ~/shot.sh --fixed-fps 60 -s test/tyres.gd -- <folder> <slide|lock|wear|lap|burst> [which wheel burst, 0 to 3] [wet]
class Hand extends AiDriver:
	var n := 0
	var kind := "slide"
	func _init(k: KartSim, what: String) -> void: super(k, 1.0); kind = what
	func drive(_delta: float) -> void:
		n += 1
		if kind == "slide": sim.calm = 0.0; sim.steer = 0.9 if n < 26 else -0.5; sim.throttle = 1.0; sim.brake = 0.8 if n < 16 else 0.0
		else: sim.calm = 0.4; sim.steer = 0.0; sim.throttle = 0.0; sim.brake = 1.0
var main: Node
var out := ""
func _init() -> void: _go.call_deferred()
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60
func wait(secs: float) -> void: for i in int(secs * 60): await process_frame
func _go() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; RenderingServer.render_loop_enabled = false; main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.light = false; main.world.sun.shadow_enabled = true; main.hud.modulate.a = 0.0; await wait(0.3)
	if a[1] == "wear":
		var cam := Camera3D.new(); main.picture.view.add_child(cam); cam.near = 0.03; var t: Track = main.track
		main.show_kart.visible = false; main.menu.visible = false; var base := t.place(300, 0); var f := t.heading(300); var b := Basis(Vector3.UP, f) if f is float else Basis()
		var src: Node3D = load("res://models/kart_fast.scn").instantiate(); var rear: MeshInstance3D = src.get_node("wheel_rear"); var i := 0
		for w: float in [0.0, 0.35, 0.7, 1.0]:
			var m := rear.duplicate(); m.owner = null; var mat := KartView.rubber(false); m.material_override = mat; root.add_child(m); mat.set_shader_parameter("worn", w); mat.set_shader_parameter("hot", 0.5); mat.set_shader_parameter("blister", smoothstep(0.55, 0.9, w) * 0.75); mat.set_shader_parameter("dirt", 0.0)
			m.global_position = base + b * Vector3((i - 1.5) * 0.40, 0.142, 0); m.global_basis = b * Basis(Vector3.UP, 0.75); i += 1
		cam.current = true; cam.fov = 27; cam.global_position = base + b * Vector3(0, 0.42, 1.9); cam.look_at(base + Vector3(0, 0.12, 0)); await shot("wear"); quit(); return
	main.opt.cars = 7 if a[1] != "burst" else 1; main.opt.laps = 3; main.opt.camera = 1; main.opt.sky = 2 if a.size() > 3 and a[3] == "wet" else 0; main._solo(); await wait(1.0); var me: Racer = main.race.me; main.race._make_ai(me); me.ai.hold = true; me.ai.hold_lat = 1.3 if me.slot % 2 == 0 else -1.3; me.ai.hold_speed = 12.5
	while main.race.phase != Race.GREEN: await process_frame
	if a[1] == "burst":     # a[2] is the wheel
		await wait(9.0); var k := me.sim; var w := int(a[2]) if a.size() > 2 else 1; var eye := func(d: float) -> void: var c: Camera3D = main.cam; var o := k.basis.x * (1.0 if w % 2 == 1 else -1.0); c.global_position = k.pos + o * d - k.basis.z * d * (0.9 if w < 2 else -0.9) + Vector3(0, 0.35, 0); c.look_at(k.pos - k.basis.z * (0.5 if w < 2 else -0.5) + o * 0.5); c.fov = 38
		k.strain[w] = 0.9; for i in 10: await process_frame
		main.set_process(false); main.set_physics_process(false); eye.call(1.0); await shot("torn"); main.set_process(true); main.set_physics_process(true)
		print(main.hud.modulate.a); main.hud.modulate.a = 1.0; await shot("burst0"); main.hud.modulate.a = 0.0; k.cut[w] = true; k.strain[w] = 1.0; for i in 7: await process_frame
		main.set_process(false); main.set_physics_process(false); eye.call(2.4); await shot("burst1"); main.set_process(true); main.set_physics_process(true); await wait(2.5); await shot("burst2"); main.set_process(false); main.set_physics_process(false); eye.call(1.0); await shot("burst3"); quit(); return
	if a[1] == "lap":
		await wait(float(a[2]) if a.size() > 2 else 60.0); await shot("lap1"); main.opt.camera = 0; await wait(3); await shot("lap2"); print("marks ", main.effects._mk, " temp ", me.sim.temp, " wear ", me.sim.wear, " fps cost ", Performance.get_monitor(Performance.TIME_PROCESS)); quit(); return
	await wait(7.0); me.ai = Hand.new(me.sim, a[1]); var s := me.sim; var p0 := s.pos; var w0 := s.vel.normalized()
	await wait(0.75); await shot(a[1] + "1"); await wait(0.5)
	var cam: Camera3D = main.cam; main.set_process(false); print("marks ", main.effects._mk, " slip ", s.slip, " v ", s.speed()); var way := s.vel.normalized() if s.speed() > 1.0 else -s.basis.z; cam.global_position = s.pos + way * 2.0 + way.cross(Vector3.UP) * 3.4 + Vector3(0, 1.1, 0); cam.look_at(s.pos - way * 1.5 + Vector3(0, 0.1, 0)); cam.fov = 55; await shot(a[1] + "2"); me.ai = AiDriver.new(s, 0.9); main.set_process(true); await wait(3.0); main.set_process(false); cam.global_position = p0 - w0 * 1.0 + w0.cross(Vector3.UP) * 1.5 + Vector3(0, 1.7, 0); cam.look_at(p0 + w0 * 7.0); cam.fov = 60; await shot(a[1] + "3"); quit()
