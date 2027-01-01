extends SceneTree
## godot --headless --fixed-fps 60 -s test/edge.gd [-- <track>]: along the kerbs of every track in a time trial. With a wheel on the edge nobody complains. Right off the track the lap is gone, and over grass the engineer has a word about it.
var main: Node
var bad := 0
func _init() -> void: _go.call_deferred()
func check(ok: bool, what: String) -> void: bad += int(not ok); print("  %s  %s" % ["ok" if ok else "BAD", what])

## The longest stretch of kerb on this side, as [from, metres].
func stretch(t: Track, side: float) -> Array:
	var k := t.kerb_l if side > 0.0 else t.kerb_r; var run := 0; var best := [0.0, 0.0]
	for i in t.n: run = run + 1 if k[i] > 0.4 else 0; if run * t.step > best[1]: best = [(i - run + 1) * t.step, run * t.step]
	return best

## Holds my kart with its inner rear wheel `inside` metres inside the edge all along there. What was said, and how many wheels were in the grass.
func along(at: Array, side: float, inside: float) -> Dictionary:
	var race: Race = main.race; var t := race.track; var me := race.me; var talk: Talk = main.sound.talk; var s: float = at[0] + 1.0; var heard := []; var off := 0
	var told := func(w: String, _m: Dictionary) -> void: heard.append(w)
	race.said.connect(told); talk._at.clear(); talk._queue.clear(); talk.saying = {}
	me.foul = false; me.off_for = 0.0; me.off_counted = false; me.ghost = 0.0; var until: float = s + minf(at[1] - 2.0, 30.0)
	while s < until:
		var i := int(s / t.step) % t.n; var v := maxf(t.pace(race.gears)[i], 10.0); var half := t.half_l[i] if side > 0.0 else t.half_r[i]; var lat := side * (half - inside + me.sim.width_r * 0.5)
		me.sim.held = false; me.sim.reset(t.place(s, lat), t.heading(s)); me.sim.vel = me.sim.forward() * v; me.sim.axle = v / KartSim.RADIUS_R; me.s = s; me.lat = lat; me.lap = 1; me.done = s; me.spun = false; await physics_frame; s += v / 60.0
		off = maxi(off, Array(me.sim.ground).count(Track.GRASS)); if talk._queue.any(func(q: Dictionary) -> bool: return q.key == "lawn") or talk.saying.get("key", "") == "lawn": heard.append("lawn"); talk._queue.clear(); talk.saying = {}
	race.said.disconnect(told); return {heard = heard, foul = me.foul, grass = off}

func _go() -> void:
	var a := OS.get_cmdline_user_args(); main = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	for id: String in ([a[0]] if a.size() else Track.ALL.keys()):
		main.opt.races = 9; main.opt.track = id; main.opt.damage = false; await main._time_trial(); while main.race.phase != Race.GREEN or main.race.track.id != id: await physics_frame
		for f in 30: await physics_frame
		for side: float in [1.0, -1.0]:
			var at := stretch(main.race.track, side); var where := "%s, %s, %.0f m of kerb" % [id, "left" if side > 0.0 else "right", at[1]]; if at[1] < 10.0: print("  no long kerb: ", where); continue
			for inside: float in [0.7, 0.3, 0.0]:
				var it := await along(at, side, inside); check(not it.foul and "lawn" not in it.heard and "foul" not in it.heard, "%s, inner wheels %.1f m inside, %d in the grass: %s" % [where, inside, it.grass, it.heard])
			var out := await along(at, side, -1.6); check(out.foul and "foul" in out.heard, "%s, right off it, %d in the grass: %s" % [where, out.grass, out.heard]); if out.grass >= 3: check("lawn" in out.heard, "and the lawn is mentioned")
	print("%d wrong" % bad); quit(int(bad > 0))
