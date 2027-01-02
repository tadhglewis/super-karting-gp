extends SceneTree
## godot --headless --path godot -s test/net/rooms.gd -- <public|full|many|late|loading|qualifying|damage|safety|rain|alone|wreck|drop|finish|away|sleep|host|lobby|friends|cheat|late_cheat|shortcut>: everything that can happen in a room, one story at a time. Prints FAIL for what isn't as it should be.
const DT := 1.0 / 60
var room := FakeRoom.new()
var ps: Array[TestPlayer] = []
var bad := 0
var _was := {}
var jumps := {}
func _init() -> void: _go.call_deferred()
func check(ok: bool, what: String) -> void: print("  ", "ok    " if ok else "FAIL  ", what); bad += int(not ok)
func run(secs: float, stop := func() -> bool: return false) -> float:
	for f in int(secs * 60):
		room.step(DT); for p in ps: p.step(DT)
		for v in ps: if v.in_race and v.race.phase == Race.GREEN: for r in v.race.racers:       # Nothing may ever jump in front of my eyes
			var key := [v.name, r.slot, v.net.run]; if _was.has(key) and v.race.me and not r.out: var d: float = r.sim.pos.distance_to(_was[key]); if d > 3.0 and r.sim.pos.distance_to(v.race.me.sim.pos) < 80.0: jumps[key] = jumps.get(key, 0) + 1
			_was[key] = r.sim.pos
		if stop.call(): return f / 60.0
	return secs
func player(who: String, lag := 0.05) -> TestPlayer: var p := TestPlayer.new(root, room, who, lag, 0.008, 0.005); ps.append(p); return p
func racing(p: TestPlayer) -> bool: return p.in_race and p.net.racing and p.race.phase == Race.GREEN
func grid_ids() -> Array: return room.state.get("grid", []).map(func(g: Dictionary) -> String: return g.id)
func _go() -> void:
	seed(3 + int(OS.get_environment("SEED"))); var o := OS.get_cmdline_user_args(); print(o[0].to_upper()); await call(o[0]); print("  jumps seen: ", jumps); print("DONE ", "with %d FAIL" % bad if bad else "ok"); quit()

func public() -> void:
	var a := player("Ada"); a.net.open(true); var t := run(15.0, func() -> bool: return racing(a)); check(racing(a) and t < 10.0, "alone in a public race: green after %.1f s, %d karts" % [t, a.race.racers.size()])
	run(25.0); var b := player("Ben", 0.09); b.net.open(true); t = run(8.0, func() -> bool: return racing(b)); check(racing(b) and t < 2.5, "someone new races after %.1f s" % t)
	run(0.3); var m := b.race.me; check(m.sim.speed() > 3.0 and m.done > 100.0, "in a kart that is going: %.0f km/h, %.0f m into the race, P%d of %d" % [m.sim.speed() * 3.6, m.done, m.place, b.race.racers.size()])
	run(3.0); check(a.of("Ben") != null and a.of("Ben").sim.pos.distance_to(m.sim.pos) < 1.5, "and Ada sees them where they are"); check(absf(a.race.time - b.race.time) < 0.1, "with the same race time")
	var more: Array[TestPlayer] = []; for n: String in ["Cat", "Dan", "Eve", "Fay", "Gus", "Hal"]: var p := player(n, 0.06); p.net.open(true); more.append(p); run(1.0)
	run(3.0); check(more.all(func(p: TestPlayer) -> bool: return racing(p)), "a full room: %s" % [grid_ids()]); check(not grid_ids().any(func(i: String) -> bool: return i.begins_with("c")), "no computer left")
	var orders := ps.map(func(p: TestPlayer) -> Array: return p.race.order.map(func(r: Racer) -> int: return r.slot)); print("  orders: ", orders)
	t = run(230.0, func() -> bool: return ps.all(func(p: TestPlayer) -> bool: return p.race.phase == Race.OVER)); check(ps.all(func(p: TestPlayer) -> bool: return p.race.phase == Race.OVER), "over for everyone after %.0f s more" % t)
	var ends := ps.map(func(p: TestPlayer) -> Array: return p.race.order.map(func(r: Racer) -> int: return r.slot)); check(ends.all(func(e: Array) -> bool: return e == ends[0]), "everyone sees the same result %s" % [ends[0]])
	var first := a.net.run; t = run(25.0, func() -> bool: return ps.all(func(p: TestPlayer) -> bool: return p.net.run > first and racing(p))); check(t < 24.0, "and the next race is on after %.0f s" % t)

func full() -> void:      # Twenty people and no computer: does everyone get a kart, look smooth to the others, and how much does the server send?
	for i in 20: var p := player("P%d" % i, 0.03 + 0.006 * (i % 10)); p.net.open(true); run(0.4 if i else 1.0)
	run(30.0, func() -> bool: return ps.all(func(p: TestPlayer) -> bool: return racing(p))); check(ps.all(func(p: TestPlayer) -> bool: return racing(p)), "all 20 race: %s" % [ps.filter(func(p: TestPlayer) -> bool: return not racing(p)).map(func(p: TestPlayer) -> String: return p.name)])
	run(5.0); check(room.state.grid.size() == 20 and not grid_ids().any(func(i: String) -> bool: return i.begins_with("c")), "20 karts, no computer"); jumps.clear(); room.bytes = 0; run(30.0); print("  the server sends %.0f KB a second to each" % (room.bytes / 30.0 / 20.0 / 1000.0)); check(room.bytes / 30.0 / 20.0 < 45000.0, "not too much for the server")
	var ds := []; for p in ps: for o in ps: if o != p: ds.append(o.race.me.sim.pos.distance_to(p.of(o.link.id).sim.pos))
	ds.sort(); check(ds.size() == 380 and ds[ds.size() * 95 / 100] < 1.0, "others are where they say: %.2f m off in the middle, %.2f m for the worst of 20, %.2f m at most, %d pairs" % [ds[ds.size() / 2], ds[ds.size() * 95 / 100], ds[-1], ds.size()])
	for i in 6: ps[-1].net.leave(); run(0.2); ps.pop_back()
	run(3.0); var live: int = room.state.grid.filter(func(g: Dictionary) -> bool: return not g.get("gone", false)).size(); check(live == 14, "six left, and %d karts are still racing" % live)

func tape() -> void:      # Not a test: writes how 19 people drive for 45 seconds to TAPE, for tools/crowd.mjs
	player("P0", 0.01).net.open(false); run(1.0)
	for i in 19: player("P%d" % (i + 1), 0.01).net.enter("FAKES"); run(0.1)
	run(1.0); ps[0].net.start(); run(15.0, func() -> bool: return ps.all(func(p: TestPlayer) -> bool: return racing(p))); var out := ps.slice(1).map(func(_p: TestPlayer) -> Array: return [])
	for f in 450: run(0.1); for i in 19: out[i].append(Net.pack(ps[i + 1].race.me, ps[i + 1].race.time * 1000.0))
	FileAccess.open(OS.get_environment("TAPE"), FileAccess.WRITE).store_string(JSON.stringify(out)); check(true, "19 drives")

func alone() -> void:      # Only me in a public race, and the page is loaded again
	var a := player("Ada"); a.net.open(true); run(15.0, func() -> bool: return racing(a)); run(20.0); var was := a.race.racers.map(func(r: Racer) -> float: return r.done); a.link.close(); ps.erase(a); run(1.5)
	var b := TestPlayer.new(root, room, "Ada", 0.05); ps.append(b); b.net.open(false); run(4.0); check(racing(b) and b.net.host(), "back in the race"); var on := range(was.size()).map(func(i: int) -> int: return int(b.race.racers[i].done - was[i])); check(on.all(func(d: int) -> bool: return d > 20 and d < 200), "and every kart is where it should be: %s m further" % [on])
	var hands := Controls.new(); hands.help = 1; var me := b.race.me; b.net.drive_itself(true)
	for i in 90: me.sim.vel = (-me.sim.basis.z * 16.0).rotated(Vector3.UP, 0.45); b.net.hands_off(1.0 / 60.0, hands, false)
	check(absf(hands.steer) > 0.3 and b.net.auto, "a slide while the kart drives itself isn't a hand on the wheel")
	hands.device = Controls.TOUCH; hands._touch = {0: ["right"]}
	for i in 30: b.net.hands_off(1.0 / 60.0, hands, false)
	check(not b.net.auto, "but a finger that steers is"); hands.free()

func wreck() -> void:      # Someone drives straight into the fence with the gas down, and then leaves
	var a := player("Ada"); a.net.open(true); run(1.0); var b := player("Ben"); b.net.open(true); run(15.0, func() -> bool: return racing(a) and racing(b)); a.drive = func(p: TestPlayer) -> void: p.race.me.ai = AiDriver.new(p.race.me.sim, 0.0); p.race.me.sim.throttle = 1.0; p.race.me.sim.steer = 0.0; p.race.me.sim.brake = 0.0
	run(20.0); a.link.close(); ps.erase(a); var r := b.of("Ada"); var d := r.done; print("  stands at %.0f m, %.1f m/s" % [r.done, r.sim.speed()]); var t := run(30.0, func() -> bool: return r.done > d + 30.0); check(t < 14.0, "goes on %.1f s after they left" % t)

func _apart(b: TestPlayer, c: TestPlayer) -> float: return range(b.race.racers.size()).map(func(i: int) -> float: return b.race.racers[i].sim.pos.distance_to(c.race.racers[i].sim.pos)).max()
func many() -> void:      # Twenty karts, and a host who leaves
	var a := player("Ada"); var b := player("Ben"); var c := player("Cat"); a.net.open(false); run(1.0); b.net.enter("FAKES"); c.net.enter("FAKES"); run(1.0); a.net.set_cfg({laps = 3, long = false, level = 1, damage = true, cars = 20}); a.net.start(); run(15.0, func() -> bool: return racing(a) and racing(b) and racing(c)); check(b.race.racers.size() == 20, "twenty on the grid"); run(14.0)
	check(_apart(b, c) < 2.0, "Ben and Cat see the same, at most %.2f m apart" % _apart(b, c)); print("  the host's own state: %d bytes" % JSON.stringify(a.link.me).length())
	a.link.close(); ps.erase(a); run(9.0); check(b.race.racers.filter(func(r: Racer) -> bool: return r.who == Racer.COMPUTER).size() == 18, "Ben drives the other eighteen"); check(_apart(b, c) < 2.0, "still the same, at most %.2f m apart" % _apart(b, c))

func late() -> void:      # Someone comes in while everyone fights: do they see the karts where the others see them? SEED and TRACK change the race
	var a := player("Ada"); var b := player("Ben"); a.net.open(false); run(1.0); b.net.enter("FAKES"); run(1.0); a.net.set_cfg({cars = 8}); a.net.start(); run(15.0, func() -> bool: return racing(a) and racing(b)); run(12.0 + float(OS.get_environment("SEED"))); var c := player("Cat"); c.net.enter("FAKES"); run(8.0, func() -> bool: return racing(c)); run(0.7)
	var most := 0.0; var say := ""
	for i in 40:
		run(0.25)
		for k in b.race.racers.size(): var x := b.race.racers[k]; var y := c.race.racers[k]; var d := x.sim.pos.distance_to(y.sim.pos); if d > most and k < c.race.racers.size(): most = d; say = "%s after %.1f s: %.0f and %.0f m, %.0f and %.0f km/h, pit %d %d, ghost %.1f" % [x.name, 0.7 + i * 0.25, x.done, y.done, x.sim.speed() * 3.6, y.sim.speed() * 3.6, x.pit, y.pit, x.ghost]
	check(racing(c) and most < 4.0, "at most %.1f m apart: %s" % [most, say])

func loading() -> void:      # The host picks another track, and one player takes long to load it
	var a := player("Ada"); var b := player("Ben"); var c := player("Cat"); a.net.open(false); run(1.0); b.net.enter("FAKES"); c.net.enter("FAKES"); run(1.0); a.net.set_cfg(a.net.cfg.merged({track = "other"}, true)); a.net.track = "other"; a.link.set_mine({t = "other"}); a.net.start(); run(3.0); check(not a.net.busy() and a.net.loading().size() == 2, "waits for those who are loading")
	b.net.loaded("other"); run(2.0); check(not a.net.busy(), "still waits for Cat"); run(20.0, func() -> bool: return racing(a) and racing(b)); check(racing(b) and not "Cat" in grid_ids() and not c.in_race, "but not for ever"); run(6.0); c.net.loaded("other"); run(3.0); check(racing(c) and a.of("Cat") != null, "Cat comes in once it's loaded")

func qualifying() -> void:      # The best laps decide the grid, also when the host leaves in between
	var a := player("Ada"); var b := player("Ben"); var c := player("Cat"); a.net.open(false); run(1.0); b.net.enter("FAKES"); c.net.enter("FAKES"); run(1.0); a.net.set_cfg({cars = 8, laps = 2, quali = true}); a.net.start(); run(15.0, func() -> bool: return racing(a) and racing(b) and racing(c))
	check(ps.all(func(p: TestPlayer) -> bool: return racing(p) and p.race.session == 1), "everyone is in the qualifying"); run(30.0); var d := player("Dan"); d.net.enter("FAKES"); run(4.0); check(racing(d) and d.race.session == 1 and d.race.until == a.race.until, "someone new takes part")
	c.race.me.best_lap = 5.0; run(0.3); check(a.of("Cat").best_lap != 5.0, "nobody believes a lap of 5 seconds"); c.race.me.best_lap = 0.0
	var t := run(250.0, func() -> bool: return ps.all(func(p: TestPlayer) -> bool: return p.race.phase == Race.OVER)); check(ps.all(func(p: TestPlayer) -> bool: return p.race.phase == Race.OVER), "over after %.0f s more" % t)
	run(0.5); var ends := ps.map(func(p: TestPlayer) -> Array: return p.race.order.map(func(r: Racer) -> String: return r.name)); check(ends.all(func(e: Array) -> bool: return e == ends[0]), "the same order for all: %s" % [ends[0]]); print("  laps: ", a.race.order.map(func(r: Racer) -> float: return snappedf(r.best_lap, 0.001))); check(a.race.order.all(func(r: Racer) -> bool: return r.best_lap > 0.0), "and everyone has a lap"); check(a.race.order.all(func(r: Racer) -> bool: return r.best_lap > a.race.record * 0.985), "no part of a lap counts as one: none far below the record of %.2f s, which is without a tow" % a.race.record)
	check(b.net.lined_up() and b.net.next_in() > 5.0, "the race comes in %.0f s" % b.net.next_in()); a.link.close(); ps.erase(a); var e := player("Eve"); e.net.enter("FAKES"); run(25.0, func() -> bool: return racing(b) and b.race.session == 0)
	run(0.5); check(ps.all(func(p: TestPlayer) -> bool: return racing(p) and p.race.session == 0 and p.race.laps == 2), "the host left, and the race starts all the same"); var grid: Array = room.state.grid.map(func(g: Dictionary) -> String: return g.name); var want: Array = ends[0].filter(func(n: String) -> bool: return n != "Ada"); want = want.filter(func(n: String) -> bool: return n in grid); check(grid.filter(func(n: String) -> bool: return n != "Eve" and n != "Ada") == want and grid.size() == 8, "from the places they earned: %s" % [grid]); check(ps.all(func(p: TestPlayer) -> bool: return p.race.me.slot == grid.find(p.name)), "each in their own")
	t = run(250.0, func() -> bool: return ps.all(func(p: TestPlayer) -> bool: return p.race.phase == Race.OVER)); run(20.0); check(not b.net.busy() and not b.net.lined_up(), "after the race the room waits for the host")

func damage() -> void:      # What breaks on a kart is broken on every screen, until the pits put it back
	var a := player("Ada"); var b := player("Ben"); a.net.open(false); run(1.0); b.net.enter("FAKES"); run(1.0); a.net.set_cfg({cars = 8, laps = 5}); a.net.start(); run(15.0, func() -> bool: return racing(a) and racing(b)); run(12.0)
	var s := a.race.me.sim; var o := b.of("Ada").sim; s.hurt(Vector3(0, 0, -1), 9.0); s.hurt(Vector3(-1, 0, 0.1), 6.0); s.puncture[2] = 1.0; run(0.5)
	check(s.bumper >= KartSim.OFF and o.bumper >= KartSim.OFF, "the nose is off on both screens"); check(o.pod_l > 0.4 and absf(o.pod_l - s.pod_l) < 0.15 and o.pod_r == 0.0, "the left pod is as broken: %.2f and %.2f" % [s.pod_l, o.pod_l]); check(o.puncture[2] == 1.0, "and the tyre is flat")
	var c := player("Cat"); c.net.enter("FAKES"); run(4.0); check(racing(c) and c.of("Ada").sim.bumper >= KartSim.OFF and c.of("Ada").sim.puncture[2] == 1.0, "someone who comes in later sees it too")
	a.race.me.wants_pit = true; var t := run(150.0, func() -> bool: return a.race.me.stops > 0 and a.race.me.pit == Racer.TRACK); run(0.5); check(a.race.me.stops > 0, "in the pits and out again after %.0f s" % t); check([b, c].all(func(p: TestPlayer) -> bool: var k: KartSim = p.of("Ada").sim; return k.bumper < 0.1 and k.pod_l < 0.15 and k.puncture[2] == 0.0), "and whole again for everyone")

func safety() -> void:      # The host sends the safety kart out. The same for everyone, also for a latecomer and when the host leaves
	var a := player("Ada"); var b := player("Ben"); a.net.open(false); run(1.0); b.net.enter("FAKES"); run(1.0); a.net.set_cfg({cars = 8, laps = 5}); a.net.start(); run(15.0, func() -> bool: return racing(a) and racing(b)); run(70.0, func() -> bool: return a.race.order[0].lap >= 1 and a.race.time > 40.0)
	check(a.race.safety_from > 0.0 or a.race.guide.call_out(), "it comes out"); run(1.0); check(b.race.guide.on and is_equal_approx(b.race.safety_from, a.race.safety_from) and is_equal_approx(b.race.safety_at, a.race.safety_at), "on both screens"); var c := player("Cat"); c.net.enter("FAKES"); run(5.0); check(racing(c) and c.race.guide.on, "a latecomer is behind it too"); var apart := c.race.guide.car.sim.pos.distance_to(b.race.guide.car.sim.pos); check(apart < 15.0, "and sees it where it is: %.1f m off" % apart); run(9.0)
	var where := ps.map(func(p: TestPlayer) -> float: return p.race.guide.car.s); print("  it is at ", where, " m, karts do ", b.race.racers.map(func(r: Racer) -> int: return int(r.sim.speed() * 3.6))); check(ps.all(func(p: TestPlayer) -> bool: return p.race.guide.car.sim.pos.distance_to(b.race.guide.car.sim.pos) < 6.0), "at about the same place for all"); check(b.race.racers.all(func(r: Racer) -> bool: return r.sim.speed() < 27.0), "nobody goes fast")
	var d := player("Dan"); d.net.enter("FAKES"); run(8.0, func() -> bool: return racing(d) and d.race.guide.on); run(1.0); apart = d.race.guide.car.sim.pos.distance_to(b.race.guide.car.sim.pos); check(racing(d) and apart < 8.0, "so does one who comes when it is on its way: %.1f m off" % apart)
	var car := b.race.guide.car; car.sim.vel += car.sim.basis.x * 1.5 - car.sim.basis.z * 2.5; run(3.0); apart = car.sim.pos.distance_to(c.race.guide.car.sim.pos); check(apart < 2.0, "hit on one screen only, and soon at the same place again: %.1f m off" % apart)
	a.link.close(); ps.erase(a); var t := run(60.0, func() -> bool: return b.race.safety_in > 0.0); check(t < 55.0 and b.net.host(), "the host left: the new one calls it in after %.0f s" % t); run(0.5); check(is_equal_approx(c.race.safety_in, b.race.safety_in), "for both at the same time: %.2f and %.2f" % [b.race.safety_in, c.race.safety_in]); run(6.0); check(not b.race.guide.on and not c.race.guide.on, "and the race is on again"); run(6.0); check(b.race.me.sim.speed() > 12.0 and c.race.me.sim.speed() > 12.0, "at full speed")
	t = run(300.0, func() -> bool: return ps.all(func(p: TestPlayer) -> bool: return p.race.phase == Race.OVER)); check(ps.all(func(p: TestPlayer) -> bool: return p.race.phase == Race.OVER), "over after %.0f s more" % t)

func rain() -> void:      # The weather and the tyres are the same for everyone
	var a := player("Ada"); var b := player("Ben"); a.net.open(false); run(1.0); b.net.enter("FAKES"); run(1.0); a.net.set_cfg(a.net.cfg.merged({sky = 2}, true)); a.net.start(); run(15.0, func() -> bool: return racing(a) and racing(b)); run(10.0); var c := player("Cat"); c.net.enter("FAKES"); run(8.0)
	check(racing(c) and a.race.weather.film > 0.2 and absf(a.race.weather.film - b.race.weather.film) < 0.02 and absf(a.race.weather.film - c.race.weather.film) < 0.02, "as wet for each: %.2f %.2f %.2f" % [a.race.weather.film, b.race.weather.film, c.race.weather.film]); check(c.race.me.sim.wets and range(8).all(func(i: int) -> bool: return a.race.racers[i].sim.wets == b.race.racers[i].sim.wets and b.race.racers[i].sim.wets == c.race.racers[i].sim.wets), "and everyone on the same tyres"); check(_apart(b, c) < 2.0, "at most %.2f m apart" % _apart(b, c))

func drop() -> void:
	var a := player("Ada"); var b := player("Ben"); a.net.open(true); run(1.0); b.net.open(true); run(15.0, func() -> bool: return racing(a) and racing(b)); run(12.0)
	var far := a.of("Ben"); b.link.drop(1.5); run(1.4); check(far.ghost > 0.0 and far.sim.speed() > 3.0, "silent for a moment: drives on, and nobody can hit it"); run(2.5); check("Ben" in grid_ids(), "back in time: still the same seat"); run(1.0); check(far.sim.pos.distance_to(b.race.me.sim.pos) < 1.0, "seen where they are again, off by %.2f m" % far.sim.pos.distance_to(b.race.me.sim.pos))
	b.link.drop(8.0); run(6.0); check(not "Ben" in grid_ids() and far.who == Racer.COMPUTER, "gone for longer: a computer drives"); var d0 := b.race.me.done; run(6.0); check("Ben" in grid_ids() and far.who == Racer.REMOTE and far.name == "Ben", "back: the kart is theirs again")
	check(b.race.me.done > d0 and b.race.me.who == Racer.ME, "Ben drove on all the time, %.0f m" % (b.race.me.done - d0)); run(1.5); check(far.sim.pos.distance_to(b.race.me.sim.pos) < 1.0, "off by %.2f m" % far.sim.pos.distance_to(b.race.me.sim.pos))
	b.net.leave(); ps.erase(b); run(2.0); check(far.who == Racer.COMPUTER, "left for good: a computer has it")

func sleep() -> void:
	var a := player("Ada"); var b := player("Ben"); a.net.open(true); run(1.0); b.net.open(true); run(15.0, func() -> bool: return racing(a) and racing(b)); run(10.0)
	b.frozen = true; run(2.0); b.frozen = false; run(1.5); var far := a.of("Ben"); check(far != null and far.sim.pos.distance_to(b.race.me.sim.pos) < 1.5, "page asleep for 2 s: caught up")
	b.frozen = true; run(9.0); check(not "Ben" in grid_ids(), "asleep for 9 s: a computer has it"); b.frozen = false; run(2.0); far = a.of("Ben"); check(far != null, "awake: they have it back"); if far: check(far.sim.pos.distance_to(b.race.me.sim.pos) < 1.5 and b.race.me.sim.speed() > 2.0, "where the computer took it, off by %.2f m" % far.sim.pos.distance_to(b.race.me.sim.pos))
	# The page is loaded again: a new game, the same seat
	b.link.close(); ps.erase(b); run(1.0); var b2 := TestPlayer.new(root, room, "Ben", 0.05); ps.append(b2); b2.net.open(false); run(6.0); far = a.of("Ben"); check(racing(b2) and far != null, "page loaded again: back in the race"); if far: check(far.sim.pos.distance_to(b2.race.me.sim.pos) < 1.5, "in the same kart, %.0f m into the race" % b2.race.me.done)

func host() -> void:
	var a := player("Ada"); var b := player("Ben"); var c := player("Cat"); a.net.open(true); run(1.0); b.net.open(true); c.net.open(true); run(15.0, func() -> bool: return racing(a) and racing(b) and racing(c)); run(15.0)
	var bots := b.race.racers.filter(func(r: Racer) -> bool: return r.id.begins_with("c")); var was := bots.map(func(r: Racer) -> float: return r.done); a.link.close(); ps.erase(a); run(3.5)
	check(bots.all(func(r: Racer) -> bool: return r.sim.speed() > 2.0), "the host is gone: computer karts drive on"); run(4.0); check(b.net.host(), "Ben is the host"); check(bots.all(func(r: Racer) -> bool: return r.who == Racer.COMPUTER), "and drives them")
	var gone := range(bots.size()).map(func(i: int) -> float: return bots[i].done - was[i]); check(gone.all(func(x: float) -> bool: return x > 50.0), "they went on: %s m" % [gone.map(func(x: float) -> int: return int(x))]); run(1.0)
	var off := bots.map(func(r: Racer) -> float: return snappedf(r.sim.pos.distance_to(c.race.racers[r.slot].sim.pos), 0.01)); check(off.all(func(x: float) -> bool: return x < 1.5), "Cat sees the same, off by %s m" % [off]); check(grid_ids().filter(func(i: String) -> bool: return i.begins_with("c")).size() == 6, "Ada's kart has a computer")
	var t := run(230.0, func() -> bool: return c.race.phase == Race.OVER); check(c.race.phase == Race.OVER and b.race.phase == Race.OVER, "the race ends, after %.0f s more" % t)

func friends() -> void:
	var a := player("Ada"); var b := player("Ben"); a.net.open(false); run(1.0); b.net.enter("FAKES"); run(2.0); check(not a.net.busy(), "friends wait in the room"); a.net.set_cfg({laps = 3, long = false, level = 1, damage = true, cars = 0}); run(0.5); a.net.start(); run(15.0, func() -> bool: return racing(a) and racing(b)); check(a.race.racers.size() == 2, "only the two of them"); run(15.0)
	var c := player("Cat"); c.net.enter("FAKES"); run(4.0); check(racing(c) and a.race.racers.size() == 3 and b.race.racers.size() == 3, "a third one joins from the pits"); run(20.0); check(a.of("Cat") and a.of("Cat").sim.pos.distance_to(c.race.me.sim.pos) < 1.0 and c.race.me.pit == Racer.TRACK and c.race.me.done > 0.0, "and is on the track, %.0f m" % c.race.me.done)
	b.link.drop(7.0); run(6.0); check(not "Ben" in grid_ids() and not a.race.racers.any(func(r: Racer) -> bool: return r.out), "Ben drops out: a computer keeps the kart going"); run(4.0); check(a.of("Ben") != null, "and gives it back")
	var taken := []; for p: TestPlayer in [b, c]: p.net.taken.connect(func() -> void: taken.append(p))
	b.net.leave(); ps.erase(b); run(2.0); check(a.race.racers.any(func(r: Racer) -> bool: return r.out and r.name == "Ben"), "Ben leaves for good: the kart is gone"); check(a.race.order.back().name == "Ben", "and last")
	var t := run(230.0, func() -> bool: return c.race.phase == Race.OVER and a.race.phase == Race.OVER); check(a.race.phase == Race.OVER and c.race.phase == Race.OVER, "over after %.0f s more: %s" % [t, a.race.order.map(func(r: Racer) -> String: return r.name)]); run(20.0); check(not a.net.busy(), "the next one waits for the host")
	c.link.leave(); check(taken == [c] and not c.net.on, "the game hears when the site takes Cat out, and not when Ben left by himself")

func lobby() -> void:      # The host goes while the next in line waits in the room: the race goes on for who is in it
	var a := player("Ada"); var b := player("Ben"); var c := player("Cat"); a.net.open(false); run(1.0); b.net.enter("FAKES"); run(0.5); c.net.enter("FAKES"); run(2.0)
	a.net.set_cfg({laps = 3, long = false, level = 1, damage = true, cars = 6}); run(0.5); a.net.start(); run(15.0, func() -> bool: return racing(a) and racing(b) and racing(c)); run(5.0)
	b.in_race = false; b.net.done(); run(2.0); a.link.close(); ps.erase(a); run(8.0)
	check(c.net.host() and not b.net.host(), "Cat races, so Cat is the host and not Ben"); check(c.net.busy() and racing(c), "and the race goes on")
	var bots := c.race.racers.filter(func(r: Racer) -> bool: return r.id.begins_with("c")); check(not bots.is_empty() and bots.all(func(r: Racer) -> bool: return r.who == Racer.COMPUTER), "with Cat driving the computer karts")

func cheat() -> void:
	var a := player("Ada"); var b := player("Ben"); var c := player("Cat"); a.net.open(true); run(1.0); b.net.open(true); c.net.open(true); run(15.0, func() -> bool: return racing(a) and racing(b) and racing(c)); run(10.0)
	var far := a.of("Ben"); c.race.me.penalty = 5; run(0.3); c.race.me.penalty = 0; run(0.5); check(a.of("Cat").penalty == 5, "a penalty can't be taken back"); c.race.me.penalty = 5; run(0.5); var d0 := far.done
	b.race.me.done += 2 * b.race.track.length; run(0.5); check(far.done < d0 + 60.0, "two laps for free: nobody believes it"); b.race.me.finished = true; b.race.me.time = 20.0; run(0.3); check(not far.finished, "nor a finish out of nowhere"); b.race.me.finished = false; b.race.me.time = 0.0; b.race.me.done -= 2 * b.race.track.length; run(2.0)
	c.link.send("hit", [a.net.run, a.of("Cat").slot, a.race.me.slot, 0, 90000, 90000, 0, 0, 0], "Ada"); var v := a.race.me.sim.speed(); run(0.3); check(absf(a.race.me.sim.speed() - v) < 5.0, "a hit out of nowhere does nothing")
	check(room.members.size() == 3, "nobody is thrown out for a moment's trouble"); b.drive = func(p: TestPlayer) -> void: p.race.me.sim.pos += p.race.me.sim.vel.normalized() * 1.1       # 66 m/s faster than a kart
	run(12.0); check(not room.members.has("Ben"), "far too fast for long: thrown out")

## Someone slides onto the grass, to where another part of the track is nearer than their own, and stands there. That isn't cheating, so the others go on seeing them, and nobody is thrown out for it.
func shortcut() -> void:
	var a := player("Ada"); var b := player("Ben"); a.net.open(true); run(1.0); b.net.open(true); run(15.0, func() -> bool: return racing(a) and racing(b)); run(5.0)
	var tr := b.race.track; var me := b.race.me; var best := INF; var other := 0; var from := 0       # The first place ahead with another part of the track next to it
	for i in range(tr.nearest(me.sim.pos.x, me.sim.pos.z) + 40, tr.n):
		for j in range(0, tr.n, 2):
			var along := absf(j - i) * tr.step; var far := tr.points[i].distance_to(tr.points[j]); if minf(along, tr.length - along) > 120.0 and far < best: best = far; from = i; other = j
		if best < 23.0: break
	check(best < 23.0, "two parts of the track are %.0f m apart, at %d m" % [best, from]); run(90.0, func() -> bool: return me.sim.pos.distance_to(tr.points[from]) < 8.0)
	var there := tr.points[from].lerp(tr.points[other], 0.58)
	b.drive = func(_p: TestPlayer) -> void:
		var way := there - me.sim.pos; way.y = 0.0; me.sim.vel = way.limit_length(12.0); me.sim.pos += way.limit_length(12.0 * DT) - me.sim.vel * DT; me.sim.pos.y = tr.land(me.sim.pos.x, me.sim.pos.z) + 0.1
	run(6.0); check(tr.nearest(me.sim.pos.x, me.sim.pos.z) != tr.nearest(me.sim.pos.x, me.sim.pos.z, from), "Ben stands nearer to the other part"); check(room.members.has("Ben"), "and is still in the room")
	var off := a.of("Ben").sim.pos.distance_to(me.sim.pos) if a.of("Ben") else INF; check(off < 1.5, "where Ada sees them, off by %.1f m" % off)

## Two people and two computers, one lap, until Ben is this far from the line
func _nearly(metres: float) -> void:
	var a := player("Ada"); var b := player("Ben"); var c := player("Cat"); a.net.open(false); run(1.0); b.net.enter("FAKES"); c.net.enter("FAKES"); run(1.0); a.net.set_cfg(a.net.cfg.merged({laps = 1, cars = 4}, true)); a.net.start(); run(15.0, func() -> bool: return racing(a) and racing(b) and racing(c))
	run(200.0, func() -> bool: return b.race.laps * b.race.track.length - b.race.me.done < metres)

func finish() -> void:      # The connection drops as someone crosses the line. SECS is how long, METRES how far before it
	var secs := float(OS.get_environment("SECS")) if OS.get_environment("SECS") else 4.0; _nearly(float(OS.get_environment("METRES")) if OS.get_environment("METRES") else 20.0)
	var b := ps[1]; b.link.drop(secs); run(secs + 4.0); check(room.members.has("Ben"), "gone for %.0f s: still in the room" % secs)
	run(90.0, func() -> bool: return ps.all(func(p: TestPlayer) -> bool: return p.race.phase == Race.OVER)); check(room.members.has("Ben") and ps.all(func(p: TestPlayer) -> bool: return p.race.phase == Race.OVER), "and at the end, with the race over for everyone")
	for v: TestPlayer in [ps[0], ps[2]]: var r := v.of("Ben"); check(r != null and r.finished and not r.out and absf(r.time - b.race.me.time) < 0.1, "%s has their own time: %.2f and %.2f" % [v.name, r.time if r else -1.0, b.race.me.time])
	print("  scores: ", ps.map(func(p: TestPlayer) -> Dictionary: return p.net._liars))

func away() -> void:      # Long without a connection in the middle of the race, while a computer keeps the seat and drives at another speed
	var secs := float(OS.get_environment("SECS")) if OS.get_environment("SECS") else 30.0; _nearly(1150.0)
	var b := ps[1]; b.link.drop(secs); run(secs); var most := 0.0
	for i in 40: run(0.25); most = maxf(most, ps[0].net._liars.get("Ben", 0.0))
	var r := ps[0].of("Ben"); check(room.members.has("Ben") and r != null, "gone for %.0f s: still in the room, at most %.0f of 40" % [secs, most]); if r: check(r.sim.pos.distance_to(b.race.me.sim.pos) < 1.5, "seen where they are, off by %.2f m" % r.sim.pos.distance_to(b.race.me.sim.pos))

func late_cheat() -> void:      # Drops the connection to say afterwards that they finished. HOW: early, far or before
	var how := OS.get_environment("HOW") if OS.get_environment("HOW") else "far"; _nearly({far = 900.0, early = 300.0, before = 20.0}[how])
	var b := ps[1]; var goal := b.race.laps * b.race.track.length; var from := b.race.time; b.link.drop(5.0); if how == "before": run(3.0)
	b.drive = func(p: TestPlayer) -> void: p.race.me.finished = true; p.race.me.time = from + {far = 3.0, early = 1.0, before = -4.0}[how]; p.race.me.done = maxf(p.race.me.done, goal + 5.0)
	run(6.0); var seen := false
	for i in 40: run(0.25); var r := ps[0].of("Ben"); if r and r.finished and absf(r.time - b.race.me.time) < 0.1: seen = true
	check(not seen, "a finish that can't be true (%s) doesn't count" % how); check(not room.members.has("Ben"), "and who goes on saying it is thrown out")
