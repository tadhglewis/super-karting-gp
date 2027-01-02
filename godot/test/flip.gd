extends SceneTree
## godot --headless -s test/flip.gd [-- <track> <tries> all]: a player takes the bends at about racing speed, turning hard, and rides up the kerb on the inside. Every try is the same each time.
## Counts the tries that hit the hump of the kerb while cornering hard: how many leaned over 15 degrees, and how many ended upside down. Once the player just goes on turning, and once they steer back when it leans.
## Flipping should stay possible, but be rare, and steering back should nearly always save it. Half of the tries steer with keys and half with a thumb that slides.
## On its own it tries the Simulator style without gears, where the kart tips most. `all` adds the other styles and the kart with gears.
const LEANS := 15.0
const NOTICED := 8.0       ## Degrees at which the player sees it,
const REACTS := 15         ## and the frames until their hands do something: a quarter of a second
const STYLES := ["Simulator", "Realistic", "Arcade"]
var t: Track

func _init() -> void: _go.call_deferred()

func clip(spot: Array, luck: RandomNumberGenerator, gears: bool, help: int, back: bool) -> Dictionary:
	var s0: float = spot[0] - luck.randf_range(4.0, 22.0); var side: float = spot[1]; var much := luck.randf_range(0.88, 1.10); var over := luck.randf_range(0.5, 1.1); var keys := luck.randi() % 2 == 0
	var c := Controls.new(); root.add_child(c); c.help = help; c.sense = luck.randf_range(0.8, 1.3); c.device = Controls.TOUCH; c.touch_steer = Controls.BUTTONS if keys else Controls.SLIDE
	var s := KartSim.new(); s.track = t; s.gears = gears; s0 = fposmod(s0, t.length); var i0 := int(s0 / t.step) % t.n; var v0 := clampf(t.pace(gears)[i0] * much, 9.0, 35.0 if gears else 30.0)
	s.reset(t.place(s0, t.line[i0]), t.heading(s0)); s.vel = s.forward() * v0; s.axle = v0 / KartSim.RADIUS_R; s.settle(); s.rpm = s.axle * s.ratio() * 9.5493; s.temp.fill(88.0); s._tick = 0
	var hit := false; var notices := -1; var first := -1; var took := 0
	for f in 180:
		var q := t.locate(s.pos, s.at); var half := t.half_l[s.at] if side > 0.0 else t.half_r[s.at]; var want := side * (half + over - 0.59)
		var ask := clampf((want - q.y) * 0.16, -0.35, 0.35) - wrapf(s.basis.get_euler().y - t.heading(q.x + s.speed() * 0.25), -PI, PI)
		var lean := rad_to_deg(asin(clampf(s.basis.x.dot(t.normal(s.pos.x, s.pos.z)), -1.0, 1.0)))
		if s.kerb > 0.9 and s.g_force.x * side < -1.7: hit = true      # On the hump, and turning to its side
		if absf(lean) > LEANS and first < 0: first = f
		if s.basis.y.y < 0.3: took = f - first; break
		if first < 0 and absf(q.y) > half + 3.0: break      # Off into the grass
		if absf(lean) < 4.0: notices = -1
		elif absf(lean) > NOTICED and notices < 0: notices = f
		if back and notices >= 0 and f - notices >= REACTS: ask = signf(lean)      # Steers to the side that it falls to
		if not keys: c._touch[1] = ["wheel", Vector2.ZERO, Vector2(-clampf(ask * 3.0, -1.0, 1.0) * c._span(), 0.0)]
		elif absf(ask) > 0.07: c._touch[1] = ["left" if ask > 0.0 else "right", Vector2.ZERO, Vector2.ZERO]
		else: c._touch.erase(1)
		c._touch[2] = ["gas", Vector2.ZERO, Vector2.ZERO]; c.read(1.0 / 60, s); s.advance(1.0 / 60, 3)
	c.free(); return {hit = hit, lean = first >= 0, over = took > 0, took = took}

func _go() -> void:
	var a := OS.get_cmdline_user_args(); t = Track.new(a[0] if a.size() else "pittsburgh"); var tries := int(a[1]) if a.size() > 1 else 350; var all := a.size() > 2; var bad := 0; var spots := []
	for side: float in [1.0, -1.0]:
		var k := t.kerb_l if side > 0.0 else t.kerb_r; var run := 0
		for i in t.n:
			run = run + 1 if k[i] > 0.4 else 0
			if run == int(6.0 / t.step) and t.curve[i] * side > 0.005: spots.append([(i - run) * t.step, side])
	for gears: bool in ([false, true] if all else [false]):
		for help: int in (3 if all else 1):
			for back: bool in [false, true]:
				var n := 0; var lean := 0; var over := 0; var took := 0
				for k in tries:
					var luck := RandomNumberGenerator.new(); luck.seed = k; var r := clip(spots[k % spots.size()], luck, gears, help, back); if not r.hit: continue
					n += 1; lean += int(r.lean); over += int(r.over); took += r.took
				print("%-12s %-5s %-9s  %-10s: %3d hard hits on a kerb, %3d leaned, %3d flipped (%.1f%%), %.2f s from leaning to over" % [t.id, "gears" if gears else "plain", STYLES[help], "steer back" if back else "turn on", n, lean, over, 100.0 * over / maxi(n, 1), took / 60.0 / maxi(over, 1)])
				if gears or help > 0 or n < 50: continue
				var part := float(over) / n
				if back and part > 0.03: bad += 1; print("FAIL  steering back does not save it")
				elif not back and (part > 0.12 or over == 0 and a.is_empty()): bad += 1; print("FAIL  it flips too easily" if over else "FAIL  it can't flip any more")
	print("ok" if bad == 0 else "%d wrong" % bad); quit(bad)
