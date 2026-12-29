extends SceneTree
## godot --headless -s test/revs.gd: what the engine sounds like over time, in turns a minute and hertz: off the line, then lifting, then back on the gas.
func _init() -> void:
	var t := Track.new(); var s := KartSim.new(); s.track = t; s.reset(t.place(300, 0), t.heading(300)); s.held = true; s.throttle = 1.0; for i in 30: s.advance(1.0 / 60, 4)
	s.reset(t.place(-90, 0), t.heading(-90)); s.held = false; var a := AiDriver.new(s, 0.9); var rev := 1800.0; var rows := []
	for f in 60 * 24:
		a.drive(1.0 / 60); s.advance(1.0 / 60, 4); rev = lerpf(rev, s.revs(), 1.0 - exp(-16.0 / 60)); if f % 15 == 0: rows.append("%.2fs %3d km/h gas %.1f  old %5d  now %5d = %3d Hz" % [f / 60.0, s.speed() * 3.6, s.throttle, s.rpm, rev, rev * 0.76 / 60])
	for r: String in rows: print(r)
	quit()
