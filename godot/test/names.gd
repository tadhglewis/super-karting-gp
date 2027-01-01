extends SceneTree
## godot --headless --fixed-fps 60 -s test/names.gd: whether the names stay over the karts in every picture, and whether the middle of a wheel looks the same from near and far.
var main: Node; var bad := 0; var looked := 0; var worst := 0.0; var blinks := 0; var spent := 0; var _was := {}
class After extends Node:
	var t: SceneTree
	func _process(_d: float) -> void: t.after()
func _init() -> void: _go.call_deferred()
func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
## Once everything in this picture has moved
func after() -> void:
	if main == null or main.state != "race" or main.race.phase != Race.GREEN: return
	var h: Hud = main.hud
	for i in h._tags.size():
		var t: Dictionary = h._tags[i]; var on: Control = t.on; if t.fresh: _was.erase(i); continue      # Out of view
		if not _was.has(i): _was[i] = [t.free, -99]
		if _was[i][0] != t.free: blinks += int(Engine.get_process_frames() - _was[i][1] < 30); _was[i] = [t.free, Engine.get_process_frames()]
		if not on.visible: continue
		var v: Vector3 = main.race.racers[i].view.global_position; var d := main.cam.global_position.distance_to(v) as float; if d < 9.0: continue
		looked += 1; worst = maxf(worst, on.position.distance_to(h._o + h._on(main.cam, v + Vector3(0, 1.02, 0)) * h._k))
func _go() -> void:
	# The bright middle of a wheel that faces you, in square centimetres, in each of its shapes that is seen from less than 28 m
	var v := KartView.new(); root.add_child(v); v.setup(0, 0, 7)
	for k in 2:
		var m: ArrayMesh = v.whole(k); var at := m.surface_get_arrays(0); var points: PackedVector3Array = at[Mesh.ARRAY_VERTEX]; var kinds: PackedColorArray = at[Mesh.ARRAY_COLOR]; var s: Dictionary = m.get("_surfaces")[0]; var hubs := []
		for corners: PackedByteArray in [s.index_data, s.lods[1], s.lods[3]]:
			var sum := 0.0
			for t in range(0, corners.size(), 6):
				var a := corners.decode_u16(t); var p := points[a]; var q := points[corners.decode_u16(t + 2)]; var r := points[corners.decode_u16(t + 4)]; var mid := (p + q + r) / 3.0
				if roundi(kinds[a].a * 16.0) == 13 and mid.x > 0.0 and Vector2(mid.y, mid.z).length() < 0.046: sum += absf((q - p).cross(r - p).x) * 5000.0
			hubs.append(sum)
		check(hubs.min() > hubs[0] * 0.75 and hubs[0] > 20.0, "the %s wheel keeps its hub: %s cm2" % [["front", "rear"][k], hubs.map(func(x: float) -> String: return "%.0f" % x)])
	v.queue_free()
	main = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	main.opt.races = 9; main.opt.cars = 7; main.opt.camera = 1; seed(4); await main._solo(); main.race._make_ai(main.race.me); var n := After.new(); n.t = self; n.process_priority = 1000; root.add_child(n)
	while main.race.time < 40.0: await process_frame
	check(looked > 300 and worst < 0.1, "a name is over its kart in every picture: %d looked at, %.2f off at worst" % [looked, worst]); check(blinks == 0, "no name comes and goes within half a second (%d)" % blinks)
	quit(mini(bad, 1))
