extends SceneTree
## godot --headless -s test/pops.gd: how often and how hard a computer driver's exhaust pops.
func _init() -> void:
	var t := Track.new(); var w := World.new(); root.add_child(w); w.track = t; var fx := preload("res://game/effects.gd").new(); fx.track = t
	for i in 300: fx._p.append({t = 9.0, life = 1.0})
	var s := KartSim.new(); s.track = t; s.gears = OS.get_environment("GEARS") == "1"; s.reset(t.place(5, 0), t.heading(5)); var r := Racer.new(); r.sim = s; r.pit = Racer.TRACK; var ai := AiDriver.new(s, 0.95); var bf := Backfire.new(); bf.fx = fx; for i in 24: bf._fires.append({t = 9.0, life = 0.1}); bf._at = MultiMesh.new(); bf._at.transform_format = MultiMesh.TRANSFORM_3D; bf._at.instance_count = 24
	var now := [0.0]; var said: Array = []; bf.pop.connect(func(_r: Racer, h: float) -> void: said.append([now[0], h])); var top := 0.0
	for f in 60 * 610:
		now[0] = f / 60.0; ai.drive(1.0 / 60); s.advance(1.0 / 60, 6); top = maxf(top, s.revs()); bf.update(1.0 / 60, [r] as Array[Racer], s.pos)
	var times := 0; var last := -9.0; var loud := 0
	for p: Array in said: times += int(p[0] - last > 1.0); last = p[0]; loud += int(p[1] > 0.7)
	print("in ten minutes, about ten laps: backfired %d times, %d pops, %d of them a real bang, most revs %d" % [times, said.size(), loud, top]); quit()
