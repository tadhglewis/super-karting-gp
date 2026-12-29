extends SceneTree
## godot --headless -s test/pedals.gd: thumbs on the phone pedals. What does the kart get?
var K := 1.0
func _init() -> void: _go.call_deferred()
func touch(p: Vector2, on: bool, i := 0) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p * K; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func drag(p: Vector2, i := 0) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = p * K; Input.parse_input_event(e); Input.flush_buffered_events()
func _go() -> void:
	root.size = Vector2i(844, 390); var c := Controls.new(); root.add_child(c); await process_frame; c.device = Controls.TOUCH; c.driving = true; var t := Track.new(); var s := KartSim.new(); s.track = t; s.reset(t.place(5, 0), t.heading(5)); c.read(1.0 / 60, s); await process_frame; await process_frame; c._paint_shapes(c._view.size)
	K = 390.0 / c._view.size.y; var g: Rect2 = c._shape.gas; var b: Rect2 = c._shape.brake; print("screen ", c._view.size, " gas ", g, " brake ", b)
	for q: Array in [["gas, heel", g.end - Vector2(g.size.x * 0.5, 2)], ["gas, top", g.position + Vector2(5, 3)], ["just above the gas", g.position + Vector2(9, -14)], ["corner of the screen", c._view.size - Vector2(1, 1)], ["between them", Vector2((b.end.x + g.position.x) * 0.5 + 1, b.end.y - 9)], ["brake, heel", b.end - Vector2(b.size.x * 0.5, 2)], ["left of the brake", Vector2(b.position.x - 14, b.end.y - 20)], ["high up", Vector2(g.position.x, 130)]]:
		touch(q[1], true); for i in 20: c.read(1.0 / 60, s)
		print("%-22s gas %.2f brake %.2f" % [q[0], c.gas, c.brake]); touch(q[1], false); for i in 20: c.read(1.0 / 60, s)
	touch(g.get_center(), true); drag(Vector2(g.position.x, 100)); for i in 20: c.read(1.0 / 60, s)
	print("slid off the gas: gas %.2f" % c.gas); drag(b.get_center()); for i in 20: c.read(1.0 / 60, s)
	print("rolled to the brake: gas %.2f brake %.2f" % [c.gas, c.brake]); touch(b.get_center(), false); for i in 9: c.read(1.0 / 60, s)
	print("let go for 0.15 s: brake %.2f" % c.brake); quit()
