extends SceneTree
## godot --headless --fixed-fps 60 -s test/hills.gd: one lap of San Francisco seen from behind the kart, or of the track in TRACK. How far ahead is the first road that you see over your own helmet? It may not get much farther away downhill, and the view may not jump.
## Pictures at some metres along the track: xvfb-run godot --fixed-fps 60 -s test/hills.gd -- <folder> 1100 1114
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main)
	while main.state == "loading": await process_frame
	var id := OS.get_environment("TRACK"); main.opt.track = id if id else "san_francisco"; main.opt.cars = 0; main.opt.camera = 1; main.opt.races = 9; main.opt.sky = 0; main.opt.hour = 0; main.opt.quali = 0; main.opt.shake = 0; main.opt.quality = 0; seed(3); await main._solo()
	var race: Race = main.race; race._make_ai(race.me); var t: Track = main.track; var c: Camera3D = main.cam; var me := race.me; var far := [0.0, 0.0, 0.0]; var n := [0, 0, 0]; var low := 9.0; var fast := 0.0; var was := 0.0; var shots := Array(a.slice(1)).map(func(x: String) -> float: return float(x)); var start := -1.0
	while true:
		await process_frame
		if race.time < 8.0: continue
		if start < 0.0: start = me.done
		if me.done > start + t.length: break
		var tip := asin(-c.global_basis.z.y); fast = maxf(fast, absf(tip - was) * 60.0 if was != 0.0 else 0.0); was = tip; low = minf(low, c.position.y - t.land(c.position.x, c.position.z))
		var slope := (t.place(me.s + 1.5, 0.0).y - t.place(me.s - 1.5, 0.0).y) / 3.0; var k := 0 if slope < -0.1 else (2 if slope > 0.1 else 1)
		var top := me.view.eye() + Vector3(0, 0.14, 0); var d := c.position.distance_to(top); var line := (top.y - c.position.y) / Vector2(top.x - c.position.x, top.z - c.position.z).length(); var sees := 60.0
		for m in range(4, 60):
			var p := t.place(me.s + m, me.lat); if c.position.y + line * (Vector2(p.x - c.position.x, p.z - c.position.z).length()) < p.y: sees = m; break
		far[k] += sees; n[k] += 1
		if shots and fposmod(me.s - shots[0], t.length) < 3.0:
			RenderingServer.render_loop_enabled = true
			await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%d.jpg" % [a[0], shots[0]], 0.9); RenderingServer.render_loop_enabled = false; print("picture %d" % shots.pop_front())
	for k in 3: far[k] /= maxi(n[k], 1)
	var ok: bool = far[0] < far[1] * 1.5 and low > 0.7 and fast < 0.8
	print("%s  first road over your helmet: %.0f m ahead downhill, %.0f m on the flat, %.0f m uphill. The view is at least %.2f m above the road, and tips by at most %.2f a second" % ["ok  " if ok else "FAIL", far[0], far[1], far[2], low, fast]); quit(int(not ok))
