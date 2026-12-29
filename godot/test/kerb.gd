extends SceneTree
## godot --headless -s test/kerb.gd : runs along the kerbs with two wheels on, over the flat half and over the hump, and prints what it costs.
func _init() -> void:
	var t := Track.new(); var best := 0; var run := 0; var at := 0
	for i in t.n:
		run = run + 1 if t.kerb_l[i] > 0.4 else 0
		if run > best: best = run; at = i - run + 1
	print("longest kerb on the left: %.0f m at %.0f" % [best * t.step, at * t.step])
	for over: float in [-0.6, 0.25, 0.70, 1.3]:      # Where the left wheels run, from the edge
		for v0: float in [14.0, 22.0]:
			var s := KartSim.new(); s.track = t; var s0 := at * t.step + 1.0; var lat := t.half_l[at] + over - 0.6
			s.reset(t.place(s0, lat), t.heading(s0)); s.held = false; s.calm = 0.6; s.vel = s.forward() * v0; s.axle = v0 / KartSim.RADIUS_R
			for i in 4: s.temp[i] = 85.0
			var air := 0; var up := 0.0; var yaw := 0.0; var h0 := t.heading(s0); var most := 0.0
			for f in 60:
				var q := t.locate(s.pos, s.at); s.steer = clampf((lat + t.half_l[s.at] - t.half_l[at] - q.y) * 0.25 - wrapf(s.basis.get_euler().y - t.heading(q.x), -PI, PI) * 1.4, -1, 1); s.throttle = 1.0; s.advance(1.0 / 60, 4)
				if s.load[0] + s.load[2] <= 0.0: air += 1
				up = maxf(up, absf(s.g_force.y)); most = maxf(most, absf(wrapf(s.basis.get_euler().y - t.heading(q.x), -PI, PI)))
			print("wheels %+.2f m  %2.0f m/s  after a second %.1f m/s  bump %.1f g  left wheels in the air %d of 60  thrown %.0f deg  kerb %.2f" % [over, v0, s.speed(), up, air, rad_to_deg(most), s.kerb])
	quit()
