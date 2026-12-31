extends SceneTree
## godot --headless -s test/craft.gd: who the bots are. Everybody is in the list, a field always has someone very good and someone bad, and every browser in a room comes to the same answer.
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func field(names: Array) -> Array: return names.map(func(n: String) -> Racer: var r := Racer.new(); r.name = n; return r)
func _init() -> void:
	check(Race.NAMES.all(func(n: String) -> bool: return Craft.ALL.has(n)) and Season.PEOPLE.keys().all(func(n: String) -> bool: return Craft.ALL.has(n)), "every driver is good at something")
	check(Craft.ALL.values().all(func(c: Dictionary) -> bool: return Track.ALL.has(c.home) and Track.ALL.has(c.never) and c.home != c.never), "and knows a track that there is")
	var t := Track.new(); var city := Track.new("new_orleans"); var aces := true; var slow := true; var first := {}; var moved := false; var near := true
	for n in 60:
		seed(n); var names := Race.NAMES.duplicate(); names.shuffle(); names = names.slice(0, 7); var a := field(names); Craft.cast(a, t, n); names.reverse(); var b := field(names); Craft.cast(b, t, n); b.reverse()
		var paces := a.map(func(r: Racer) -> float: return r.talent); aces = aces and paces.max() >= Craft.ACE; slow = slow and paces.min() <= Craft.LAST
		for i in 7: near = near and a[i].talent == b[i].talent and a[i].rank == b[i].rank
		var best: Racer = a.filter(func(r: Racer) -> bool: return r.rank == 0.0)[0]; first[best.name] = true
		var c := field(names); c.reverse(); Craft.cast(c, city, n); moved = moved or c.filter(func(r: Racer) -> bool: return r.rank == 0.0)[0].name != best.name
	check(aces, "there is always someone very good"); check(slow, "and someone bad"); check(first.size() > 5, "but not always the same one: %d different ones in 60 races" % first.size()); check(moved, "nor the same one on every track"); check(near, "every browser says the same, in any order")
	var one := field(["Nobody"]); Craft.cast(one, t, 1); check(one[0].rank == 0.0, "a player whose kart a bot takes over is no problem")
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
