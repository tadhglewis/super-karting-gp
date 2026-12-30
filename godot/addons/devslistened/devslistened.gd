extends Node
## Devs Listened multiplayer for Godot web games, with the same calls as the JavaScript SDK.
## The guide: https://devslistened.tadhglewis.com/multiplayer/godot
##
## The plugin in addons/devslistened sets this up. Without it, add this file as an autoload called DevsListened,
## and the SDK to Head Include in the web export:
##     <script src="https://devslistened.tadhglewis.com/sdk/v1/multiplayer.js"></script>
##
##     DevsListened.player_joined.connect(func(player): add_car(player.id, player.name))
##     var problem: String = await DevsListened.join({maxPlayers = 8})
##     if problem: show_menu(problem)

## You're in a room. With with_friends, this is when friends start to play together.
signal opened
## Runs for everyone who is here when you join, and for each player after that. A TV isn't a player.
signal player_joined(player: Dictionary)
## They're gone for good. why is left, gone or removed.
signal player_left(player: Dictionary, why: String)
## Their connection dropped, or their phone locked. Their seat is kept for two minutes.
signal player_away(player: Dictionary)
signal player_back(player: Dictionary)
## Somebody called send(). player has at least an id.
signal message(name: String, data: Variant, player: Dictionary)
## Runs for each thing that is in the room, and for each one the host places after that. For the host too.
signal thing_placed(id: String, values: Dictionary)
## The host took it out of the room.
signal thing_removed(id: String)
## The host shared something. shared has everything.
signal share_changed(values: Dictionary)
## The host shows us something else.
signal view_changed(view: Variant)
## Someone else is the host now.
signal host_changed
## Our own connection dropped, and came back. Everything we send meanwhile waits.
signal went_offline
signal back_online
## The room is over for us. why is left, removed, host-left, ended, moved or offline.
signal ended(why: String)

## A player's own fields, which set_mine can't write over.
const OWN := ["id", "name", "role", "away", "isMe", "isHost"]

signal _joined(problem: String)
signal _answered(question: int, answers: Dictionary)

const BRIDGE := """
window.__dlGodot = (tell) => {
  const DL = window.DevsListened, early = []
  let room = null
  const say = (kind, ...rest) => tell(JSON.stringify([kind, ...rest]))
  const inBase64 = (bytes) => { let text = ''; for (let at = 0; at < bytes.length; at += 32768) text += String.fromCharCode(...bytes.subarray(at, at + 32768)); return btoa(text) }
  const plain = (p) => p && ({ ...p, isMe: p.isMe, isHost: p.isHost })
  const now = () => ({ code: room.code, link: room.link, me: plain(room.me), isHost: room.isHost, players: room.players.map(plain), shared: room.shared, view: room.view ?? null, ahead: room.now() - Date.now() })
  const later = (run) => { room ? run() : early.push(run) }
  const enter = (it) => {
    room = it
    // A TV isn't a player, except in what is said about its connection.
    const tellOf = (event) => (p, why) => { if (event === 'away' || event === 'back' || p.role !== 'screen') say(event, now(), plain(p), why) }
    for (const event of ['join', 'leave', 'away', 'back']) room.on(event, tellOf(event))
    for (const event of ['offline', 'online', 'host']) room.on(event, () => say(event, now()))
    room.on('share', (values) => say('share', now(), values))
    room.on('change', () => say('change', now()))
    room.on('*', (name, data, from) => ArrayBuffer.isView(data) ? say('bytes', name, inBase64(data), plain(from)) : say('message', name, data ?? null, plain(from)))
    room.on('end', (why) => { room = null; say('end', why) })
    say('open', now())
    room.onThing((thing) => { say('placed', thing.id, thing); return () => say('removed', thing.id) })
    room.on('view', () => say('view', now()))
    // What was set before this isn't in what we told yet.
    if (early.length) { for (const run of early.splice(0)) run(); say('change', now()) }
  }
  return {
    join(options) { early.length = 0; room = null; DL.join(JSON.parse(options)).then(enter, (error) => { console.error(error); say('failed', error.reason ?? 'refused') }) },
    playOnline(options) { early.length = 0; room = null; DL.playOnline(JSON.parse(options)).then(enter, (error) => { console.error(error); say('failed', error.reason ?? 'refused') }) },
    withFriends(options) { DL.withFriends(JSON.parse(options), enter, (error) => { console.error(error); say('end', error.reason ?? 'refused') }) },
    setMine(values) { later(() => room.set(JSON.parse(values))) },
    share(values) { later(() => room.share(JSON.parse(values))) },
    send(name, data, to) { later(() => room.send(name, JSON.parse(data), JSON.parse(to) ?? undefined)) },
    sendBytes(name, data, to) { later(() => room.send(name, Uint8Array.from(atob(data), (letter) => letter.charCodeAt(0)), JSON.parse(to) ?? undefined)) },
    place(id, values) { later(() => room.place(id, JSON.parse(values))) },
    remove(id) { later(() => room.remove(id)) },
    smoothThings() { return JSON.stringify(Object.fromEntries((room?.things ?? []).map((thing) => [thing.id, Object.fromEntries(Object.keys(thing).map((key) => [key, thing.smooth[key]]))]))) },
    show(view, to) { later(() => room.show(JSON.parse(view), JSON.parse(to) ?? undefined)) },
    ask(id, question, to) { later(() => room.ask(JSON.parse(question), JSON.parse(to) ?? undefined).then((answers) => say('answers', id, answers))) },
    smooth(id) { return JSON.stringify(Object.fromEntries(Object.keys(room?.find(id) ?? {}).map((key) => [key, room.find(id).smooth[key]]))) },
    kick(id) { later(() => room.kick(id)) },
    leave() { DL.room?.leave() },
    invite() { return DL.invite() },
    enterCode() { return DL.enterCode() },
  }
}
"""

## Five letters that friends can type.
var code := ""
## What a QR code should hold.
var link := ""
## Whether our browser runs the game. It can change, so check it each time.
var is_host := false
## Everyone who plays, with an id, name, role, away, isMe, isHost and whatever they set.
var players: Array = []
## Ourselves, in the same way.
var me: Dictionary = {}
## What the host has shared.
var shared: Dictionary = {}
## What the host shows us.
var view: Variant = null

var _bridge: JavaScriptObject
var _tell: JavaScriptObject
var _ahead := 0.0
var _questions := 0

## False outside a web export with the SDK, such as in the Godot editor. Then every call does nothing.
func available() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.eval("Boolean(window.DevsListened)", true)

## Joins the room this player was invited to, goes back to the one from before a reload, or opens a new one.
## Gives "" once it's open, or why it couldn't, such as "full" or "not-found". The options are those of the JavaScript SDK.
func join(options := {}) -> String:
	if not _start():
		return "offline"
	_bridge.join(JSON.stringify(options))
	return await _joined

## For a game you can also play alone. Adds "Invite to play" to the site's menu. player_joined runs once friends play.
func with_friends(options := {}) -> void:
	if _start():
		_bridge.withFriends(JSON.stringify(options))

## Plays with strangers: joins the fullest public room with space, or opens one. Gives "" or a reason, like join.
## about is what the list says about a room this opens, such as {about = {map = "desert"}}.
func play_online(options := {}) -> String:
	if not _start():
		return "offline"
	_bridge.playOnline(JSON.stringify(options))
	return await _joined

## Puts something in the room that is nobody's own, such as a ball or an enemy, or changes it. Call it every frame if
## you like: it sends what changed, 20 times a second. Only the host can.
func place_thing(id: String, values: Dictionary) -> void:
	if _bridge:
		_bridge.place(id, JSON.stringify(values))

## Takes a thing out of the room. Only the host can.
func remove_thing(id: String) -> void:
	if _bridge:
		_bridge.remove(id)

## Everything the host has placed, by its id, with numbers that glide from one to the next. For drawing in _process.
func smooth_things() -> Dictionary:
	return JSON.parse_string(_bridge.smoothThings()) if _bridge else {}

## Your position, score and so on, as set() is Godot's own. It sends what changed, 20 times a second.
func set_mine(values: Dictionary) -> void:
	# At once in me and players too. The room only tells us what others set.
	for player: Dictionary in ([me] + players if me else []):
		if player.isMe:
			for key: String in values:
				if values[key] == null: player.erase(key)
				elif key not in OWN: player[key] = values[key]
	if _bridge:
		_bridge.setMine(JSON.stringify(values))

## What the whole room needs, also those who join later. Only the host can.
func share(values: Dictionary) -> void:
	if _bridge:
		_bridge.share(JSON.stringify(values))

## Something that happens once. To everyone else, or to an id, a list of ids or "host". A PackedByteArray stays one.
func send(name: String, data: Variant = null, to: Variant = null) -> void:
	if _bridge and data is PackedByteArray:
		_bridge.sendBytes(name, Marshalls.raw_to_base64(data), JSON.stringify(to))
	elif _bridge:
		_bridge.send(name, JSON.stringify(data), JSON.stringify(to))

## What a player sees, such as a phone's buttons. They have it again after a reload. Only the host can.
func show(what: Variant, to: Variant = null) -> void:
	if _bridge:
		_bridge.show(JSON.stringify(what), JSON.stringify(to))

## Asks everyone, or only some, and gives the answers by player id. Someone who leaves isn't in them.
##     var answers: Dictionary = await DevsListened.ask({text = "Best pet?", options = ["Cat", "Dog"], seconds = 20})
func ask(question: Dictionary, to: Variant = null) -> Dictionary:
	if not _bridge:
		return {}
	_questions += 1
	var mine := _questions
	_bridge.ask(mine, JSON.stringify(question), JSON.stringify(to))
	while true:
		var it: Array = await _answered
		if it[0] == mine:
			return it[1]
	return {}

## What a player set, with numbers that glide from one to the next. For drawing other players in _process.
func smooth(id: String) -> Dictionary:
	return JSON.parse_string(_bridge.smooth(id)) if _bridge else {}

## The time in milliseconds, the same for everyone. Share when something ends, not how long is left.
func now() -> float:
	return Time.get_unix_time_from_system() * 1000.0 + _ahead

## Removes a player for good. Only the host can.
func kick(id: String) -> void:
	if _bridge:
		_bridge.kick(id)

## Gives up our seat. The room goes on without us.
func leave() -> void:
	if _bridge:
		_bridge.leave()

## Opens the site's invite sheet. False when the game isn't played on the site, so show the code yourself.
func invite() -> bool:
	return _bridge.invite() if _bridge else false

## Opens the site's sheet to type a friend's code, for a button of your own. The site's menu has it already, so you don't
## need one. False when the game isn't played on the site.
func enter_code() -> bool:
	return _start() and _bridge.enterCode()

func _start() -> bool:
	if _bridge:
		return true
	if not available():
		push_warning("DevsListened: multiplayer only works in a web export, with the add-on turned on or the SDK in Head Include.")
		return false
	JavaScriptBridge.eval(BRIDGE, true)
	_tell = JavaScriptBridge.create_callback(_hear)
	_bridge = JavaScriptBridge.get_interface("window").__dlGodot(_tell)
	return true

func _update(it: Dictionary) -> void:
	code = it.code
	link = it.link
	me = it.me
	is_host = it.isHost
	players = it.players
	shared = it.shared
	view = it.view
	_ahead = it.ahead

func _hear(args: Array) -> void:
	var it: Array = JSON.parse_string(str(args[0]))
	if it.size() > 1 and it[1] is Dictionary and it[1].has("players"):
		_update(it[1])
	match it[0]:
		"open":
			_joined.emit("")
			opened.emit()
			for player in players:
				player_joined.emit(player)
		"failed":
			_joined.emit(it[1])
		"join": player_joined.emit(it[2])
		"leave": player_left.emit(it[2], it[3])
		"away": player_away.emit(it[2])
		"back": player_back.emit(it[2])
		"message": message.emit(it[1], it[2], it[3])
		"bytes": message.emit(it[1], Marshalls.base64_to_raw(it[2]), it[3])
		"placed": thing_placed.emit(it[1], it[2])
		"removed": thing_removed.emit(it[1])
		"share": share_changed.emit(it[2])
		"view": view_changed.emit(view)
		"host": host_changed.emit()
		"offline": went_offline.emit()
		"online": back_online.emit()
		"answers": _answered.emit(int(it[1]), it[2])
		"end":
			players = []
			ended.emit(it[1])
