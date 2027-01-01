extends SceneTree
## godot --headless -s test/feud.gd: one bot runs into another, near me. Do they fall out, only the two of them, does it end, and does it leave me out of it?
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func _init() -> void:
	seed(5); var t := Track.new(); var w := World.new(); root.add_child(w); w.track = t; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json")); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], t.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(t, w); r.laps = 4; r.level = 2; var told := []; r.said.connect(func(k: String, m: Dictionary) -> void: if k in ["feud", "feud_back", "feud_even", "grudge", "payback"]: told.append([k, m, r.time]))
	for i in 6: r.add(Racer.ME if i == 2 else Racer.COMPUTER, "ME" if i == 2 else Race.NAMES[i], i + 3, i, i)
	r.line_up(); r._make_ai(r.me); r.go(); while r.time < 15.0: r.step(1.0 / 60)
	var bots := r.racers.filter(func(q: Racer) -> bool: return q != r.me); told.clear(); r.temper.clear()
	r.temper.struck(bots[0], bots[1], 1.5); check(told.is_empty(), "a rub is nothing")
	r.temper.struck(bots[0], bots[1], 3.0); check(told.size() == 1 and told[0][0] == "feud" and told[0][1].name == bots[1].name and told[0][1].with == bots[0].name, "a hit is"); check(r.temper.feud() == bots[1], "the one who was hit is after the other")
	r.temper.struck(bots[2], bots[3], 4.0); r.temper.struck(bots[1], bots[0], 4.0); check(told.size() == 1, "and nobody else joins in")
	check(r.temper.threat(bots[1], r.me) == 0, "it isn't about me"); var from := r.time
	while r.temper.feud() and r.time < from + 200.0: r.step(1.0 / 60)
	check(r.time - from < 120.0, "it ends by itself: after %.0f s" % (r.time - from)); r.temper.struck(bots[2], bots[3], 4.0); check(r.temper.feud() == null, "and then there is peace for a while")
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
