extends SceneTree
## GEARS=1 in the environment takes the kart with gears, GEARS=own changes them with E and Q. godot --headless --fixed-fps 60 -s test/drive.gd -- <grid place> <laps> <long 0/1> <level> <pace>: a whole race in the real game, driven with real key presses by a slightly clumsy person. Writes down what they would notice.
var main: Node
var told: Array[String] = []
func key(k: Key, on: bool) -> void:
	if Input.is_physical_key_pressed(k) == on: return
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var o := OS.get_cmdline_user_args(); main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	seed(int(o[0]) * 7 + 1); main.opt.races = 9; main.opt.cars = 7; main.opt.laps = int(o[1]); main.opt.kind = int(o[2]); main.opt.level = int(o[3]); var g := OS.get_environment("GEARS"); main.opt.gears = int(g != ""); main.opt.own_gears = g == "own"; main._apply(); main._solo(); var race: Race = main.race; var me: Racer = race.me; var t: Track = main.track
	var want := int(o[0]); for r in race.racers: if r.slot == want: r.slot = me.slot; me.slot = want; break
	race.line_up(); var c: Controls = main.controls; c.help = 1; c.device = 0; var brain := AiDriver.new(me.sim, float(o[4])); var line: Array = []; var was := 0; var held := 0.0; var feel := 0.0; var note := ""; var alone := 0.0; var alone_from := 0.0; var place := 0; var quiet := 0.0; var slow := 0.0; var last_said := 0.0; var gaps := []; var fights := 0.0; var wide := 0.0
	race.hit.connect(func(p: Vector3, h: float, k: int, mine: bool) -> void:
		if not mine or h < 1.2: return
		var who := ""; for r in race.racers: if r != me and r.sim.pos.distance_to(me.sim.pos) < 2.8: who += " %s %s" % [r.name, "behind" if (r.sim.pos - me.sim.pos).dot(me.sim.forward()) < -0.7 else "ahead" if (r.sim.pos - me.sim.pos).dot(me.sim.forward()) > 0.7 else "beside"]
		print("%6.1f  HIT %.1f kind %d%s, at %.0f km/h, s %.0f" % [race.time, h, k, who, me.sim.speed() * 3.6, me.s]))
	race.said.connect(func(k: String, m: Dictionary) -> void: print("%6.1f  said %s %s" % [race.time, k, m]))
	for f in 60 * 60 * 9:
		await physics_frame
		if race.phase == Race.OVER or me.finished: break
		me.ai = brain; if race.phase == Race.GREEN and me.pit == Racer.TRACK: race._think(me, 1.0 / 60); brain.skill = float(o[4])
		brain.drive(1.0 / 60); me.ai = null; var s := me.sim; var ahead := me.s + 2.4 + s.speed() * 0.34; var goal := t.place(ahead, t.at(t.line, ahead) + brain.offset) - s.pos; var gx := goal.dot(s.basis.x); var gz := goal.dot(-s.basis.z); var bend := -2.0 * gx / maxf(gx * gx + gz * gz, 0.5); var full := clampf(bend / minf(0.40, s.bite * 0.93 / maxf(s.speed() * s.speed(), 1.0)), -1.0, 1.0); line.append([full, s.throttle, s.brake]); var w: Array = line[maxi(line.size() - 7, 0)]
		var d := was; held -= 1.0 / 60; feel = lerpf(feel, c._asked, 0.14)
		if held <= 0.0:
			d = 0
			if w[0] > feel + 0.06 and w[0] > 0.12: d = 1
			elif w[0] < feel - 0.06 and w[0] < -0.12: d = -1
			if d != was: held = 0.07
		if main.opt.own_gears: var top := s.speed() / KartSim.RADIUS_R * 9.55; key(KEY_E, not Input.is_physical_key_pressed(KEY_E) and s.gear < 6 and top * s.in_gear(s.gear) > 13500.0); key(KEY_Q, not Input.is_physical_key_pressed(KEY_Q) and s.gear > 1 and top * s.in_gear(s.gear - 1) < 12300.0 and w[1] < 0.3)
		key(KEY_LEFT, d > 0); key(KEY_RIGHT, d < 0); was = d; key(KEY_UP, w[1] > 0.3 and race.phase == Race.GREEN); key(KEY_DOWN, w[2] > 0.15 and race.phase == Race.GREEN)
		var step := me.step_now(); var wheel: Dictionary = me.steps[step.x] if me.pit == Racer.SERVICE and step.x < me.steps.size() else {}
		key(KEY_SPACE, wheel.get("what") == "wheel" and wheel.hit == 0 and absf(step.y / Race.SWEEP - wheel.green) < 0.05)
		if me.pit == Racer.TRACK and not me.wants_pit and race.long and (Array(me.sim.wear).max() > 0.62) and me.stops == 0: me.wants_pit = true; print("%6.1f  I go for the pits, wear %.2f" % [race.time, Array(me.sim.wear).max()])
		if race.phase != Race.GREEN: continue
		var near := 999.0; for r in race.racers: if r != me and not r.finished: near = minf(near, r.sim.pos.distance_to(s.pos))
		if near > 22.0:
			if alone == 0.0: alone_from = race.time
			alone += 1.0 / 60
		else:
			if alone > 9.0: print("%6.1f  ALONE for %.0f s" % [alone_from, alone]); gaps.append(alone)
			alone = 0.0
		if near < 7.0: fights += 1.0 / 60
		if me.place != place: print("%6.1f  place %d to %d (s %.0f)%s" % [race.time, place, me.place, me.s, " in the pits" if me.pit != 0 else ""]); place = me.place
		if main.hud.note != note and main.hud.note_for > 0.0: note = main.hud.note; print("%6.1f     screen: %s / %s" % [race.time, note, main.hud.note_sub])
		elif main.hud.note_for <= 0.0: note = ""
		if s.speed() < 4.0 and race.time > 5.0 and me.pit == 0: slow += 1.0 / 60
		elif slow > 0.6: print("%6.1f  STOOD for %.1f s at s %.0f lat %.1f" % [race.time, slow, me.s, me.lat]); slow = 0.0
		if t.at(t.half_l, me.s) < absf(me.lat) - 1.0 and me.pit == 0: wide += 1.0 / 60
		if f % 900 == 0: print("%6.1f      place %d, order %s" % [race.time, me.place, " ".join(race.order.map(func(q: Racer) -> String: return ("ME" if q == me else q.name.left(5)) + "%+.0f" % (q.done - me.done)))])
	if alone > 9.0: gaps.append(alone)
	print("END %.0f s, place %d of %d, started %d, best lap %.2f, penalty %d, close company %.0f s, alone %s, off the track %.1f s, stops %d, wear %s" % [race.time, me.place, race.racers.size(), want + 1, me.best_lap, me.penalty, fights, gaps, wide, me.stops, me.sim.wear])
	for r in race.order: print("   %d %s best %.2f gap %.0f m +%d" % [r.place, r.name, r.best_lap, r.done - me.done, r.penalty])
	quit()
