extends SceneTree
## godot --headless -s test/uphill.gd: turns a computer driver round on every steep way down in San Francisco, so that it looks back up the hill as after a spin. How long does it take to drive on? It may not stay there with its wheels spinning.
func _init() -> void:
	seed(1); var t := Track.new("san_francisco")
	for gears: bool in [false, true]:
		var n := 0; var late := 0; var sum := 0.0
		for s in range(0, int(t.length), 10):
			if t.place(s + 6.0, 0.0).y - t.place(s, 0.0).y > -0.3: continue
			for turn: float in [PI, PI * 0.9, -PI * 0.9]:
				var k := KartSim.new(); k.track = t; k.gears = gears; k.reset(t.place(s, t.at(t.line, s)), t.heading(s) + turn); var ai := AiDriver.new(k); var took := 15.0
				for f in 60 * 15:
					ai.drive(1.0 / 60); k.advance(1.0 / 60, 3)
					if k.forward().dot(t.heads[k.at]) > 0.8 and k.speed() > 5.0: took = f / 60.0; break
				n += 1; sum += took; late += int(took > 8.0)
		print("%s  %s: drives on after %.1f s, and after more than 8 s %d of %d times" % ["ok  " if sum / n < (3.4 if gears else 4.6) and late < n * 0.16 else "FAIL", "gears" if gears else "no gears", sum / n, late, n])
	quit()
