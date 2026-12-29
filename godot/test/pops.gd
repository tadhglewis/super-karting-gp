extends SceneTree
## godot --headless -s test/pops.gd: how often and how hard a computer driver's exhaust pops in three laps.
func _init() -> void:
	var t := Track.new(); var w := World.new(); root.add_child(w); w.track = t; var fx := preload("res://game/effects.gd").new(); fx.track = t
	for i in 300: fx._p.append({t = 9.0, life = 1.0})
	var s := KartSim.new(); s.track = t; s.reset(t.place(5, 0), t.heading(5)); var r := Racer.new(); r.sim = s; r.pit = Racer.TRACK; var ai := AiDriver.new(s, 0.95); var bf := Backfire.new(); bf.fx = fx; for i in 24: bf._fires.append({t = 9.0, life = 0.1}); bf._at = MultiMesh.new(); bf._at.transform_format = MultiMesh.TRANSFORM_3D; bf._at.instance_count = 24
	var said: Array = []; var clock := 0.0; bf.pop.connect(func(_r: Racer, h: float) -> void: said.append([clock, h])); var last := -9.0; var line := ""
	var top := 0.0; var fast := 0.0; var gas_time := 0.0
	for f in 60 * 175:
		clock = f / 60.0; ai.drive(1.0 / 60); s.advance(1.0 / 60, 6); top = maxf(top, s.revs()); fast = maxf(fast, s.speed()); gas_time += float(s.throttle > 0.7 and s.revs() > Backfire.REVS) / 60.0; bf.update(1.0 / 60, [r] as Array[Racer], s.pos)
	for p: Array in said: if p[0] - last > 1.0: print(line); line = "%.1f  " % p[0]
	print("revs ", top, " speed ", fast, " secs filling ", gas_time, " ", bf._of[r]); print(said.map(func(p: Array) -> String: return "%.1f:%.2f" % p)); quit()
