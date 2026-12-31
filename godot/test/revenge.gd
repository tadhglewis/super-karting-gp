extends SceneTree
## godot --headless -s test/revenge.gd -- <laps> <level> <races>: I run into three of them early on. What do they do about it, and what does it cost me?
func _init() -> void:
	var o := OS.get_cmdline_user_args(); var t := Track.new(); var w := World.new(); root.add_child(w); w.track = t
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json")); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	print(Race.NAMES.map(func(n: String) -> String: var q := Racer.new(); q.name = n; return "%s %.2f" % [n, Temper.spite(q)]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); var all := {}; var trail := {}
	r.said.connect(func(k: String, m: Dictionary) -> void:
		all[k] = int(all.get(k, 0)) + 1
		if k in ["grudge", "payback", "even", "calm", "justice", "rival_pits", "spin", "bumped"]: print("  %.1f  %s %s" % [r.time, k, m]))
	r.hit.connect(func(_p: Vector3, h: float, k: int, me: bool) -> void: if me and h > 2.5: print("      my kart: hit %.1f kind %d at %.1f  me s%.0f v%.1f " % [h, k, r.time, r.me.s, r.me.sim.speed()], r.racers.filter(func(q: Racer) -> bool: return q != r.me and q.sim.pos.distance_to(_p) < 2.0).map(func(q: Racer) -> String: return q.name)); if me and h > 5.0: for i in range(0, 90, 6): print("        ", r.racers.filter(func(q: Racer) -> bool: return q.sim.pos.distance_to(_p) < 2.0).map(func(q: Racer) -> String: return trail[q][i] if trail[q].size() > i else "")))
	for n in range(int(o[3]) if o.size() > 3 else 0, int(o[2])):
		seed(100 + n); r.clear(); r.laps = int(o[0]); r.level = int(o[1]); var names := Race.NAMES.duplicate(); names.shuffle()
		for i in 7: r.add(Racer.COMPUTER, names[i], i + 3, i, i)
		var me := r.add(Racer.ME, "You", 99, 9, 0) if false else r.racers[3]; me.who = Racer.ME; r.me = me; r.line_up(); r._make_ai(me); r.go(); print("race ", n); var hit := {}
		for q in r.racers: trail[q] = []
		for f in 60 * 60 * 6:
			r.step(1.0 / 60)
			for q in r.racers:
				trail[q].append("%s s%5.1f lat %5.2f v%4.1f st %5.2f off %5.2f beta %3.0f yaw %5.2f dmg %.2f%s" % [q.name.left(5), q.s, q.lat, q.sim.speed(), q.sim.steer, q.ai.want_offset, rad_to_deg(atan2(q.sim.vel.dot(q.sim.basis.x), q.sim.vel.dot(-q.sim.basis.z))), q.sim.spin.y, q.sim.steering, " H" if q.ai and q.ai.slip else ""]); if trail[q].size() > 90: trail[q].pop_front()
				if q != me and hit.size() < 3 and not hit.has(q) and r.time > 12.0 + hit.size() * 9.0 and q.sim.pos.distance_to(me.sim.pos) < 9.0: hit[q] = 1; r.temper.struck(me, q, [3.0, 4.5, 6.5][hit.size() - 1]); if hit.size() == 3: r._breaks(q, me, 6.5)
			if r.phase == Race.OVER or me.finished: break
		print("  P%d  %.1f s, best %.2f, spite of those I hit %s" % [me.place, me.time, me.best_lap, hit.keys().map(func(q: Racer) -> String: return "%s %.2f" % [q.name, Temper.spite(q)])])
	print(all); quit()
