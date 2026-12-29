extends SceneTree
## godot --headless -s test/steps.gd -- [help]: what the kart does with one key: how fast it answers, how far it turns, whether anything trembles.
var c: Controls
func key(k: Key, on: bool) -> void:
	if Input.is_physical_key_pressed(k) == on: return
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
class Flat extends Track:
	func locate(p: Vector3, _i: int) -> Vector2: return Vector2(-p.z, 0)
	func nearest(_x: float, _z: float, _h := -1) -> int: return 0
	func surface(_x: float, _z: float) -> int: return ASPHALT
	func land(_x: float, _z: float) -> float: return 0.0
	func normal(_x: float, _z: float) -> Vector3: return Vector3.UP
func _init() -> void: _go.call_deferred()
func fresh(t: Track, v: float) -> KartSim:
	var s := KartSim.new(); s.track = t; s.reset(Vector3(0, 0, 0), 0.0); s.vel = Vector3(0, 0, -v); s.axle = v / KartSim.RADIUS_R; s.rpm = maxf(s.axle * 9.5493 * s.ratio(), 1800.0)
	for i in 4: s.temp[i] = 85.0
	return s
func _go() -> void:
	var o := OS.get_cmdline_user_args(); var t := Flat.new(); t.kerb_l.fill(0.0); t.kerb_r.fill(0.0); c = Controls.new(); root.add_child(c); await process_frame; c.help = int(o[0]) if o.size() else 1; c.device = 0; c.driving = true; var full := o.size() > 1
	for v: float in [8.0, 13.0, 18.0, 23.0, 28.0]:
		for gas: String in ["gas", "coast", "brake"]:
			var s := fresh(t, v); c.steer = 0.0; c.gas = 0.0; c.brake = 0.0; c._asked = 0.0; key(KEY_UP, gas == "gas"); key(KEY_DOWN, gas == "brake"); var yaw := []; var st := []; var sp := []; var g := []
			for f in 120:
				key(KEY_LEFT, f >= 6 and f < 66); c.read(1.0 / 60, s); s.advance(1.0 / 60, 4); yaw.append(s.spin.y); st.append(s.angle); sp.append(s.speed()); g.append(s.vel.length() * s.spin.y / 9.81)
				if full and v == 18.0 and gas == o[1] and f % 2 == 0: print("  %3d steer %.3f ask %.3f yaw %.2f v %.1f slipF %.2f %.2f R %.2f %.2f load %d %d %d %d beta %.1f thr %.2f br %.2f" % [f, s.angle, s.steer * 0.4, s.spin.y, s.speed(), s.slip[0], s.slip[1], s.slip[2], s.slip[3], s.load[0], s.load[1], s.load[2], s.load[3], rad_to_deg(atan2(s.vel.dot(s.basis.x), s.vel.dot(-s.basis.z))), s.throttle, s.brake])
			var end: float = yaw.slice(45, 66).reduce(func(a: float, b: float) -> float: return a + b) / 21.0; var t63 := -1; for f in 120: if t63 < 0 and yaw[f] > end * 0.63 and f > 5: t63 = f - 6
			var over: float = yaw.slice(6, 66).max() / maxf(end, 0.01); var off := -1; for f in range(66, 120): if off < 0 and yaw[f] < end * 0.3: off = f - 66
			var tremble := 0.0; for f in range(40, 65): tremble += absf(st[f + 1] - 2.0 * st[f] + st[f - 1])
			var trembley := 0.0; for f in range(40, 65): trembley += absf(yaw[f + 1] - 2.0 * yaw[f] + yaw[f - 1])
			var last: float = yaw.slice(110, 120).map(func(q: float) -> float: return absf(q)).max(); print("%2.0f m/s %-5s  yaw %.2f  radius %4.1f  %.2f g  answers in %3d ms  overshoot %.2f  lets go in %3d ms, then %.2f  tremble steer %.3f yaw %.2f  speed after 1 s %.1f" % [v, gas, end, sp[60] / maxf(end, 0.01), g[60], t63 * 17, over, off * 17, last, tremble, trembley, sp[66]])
	for v: float in [13.0, 18.0]:      # A slide on purpose: turn in, tap the brake, hold it with the gas, let go
		var s := fresh(t, v); c.steer = 0.0; c._asked = 0.0; c.gas = 0.0; c.brake = 0.0; c._turned = 0.0; key(KEY_UP, true)
		for f in 200:
			key(KEY_LEFT, f > 5 and f < 120); key(KEY_DOWN, f > 25 and f < 40); c.read(1.0 / 60, s); s.advance(1.0 / 60, 4)
			if f % 10 == 0: print("slide %d hang %.2f beta %.1f yaw %.2f v %.1f steer %.2f slipR %.2f" % [f, s.hang, rad_to_deg(atan2(s.vel.dot(s.basis.x), s.vel.dot(-s.basis.z))), s.spin.y, s.speed(), s.steer, s.slip[3]])
	quit()
