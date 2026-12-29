extends SceneTree
## godot --headless -s test/rain.gd -- [water on the line] [water beside it] [slick|wet] [skill] [offset in corners]: laps on an empty track with that much water.
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var t := Track.new(OS.get_environment("TRACK")); var w := Weather.new(); w.begin(t, Weather.WET, 1, 180.0); w.line = float(a[0]); w.film = float(a[1])
	var k := KartSim.new(); k.track = t; k.weather = w; k.wets = a[2] == "wet"; k.reset(t.place(-20, 0), t.heading(-20)); for i in 4: k.temp[i] = 50.0 if k.wets else 72.0
	var d := AiDriver.new(k, float(a[3])); var time := 0.0; var lap := 0; var from := 0.0; var last := t.locate(k.pos, k.at).x; var off := 0; var slides := 0; var spun := -9.0; var said := []
	if a.size() > 5: d.care = float(a[5])
	while time < 330.0 and lap < 4:
		if a.size() > 4: var c := t.at(t.curve, t.locate(k.pos, k.at).x + 8.0); d.want_offset = -signf(c) * float(a[4]) if absf(c) > 0.03 else 0.0
		d.drive(1.0 / 60); k.advance(1.0 / 60, 2); time += 1.0 / 60; var s := t.locate(k.pos, k.at)
		if absf(s.y) > 6.0: off += 1
		if last > t.length * 0.8 and s.x < t.length * 0.2:
			lap += 1; if lap > 1: said.append("%.2f (off %d, slides %d)" % [time - from, off, slides])
			from = time; off = 0; slides = 0
		last = s.x; var sl := absf(atan2(k.vel.dot(k.basis.x), maxf(k.vel.dot(-k.basis.z), 0.1)))
		if sl > 0.4 and k.speed() > 5.0 and time > spun + 3.0: spun = time; slides += 1
	print(" ".join(a), "  ", ", ".join(said), "  temp ", Array(k.temp).map(func(q: float) -> int: return int(q)), " wear ", snappedf(k.wear[2], 0.001), " pools ", w.pools.size()); quit()
