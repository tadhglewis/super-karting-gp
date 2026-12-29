class_name Net
extends Node
## Racing with others. Every browser drives its own kart and tells where it is 20 times a second. The host's browser also drives the computer karts, and starts and ends the race.
## If the host goes, the room picks another, and that one takes over the computer karts where they are.

signal changed                       ## Who is here, or what the host chose
signal problem(why: String)
signal race_on(grid: Array, late: bool)
signal race_over

const SEATS := 8
var race: Race
var on := false
var open_to_all := false
var look := {}                       ## name, number, livery, style
var run := 0
var cfg := {laps = 5, long = false, level = 1, damage = true, cars = 6}
var racing := false
var _go := 0.0
var _lights := 0.0
var _since := 0.0
var _turn := 0
var _rolled := false
var _over := 0
var _away := {}
var _rooms: Array = []
var _rooms_told: JavaScriptObject
signal _rooms_in

func _ready() -> void:
	DevsListened.opened.connect(_opened)
	DevsListened.ended.connect(func(why: String) -> void:
		if on: on = false; racing = false; if why != "left": problem.emit(why))
	DevsListened.player_joined.connect(func(_p: Dictionary) -> void: changed.emit())
	DevsListened.player_left.connect(func(p: Dictionary, _w: String) -> void: _gone(p.id); changed.emit())
	DevsListened.host_changed.connect(func() -> void:
		if on and DevsListened.is_host: _take_over()
		changed.emit())
	DevsListened.share_changed.connect(func(_v: Dictionary) -> void: _shared())

func host() -> bool: return DevsListened.is_host
func here() -> Array: return DevsListened.players
func code() -> String: return DevsListened.code

func open(all: bool) -> void:
	open_to_all = all
	if all:
		var free := (await rooms()).filter(func(r: Dictionary) -> bool: return int(r.players) < int(r.maxPlayers))
		if free.size() > 0: enter(str(free[0].code)); return
	var why := await DevsListened.join({maxPlayers = SEATS, name = look.name})
	if why: problem.emit(why)

func enter(room := "") -> void:
	var o := {maxPlayers = SEATS, name = look.name}
	if room: o.code = room; o.create = false
	var why := await DevsListened.join(o)
	if why: problem.emit(why)

func leave() -> void: on = false; racing = false; DevsListened.leave()

## The add-on has no public rooms yet, so this asks the page itself.
func rooms() -> Array:
	if not DevsListened.available(): return []
	if _rooms_told == null: _rooms_told = JavaScriptBridge.create_callback(func(a: Array) -> void: _rooms = JSON.parse_string(str(a[0])); _rooms_in.emit()); JavaScriptBridge.get_interface("window").kartRooms = _rooms_told
	JavaScriptBridge.eval("DevsListened.publicRooms().then(r=>window.kartRooms(JSON.stringify(r)),()=>window.kartRooms('[]'))"); await _rooms_in; return _rooms

func _public(yes: bool) -> void:
	JavaScriptBridge.eval("DevsListened.room&&(DevsListened.room.%s)" % ("makePublic({laps:%d})" % cfg.laps if yes else "makePrivate()"))

func _opened() -> void:
	on = true; racing = false; run = 0; DevsListened.set_mine({look = look})
	if host():
		if open_to_all: _public(true)
		DevsListened.share({cfg = cfg, all = open_to_all})
	_shared(); changed.emit()

func set_cfg(c: Dictionary) -> void:
	cfg = c; if on and host(): DevsListened.share({cfg = cfg})

func set_look(l: Dictionary) -> void:
	look = l; if on: DevsListened.set_mine({look = look})

func _entry(p: Dictionary) -> Dictionary:
	var l: Variant = p.get("look"); var d: Dictionary = l if l is Dictionary else {}
	return {id = p.id, name = str(p.name).left(20), number = clampi(int(d.get("number", 7)), 0, 99), livery = clampi(int(d.get("livery", 0)), 0, 11), style = clampi(int(d.get("style", 0)), 0, 4)}

## The host starts: people first in a random order among the computer drivers.
func start() -> void:
	if not host(): return
	var grid := []; for p: Dictionary in here(): grid.append(_entry(p))
	var names := Race.NAMES.duplicate(); names.shuffle(); var k := 0
	while grid.size() < mini(int(cfg.cars), SEATS): grid.append({id = "c%d" % k, name = names[k], number = randi_range(2, 98), livery = (k * 5 + 3) % 12, style = k % 5}); k += 1
	grid.shuffle(); var go := DevsListened.now() + 5000.0; DevsListened.share({run = int(DevsListened.shared.get("run", 0)) + 1, over = 0, cfg = cfg, grid = grid, go = go, lights = go + randf_range(3000.0, 4200.0), all = open_to_all})

func _shared() -> void:
	if not on: return
	var s := DevsListened.shared
	if s.has("cfg") and not host(): cfg = s.cfg
	open_to_all = s.get("all", false)
	var n := int(s.get("run", 0))
	if n > 0 and s.has("grid"):
		if n != run and int(s.get("over", 0)) != n:
			var mine := _slot(s.grid, DevsListened.me.id)
			if mine >= 0: run = n; _go = s.go; _lights = s.lights; _rolled = false; racing = true; _over = 0; race_on.emit(s.grid, DevsListened.now() > _lights + 1500.0)
		elif n == run and racing: _regrid(s.grid)
		if int(s.get("over", 0)) == run and racing and _over != run: _over = run; race.finish_now(); race_over.emit()
	changed.emit()

static func _slot(grid: Array, id: String) -> int:
	for i in grid.size(): if grid[i].id == id: return i
	return -1

func _regrid(grid: Array) -> void:
	for i in mini(grid.size(), race.racers.size()):
		var r := race.racers[i]
		if r.id == grid[i].id: continue
		r.id = grid[i].id; r.name = grid[i].name; r.livery = grid[i].livery; r.number = grid[i].number; r.style = grid[i].style; r.view.colour(r.livery, r.style, r.number)
		if r.id.begins_with("c"): if host(): race.give_to_computer(r)
		else: r.who = Racer.REMOTE; r.ai = null
		if not r.id.begins_with("c") and r != race.me: r.who = Racer.REMOTE; r.ai = null

func _gone(id: String) -> void:
	if not host() or not racing: return
	var grid: Array = DevsListened.shared.get("grid", []).duplicate(true); var i := _slot(grid, id)
	if i >= 0: grid[i].id = "c9%d" % i; DevsListened.share({grid = grid})

func _take_over() -> void:
	race.judge = true
	for r in race.racers: if r.id.begins_with("c") and r.who == Racer.REMOTE: race.give_to_computer(r)
	if open_to_all: _public(true)
	if racing:   # Whoever left together with the old host
		var ids := here().map(func(p: Dictionary) -> String: return p.id)
		for r in race.racers: if not r.id.begins_with("c") and r.id not in ids: _gone(r.id)

## Someone new in the middle of a race gets the seat of a computer driver.
func _seat_latecomers() -> void:
	var s := DevsListened.shared
	if not racing or not s.has("grid") or int(s.get("over", 0)) == run or DevsListened.now() < _lights + 2000.0: return
	for p: Dictionary in here():
		_away[p.id] = int(_away.get(p.id, 0)) + 1 if p.get("away", false) else 0
		if _away[p.id] == 5: _gone(p.id); return     # A computer drives on for whoever lost the connection. Back again, they get a seat like any latecomer
		if _slot(s.grid, p.id) >= 0 or not p.has("look") or p.get("away", false): continue
		var grid: Array = s.grid.duplicate(true)
		for i in range(grid.size() - 1, -1, -1):
			if str(grid[i].id).begins_with("c") and not race.racers[i].finished: grid[i] = _entry(p); DevsListened.share({grid = grid}); return

func over() -> void:
	if host(): DevsListened.share({over = run})
	_over = run; race_over.emit()

func done() -> void: racing = false

static func pack(r: Racer, t: float) -> Array:
	var s := r.sim; var q := s.basis.get_rotation_quaternion(); var m := 100.0
	return [int(fmod(t, 1e9)), roundi(s.pos.x * m), roundi(s.pos.y * m), roundi(s.pos.z * m), roundi(q.x * 1000), roundi(q.y * 1000), roundi(q.z * 1000), roundi(q.w * 1000), roundi(s.vel.x * m), roundi(s.vel.z * m), roundi(s.spin.y * m), roundi(s.steer * m), roundi(s.throttle * 10), roundi(s.rpm / 50.0), roundi(r.done * 10), r.penalty, roundi(r.time * 1000) if r.finished else 0, roundi(s.bumper * 20), r.pit, roundi(minf(s.slip[2], 5.0) * 10), roundi(r.best_lap * 1000), 1 if r.out else 0, r.stops]

func _unpack(r: Racer, k: Array, delta: float) -> void:
	if k.size() < 23: return
	var s := r.sim; var age := clampf((fmod(DevsListened.now(), 1e9) - float(k[0])) / 1000.0, 0.0, 0.5); var v := Vector3(k[8] / 100.0, 0, k[9] / 100.0); var w: float = k[10] / 100.0
	var turn := w * age; var p := Vector3(k[1] / 100.0, k[2] / 100.0, k[3] / 100.0) + v.rotated(Vector3.UP, turn * 0.5) * age; var b := Basis(Vector3.UP, turn) * Basis(Quaternion(k[4] / 1000.0, k[5] / 1000.0, k[6] / 1000.0, k[7] / 1000.0).normalized()); v = v.rotated(Vector3.UP, turn)
	if absf(p.x) > 500.0 or absf(p.z) > 500.0 or v.length() > 60.0: return
	if p.distance_to(s.pos) > 5.0: s.pos = p; s.basis = b
	else: s.pos += v * delta; s.pos = s.pos.lerp(p, minf(delta * 9.0, 1.0)); s.basis = s.basis.slerp(b, minf(delta * 11.0, 1.0)).orthonormalized()
	s.vel = v; s.spin = Vector3(0, w, 0); s.steer = k[11] / 100.0; s.angle = lerpf(s.angle, s.steer * 0.40, minf(delta * 12.0, 1.0)); s.throttle = k[12] / 10.0; s.rpm = k[13] * 50.0; s.at = race.track.nearest(s.pos.x, s.pos.z, s.at)
	var f := v.dot(s.forward()); s.wheel_l = f / KartSim.RADIUS_F; s.axle = f / KartSim.RADIUS_R; s.bumper = k[17] / 20.0; r.pit = clampi(int(k[18]), 0, 4); s.held = r.pit == Racer.SERVICE; s.slip[2] = k[19] / 10.0; s.slip[3] = s.slip[2]
	for i in 4: s.load[i] = 450.0; s.ground[i] = race.track.surface(s.pos.x, s.pos.z)
	s.g_force = s.g_force.lerp(Vector3(-w * f / 9.81, 0, 0), 0.1)
	r.done = k[14] / 10.0 + v.length() * age; r.lap = maxi(floori(r.done / race.track.length) + 1, 0); r.penalty = int(k[15]); r.best_lap = k[20] / 1000.0; r.out = int(k[21]) == 1; r.stops = int(k[22])
	if int(k[16]) > 0: r.finished = true; r.time = k[16] / 1000.0; if race.closing < 0.0: race.closing = 40.0

## Runs just before the race moves on by a step.
func tick(delta: float) -> void:
	if not on or not racing: return
	var now := DevsListened.now()
	if not _rolled and now >= _go: _rolled = true; if race.phase == Race.WAITING: race.go()
	if race.phase == Race.ROLLING and now >= _lights: race.lights_out()
	if race.phase == Race.GREEN: var off := (now - _lights) / 1000.0 - race.time; race.time += off if absf(off) > 0.5 else off * 0.05
	var by := {}; var bots: Dictionary = {}
	for p: Dictionary in here():
		by[p.id] = p
		if p.isHost and not p.isMe and p.get("ai") is Dictionary: bots = p.ai
	for i in race.racers.size():
		var r := race.racers[i]
		if r.who != Racer.REMOTE: continue
		var k: Variant = bots.get(str(i)) if r.id.begins_with("c") else (by[r.id].get("k") if by.has(r.id) and int(by[r.id].get("r", 0)) == run else null)
		if k is Array and k.all(func(x: Variant) -> bool: return x is float or x is int): _unpack(r, k, delta)
	_since += delta
	if _since < 0.05: return
	_since = 0.0; _turn += 1; var mine := {r = run, k = pack(race.me, now)}
	if host():
		if _turn % 2 == 0:
			var a := {}; for i in race.racers.size(): if race.racers[i].who == Racer.COMPUTER: a[str(i)] = pack(race.racers[i], now)
			mine.ai = a
		if _turn % 20 == 0: _seat_latecomers()
	DevsListened.set_mine(mine)
