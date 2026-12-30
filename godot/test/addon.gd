extends SceneTree
## godot --headless --path godot -s test/addon.gd: the DevsListened add-on knows at once what this player set, without waiting for word from the room. The host starts a race from that, so it would leave itself out otherwise. Prints FAIL for what isn't as it should
func _init() -> void:
	var dl: Node = load("res://addons/devslistened/devslistened.gd").new(); var bad := 0
	dl.set_mine({t = "a"})      # Before there is a room
	var me := {id = "ada", name = "Ada", role = "player", away = false, isMe = true, isHost = true, t = "a", w = 1}; var ben := {id = "ben", name = "Ben", role = "player", away = false, isMe = false, isHost = false, t = "b"}
	dl._update({code = "FAKES", link = "", me = me.duplicate(), isHost = true, players = [me, ben], shared = {}, view = null, ahead = 0})
	dl.set_mine({t = "b", w = null, id = "x"})
	for it: Array in [[dl.me.t == "b" and dl.players[0].t == "b", "a new value is there"], [not dl.me.has("w") and not dl.players[0].has("w"), "null takes one away"], [dl.players[0].id == "ada", "the id stays"], [dl.players[1] == ben, "nothing changes for others"]]:
		print("  ", "ok    " if it[0] else "FAIL  ", it[1]); bad += int(not it[0])
	print("DONE ", "with %d FAIL" % bad if bad else "ok"); dl.free(); quit()
