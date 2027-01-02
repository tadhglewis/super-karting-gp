class_name FakeLink
extends Node
## Stands in for the DevsListened add-on: one player's connection to a FakeRoom. Messages arrive in order, as over a WebSocket, so a lost packet holds up everything behind it.

signal opened
signal player_joined(player: Dictionary)
signal player_left(player: Dictionary, why: String)
signal player_away(player: Dictionary)
signal player_back(player: Dictionary)
signal message(name: String, data: Variant, player: Dictionary)
signal share_changed(values: Dictionary)
signal host_changed
signal went_offline
signal back_online
signal ended(why: String)
signal _joined(why: String)

var room: FakeRoom
var id := ""
var delay := 0.05          ## Seconds one way
var jitter := 0.01
var loss := 0.0            ## How many messages wait for one that got lost
var code := "FAKES"
var link := ""
var is_host := false
var players: Array = []
var me: Dictionary = {}
var shared: Dictionary = {}
var down_bytes := 0
var _ahead := 0.0
var clock_off := 0.0       ## This computer's clock is wrong by this many ms
var _up_at := 0.0
var _down_at := 0.0
var _changed := {}
var _flushed := 0.0
var _open := false
var _waiting: Array = []
var _mine := {}
var rng := RandomNumberGenerator.new()

func available() -> bool: return true
func _local() -> float: return room.time * 1000.0 + clock_off
func now() -> float: return _local() + _ahead

func _trip() -> float: return delay + absf(rng.randfn(0.0, jitter)) + (maxf(delay * 3.0, 0.2) if rng.randf() < loss else 0.0)
func up(m: Dictionary) -> void:
	if not _open: if m.t == "say": _waiting.append(m); return
	_up_at = maxf(_up_at, room.time + _trip()); var copy: Dictionary = JSON.parse_string(JSON.stringify(m)); room.later(_up_at, func() -> void: room.take(id, copy))
func down(m: Dictionary) -> void:
	var text := JSON.stringify(m); room.bytes += text.length(); down_bytes += text.length()
	_down_at = maxf(_down_at, room.time + _trip()); var copy: Dictionary = JSON.parse_string(text); var line := _line; room.later(_down_at, func() -> void: if line == _line: _hear(copy))
var _line := 0             ## Goes up when the connection drops, so what was on its way never arrives

func join(o := {}) -> String:
	if self not in room.links: room.links.append(self)
	room.later(room.time + _trip() * 3.0, func() -> void: room.join(self, str(o.get("name", id)), {}))
	return await _joined
func play_online(o := {}) -> String:
	var why: String = await join(o)
	if why == "" and is_host: up({t = "public", d = o.get("about", {})})
	return why

## The connection drops for a while. The game doesn't know at once.
func drop(secs: float) -> void:
	_open = false; _line += 1; room.away(id); went_offline.emit()
	room.later(room.time + secs, func() -> void: _down_at = 0.0; _up_at = 0.0; room.join(self, id, {}))
## The page is closed for good, without a word.
func close() -> void: _open = false; _line += 1; room.away(id); room.links.erase(self)

func set_mine(values: Dictionary) -> void:
	var v: Dictionary = values.duplicate(true); _changed.merge(v, true); _mine.merge(v, true)
	if me: me.merge(v, true)
func share(values: Dictionary) -> void:
	if not is_host: return
	var v: Dictionary = JSON.parse_string(JSON.stringify(values))
	for k: String in v: shared[k] = v[k]; up({t = "state", k = k, v = v[k]})
	share_changed.emit(v)
func send(name: String, data: Variant = null, to: Variant = null) -> void: up({t = "say", n = name, d = data, to = to})
func make_host(who: String) -> void: up({t = "host", id = who})
func kick(who: String) -> void: up({t = "kick", id = who})
func leave() -> void: up({t = "bye"}); _open = false; _line += 1; room.links.erase(self); players = []; ended.emit("left")
func flush() -> void:
	if not _open or room.time - _flushed < FakeRoom.FLUSH: return
	_flushed = room.time
	if _changed: up({t = "me", d = _changed}); _changed = {}

func _player(w: Dictionary) -> Dictionary:
	var p: Dictionary = w.me.duplicate(); p.merge({id = w.id, name = w.name, away = w.away, role = "player", isMe = w.id == id, isHost = false}, true); return p
func _find(who: String) -> Dictionary:
	for p: Dictionary in players: if p.id == who: return p
	return {}
func _hosts(who: String) -> void: is_host = who == id; for p: Dictionary in players: p.isHost = p.id == who
func _hear(m: Dictionary) -> void:
	match m.t:
		"refused": _joined.emit(m.why)
		"hello":
			var first := players.is_empty(); var was := players.map(func(p: Dictionary) -> String: return p.id); var before := is_host
			players = m.people.map(_player); shared = m.state; _open = true; _ahead = float(m.now) - _local(); _hosts(m.host); me = _find(id)
			if first: _joined.emit(""); opened.emit(); for p: Dictionary in players: player_joined.emit(p)
			else:
				me.merge(_mine, true); _changed = _mine.duplicate(true); back_online.emit(); share_changed.emit(shared)
				for p: Dictionary in players: if p.id not in was: player_joined.emit(p)
				if before != is_host: host_changed.emit()
			for w: Dictionary in _waiting: up(w)
			_waiting.clear()
		"join": players.append(_player(m.who)); player_joined.emit(players.back())
		"left": var p := _find(m.id); players.erase(p); if p: player_left.emit(p, m.why)
		"away": var p := _find(m.id); if p: p.away = true; player_away.emit(p)
		"back": var p := _find(m.id); if p: p.away = false; player_back.emit(p)
		"me": var p := _find(m.id); if p: p.merge(m.d, true)
		"state": shared[m.k] = m.v; share_changed.emit({m.k: m.v})
		"say": var p := _find(m.id); message.emit(m.n, m.d, p if p else {id = m.id})
		"host": _hosts(m.id); host_changed.emit()
		"over": players = []; _open = false; ended.emit(m.why)
