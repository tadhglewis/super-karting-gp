extends SceneTree
## godot --headless -s test/pause.gd: pauses a race while race control speaks, with another line waiting. Nobody may speak until the race goes on, and a race started again must not hear the rest of the old one. Runs at the real pace, because sound does. Says FAIL when something is wrong.
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func real(secs: float) -> void: await create_timer(secs, true, false, true).timeout
func _init() -> void: _go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false; Saves.folder = "user://test_pause/"; DirAccess.make_dir_absolute(Saves.folder)
	var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main); while main.state == "loading": await process_frame
	main._start_alone(); while main.state != "race": await process_frame
	var s: Sound = main.sound; var v := s._voice; var told: Array[String] = []; s.speaking.connect(func(t: String, _secs: float) -> void: if t: told.append(t))
	s.quiet(); s.talk.say("rescue"); s.talk.say("pit_out"); while not v.playing: await process_frame
	await real(0.4); check(v.get_playback_position() > 0.0 and told.size() == 1, "race control speaks, and a line waits"); main.hud.tell("NOT THAT WAY", "", 1, 3.0)
	main._pressed("pause"); await real(0.2); var at := v.get_playback_position(); var drops: float = main.world.air._clock; var left: float = main.hud.said_for; await real(5.0)
	check(is_equal_approx(main.world.air._clock, drops) and drops > 0.0, "rain stands still in the air"); check(s._loops.values().all(func(p: AudioStreamPlayer) -> bool: return not p.playing), "and nobody hears it, or anything else")
	check(main.state == "paused" and is_equal_approx(v.get_playback_position(), at), "it is still while the race is"); check(told.size() == 1, "and so is the line that waits")
	check(is_equal_approx(main.hud.said_for, left) and main.hud.note_for > 2.0, "the messages wait too")
	main._resume(); await real(0.4); check(v.playing and v.get_playback_position() > at, "it goes on where it was"); check(main.world.air._clock > drops and s._loops.rain.playing, "and so does the rain")
	var until := Time.get_ticks_msec() + 8000
	while told.size() < 2 and Time.get_ticks_msec() < until: await process_frame
	check(told.size() >= 2, "and then comes the line that waited")
	s.quiet(); s.talk.say("rescue"); while not v.playing: await process_frame
	main._pressed("pause"); main.opt.voice = false; main._apply(); main._resume(); check(v.volume_db < -70.0, "switched off while it waits, it isn't heard"); main.opt.voice = true; main._apply()
	main._pressed("pause"); main._again(); while main.state != "race": await process_frame
	check(not v.playing and main.hud.said_for <= 0.0, "a race started again hears nothing of the old one"); told.clear(); until = Time.get_ticks_msec() + 6000
	while not v.playing and Time.get_ticks_msec() < until: await process_frame
	check(v.playing and not v.stream_paused, "and has a voice of its own")
	var rival: Racer = main.race.racers.filter(func(r: Racer) -> bool: return r != main.race.me)[0]; until = Time.get_ticks_msec() + 30000
	while rival.sim.speed() < 5.0 and Time.get_ticks_msec() < until: await process_frame
	s.quiet(); s._play(s.talk.lines.r_past_cool[0], rival); var far := 0.0; var from := rival.sim.pos
	for i in 40: await process_frame; far = maxf(far, s._shout.position.distance_to(rival.sim.pos))
	check(s._shout.playing and rival.sim.pos.distance_to(from) > 1.0 and far < 1.5, "a rival's voice moves along with their kart: it went %.1f m, and the voice was %.1f m off at most" % [rival.sim.pos.distance_to(from), far])
	for f in DirAccess.get_files_at(Saves.folder): DirAccess.remove_absolute(Saves.folder + f)
	DirAccess.remove_absolute(Saves.folder); print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))
