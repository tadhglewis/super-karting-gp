extends SceneTree
## godot --headless -s test/brake.gd -- <help> <steer 0-1> <km/h>: brake key all the way down from speed. How hard does it stop, and does it judder?
func key(k: Key, on: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(); var s := KartSim.new(); s.track = t; var v0 := float(o[2]) / 3.6; s.reset(t.place(-60, 0), t.heading(-60)); s.vel = s.forward() * v0; s.axle = v0 / KartSim.RADIUS_R; for i in 4: s.temp[i] = 85.0
	var c := Controls.new(); root.add_child(c); await process_frame; c.help = int(o[0]); c.device = 0; c.driving = true; key(KEY_UP, true)
	for i in 40: c.read(1.0 / 60, s); s.advance(1.0 / 60, 4)
	key(KEY_UP, false); key(KEY_DOWN, true); if float(o[1]) > 0.0: key(KEY_LEFT, true)
	var from := s.pos; var v := s.speed(); var was := v; var line := ""
	for i in 240:
		c.read(1.0 / 60, s); s.advance(1.0 / 60, 4)
		if i % 6 == 5: print("%.2f s %3.0f km/h  %.2f g  brake %.2f slip %.2f %.2f load f %.0f %.0f r %.0f %.0f yaw %.2f beta %.0f" % [(i + 1) / 60.0, s.speed() * 3.6, (was - s.speed()) / 0.1 / 9.81, s.brake, s.slip[2], s.slip[3], s.load[0], s.load[1], s.load[2], s.load[3], s.spin.y, rad_to_deg(atan2(s.vel.dot(s.basis.x), s.vel.dot(-s.basis.z)))]); was = s.speed()
		if s.speed() < 2.0: break
	print("%.1f m from %.0f km/h" % [from.distance_to(s.pos), v * 3.6]); quit()
