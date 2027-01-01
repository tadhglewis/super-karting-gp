extends SceneTree
## godot --headless --fixed-fps 60 -s test/deleted.gd [-- <folder for pictures>]: a lap in the qualifying or a time trial that doesn't count says so while you drive it, and one that counts never says it doesn't.
var main: Node
var out := ""
var bad := 0
func _init() -> void: _go.call_deferred()
func check(ok: bool, what: String) -> void: bad += int(not ok); print("  %s  %s" % ["ok" if ok else "BAD", what])
func shot(n: String) -> void:
	if out == "": return
	RenderingServer.render_loop_enabled = true
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.92); RenderingServer.render_loop_enabled = false

## My kart on the track, `back` metres before the line, as if it had come all the way round, and `out_by` metres past the edge.
func put(back: float, out_by := -99.0) -> void:
	var race: Race = main.race; var t := race.track; var me := race.me; var s := t.length - back; var i := int(s / t.step) % t.half_l.size(); var h := t.heading(s); var lat := 0.0 if out_by < -9.0 else t.half_l[i] + out_by
	me.sim.held = false; me.ghost = 0.0; me.sim.reset(t.place(s, lat), h); me.sim.vel = me.sim.forward() * 15.0; me.sim.axle = 15.0 / KartSim.RADIUS_R; me.s = s; me.lat = lat; me.lap = maxi(me.lap, 1); me.done = me.lap * t.length - back; me.lap_from = race.time - 40.0; me.foul = false; me.off_for = 0.0; me.off_counted = false; main.hud.note_for = 0.0; main.hud.note = ""; main.hud.note_sub = ""

## Drives on to the line, and gives back what was told there.
func over() -> String:
	var race: Race = main.race; var lap := race.me.lap
	for f in 600:
		await physics_frame
		if race.me.lap > lap: return main.hud.note + " / " + main.hud.note_sub
	return "never got there"

func start(quali: bool, sky: int) -> void:
	main.opt.races = 9; main.opt.cars = 3; main.opt.quali = 1; main.opt.kind = 0; main.opt.laps = 3; main.opt.sky = sky; main.opt.camera = 1; main.opt.track = "mooresville"; seed(3); if quali: await main._solo()
	else: await main._time_trial()
	while main.race.phase != Race.GREEN: await physics_frame
	main.race._make_ai(main.race.me); main.race.until = 9999.0
	for f in 120: await physics_frame

func _go() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0] if a.size() else ""; if out: RenderingServer.render_loop_enabled = false
	main = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	for w: Array in [["qualifying", true, Weather.DRY], ["qualifying in the rain", true, Weather.WET], ["time trial", false, Weather.DRY]]:
		print(w[0]); await start(w[1], w[2]); var race: Race = main.race; var me := race.me; var hud: Hud = main.hud
		put(60.0); var said := await over(); check(me.best_lap > 0.0 and "count" not in said, "a clean lap counts: " + said)
		var was := me.best_lap; put(1.5, 0.9); me.lap_from = race.time - 30.0; said = await over(); check(me.best_lap < was and "count" not in said, "so does one that ends with the wheels just outside: " + said)
		put(300.0); race.rescue(me); await process_frame; check("count" in hud.note_sub, "put back by the marshals: %s / %s" % [hud.note, hud.note_sub]); await shot("%s-rescue" % w[0])
		put(300.0); race.rescue(me, "cut"); await process_frame; check("count" in hud.note_sub, "put back after a shortcut: %s / %s" % [hud.note, hud.note_sub]); await shot("%s-cut" % w[0])
		put(60.0); me.lap_from = race.time - 20.0; race.rescue(me); me.sim.vel = me.sim.forward() * 15.0; was = me.best_lap; race.record = was; race.fastest = null; said = await over(); check(me.best_lap == was and "count" in said, "at the line: " + said); check(race.record == was and race.fastest == null, "and it is no record"); await shot("%s-line" % w[0])
		put(300.0, 0.9); race.spoil(me, "limits"); main._heard("foul", {}); await shot("%s-off" % w[0]); hud.note_for = 0.0; for f in 20: await physics_frame
		race.spoil(me, "limits"); await shot("%s-later" % w[0]); main._heard("pit_in", {}); check("count" in hud.note_sub, "in the pits: " + hud.note_sub)
	print("%d wrong" % bad); quit(int(bad > 0))
