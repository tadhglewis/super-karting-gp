extends SceneTree
## godot --headless -s test/slide.gd : throws the kart sideways on a flat field and prints how far it slides and how it comes back.
class Field extends Track:
	func surface(_x: float, _z: float) -> int: return ASPHALT
	func land(_x: float, _z: float) -> float: return 0.0
	func normal(_x: float, _z: float) -> Vector3: return Vector3.UP
func _init() -> void: _go.call_deferred()
func _go() -> void:
	for way: Array in [["grip", 0.0], ["slide", 1.0]]:
		for v0: float in [11.0, 17.0, 24.0]:
			var t := Field.new(); var c := Controls.new(); root.add_child(c); c.help = 1; c.device = Controls.TOUCH; c.touch_steer = Controls.BUTTONS
			var s := KartSim.new(); s.track = t; s.reset(Vector3(0, 0, 0), 0.0); s.held = false; s.vel = -s.basis.z * v0; s.axle = v0 / KartSim.RADIUS_R
			for i in 4: s.temp[i] = 85.0
			var most := 0.0; var h0 := s.basis.get_euler().y; var turn := 0.0; var last := h0; var low := 99.0; var line := ""
			for f in 200:
				c._touch = {}
				if f < 100: c._touch[1] = ["left", Vector2.ZERO, Vector2.ZERO]
				if way[1] > 0.0 and f >= 10 and f < 32: c._touch[2] = ["brake", Vector2.ZERO, Vector2.ZERO]
				elif f >= 32 or way[1] == 0.0: c._touch[2] = ["gas", Vector2.ZERO, Vector2.ZERO]
				c.read(1.0 / 60, s); s.advance(1.0 / 60, 4)
				var out := rad_to_deg(atan2(s.vel.dot(s.basis.x), s.vel.dot(-s.basis.z))); most = maxf(most, absf(out)); low = minf(low, s.speed()); var y := s.basis.get_euler().y; turn += wrapf(y - last, -PI, PI); last = y
				if f % 14 == 0: line += " %.0f" % out
			print("%-6s %2.0f m/s  most %.0f deg  turned %.0f  lowest %.1f  end %.1f m/s  |%s" % [way[0], v0, most, rad_to_deg(turn), low, s.speed(), line])
	quit()
