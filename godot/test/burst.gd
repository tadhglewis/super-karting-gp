extends SceneTree
## godot --headless --fixed-fps 60 -s test/burst.gd: what makes a tyre burst, and what a lap costs with one flat.
func lap(flat: int) -> String:
	var t := Track.new(); var k := KartSim.new(); k.track = t; k.reset(t.place(-20, 0), t.heading(-20)); var d := AiDriver.new(k, 0.94 - (0.17 if flat >= 0 else 0.0)); k.bursts = false
	if flat >= 0: k.puncture[flat] = 1.0
	var time := 0.0; var laps := []; var from := 0.0; var last := t.locate(k.pos, k.at).x; var top := 0.0; var off := 0; var lat := 0.0; var n := 0
	while time < 260.0 and laps.size() < 3:
		d.drive(1.0 / 60); k.advance(1.0 / 60, 3); time += 1.0 / 60; var s := t.locate(k.pos, k.at); top = maxf(top, k.speed()); off += int(absf(s.y) > 6.0)
		if last > t.length * 0.8 and s.x < t.length * 0.2: laps.append(snappedf(time - from, 0.01)); from = time
		last = s.x
	# Hands off at 15 m/s: how far to the side after 1.5 s
	k.reset(t.place(300, 0), t.heading(300)); k.vel = k.forward() * 15.0; k.axle = 15.0 / KartSim.RADIUS_R; k.steer = 0.0; k.throttle = 0.3; k.brake = 0.0; var p := k.pos; var r := k.basis.x
	for i in 90: k.advance(1.0 / 60, 3)
	return "%s laps %s top %.0f off %d  drifts %.2f m, roll %.1f deg" % [["none", "FL", "FR", "RL", "RR"][flat + 1], laps, top * 3.6, off, (k.pos - p).dot(r), rad_to_deg(asin(k.basis.x.y))]
func run(name: String, set_up: Callable, hand: Callable, secs := 120.0) -> void:
	var t := Track.new(); var k := KartSim.new(); k.track = t; k.reset(t.place(-20, 0), t.heading(-20)); var d := AiDriver.new(k, 0.94); set_up.call(k); var warned := -1.0; var hot := 0.0
	for f in int(secs * 60):
		d.drive(1.0 / 60); hand.call(k, f / 60.0); k.advance(1.0 / 60, 3); for i in 4: hot = maxf(hot, k.temp[i])
		if warned < 0.0 and Array(k.strain).max() > KartSim.WARN: warned = f / 60.0
		if Array(k.puncture).max() > 0.5: print("%s: warned at %.1f s, burst at %.1f s, tyre %d, hottest %.0f" % [name, warned, f / 60.0, Array(k.puncture).find(1.0), hot]); return
	print("%s: no burst in %.0f s, warned %.1f, most strain %.2f, hottest %.0f" % [name, secs, warned, Array(k.strain).max(), hot])
func _init() -> void:
	for i in range(-1, 4): print(lap(i))
	var none := func(_k: KartSim) -> void: pass
	var drive := func(_k: KartSim, _t: float) -> void: pass
	run("normal", none, drive, 240.0)
	run("bald rear", func(k: KartSim) -> void: k.wear[2] = 0.98, drive)
	run("knock 8 m/s", func(k: KartSim) -> void: k.hurt(Vector3(-1, 0, 0.1), 8.0), drive)
	run("knock 11 m/s", func(k: KartSim) -> void: k.hurt(Vector3(1, 0, -0.1), 11.0), drive)
	run("knock, damage off", func(k: KartSim) -> void: k.bursts = false; k.hurt(Vector3(1, 0, -0.1), 11.0), drive)
	run("doughnuts", none, func(k: KartSim, _t: float) -> void: k.steer = 1.0; k.throttle = 1.0; k.brake = 0.0, 90.0)
	run("doughnuts on worn", func(k: KartSim) -> void: k.wear[2] = 0.6; k.wear[3] = 0.6, func(k: KartSim, _t: float) -> void: k.steer = 1.0; k.throttle = 1.0; k.brake = 0.0, 90.0)
	run("sliding a third of the time", none, func(k: KartSim, t: float) -> void: if fmod(t, 6.0) < 2.0: k.steer *= 1.8; k.throttle = 1.0; k.brake = 0.0, 180.0)
	quit()
