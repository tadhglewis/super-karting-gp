extends SceneTree
## godot --headless --fixed-fps 60 -s test/shed.gd: bodywork from bent to gone. How long loose parts hold, what they cost, that the pits put them back, and that the wire and the replay carry them.
var bad := 0
func ok(what: String, yes: bool) -> void: print(("ok    " if yes else "FAIL  ") + what); bad += int(not yes)
func kart(t: Track, at := -20.0) -> KartSim: var k := KartSim.new(); k.track = t; k.reset(t.place(at, 0), t.heading(at)); k.temp.fill(85.0); return k
func turn(t: Track, set_up: Callable) -> float:      # The widest circle at 14 m/s: sideways push in g
	var k := kart(t, 40.0); set_up.call(k); k.vel = k.forward() * 14.0; k.axle = 14.0 / KartSim.RADIUS_R; var g := 0.0; var n := 0
	for i in 50:
		k.steer = 0.30; k.throttle = 0.4; k.advance(1.0 / 60, 3); if i > 25: g += absf(k.spin.y) * k.speed() / 9.81; n += 1
	return g / n
func _init() -> void:
	var t := Track.new(); seed(2)
	var k := kart(t); k.hurt(Vector3(0, 0, -1), 3.5); ok("a knock of 3.5 m/s only bends the nose: %.2f" % k.bumper, k.bumper > 0.2 and k.bumper < KartSim.LOOSE)
	k.hurt(Vector3(0, 0, -1), 4.5); ok("another of 4.5 leaves it hanging: %.2f" % k.bumper, k.bumper > KartSim.LOOSE and k.bumper < KartSim.OFF)
	k = kart(t); k.hurt(Vector3(0, 0, -1), 9.0); ok("a crash at 9 tears it off: %.2f" % k.bumper, k.bumper >= KartSim.OFF)
	k = kart(t); k.hurt(Vector3(-1, 0, 0.1), 6.0); k.hurt(Vector3(0.1, 0, 1), 6.0); ok("left pod %.2f, right pod %.2f, rear %.2f" % [k.pod_l, k.pod_r, k.tail], k.pod_l > 0.5 and k.pod_r == 0.0 and k.tail > 0.5)
	for x: float in [0.55, 0.75]:
		k = kart(t); k.bumper = x; k.pod_l = x; var d := AiDriver.new(k, 0.9); var time := 0.0; var pod := 0.0
		while (k.bumper < KartSim.OFF or k.pod_l < KartSim.OFF) and time < 150.0:
			d.drive(1.0 / 60); k.advance(1.0 / 60, 2); time += 1.0 / 60; if k.bumper >= KartSim.OFF and pod == 0.0: pod = time
		ok("from %.2f the nose holds for %.0f s of driving, the pod for %.0f s" % [x, pod, time], pod > 4.0 and time < 120.0)
	var good := turn(t, func(_k: KartSim) -> void: pass); var hung := turn(t, func(q: KartSim) -> void: q.bumper = 0.7); var gone := turn(t, func(q: KartSim) -> void: q.bumper = 1.0)
	ok("cornering %.2f g whole, %.2f hanging, %.2f without a nose" % [good, hung, gone], gone < good and hung < good)
	var tops := []
	for x: float in [0.0, 1.0]:
		k = kart(t); k.bumper = x; k.pod_l = x; k.pod_r = x; k.tail = x; var d := AiDriver.new(k, 0.92); var time := 0.0; var from := 0.0; var last := t.locate(k.pos, k.at).x; var laps := []
		while laps.size() < 3 and time < 260.0:
			d.drive(1.0 / 60); k.advance(1.0 / 60, 2); time += 1.0 / 60; var s := t.locate(k.pos, k.at).x
			if last > t.length * 0.8 and s < t.length * 0.2: laps.append(snappedf(time - from, 0.01)); from = time
			last = s
		tops.append(laps)
	ok("laps whole %s, stripped bare %s" % tops, tops[1].size() == 3 and tops[1][2] > tops[0][2])
	# The wire: what another browser makes of it
	var r := Racer.new(); r.sim = kart(t); r.sim.bumper = 1.0; r.sim.pod_l = 0.7; r.sim.pod_r = 0.98; r.sim.tail = 0.3; r.sim.puncture[2] = 1.0; r.sim.wets = true
	r.box = 19; var n := Net.pack(r, 1000.0); var o := Racer.new(); o.sim = kart(t); var f := FarKart.new(o, t, n, 1000.0); f.sit()
	ok("over the wire: nose %.2f pods %.2f %.2f rear %.2f" % [o.sim.bumper, o.sim.pod_l, o.sim.pod_r, o.sim.tail], n.size() == FarKart.SIZE and o.sim.bumper >= KartSim.OFF and absf(o.sim.pod_l - 0.7) < 0.08 and o.sim.pod_r >= KartSim.OFF and o.sim.tail < KartSim.LOOSE and o.sim.puncture[2] == 1.0 and o.sim.puncture[3] == 0.0 and o.sim.wets and o.box == 19)
	r.sim.pod_l = 0.96; ok("a part that still hangs never arrives as gone", FarKart.level(r.sim.pod_l) == 6 and roundi(0.9699 * 20) / 20.0 < KartSim.OFF)
	r.sim.repair(); ok("the pits put everything back", r.sim.bumper + r.sim.pod_l + r.sim.pod_r + r.sim.tail == 0.0)
	print("all fine" if bad == 0 else "%d wrong" % bad); quit(bad)
