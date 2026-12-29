extends SceneTree
## One piece of the moving cover. godot --fixed-fps 60 -s test/cover.gd -- plan.json
## plan: {out, size, level, seed, opt, skill, samples, shutter, ffmpeg, clip: {kind: open|seat|out, t, secs, every, from, to, ...}}
## Every picture is drawn `samples` times while the shutter is open, and ffmpeg makes one of them, in linear light.
class Early extends Node:
	var f: Callable
	func _process(d: float) -> void: f.call(d)
## Draws by itself, because the engine draws nothing while another window covers this one, and the pictures would never come
class Painter extends Node:
	var on := false
	func _process(_d: float) -> void: if on: RenderingServer.force_draw(true, Engine.time_scale / 60.0)
## Drives as the computer does, until it is time to slide: [seconds, steering, brake], the last one that has begun counts
class Stunt extends AiDriver:
	var says := []
	var t := -1.0
	func drive(delta: float) -> void:
		super.drive(delta)
		if t < 0.0: return
		for x: Array in says: if t >= x[0]: sim.throttle = 0.0; sim.steer = x[1]; sim.brake = x[2]
		t += delta
var main: Node
var p: Dictionary
var was := {}
var now := {}
var cam_was: Transform3D
var cam_now: Transform3D
const TILT := -0.10
const FOV := 86.0
func _init() -> void: _go.call_deferred()
func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func ease5(u: float) -> float: u = clampf(u, 0.0, 1.0); return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
func _go() -> void:
	var said: Variant = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])); if said == null: print("ERROR no plan"); quit(1); return
	p = said; RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60
	root.unfocusable = true; root.borderless = true; root.size = Vector2i(p.size[0], p.size[1]); main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	main.picture.use(int(p.level), false); main.opt.races = 9
	for k: String in p.opt: main.opt[k] = type_convert(p.opt[k], typeof(main.opt[k]))
	seed(int(p.seed)); await main._solo(); main.world.sun.shadow_enabled = true; var R: Race = main.race; var me: Racer = R.me; R._make_ai(me); var q: Dictionary = p.clip; main.hud.modulate.a = 0.0
	if p.has("skill"): me.ai.skill = p.skill
	if q.has("slide"):
		var stunt := Stunt.new(me.sim, me.ai.skill); stunt.nerve = me.ai.nerve; stunt.offset = me.ai.offset; stunt.want_offset = me.ai.want_offset; stunt.says = q.slide; me.ai = stunt
	while R.phase != Race.GREEN or R.time < q.t: await process_frame
	var r: Racer = me if str(q.get("who", "me")) == "me" else R.order[int(q.who)]; var c: Camera3D = main.cam; var state := {t = 0.0, way = Vector3.ZERO, steer = r.view.steered, v = r.view._steer_v, off = 0.0}
	if q.has("steer"): state.off = q.steer - r.view.steered
	if r != me: r.view.with_screen(); R.me = r; me = r
	main.opt.camera = 1 if q.kind == "open" else 0; main._place = r.place; if q.kind == "out": r.view.bare_head = true
	var first := Early.new(); first.process_priority = -1000; root.add_child(first); first.f = func(_d: float) -> void: r.view.steered = state.steer; r.view._steer_v = state.v
	var last := Early.new(); last.process_priority = 1000; root.add_child(last)
	var paint := Painter.new(); paint.process_priority = 2000; root.add_child(paint)
	if q.has("slide"):
		me.ai.t = 0.0
		for z: Racer in R.racers.duplicate(): if z != me and (me.sim.basis.inverse() * (z.sim.pos - me.sim.pos)).z > 0.5: R.retire(z)      # Whoever is behind would drive through the camera
	var hold: float = q.get("hold", 0.0); var swing: float = q.get("swing", 2.3); var dive: float = q.get("dive", 1.4); var move: float = q.get("move", 3.0)
	last.f = func(d: float) -> void:
		var t: float = state.t; state.t += d; state.steer = r.view.steered; state.v = r.view._steer_v; c.h_offset = 0; c.v_offset = 0; var kart := r.view.global_transform
		if q.kind == "out": t = hold + move * (1.0 - clampf((t - 0.05) / float(q.out), 0.0, 1.0))      # The way in, backwards
		if q.has("pops") and state.t - d >= q.pops[0][0]: r.sim.strain[int(q.pops[0][1])] = 1.5; q.pops.remove_at(0); if q.pops.is_empty(): q.erase("pops")      # The tyres go one after the other: [[seconds, which], ...]
		if q.has("mine") and state.t - d >= q.mine[0][0]: main.backfire.bang(r, q.mine[0][1]); q.mine.remove_at(0); if q.mine.is_empty(): q.erase("mine")      # Our own backfires
		if q.has("burst") and state.t - d >= q.burst and not state.has("gone"): state.gone = true; r.sim.strain[int(q.get("tyre", 0))] = 1.5
		if q.has("bang") and state.t - d >= q.bang[0][0]:      # The nearest kart ahead backfires, as they do when they brake: [[seconds, how hard], ...]
			var near: Racer = null; for z: Racer in R.racers: var at: Vector3 = r.sim.basis.inverse() * (z.sim.pos - r.sim.pos); if z != r and at.z < -1.5 and (near == null or z.sim.pos.distance_to(r.sim.pos) < near.sim.pos.distance_to(r.sim.pos)): near = z
			if near: main.backfire.bang(near, q.bang[0][1])
			q.bang.remove_at(0); if q.bang.is_empty(): q.erase("bang")
		var into := 1.0 if q.kind == "seat" else ease5((t - hold - dive) / (move - dive))
		# The driver sits still, and the hands go on from where they were in the piece before
		if into > 0.0: r.view.steered = state.steer + state.off * (1.0 - smoothstep(0.0, 0.35, state.t - d)); r.view.lean *= 1.0 - into; r.view.look *= 1.0 - into; var at0 := r.view.transform; r.view.update(r.sim, 0.0, 1.0); r.view.transform = at0
		var seat := Transform3D(kart.basis.orthonormalized() * Basis(Vector3.RIGHT, TILT), r.view.eye())
		if into >= 1.0: c.global_transform = seat; c.fov = FOV; r.view.bare_head = true
		else:
			var k := ease5((t - hold) / swing); var fwd := Vector3(-r.sim.basis.z.x, 0, -r.sim.basis.z.z).normalized(); if q.has("slide") and r.sim.speed() > 4.0: fwd = fwd.slerp(Vector3(r.sim.vel.x, 0, r.sim.vel.z).normalized(), smoothstep(0.0, 0.3, state.t - float(q.slide[0][0])))      # The kart turns under the camera while it slides
			state.way = fwd if state.way == Vector3.ZERO else state.way.lerp(fwd, 1.0 - exp(-d * 10.0)).normalized(); var f := Basis.looking_at(state.way)
			var e := v3(q.eye); var turn := atan2(e.x, e.z) + (TAU if q.has("left") else 0.0); var way := lerpf(turn, PI, k); var out: float = lerpf(Vector2(e.x, e.z).length(), 2.3, k); var up: float = lerpf(e.y, 1.3, k) + sin(k * PI) * 0.3; var at := kart.origin
			c.global_position = at + f * Vector3(sin(way) * out, up, -cos(way) * out); c.global_position.y = maxf(c.global_position.y, main.track.land(c.global_position.x, c.global_position.z) + 0.15)
			var behind := at + f * Vector3(0, 1.3, 2.3); var ahead := f * Vector3(0, -0.13, -1).normalized(); c.look_at((at + f * (v3(q.at) * Vector3(1, 1, -1))).lerp(behind + ahead * 5.0, k)); c.global_basis = c.global_basis.orthonormalized().slerp(Basis.looking_at(ahead), smoothstep(0.7, 1.0, k)); c.fov = lerpf(q.fov, 58.0, k)
			c.global_position = c.global_position.lerp(seat.origin, into) + Vector3.UP * sin(into * PI) * 0.03; c.global_basis = c.global_basis.orthonormalized().slerp(seat.basis, into); c.fov = lerpf(c.fov, FOV, into); r.view.bare_head = c.global_position.distance_to(seat.origin) < (0.27 if q.kind == "out" else 0.36)      # Gone before the camera is inside it, and back once it is outside
		if q.kind != "seat": var helmet: MeshInstance3D = r.view.kart.get_node("helmet"); helmet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if r.view.bare_head else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		cam_was = cam_now; cam_now = c.global_transform; was = now; now = {}
		for z: Racer in R.racers: now[z] = z.view.global_transform
	for i in 2: await process_frame
	var every := int(q.get("every", 1)); var n := 0; var many := int(p.get("samples", 1)); var open: float = float(p.get("shutter", 0.011)) * 60.0; var a := int(q.get("from", 0)); var b := int(q.get("to", 99999)); var pipe: FileAccess; var id := 0
	if many > 1:
		var name := "%s_%04d.mkv" % [p.out, a]; var g := "lutrgb=r='pow(val/maxval,%s)*maxval':g='pow(val/maxval,%s)*maxval':b='pow(val/maxval,%s)*maxval'"
		var made := OS.execute_with_pipe(p.ffmpeg, ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % [p.size[0], p.size[1]], "-r", "60", "-i", "-", "-vf", "format=gbrp16le,%s,tmix=frames=%d,select='eq(mod(n,%d),%d)',%s,format=gbrp,setpts=N/60/TB" % [g % ["2.2", "2.2", "2.2"], many, many, many - 1, g % ["0.4545", "0.4545", "0.4545"]], "-r", "60", "-c:v", "libx264rgb", "-qp", "0", "-preset", "ultrafast", name]); pipe = made.stdio; id = made.pid
	main.set_process(false); main.set_physics_process(false); first.set_process(false); last.set_process(false)      # The screen on the wheel needs a few pictures before it shows anything
	for i in 3: paint.on = true; await RenderingServer.frame_post_draw
	paint.on = false; main.set_process(true); main.set_physics_process(true); first.set_process(true); last.set_process(true)
	var clear: Array = p.get("blur", [1e9, 1e9])      # seconds until which the shutter is as open as on the cover, and when it has closed
	print("begin ", R.time, " steer ", r.view.steered, " place ", r.place, " kart ", r.livery, " ", r.style, " ", r.number); var began := Time.get_ticks_msec(); var drawn := 0
	var from_time: float = R.time
	for i in int(round(q.secs * 60)):
		await process_frame
		if i % every == 0:
			if n >= a and n < b:
				main.set_process(false); main.set_physics_process(false); first.set_process(false); last.set_process(false); drawn += 1
				var shut := 1.0 - smoothstep(float(clear[0]), float(clear[1]), i / 60.0); var real := maxi(1, ceili(many * minf(shut * 1.3, 1.0))) if many > 1 else 1; var im: Image; var seen := -1
				for j in many:
					if j * real / many == seen: pipe.store_buffer(im.get_data()); continue      # Sharp pictures are drawn once
					seen = j * real / many
					var dt := ((seen + 0.5) / real - 0.5) * open * shut if real > 1 else 0.0
					if real > 1:
						# While the camera holds, nothing turns under the open shutter, so that the kart stays as sharp as on the cover picture
						var turns := smoothstep(hold, hold + 0.8, i / 60.0) if q.kind == "open" else 1.0; var along: Vector3 = now[r].origin - was[r].origin
						for z: Racer in R.racers: if was.has(z): z.view.global_transform = _between(was[z], now[z], 1.0 + dt, turns)
						c.global_transform = _between(cam_was, cam_now, 1.0 + dt, turns); c.global_position = (cam_now.origin + along * dt).lerp(c.global_position, turns)
					paint.on = true; await RenderingServer.frame_post_draw; im = root.get_texture().get_image(); paint.on = false
					if pipe: if im.get_format() != Image.FORMAT_RGB8: im.convert(Image.FORMAT_RGB8)
					if pipe: pipe.store_buffer(im.get_data())
					else: im.save_jpg("%s_%04d.jpg" % [p.out, n], 0.92)
				for z: Racer in R.racers: z.view.global_transform = now[z]
				c.global_transform = cam_now; main.set_process(true); first.set_process(true); last.set_process(true); await process_frame; main.set_physics_process(true)      # Only now, so that the race goes on by one step to the next one, not two
			n += 1
	print("speed ", snappedf((R.time - from_time) / q.secs, 0.001), "x: the race went on ", snappedf(R.time - from_time, 0.001), " s in ", q.secs, " s")
	print("end steer ", r.view.steered, " drawn ", drawn, " in ", (Time.get_ticks_msec() - began) / 1000, " s")
	if pipe:
		pipe.close()
		while OS.is_process_running(id): OS.delay_msec(50)
	quit()
func _between(a: Transform3D, b: Transform3D, t: float, turns := 1.0) -> Transform3D:
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), 1.0 + (t - 1.0) * turns)), a.origin + (b.origin - a.origin) * t)
