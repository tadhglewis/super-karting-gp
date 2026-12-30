extends SceneTree
## godot --headless --fixed-fps 60 -s test/lineup.gd: people come into a room, change their colours, get the track and leave. Its page and the karts behind it must follow
var main: Node
var dl: Node
var bad := 0
func check(ok: bool, what: String) -> void: print("  ", "ok    " if ok else "FAIL  ", what); bad += int(not ok)
func wait(secs: float) -> void: for i in int(secs * 60): await process_frame
func person(n: String, me := false, host := false, look: Variant = {number = 7, livery = 0, style = 0}) -> Dictionary:
	var p := {id = n, name = n, isMe = me, isHost = host, away = false, t = main.track.id, v = Net.VERSION}
	if look: p.look = look
	return p
func cards() -> Array:
	for i: Menu.Item in main.menu._items: if i.kind == "lineup": return i.ids
	return []
func names() -> Array: return cards().map(func(e: Dictionary) -> String: return e.name)
func karts() -> Array: var k: Array = main.lineup._karts.keys(); k.erase("Ada"); k.sort(); return k
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; root.size = Vector2i(1280, 720); main = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	dl = main.net.dl; dl.players = [person("Ada", true, true)]; dl.me = dl.players[0]; dl.is_host = true; dl.code = "QK7TD"; dl.shared = {cfg = main.net.cfg}; main.net.on = true; main.net.open_to_all = false; main._room_page(); await wait(0.6)
	check(names() == ["Ada"] and karts() == [] and cards()[0].said == "Host", "alone: one name, and no other kart")
	dl.players.append(person("Ben")); dl.players.append(person("Cat", false, false, null)); main.net.changed.emit(); await wait(0.6)
	check(names() == ["Ada", "Ben", "Cat"] and karts() == ["Ben", "Cat"], "two came: they are in the list, with a kart each")
	var paint := cards().map(func(e: Dictionary) -> int: return e.livery); check(paint[0] != paint[1] and paint[1] != paint[2] and paint[0] != paint[2], "nobody has the same colours, though all chose red"); check(cards()[2].said == "Joining", "who has not said how they look is coming in")
	dl.players[2].look = {number = 44, livery = 5, style = 1}; dl.players[2].t = "elsewhere"; await wait(0.6)
	check(cards()[2].number == 44 and cards()[2].livery == 5 and cards()[2].said == "Loading", "the page follows by itself when somebody has chosen their kart")
	dl.players[2].t = main.track.id; dl.players[1].away = true; await wait(0.6); check(cards()[2].said == "" and cards()[1].said == "Away", "and when they have the track, or are away")
	var a: Vector3 = main.lineup._karts.Ben.view.position; var b: Vector3 = main.lineup._karts.Cat.view.position; var me: Vector3 = main.show_kart.position; check(minf(a.distance_to(b), minf(a.distance_to(me), b.distance_to(me))) > 1.4, "no kart stands in another")
	dl.players.remove_at(1); main.net.changed.emit(); await wait(0.6); check(names() == ["Ada", "Cat"] and karts() == ["Cat"], "Ben left: no name and no kart")
	for i in 18: dl.players.append(person("P%02d" % i))
	main.net.changed.emit(); await wait(1.0); check(cards().size() == 20 and karts().size() == 19, "a full room of 20")
	dl.shared.line = ["P03", "Ada", "Cat"]; dl.shared.run = 1; dl.shared.over = 1; main.net.changed.emit(); await wait(0.6); check(names().slice(0, 3) == ["P03", "Ada", "Cat"] and cards()[1].said.begins_with("P2"), "after the qualifying it is the order on the grid")
	main.net.on = false; main.home(); await wait(0.2); check(karts() == [], "out of the room: the karts are gone")
	print("DONE ", "with %d FAIL" % bad if bad else "ok"); quit(int(bad > 0))
