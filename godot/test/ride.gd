extends SceneTree
## How calm the ride is and how the kart answers. godot --headless --fixed-fps 60 -s test/ride.gd
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var t := Track.new(OS.get_environment("TRACK")); var s := KartSim.new(); s.track = t; s.reset(t.place(5.0, 0), t.heading(5.0)); var ai := AiDriver.new(s, 0.92); var hop := 0; var str8 := 0; var n := 0; var up := 0.0; var pitch := 0.0; var last := s.vel.y; var kerbs := 0; var top := 0.0; var gs := []
	for f in 60 * 65:
		ai.drive(1.0 / 60); s.advance(1.0 / 60, 3)
		if f > 120:
			n += 1; var air := 0; for i in 4: air += int(s.load[i] < 1.0)
			if absf(s.g_force.x) < 0.4: str8 += 1; hop += int(air >= 1)
			up += pow((s.vel.y - last) * 60, 2); pitch += s.spin.x * s.spin.x + s.spin.z * s.spin.z; kerbs += int(s.kerb > 0.5); top = maxf(top, s.speed()); gs.append(absf(s.g_force.x))
		last = s.vel.y
	gs.sort(); print("on the straights a wheel in the air %.1f%%  up-down %.2f g rms  tipping %.2f rad/s rms  kerb %.0f%%  top %.0f km/h  cornering 95%% %.2f g" % [100.0 * hop / str8, sqrt(up / n) / 9.81, sqrt(pitch / n), 100.0 * kerbs / n, top * 3.6, gs[int(gs.size() * 0.95)]])
	# How it answers a key: full left at three speeds, then let go
	for v0: float in [10.0, 16.0, 24.0]:
		var c := Controls.new(); root.add_child(c); s.reset(t.place(20.0, 0), t.heading(20.0)); s.vel = s.forward() * v0; s.axle = v0 / KartSim.RADIUS_R; c.help = 1
		var line := ""; var peak := 0.0; var t63 := -1.0; var yaw := []
		for f in 60:
			c.device = Controls.TOUCH; c.touch_steer = Controls.BUTTONS; c._touch = {0: ["gas", Vector2(), Vector2()]}; if f < 36: c._touch[1] = ["left", Vector2(), Vector2()]
			c.read(1.0 / 60, s); s.advance(1.0 / 60, 3); yaw.append(s.spin.y); if f % 6 == 5: line += " %.2f/%.1fg" % [s.spin.y, s.g_force.x]
		peak = yaw.max(); for f in 60: if yaw[f] > peak * 0.63 and t63 < 0.0: t63 = f / 60.0
		print("at %.0f m/s: 63%% of the turn after %.2f s, peak %.2f rad/s, swings back to %.2f |%s" % [v0, t63, peak, yaw.min(), line]); c.free()
	var c := Controls.new(); root.add_child(c); c.device = Controls.TOUCH; s.reset(t.place(-3.0, 0), t.heading(-3.0)); var said := ""
	for f in 60 * 9:
		c._touch = {0: ["gas", Vector2(), Vector2()]}; c.read(1.0 / 60, s); s.advance(1.0 / 60, 3)
		if f in [30, 60, 120, 180, 240, 300, 420]: said += "  %.1fs %.0f km/h slip %.1f rpm %d" % [f / 60.0, s.speed() * 3.6, s.slip[2], s.rpm]
	print("at start:", said)
	for lock: float in [0.0, 0.5]:
		s.reset(t.place(30.0, 0), t.heading(30.0)); s.vel = s.forward() * 28.0; s.axle = 28.0 / KartSim.RADIUS_R; c.brake = 0.0; var way := 0.0; var f := 0; var spun := 0.0
		while s.speed() > 10.0 and f < 400:
			c._touch = {0: ["brake", Vector2(), Vector2()]}; c.touch_steer = Controls.BUTTONS
			if lock > 0.0 and f > 30: c._touch[1] = ["left", Vector2(), Vector2()]
			c.read(1.0 / 60, s); s.advance(1.0 / 60, 3); way += s.speed() / 60; f += 1; spun = maxf(spun, absf(atan2(s.vel.dot(s.basis.x), maxf(s.vel.dot(-s.basis.z), 0.1))))
		print("at brake 100 to 36 km/h%s: %.2f s, %.1f m, %.2f g, most slide %.2f" % [" while turning" if lock > 0.0 else "", f / 60.0, way, 18.0 / (f / 60.0) / 9.81, spun])
	quit()
