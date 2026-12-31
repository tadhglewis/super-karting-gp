class_name Site
extends RefCounted
## All that the game asks of Devs Listened, where it is played: the player's save, their name, and rooms to race in. Nothing else in the game names the add-on, and net.gd does what happens in a room.
## The game works without the site too, such as in a desktop app: then the add-on keeps the save in a file on the device, and there is nobody to race online.

static func _add_on() -> Node: return (Engine.get_main_loop() as SceneTree).root.get_node("DevsListened")

## Whether there can be rooms.
static func online() -> bool: return _add_on().available()
static func rooms() -> Node: return _add_on()

## The save, or null for a new player. `before` is what this device had before there were saves on accounts.
static func load_save(before: Variant) -> Variant: return await _add_on().load_save({before = before})
## `where` says which save it is, in a list of them.
static func save(it: Dictionary, where := "") -> void: _add_on().save(it, {name = where} if where else {})

## The name of their account, or the one they typed on the page that invited them. "" for a guest, and outside the site.
static func player() -> String: var n: Variant = JavaScriptBridge.eval("window.DevsListened?.name||''") if OS.has_feature("web") else ""; return str(n) if n else ""

## The public rooms there are now: {code, players, maxPlayers}. The add-on has no call for it.
static func public_rooms() -> Array:
	if not online(): return []
	var got := []; var hear := JavaScriptBridge.create_callback(func(a: Array) -> void: got.append(JSON.parse_string(str(a[0])))); JavaScriptBridge.get_interface("window").kartRooms = hear
	JavaScriptBridge.eval("DevsListened.publicRooms().then(r=>window.kartRooms(JSON.stringify(r)),()=>window.kartRooms('[]'))")
	while got.is_empty(): await (Engine.get_main_loop() as SceneTree).process_frame
	return got[0] if got[0] is Array else []
