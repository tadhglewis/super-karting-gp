class_name Net
extends Node
## Racing with others. Every browser drives its own kart, at once and without waiting for anyone, and tells where it is 20 times a second.
## The host's browser also drives the computer karts, gives out the seats, and starts and ends the race. If the host goes, the room picks another, and that one takes over the computer karts where they are.
##
## How it stays fair with a delay (test/net measures all of this):
## - far_kart.gd shows the others where they are now, not where they were when they said so. Those near you run the same physics as your own kart, with the pedals and the wheel as they last were.
## - When two karts touch, each browser works out its own half at once. Then both tell each other what they saw, and make up the difference (`_took_hit`).
## - Nobody can touch a kart whose player went silent. It drives on by itself and lets others through until they are back.
## What others send is never trusted blindly: see FarKart.believe and `_took_hit`.

signal changed                       ## Who is here, or what the host chose
signal problem(why: String)
signal taken                         ## The site took us out of the room, such as when the friends we are with go to another one
signal race_on(grid: Array, late: bool)
signal race_over
signal news(what: String, more: String)

const SEATS := 20                     ## People in a room
const COMPANY := 8                   ## Karts in a public race while there are fewer people than that. Each new player takes the place of a computer
const KARTS := 20                    ## On the grid, with the computer drivers
const SEND := 0.05                   ## Seconds between two times that we tell where we are
const CROWD := 8                     ## With more people than this, everyone tells it half as often. The room server passes each word on to all others, so 20 people are 6 times the work of 8
const BACK := 10000.0                 ## The result waits this many ms for someone who lost their connection, as they may have finished themselves
const SILENT := 3000.0               ## A computer takes over a kart after this many ms without a word
const BREAK := 14000.0               ## Between two public races
const TO_GRID := 9000.0              ## Between the qualifying and its race, in ms
const IDLE := 12.0                   ## Seconds without touching anything until the kart drives itself
const LEAVE := 60.0                  ## And until someone in a public race gives up the seat
const STEPS := 12                    ## In one frame. Nobody waits for a slow device here, so it has to keep up from 5 frames a second on
const HIT := 0.35                    ## m/s. Smaller touches aren't worth a message
const SOFT := 0.06                   ## m/s. And so are many small ones together that don't even reach this
const LIGHT := 1.5                   ## m/s. Word of a push like this can come when we have parted already. Then it's let go, or you'd be pushed by nobody
const SAME := 350.0                  ## Two screens see the same touch at most this many ms apart
var dl: Node                         ## The connection: the DevsListened add-on, or a stand-in in tests
var race: Race
var on := false
var open_to_all := false
var look := {}                       ## name, number, livery, style
var run := 0
const PLAIN := {laps = 3, long = false, level = 2, damage = true, cars = 0, track = Track.FIRST, sky = 0, hour = 0, gears = false, quali = false, safety = true}
const VERSION := 4                   ## Goes up when a page from before can't take part in every race any more
var cfg := PLAIN.duplicate()
var track := Track.FIRST             ## The one this device has ready. Nobody gets a kart on a track that they haven't loaded
var seed_ := 0                       ## For what has to come out the same on every screen, such as the weather. Made of the start time: a value of its own can arrive after the race has begun
var part := 0                         ## 1 when what is on is the qualifying. Its order is `line` in the shared state until the race starts from it, so that a new host can go on too
var starts_by := 0.0                 ## The host pressed start, and waits no longer than this for those who are still loading
var racing := false                  ## I have a kart in the race that is on
var auto := false                    ## My kart drives itself, until I touch something
var late_car := {}                   ## The kart that a latecomer takes over, as it is
var _go := 0.0
var _lights := 0.0
var _since := 0.0
var _told := 0.0
var _turn := 0
var _rolled := false
var _over := 0
var _far := {}                       ## Racer to FarKart
var _out := {}                       ## Hits to tell others about
var _where := {}                     ## Racer to where it was in the last second: [time, place]
var _off := 0.0                      ## What to add to the clock of the add-on to get the host's
var _off_to := 0.0
var _pings: Array = []               ## [round trip, offset] of the last ones
var _ping_in := 0.0
var _duty_in := 0.0
var _merge_in := 0.0
var _last := 0.0
var _clock := 0.0                    ## The time of this step of the race, see `_steady`
var _own := {}                       ## Player whose seat a computer has to the last they said themselves
var _liars := {}                     ## Player to how much they said that can't be true
var _asleep := false                 ## The page stood still for so long that a computer has my kart
var _still := 0.0
var _hands := Vector3.ZERO
var _auto_for := 0.0
var _probe := KartSim.new()

func _ready() -> void:
	if dl == null: dl = Site.rooms()
	dl.opened.connect(_opened)
	dl.ended.connect(func(why: String) -> void:
		var was := on; on = false; racing = false
		if why != "left": problem.emit(why)
		elif was: taken.emit())
	dl.player_joined.connect(func(_p: Dictionary) -> void: changed.emit())
	dl.player_left.connect(func(p: Dictionary, _w: String) -> void: _gone(p); changed.emit())
	dl.host_changed.connect(_host_changed)
	dl.share_changed.connect(func(_v: Dictionary) -> void: _shared())
	dl.message.connect(_message)
	dl.went_offline.connect(func() -> void: if on: news.emit("CONNECTION LOST", "Keep driving, you'll be back in a moment"))
	dl.back_online.connect(func() -> void: if on: _pings.clear(); _ping_in = 0.0; news.emit("BACK ONLINE", ""))

func host() -> bool: return dl.is_host
func here() -> Array: return dl.players
func code() -> String: return dl.code
func with_computers() -> bool: return int(cfg.cars) > 1
## A race is on in this room, with or without me.
func busy() -> bool: var s: Dictionary = dl.shared; return on and int(s.get("run", 0)) > 0 and int(s.get("over", 0)) != int(s.run)
## Seconds until the next public race. 0 when there is none planned.
func next_in() -> float: return maxf((float(dl.shared.get("next", 0.0)) - now()) / 1000.0, 0.0) if on and (open_to_all or lined_up()) and not busy() else 0.0
## The qualifying is over, and its race comes by itself.
func lined_up() -> bool: return on and dl.shared.get("line") is Array and not dl.shared.line.is_empty() and not busy()

func _options() -> Dictionary:
	var o := {maxPlayers = SEATS, runHidden = true}; if look.get("name"): o.name = look.name      # Without one, the name they have on the site
	return o
## Once, when the game starts: joins the room of an invite, or the one from before the page was loaded again.
func welcome() -> void: dl.with_friends(_options())
func open(all: bool) -> void:
	open_to_all = all; var o := _options()
	if all: cfg = PLAIN.merged({cars = COMPANY}, true)
	var why := ""
	if all: why = await dl.play_online(o)
	else: why = await dl.join(o)
	if why: problem.emit(why)

func enter(room := "") -> void:
	var o := _options(); open_to_all = false
	if room: o.code = room; o.create = false
	var why: String = await dl.join(o)
	if why: problem.emit(why)

func leave() -> void: on = false; racing = false; dl.leave()

func _opened() -> void:
	on = true; racing = false; run = 0; _off = 0.0; _off_to = 0.0; _pings.clear(); _ping_in = 0.0; _last = now(); _merge_in = 3.0
	dl.set_mine({look = look, s = 1, t = track, v = VERSION}); starts_by = 0.0
	if dl.shared.get("cfg") is Dictionary: cfg = PLAIN.merged(dl.shared.cfg, true)      # Also for a host whose page was loaded again
	if host():
		if int(dl.shared.get("run", 0)) == 0: dl.share({cfg = cfg, all = open_to_all})
		if open_to_all and not busy(): start(); return      # Nobody ever waits in an empty public room: the computer drivers are there already
	_shared(); changed.emit()

func set_cfg(c: Dictionary) -> void:
	cfg = cfg.merged(c, true); if on and host(): dl.share({cfg = cfg})

func set_look(l: Dictionary) -> void:
	look = l; if on: dl.set_mine({look = look})

# --- one clock for everyone

## Milliseconds on the host's clock. The add-on's own is late by the time that a message takes, which would put a kart metres away from where it is.
func now() -> float: return float(dl.now()) + _off

## The same clock for the race, but it goes on by one step per step. A browser draws its frames unevenly, and the steps of a late frame all run at the same moment. By the real clock, everyone else's kart would stand still for a step and jump in the next.
func _steady(real: float, delta: float) -> float:
	_clock += delta * 1000.0; _clock = real if absf(real - _clock) > 120.0 else lerpf(_clock, real, 0.03); return _clock

func _keep_time(delta: float) -> void:
	_ping_in -= delta; _off = _off_to if absf(_off_to - _off) > 120.0 else lerpf(_off, _off_to, minf(delta * 2.0, 1.0))
	if _ping_in <= 0.0 and not host(): _ping_in = 0.2 if _pings.size() < 5 else 2.0; dl.send("ping", float(dl.now()), "host")

func _pong(sent: float, theirs: float) -> void:
	var back := float(dl.now()); var trip := back - sent
	if trip < 0.0 or trip > 4000.0: return
	_pings.append([trip, theirs - (sent + back) * 0.5]); if _pings.size() > 10: _pings.pop_front()
	var best: Array = _pings[0]; for p: Array in _pings: if p[0] < best[0]: best = p      # The quickest one waited the least on its way
	_off_to = best[1]

func _message(name: String, data: Variant, from: Dictionary) -> void:
	match name:
		"ping": if host() and (data is float or data is int): dl.send("pong", [data, now()], from.id)
		"pong": if data is Array and data.size() == 2 and _is_host(from.id): _pong(float(data[0]), float(data[1]))
		"hit": if data is Array and data.size() == 9 and data.all(func(x: Variant) -> bool: return x is float or x is int): _took_hit(data, from)

func _is_host(id: String) -> bool: return here().any(func(p: Dictionary) -> bool: return p.id == id and p.isHost)

# --- seats

## Two karts never look the same: whoever comes later gets the next free colours.
static func _colours(like: int, grid: Array) -> int:
	if like >= KartView.FREE and not like in KartView.OPEN:     # Won in the campaign. Two people can have the same
		if not grid.any(func(g: Dictionary) -> bool: return int(g.livery) == like): return like
		like = KartView.LIKE[like - KartView.FREE]
	for i in KartView.OPEN.size():
		var c: int = KartView.OPEN[(KartView.OPEN.find(like) + i) % KartView.OPEN.size()]
		if not grid.any(func(g: Dictionary) -> bool: return int(g.livery) == c): return c
	return like      # More karts than colours: their pattern and number tell them apart

func _entry(p: Dictionary, grid: Array) -> Dictionary:
	var l: Variant = p.get("look"); var d: Dictionary = l if l is Dictionary else {}
	return {id = p.id, name = str(p.name).left(20), number = clampi(int(d.get("number", 7)), 0, 99), livery = _colours(clampi(int(d.get("livery", 0)), 0, KartView.LIVERIES.size() - 1), grid), style = clampi(int(d.get("style", 0)), 0, 4), helmet = clampi(int(d.get("helmet", 0)), 0, KartView.HELMETS.size() - 1), plate = clampi(int(d.get("plate", 0)), 0, KartView.PLATES.size() - 1)}

## This device has a track ready. If the race on it waited for that, it's my turn.
func loaded(id: String) -> void:
	track = id
	if on: dl.set_mine({t = id}); _shared()

func can_race(p: Dictionary) -> bool: return str(p.get("t", Track.FIRST)) == str(cfg.track) and int(p.get("v", 1)) >= VERSION
func loading() -> Array: return here().filter(func(p: Dictionary) -> bool: return not p.get("away", false) and not can_race(p))

## The host starts, once everyone has the track. Someone who takes too long comes in later, in a kart that is going.
func start() -> void:
	if not host() or busy(): return
	if starts_by == 0.0: starts_by = now() + 15000.0
	if track != str(cfg.track) or (not loading().is_empty() and now() < starts_by): changed.emit(); return
	starts_by = 0.0; _start()

## Everyone who is here, in a random order among the computer drivers.
func _start() -> void:
	var line := _line() if lined_up() else []; var first: bool = cfg.quali and not open_to_all and line.is_empty()
	var grid := line; if line.is_empty(): for p: Dictionary in here(): if not p.get("away", false) and can_race(p) and grid.size() < SEATS: grid.append(_entry(p, grid))
	var names := Race.NAMES.duplicate(); names.shuffle(); var k := 0
	while grid.size() < mini(int(cfg.cars), KARTS): grid.append({id = "c%d" % k, name = names[k % names.size()], number = randi_range(2, 98), livery = _colours(KartView.OPEN[(k * 5 + 3) % 12], grid), style = k % 5}); k += 1
	if not lined_up(): grid.shuffle()
	var go := now() + (1500.0 if open_to_all else 3500.0); dl.share({cfg = cfg, all = open_to_all, over = 0, next = 0, line = [], safe = [], part = int(first), go = go, lights = go + (0.0 if first else randf_range(4450.0, 5650.0)), grid = grid, run = int(dl.shared.get("run", 0)) + 1})

## The grid as the qualifying left it. Who left since is gone, and who is new starts at the back, for a computer kart if there are enough.
func _line() -> Array:
	var old: Array = dl.shared.get("grid", []); var grid := []; var people := {}; for p: Dictionary in here(): if not p.get("away", false) and can_race(p): people[p.id] = p
	for id: Variant in dl.shared.line:
		var i := _slot(old, str(id)); if i < 0: continue
		var e: Dictionary = old[i].duplicate(); if people.has(e.get("was", "")): e.id = e.was
		if people.has(e.id): people.erase(e.id)
		elif not with_computers(): continue
		else: e.id = "c"
		for k: String in ["car", "back", "was", "gone"]: e.erase(k)
		grid.append(e)
	for id: String in people:
		if grid.filter(func(g: Dictionary) -> bool: return g.id != "c").size() >= SEATS: break
		if grid.size() >= int(cfg.cars): for i in range(grid.size() - 1, -1, -1): if grid[i].id == "c": grid.remove_at(i); break
		grid.append(_entry(people[id], grid))
	for i in grid.size(): if grid[i].id == "c": grid[i].id = "c%d" % i
	return grid

func _shared() -> void:
	if not on: return
	var s: Dictionary = dl.shared
	if s.get("cfg") is Dictionary and not host(): var c: Dictionary = PLAIN.duplicate(); c.merge(s.cfg, true); cfg = c
	open_to_all = bool(s.get("all", false)); var n := int(s.get("run", 0))
	if n > 0 and s.get("grid") is Array:
		if (n != run or not racing) and busy() and _over != n:
			if _slot(s.grid, dl.me.id) >= 0 and track == str(cfg.track):
				run = n; part = int(s.get("part", 0)); _go = s.go; _lights = s.lights; seed_ = int(_go) % 1000000; _rolled = false; racing = true; auto = false; _asleep = false; _still = 0.0; _far.clear(); _own.clear(); _out.clear(); _where.clear(); _clock = 0.0
				var e: Dictionary = s.grid[_slot(s.grid, dl.me.id)]; late_car = e.get("car", {}); race_on.emit(s.grid.duplicate(true), now() > _lights + 1500.0)
		elif n == run and racing: _regrid(s.grid)
		if int(s.get("over", 0)) == run and racing and _over != run: _over = run; _ends(s.get("ends")); race.finish_now(); race_over.emit()
	changed.emit()

static func _slot(grid: Array, id: String) -> int:
	for i in grid.size(): if grid[i].id == id: return i
	return -1
static func _is_computer(id: String) -> bool: return id.begins_with("c") and id.length() <= 4      # A player's id is longer

## Someone else has a seat now. Everyone does this, and the host drives the karts that have no player.
func _regrid(grid: Array) -> void:
	for i in grid.size():
		var g: Dictionary = grid[i]
		if i >= race.racers.size():     # A race without computer drivers has room for more: they come out of the pits
			var fresh := race.add(Racer.REMOTE, str(g.name), int(g.number), int(g.livery), int(g.style), str(g.id)); fresh.view.trophies(int(g.get("helmet", 0)), int(g.get("plate", 0))); race.join_late(fresh); fresh.sim.held = false; race.order = race.racers.duplicate(); news.emit("%s IS HERE" % fresh.name.to_upper(), "On the way out of the pits"); continue
		var r := race.racers[i]
		if g.get("gone", false): race.retire(r)
		if r.id == str(g.id): continue
		var was := r.id; var was_name := r.name; r.id = str(g.id)
		if _is_computer(r.id) and not _is_computer(was) and _far.has(r): _own[was] = _far[r].keep(now(), race)
		if r == race.me:     # I was away and a computer kept my seat, or I have it back
			if r.id == dl.me.id and _asleep: _asleep = false; _wake(g.get("car", {}))
			continue
		r.name = str(g.name); r.livery = int(g.livery); r.number = int(g.number); r.style = int(g.style); r.view.colour(r.livery, r.style, r.number); r.view.trophies(int(g.get("helmet", 0)), int(g.get("plate", 0)))
		if _is_computer(r.id):
			if host() and not r.out: _drive_for(r, was)
			if not _is_computer(was) and not r.out: news.emit("%s DROPPED OUT" % was_name.to_upper(), "A bot drives on")
		else:
			r.who = Racer.REMOTE; r.ai = null; r.way.clear(); _far[r] = FarKart.new(r, race.track, pack(r, now()), now())
			if g.has("back") and _own.has(r.id): _far[r].own = _own[r.id]
			_own.erase(r.id)
			news.emit("%s IS %s" % [r.name.to_upper(), "BACK" if g.has("back") else "IN THE RACE"], "" if g.has("back") else "In %s's kart" % was_name)

## This device drives a kart from where it is now.
func _drive_for(r: Racer, was: String) -> void:
	_far.erase(r); r.aside = Vector3.ZERO; r.askew = 0.0
	for p: Dictionary in here(): if p.id == was and p.get("w") is Array: _put_wear(r.sim, p.w)
	r.half = true; race.give_to_computer(r)

## Everything about a kart, for whoever drives it next.
func _car(r: Racer) -> Dictionary: return {k = pack(r, now()), w = pack_wear(r.sim)}

func _gone(p: Dictionary) -> void:
	if not host() or not busy(): return
	var grid: Array = dl.shared.get("grid", []).duplicate(true)
	for i in grid.size(): if grid[i].id == p.id or grid[i].get("was", "") == p.id:
		grid[i].erase("was"); grid[i].id = "c9%d" % i
		if grid.filter(func(g: Dictionary) -> bool: return not g.get("gone", false)).size() > int(cfg.cars): grid[i].gone = true      # There are enough karts without it
		dl.share({grid = grid}); return

## Whoever isn't in the race can't run it, so someone who is becomes the host. False when nobody is.
func _hand_on() -> bool:
	for p: Dictionary in here(): if not p.isMe and not p.away and int(p.get("s", 1)) == 0 and int(p.get("r", 0)) == int(dl.shared.run): dl.make_host(p.id); return true
	return false

## Someone who waits in the room can become the host while others race. Without anyone left in it, the race is over.
func _host_changed() -> void:
	if on:
		_pings.clear(); _ping_in = 0.0
		if racing: race.judge = host()
		if host():
			_off_to = _off
			if racing:
				for r in race.racers: if _is_computer(r.id) and r.who == Racer.REMOTE and not r.out: _drive_for(r, "")
			elif busy() and not _hand_on(): dl.share({over = int(dl.shared.run), next = now() + 3000.0})
		elif racing:
			for r in race.racers: if r.who == Racer.COMPUTER: r.who = Racer.REMOTE; r.ai = null; _far[r] = FarKart.new(r, race.track, pack(r, now()), now())
	changed.emit()

## The host gives a seat to whoever has none, and to a computer driver what belongs to someone who went silent.
func _seats() -> void:
	var s: Dictionary = dl.shared
	if not racing or not busy() or race.phase != Race.GREEN or not s.get("grid") is Array: return
	for p: Dictionary in here():
		if p.isMe: continue
		var i := _slot(s.grid, p.id); var away: bool = p.get("away", false)
		if i >= 0 and i < race.racers.size():
			var r := race.racers[i]; var f: FarKart = _far.get(r)
			if not r.finished and f and (away or now() - f.heard > SILENT) and now() - f.heard > SILENT * 0.5:
				var grid: Array = s.grid.duplicate(true); grid[i].was = p.id; grid[i].id = "c9%d" % i; grid[i].erase("car"); grid[i].erase("back"); dl.share({grid = grid}); return
		elif i < 0 and not away and can_race(p) and p.has("look") and int(p.get("s", 0)) == 1:
			var grid: Array = s.grid.duplicate(true); var at := -1; var e := _entry(p, grid)
			for q in grid.size(): if grid[q].get("was", "") == p.id: at = q; e.back = true
			if at < 0: at = _free_seat(grid)
			if at >= 0: e.car = _car(race.racers[at]); grid[at] = e; dl.share({grid = grid}); return
			if grid.size() < KARTS and not grid.any(func(g: Dictionary) -> bool: return _is_computer(g.id) and not g.get("gone", false)) and race.order[0].lap < race.laps: grid.append(e); dl.share({grid = grid}); return

## The computer kart in the middle of the field: someone new has karts to catch and karts to hold off. -1 when the race is nearly over.
func _free_seat(grid: Array) -> int:
	var free := race.order.filter(func(r: Racer) -> bool: return r.slot < grid.size() and _is_computer(r.id) and r.who == Racer.COMPUTER and not grid[r.slot].has("was") and not r.out and not r.finished and r.pit == Racer.TRACK and r.ghost <= 0.0 and r.done < race.laps * race.track.length - 300.0)
	var going := free.filter(func(r: Racer) -> bool: return r.sim.speed() > 8.0 and not 1.0 in r.sim.puncture); if going: free = going      # Not one that just ran into something
	return free[free.size() / 2].slot if free else -1

## The host's times count for everyone: the race is over as soon as the last kart is in, before the others have heard of that.
func _ends(e: Variant) -> void:
	if host() or not (e is Array and e.size() == 2 and int(e[0]) == run and e[1] is Array): return
	for i in mini(e[1].size(), race.racers.size()):
		var x: Variant = e[1][i]; var r := race.racers[i]
		if x is Array and x.size() == 4 and x.all(func(n: Variant) -> bool: return n is float or n is int): r.finished = true; r.time = x[0] / 1000.0; r.penalty = int(x[1]); r.best_lap = x[2] / 1000.0; r.out = int(x[3]) == 1

func over() -> void:
	if host(): dl.share({ends = [run, race.racers.map(func(r: Racer) -> Array: return [roundi(r.time * 1000), r.penalty, roundi(r.best_lap * 1000), int(r.out)])], over = run, line = race.order.map(func(r: Racer) -> String: return r.id) if race.session else [], next = now() + (TO_GRID if race.session else (BREAK if open_to_all else 0.0))})
	_over = run; race_over.emit()

func done() -> void:
	racing = false; dl.set_mine({s = 1})
	if host() and busy(): _hand_on()

## Runs all the time while in a room.
func _physics_process(delta: float) -> void: duty(delta)
func duty(delta: float) -> void:
	if not on: return
	_keep_time(delta); _duty_in -= delta
	if _duty_in > 0.0: return
	_duty_in = 0.25
	if starts_by > 0.0: start()
	if not host(): return
	_seats()
	if busy() or not (open_to_all or lined_up()): return
	if now() >= float(dl.shared.get("next", 0.0)): start(); return
	_merge_in -= 0.25
	if _merge_in <= 0.0: _merge_in = 5.0; _find_others()

## Two people who opened a public race at the same moment are each alone in theirs. Between races, one of them moves over.
func _find_others() -> void:
	if here().size() > 1: return
	var list: Array = await Site.public_rooms()
	if not on or here().size() > 1 or busy(): return
	for r: Dictionary in list:
		if r.code != code() and int(r.players) < int(r.maxPlayers) and (int(r.players) > 1 or str(r.code) < code()): var o := _options(); o.code = r.code; o.create = false; on = false; var why: String = await dl.join(o); if why: open(true); return
		elif r.code != code(): continue

# --- what we tell

## t, place (cm), turn, speed (cm/s), turning, how the speed changes, wheel and pedals, revs, how far, penalty, finish, best lap, pit, stops, bumper, flags (with how loose the pods and the rear bumper are, and the gear)
static func pack(r: Racer, t: float) -> Array:
	var s := r.sim; var q := s.basis.get_rotation_quaternion(); var flags := (r.box + 1 << 7) + (64 if s.wets else 0) + (1 if r.out else 0) + (2 if r.ghost > 0.0 else 0); for i in 4: if s.puncture[i] > 0.5: flags += 4 << i
	flags += (FarKart.level(s.pod_l) << 12) + (FarKart.level(s.pod_r) << 15) + (FarKart.level(s.tail) << 18) + (s.gear << 21)
	return [roundi(fmod(t, 1e9)), roundi(s.pos.x * 100), roundi(s.pos.y * 100), roundi(s.pos.z * 100), roundi(q.x * 2000), roundi(q.y * 2000), roundi(q.z * 2000), roundi(q.w * 2000), roundi(s.vel.x * 100), roundi(s.vel.z * 100), roundi(s.spin.y * 100), roundi(clampf(s.g_force.z, -3.0, 3.0) * 98.1),
		roundi(s.steer * 100), roundi(s.gas() * 10), roundi(s.brake * 10), roundi(s.rpm / 50.0), roundi(r.done * 10), r.penalty, roundi(r.time * 1000) if r.finished else 0, roundi(r.best_lap * 1000), r.pit, r.stops, roundi(s.bumper * 20), flags]

static func pack_wear(s: KartSim) -> Array:
	var a := []; for i in 4: a.append(roundi(s.wear[i] * 1000)); a.append(roundi(s.temp[i]))
	return a + [roundi(s.fuel * 100), roundi(s.steering * 100 * s.steering_side), roundi(s.bent_axle * 100), roundi(s.frame * 100), roundi(s.engine * 100)] + Array(s.strain).map(func(x: float) -> int: return roundi(x * 100))
static func _put_wear(s: KartSim, w: Array) -> void:
	if w.size() != 17 or not w.all(func(x: Variant) -> bool: return x is float or x is int): return
	for i in 4: s.wear[i] = clampf(w[i * 2] / 1000.0, 0.0, 1.0); s.temp[i] = clampf(w[i * 2 + 1], 20.0, 160.0)
	s.fuel = clampf(w[8] / 100.0, 0.0, 8.5); s.steering = clampf(absf(w[9]) / 100.0, 0.0, 1.0); s.steering_side = signf(w[9]) if w[9] != 0 else 1.0; s.bent_axle = clampf(w[10] / 100.0, 0.0, 1.0); s.frame = clampf(w[11] / 100.0, 0.0, 1.0); s.engine = clampf(w[12] / 100.0, 0.0, 1.0); for i in 4: s.strain[i] = clampf(w[13 + i] / 100.0, 0.0, 0.99)

## Right after the karts were set up. A latecomer sits down in a kart that is already going.
func begin(late: bool) -> void:
	for r in race.racers:
		if r.who == Racer.REMOTE: _far[r] = FarKart.new(r, race.track, [], now())
	race.touched = _touched; _safe(true); _last = now()      # The time in the room before this wasn't sleep
	if not late: return
	race.until = race.quali_time(); race.phase = Race.GREEN; race.time = maxf((now() - _lights) / 1000.0, 0.0); race.world.start_lights(0); _rolled = true
	var ai: Variant = dl.me.get("ai")      # I drove the computer karts before my page was loaded again
	if host() and ai is Dictionary and int(dl.me.get("r", 0)) == run:
		for r in race.racers:
			if r.who == Racer.COMPUTER and ai.get(str(r.slot)) is Array and ai[str(r.slot)].size() == FarKart.SIZE: var f := FarKart.new(r, race.track, ai[str(r.slot)], now()); f.sit(); r.pit = Racer.TRACK; r.sim.held = false; race.give_to_computer(r); _forward(clampf(f.age(now()), 0.0, 3.0), [r])
	var car := late_car
	if car.is_empty() and dl.me.get("k") is Array and int(dl.me.get("r", 0)) == run: car = {k = dl.me.k, w = dl.me.get("w", [])}      # The page was loaded again: the room still knows where I was
	if car.is_empty(): race.join_late(race.me); return
	_wake(car)

## Takes a kart as someone else left it, a moment later than that.
func _wake(car: Dictionary) -> void:
	var r := race.me; var k: Array = car.get("k", [])
	if k.size() != FarKart.SIZE: return
	var f := FarKart.new(r, race.track, k, now()); f.sit(); _put_wear(r.sim, car.get("w", [])); r.finished = false; r.out = false; r.lap_from = race.time; r.half = true; r.pit = Racer.TRACK
	drive_itself(true); _forward(clampf(f.age(now()), 0.0, 3.0), [r]); news.emit("P%d IS YOURS" % r.place, "Press the gas to take the wheel")

## Lets a computer catch up on time that this device missed, for my kart and the computer karts that it drives.
func _forward(secs: float, karts: Array = race.racers) -> void:
	for r: Racer in karts:
		if r.who == Racer.REMOTE or r.finished or r.pit != Racer.TRACK or r.sim.held or (r.ai == null and r.sim.speed() < 4.0): continue
		var ai := r.ai if r.ai else AiDriver.new(r.sim, 0.86)
		for i in int(secs * 60.0): ai.drive(1.0 / 60.0); r.sim.advance(1.0 / 60.0, 2); race._where(r)

# --- each step of the race

## The three numbers of the safety kart: the host decides them, and everyone else works out the rest from those. Also a host who comes back or takes over starts from them.
func _safe(take := false) -> void:
	var s: Variant = dl.shared.get("safe"); var there: bool = s is Array and s.size() == 4 and int(s[0]) == run
	if there and (take or not host()): race.safety_from = float(s[1]); race.safety_at = float(s[2]); race.safety_in = float(s[3])
	elif host() and race.safety_from > 0.0 and not (there and is_equal_approx(s[1], race.safety_from) and is_equal_approx(s[3], race.safety_in)): dl.share({safe = [run, race.safety_from, race.safety_at, race.safety_in]})

## Runs just before the race moves on by a step.
func tick(delta: float) -> void:
	if not on or not racing or race.me == null: return
	var real := now(); var gap := real - _last; _last = real; var t := _steady(real, delta)
	if gap > 400.0 and race.phase == Race.GREEN and not race.me.finished:     # The page stood still, such as on a locked phone
		if gap > SILENT: _asleep = true
		else: _forward(maxf(gap / 1000.0 - STEPS / 60.0, 0.0))      # The next frame makes up for the rest itself
	if not _rolled and t >= _go: _rolled = true; if race.phase == Race.WAITING: race.go()
	if race.phase == Race.LIGHTS and t >= _lights: race.lights_out()
	_safe(); race.missing = here().any(func(p: Dictionary) -> bool: return _own.has(p.id) and t - _own[p.id][0] < BACK)
	if race.phase == Race.GREEN: var off := (t - _lights) / 1000.0 - race.time; race.time += off if absf(off) > 0.5 else off * 0.05
	var by := {}; var bots: Dictionary = {}
	for p: Dictionary in here():
		by[p.id] = p
		if p.isHost and not p.isMe and p.get("ai") is Dictionary and int(p.get("r", 0)) == run: bots = p.ai
	for i in race.racers.size():
		var r := race.racers[i]
		if r.who != Racer.REMOTE:
			var trail: Array = _where.get_or_add(r, []); trail.append([t, r.sim.pos]); if trail.size() > 60: trail.pop_front()
			continue
		var f: FarKart = _far.get(r)
		if f == null: f = FarKart.new(r, race.track, [], t); _far[r] = f
		var k: Variant = bots.get(str(i)) if _is_computer(r.id) else (by[r.id].get("k") if by.has(r.id) and int(by[r.id].get("r", 0)) == run else null)
		if not r.out: f.step(k if k is Array else [], t, delta, race)
		if f.lies > 0 and by.has(r.id):     # One of them is a bad moment. Two seconds full of them is somebody who cheats
			_liars[r.id] = float(_liars.get(r.id, 0.0)) + f.lies; f.lies = 0
			if _liars[r.id] > 40.0 and host(): _liars.erase(r.id); dl.kick(r.id)
	for id: String in _liars: _liars[id] = maxf(_liars[id] - delta * 1.5, 0.0)
	_told += delta
	if not _asleep and (here().size() <= CROWD or _told >= SEND * 2.0 - delta * 0.5): _told = 0.0; dl.set_mine({k = pack(race.me, t)})      # The add-on sends the newest 20 times a second, so it has to be the newest all the time
	_since += delta
	if _since < SEND: return
	_since = fmod(_since, SEND); _turn += 1; var seated: bool = race.me.id == dl.me.id
	var mine := {r = run, s = 0 if seated and not _asleep else 1}
	if _turn % 20 == 0: mine.w = pack_wear(race.me.sim)
	if host() and _turn % 2 == 0:
		var a := {}; for i in race.racers.size(): if race.racers[i].who == Racer.COMPUTER: a[str(i)] = pack(race.racers[i], t)
		mine.ai = a
	dl.set_mine(mine); _tell_hits()

## Runs just after the race moved on by a step: where the karts of others are drawn.
func draw(delta: float) -> void:
	for r: Racer in _far: if r.who == Racer.REMOTE: _far[r].draw(delta, race)

# --- touching

## Two karts touched, and one of them is driven elsewhere. `j` is what the other one got. We did our half already. Gives back how much of it counts: none of it if they told us of this touch before we saw it, as we took it then.
func _touched(mine: Racer, other: Racer, j: Vector3, at: Vector3, push: Vector3) -> float:
	var f: FarKart = _far.get(other)
	if f == null: return 1.0
	var counts := 1.0 - f.had_already(mine, -j, _clock); var rest := j * counts
	if counts < 1.0: var back := j * (1.0 - counts); mine.sim.vel += back / mine.sim.mass(); mine.sim.spin.y += (at - mine.sim.pos).cross(back).y / 26.0
	var turn := f.nudge(_clock, rest, at - other.sim.pos, push)
	if rest.length_squared() < 0.01: return counts
	f.felt.append([_clock, mine, -rest])
	var key := [mine.slot, other.slot]
	if not _out.has(key): _out[key] = {t = _clock, j = Vector3.ZERO, at = at - other.sim.pos, turn = 0.0}
	_out[key].j += rest; _out[key].turn += turn
	return counts

func _tell_hits() -> void:
	for key: Array in _out.keys():
		var h: Dictionary = _out[key]; var r := race.racers[key[1]]; var hard: float = h.j.length() / r.sim.mass()
		if hard < HIT and _clock - h.t < 150.0: continue      # Many small pushes are a big one, so they're kept
		_out.erase(key); if hard < SOFT: continue
		dl.send("hit", [run, key[0], key[1], roundi(fmod(h.t, 1e9)), roundi(h.j.x), roundi(h.j.z), roundi(h.at.x * 100), roundi(h.at.z * 100), roundi(h.turn * 100)], "host" if _is_computer(r.id) else r.id)

## Someone says that they touched a kart of ours. Each touch counts once: what we felt of it ourselves comes off, and we take the rest, so both end up with the harder of the two. If we see the same touch a moment later, it has been counted, see `_touched`.
func _took_hit(d: Array, from: Dictionary) -> void:
	if not racing or int(d[0]) != run or race.phase != Race.GREEN: return
	var a := int(d[1]); var b := int(d[2])
	if a < 0 or b < 0 or a >= race.racers.size() or b >= race.racers.size() or a == b: return
	var them := race.racers[a]; var r := race.racers[b]; var f: FarKart = _far.get(them)
	if r.who == Racer.REMOTE or f == null or r.ghost > 0.0 or r.pit != Racer.TRACK or not (them.id == from.id or (_is_computer(them.id) and _is_host(from.id))): return
	var t := _clock; var ago: float = fposmod(fmod(t, 1e9) - float(d[3]), 1e9); if ago > 1e9 - 200.0: ago = 0.0
	if ago > 900.0 or not f.may_claim(t): return
	var m := r.sim.mass(); var j := Vector3(d[4], 0, d[5]); var arm := Vector3(d[6] / 100.0, 0, d[7] / 100.0).limit_length(1.3); var place := r.sim.pos
	for q: Array in _where.get(r, []): if q[0] <= t - ago: place = q[1]
	if place.distance_to(f.place_at(t - ago)) > 3.4 + f.trip * 0.004 or j.length() / m > 14.0: f.lies += 0 if f.elsewhere else 2; return
	var more := f.not_felt(r, j, t - ago); var new := more.length() / maxf(j.length(), 0.01)
	if more.length() / m < SOFT * 0.5 or more.length() / m < LIGHT and not f.beside(r): return
	more = more.limit_length(m * 8.0); f.given.append([t, r, more]); r.sim.vel += more / m; r.sim.spin.y += clampf(float(d[8]) / 100.0, -FarKart.TWIST, FarKart.TWIST) * minf(new, 1.0)
	if more.length() / m >= LIGHT: f.meet(r)
	if new < 0.5 or more.length() / m < HIT: return
	var hard := more.length() / m * 1.7; race.hit.emit(r.sim.pos + arm, hard, 4, r == race.me)
	if race.damage: r.sim.hurt(r.sim.basis.inverse() * arm.normalized(), hard * 0.62)

# --- nobody at the wheel

func drive_itself(yes: bool) -> void:
	if race.me == null or race.me.finished: auto = false; return
	auto = yes; _auto_for = 0.0; _still = 0.0
	if yes: race._make_ai(race.me); race.me.wants_pit = false
	else: race.me.ai = null

## My kart drives itself while the menu is open, and when I haven't touched anything for a while, so it never stands in the way. True while it does.
func hands_off(delta: float, controls: Controls, menu: bool) -> bool:
	var me := race.me
	if me == null or me.finished or race.phase != Race.GREEN: auto = false; return false
	if auto:
		_auto_for += delta; me.ai.skill = minf(me.ai.skill, 0.80)
		_probe.track = race.track; _probe.vel = me.sim.vel; _probe.pos = me.sim.pos; _probe.basis = me.sim.basis; controls.read(delta, _probe)
		if not menu and _auto_for > 0.7 and (absf(controls.asked()) > 0.3 or _probe.brake > 0.3 or (_probe.throttle > 0.3 and not controls.auto_gas)): drive_itself(false); me.sim.steer = controls.steer; return false
		if open_to_all and _auto_for > LEAVE: leave(); problem.emit("idle"); return true
		return true
	var hands := Vector3(me.sim.steer, me.sim.throttle, me.sim.brake); _still = 0.0 if hands.distance_to(_hands) > 0.01 or me.pit != Racer.TRACK else _still + delta; _hands = hands
	if (menu or _still > IDLE) and me.pit == Racer.TRACK: drive_itself(true); if not menu: news.emit("DRIVING ITSELF", "Press the gas to take the wheel")
	return auto
