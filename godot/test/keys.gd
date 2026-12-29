extends SceneTree
## godot --headless -s test/keys.gd -- <help 0-2> <device keys|pad|slide> <pace>: a clumsy person with real presses, a tenth of a second late, alone on the track.
var c: Controls
func key(k: Key, on: bool) -> void:
	if Input.is_physical_key_pressed(k) == on: return
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func axis(a: JoyAxis, v: float) -> void: var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = a; e.axis_value = v; Input.parse_input_event(e); Input.flush_buffered_events()
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(); var s := KartSim.new(); s.track = t; s.reset(t.place(-60, 0), t.heading(-60)); c = Controls.new(); root.add_child(c); await process_frame; c.help = int(o[0]); c.device = {keys = 0, pad = 1, slide = 2}[o[1]]; c.pad = 0; var pace := float(o[2]); c.driving = true
	var raw := []; var seen := []; var v := KartView.new(); var line: Array = []; var time := 0.0; var last := 1100.0; var from := 0.0; var laps := 0; var spins := 0; var gone := 0.0; var slid := 0.0; var spun := 0.0; var off := 0; var changes := 0; var was := 0; var held := 0.0; var feel := 0.0; var brain := AiDriver.new(s, pace)
	for i in 4: s.temp[i] = 72.0
	while time < 330.0 and laps < 4:
		brain.drive(1.0 / 60); var place := t.locate(s.pos, s.at).x + 2.4 + s.speed() * 0.34; var goal := t.place(place, t.at(t.line, place)) - s.pos; var gx := goal.dot(s.basis.x); var gz := goal.dot(-s.basis.z); var bend := -2.0 * gx / maxf(gx * gx + gz * gz, 0.5); var full := clampf(bend / minf(0.40, s.bite * 0.93 / maxf(s.speed() * s.speed(), 1.0)), -1.0, 1.0); line.append([full, s.throttle, s.brake])
		var w: Array = line[maxi(line.size() - 6, 0)]
		match o[1]:
			"keys":
				var d := was; held -= 1.0 / 60; feel = lerpf(feel, c._asked, 0.14)
				if held <= 0.0:
					d = 0
					if w[0] > feel + 0.06 and w[0] > 0.12: d = 1
					elif w[0] < feel - 0.06 and w[0] < -0.12: d = -1
					if d != was: held = 0.07
				key(KEY_LEFT, d > 0); key(KEY_RIGHT, d < 0); if d != was: changes += 1; was = d
				key(KEY_UP, w[1] > 0.3); key(KEY_DOWN, w[2] > 0.15)
			"pad":
				var cap := 1.0; var most := absf(w[0]) / cap; axis(JOY_AXIS_LEFT_X, -signf(w[0]) * clampf(pow(most, 0.67) + 0.1, 0, 1)); axis(JOY_AXIS_TRIGGER_RIGHT, w[1]); axis(JOY_AXIS_TRIGGER_LEFT, w[2])
			"slide":
				var cap := 1.0; var x: float = -signf(w[0]) * pow(clampf(absf(w[0]) / cap, 0, 1), 0.8); c._view.size = Vector2(1280, 720); c._touch = {0: ["wheel", Vector2.ZERO, Vector2(x * 144.0, 0)]}
				if w[1] > 0.3: c._touch[1] = ["gas", Vector2.ZERO, Vector2.ZERO]
				elif w[2] > 0.15: c._touch[1] = ["brake", Vector2.ZERO, Vector2.ZERO]
		c.read(1.0 / 60, s); s.advance(1.0 / 60, 4); time += 1.0 / 60; raw.append(s.angle * 3.9); v.settle(s.angle, 1.0 / 60); seen.append(v.steered * 3.9)
		if o.size() > 3 and int(time * 60) % 6 == 0 and t.locate(s.pos, s.at).x > float(o[3]) and t.locate(s.pos, s.at).x < float(o[4]) and laps == 1: var q := t.locate(s.pos, s.at); print("s%.0f lat %.1f/%.1f v%.0f/%.0f want st %.2f got %.2f th %.2f br %.2f/%.2f slip %.1f %.1f %.1f %.1f yaw %.2f beta %.2f" % [q.x, q.y, t.line[s.at], s.speed() * 3.6, t.speed[s.at] * 3.6, w[0], c.steer, s.throttle, w[2], s.brake, s.slip[0], s.slip[1], s.slip[2], s.slip[3], s.spin.y, atan2(s.vel.dot(s.basis.x), s.vel.dot(-s.basis.z))])
		var h := t.locate(s.pos, s.at); if absf(h.y) > 5.5: off += 1
		if absf(h.y) > 5.5 and time > gone: print("   off at %.0f, %.0f km/h, slide %.2f" % [h.x, s.speed() * 3.6, slid]); gone = time + 3.0
		slid = maxf(s.hang, slid - 1.0 / 120)
		if absf(atan2(s.vel.dot(s.basis.x), s.vel.dot(-s.basis.z))) > 0.7 and s.speed() > 4.0 and time > spun: spun = time + 3.0; spins += 1; print("   spin at %.0f, %.0f km/h" % [h.x, s.speed() * 3.6])
		if last > 1000.0 and h.x < 200.0: laps += 1; print("%s help %s  lap %d  %.2f  spins %d  off the track %.1f s  key changes %d" % [o[1], o[0], laps, time - from, spins, off / 60.0, changes]); from = time; spins = 0; off = 0; changes = 0
		if s.speed() < 1.0 and time > 5.0: s.reset(t.place(h.x, 0), t.heading(h.x))
		last = h.x
	for q: Array in [["steering itself", raw], ["what you see", seen]]:
		var a: Array = q[1]; var turns := 0; var way := 1.0; var most := 0.0; var rates := []
		for i in range(1, a.size()):
			rates.append(absf(a[i] - a[i - 1]) * 60.0); most = maxf(most, a[i]) if way > 0.0 else minf(most, a[i])
			if absf(a[i] - most) > 0.05: way = -way; most = a[i]; turns += 1
		rates.sort(); print("%-16s back and forth %.2f times a second, fastest 5%%: %.1f rad/s, most %.1f" % [q[0], turns / time, rates[int(rates.size() * 0.95)], rates[-1]])
	v.free(); quit()
