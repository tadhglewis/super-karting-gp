extends SceneTree
## godot --headless -s test/turn.gd: full gas and the wheel all the way over on a flat field, with the steering help. The kart with gears must gain speed like the one without, or at least not lose any.
class Field extends Track:
	var _open := PackedFloat32Array()
	func surface(_x: float, _z: float) -> int: return ASPHALT
	func land(_x: float, _z: float) -> float: return 0.0
	func normal(_x: float, _z: float) -> Vector3: return Vector3.UP
	func pace(_gears: bool) -> PackedFloat32Array:      # No corner ahead, so the gears change up freely
		if _open.size() != n: _open.resize(n); _open.fill(99.0)
		return _open
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var t := Field.new(); var bad := 0
	for help: int in [1, 2]:
		for v0: float in [12.0, 18.0, 28.0]:
			var after := []
			for gears: bool in [false, true]:
				var c := Controls.new(); root.add_child(c); c.help = help; c.device = Controls.TOUCH; c.touch_steer = Controls.BUTTONS; var s := KartSim.new(); s.track = t; s.gears = gears; s.reset(Vector3.ZERO, 0.0); s.vel = s.forward() * v0; s.axle = v0 / KartSim.RADIUS_R; s.settle(); s.rpm = s.axle * s.ratio() * 9.5493; var said := ""; var slid := 0.0
				for f in 241:
					s.temp.fill(88.0); c._touch = {1: ["left", Vector2.ZERO, Vector2.ZERO], 2: ["gas", Vector2.ZERO, Vector2.ZERO]}; c.read(1.0 / 60, s)
					s.advance(1.0 / 60, 4); slid = maxf(slid, absf(atan2(s.vel.dot(s.basis.x), s.vel.dot(s.forward()))))
					if f % 60 == 0: said += " %.0f" % (s.speed() * 3.6)
				after.append(s.speed()); print("help %d, %s: km/h each second%s, gear %d, gas %.2f, most sideways %.0f degrees" % [help, "gears" if gears else "plain", said, s.gear, s.throttle, rad_to_deg(slid)]); c.free()
				if gears and slid > 0.5: bad += 1; print("BAD  it spins")
			if after[1] < v0 - 0.5 or after[1] < after[0] * 0.95: bad += 1; print("BAD  the kart with gears loses speed in the corner")
	print("ok" if bad == 0 else "%d BAD" % bad); quit(bad)
