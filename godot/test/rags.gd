extends SceneTree
## godot --headless -s test/rags.gd: a tyre that comes apart bit by bit before it bursts, and what is left of it then. Its shapes are sound, it shows on the right wheel until there is a new tyre, one strip of tread flies off and comes to rest, and a bang takes no time.
## Pictures: test/tyres.gd -- <folder> burst <which wheel, 0 to 3> [wet]
var wrong := 0
func check(ok: bool, what: String) -> void: if not ok: wrong += 1; print("WRONG: ", what)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	Rags.all()
	for i in 20:
		var m := Rags.tyre(i & 1, i & 2, i & 4) if i < 8 else (Rags.tongues(i & 1, i & 2, i & 4) if i < 16 else Rags.strip(i & 1, i & 2)); var a := m.surface_get_arrays(0); var tris: int = a[Mesh.ARRAY_INDEX].size() / 3; var big := m.get_aabb().size
		var bad := 0; for v: Vector3 in a[Mesh.ARRAY_VERTEX]: bad += int(not v.is_finite()); for n: Vector3 in a[Mesh.ARRAY_NORMAL]: bad += int(not is_equal_approx(n.length(), 1.0))
		check(bad == 0, "shape %d has %d bad corners" % [i, bad]); check(tris < 6500, "shape %d has %d triangles" % [i, tris]); check(maxf(big.y, big.z) < 0.36 and big.x < 0.32, "shape %d is %s" % [i, big])
	var t := Track.new(); var s := KartSim.new(); s.track = t; s.reset(t.place(300, 0.0), t.heading(300)); var v := KartView.new(); root.add_child(v); v.setup(3, 1, 27); var fx := Effects.new(); root.add_child(fx); fx.setup(t); await process_frame
	var r := Racer.new(); r.sim = s; r.view = v; var all: Array[Racer] = [r]; var shown := func() -> Array: return v.rags.map(func(g: MeshInstance3D) -> bool: return g.visible)
	for wet: bool in [false, true]:
		s.wets = wet; var i := 3 if wet else 0; var before := fx.wreck._all.size(); v.update(s, 0.016); fx.update(0.016, all, s.pos); check(not true in shown.call(), "rags on a whole tyre")
		var look := func(what: String) -> float: return v.tyre_paint[i].get_shader_parameter(what) if v.tyre_paint[i].get_shader_parameter(what) != null else 0.0
		var last := 0.0
		for near: float in [0.3, KartSim.WARN, 0.8, 0.99]:
			s.strain[i] = near; s.wear[i] += 0.01; v.update(s, 0.016); check(look.call("hurt") > last, "a tyre at %.2f looks no worse than before" % near); last = look.call("hurt"); check(shown.call()[i], "nothing hangs loose at %.2f" % near); check(v.rags[i].mesh == Rags.tongues(i < 2, wet, i % 2 == 0), "the wrong tongues on wheel %d" % i)
		for k in 99: s.strain[i] = maxf(s.strain[i] - 0.01, 0.0); v.update(s, 0.016)
		check(look.call("swell") == 0.0 and look.call("hurt") > 0.3 and shown.call()[i], "a tyre that holds again healed"); s.new_tyre(i); v.update(s, 0.016); check(look.call("hurt") == 0.0 and not true in shown.call(), "a new tyre looks torn")
		s.strain[i] = 0.77; var o := KartSim.new(); Net._put_wear(o, JSON.parse_string(JSON.stringify(Net.pack_wear(s)))); check(absf(o.strain[i] - 0.77) < 0.01, "others don't see a torn tyre online"); v.update(s, 0.016)
		s.strain[i] = 0.0; s.vel = s.forward() * 15.0; s.puncture[i] = 1.0; var from := Time.get_ticks_usec(); v.update(s, 0.016); fx.update(0.016, all, s.pos); var ms := (Time.get_ticks_usec() - from) / 1000.0
		for k in 4: check(shown.call()[k] == (k == i), "wheel %d of a kart with tyre %d burst" % [k, i])
		check(v.rags[i].mesh == Rags.tyre(i < 2, wet, i % 2 == 0), "the wrong shape on wheel %d" % i); check(ms < 8.0, "the bang took %.1f ms" % ms); print("bang: %.2f ms" % ms)
		for k in 30: fx.update(0.016, all, s.pos)
		check(fx.wreck._all.size() == before + 1, "%d strips" % (fx.wreck._all.size() - before)); s.vel = Vector3.ZERO
		for k in 600: fx.wreck.update(0.016, all, s.pos)
		var q: Dictionary = fx.wreck._all.back(); check(q.still > 0.4, "the strip never comes to rest"); check(absf(q.mid.y - t.land(q.mid.x, q.mid.z)) < 0.25, "the strip is %.2f m above the ground" % (q.mid.y - t.land(q.mid.x, q.mid.z)))
		s.new_tyre(i); v.update(s, 0.016); check(not true in shown.call(), "rags on a new tyre")
	print("%d wrong" % wrong); quit(wrong)
