extends SceneTree
## godot --headless -s test/season.gd [-- races | street 0..2]: (street: one race of the Street series, a computer drives me) the points, what is saved, and a whole Club season with real races in which I run into someone. Says FAIL when something is wrong. Without "races" only the parts that need no driving.
var bad := 0
func check(ok: bool, what: String) -> void: print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
## A file knows no whole numbers, so both go through one.
func same(p: Dictionary, q: Dictionary) -> bool: return JSON.stringify(JSON.parse_string(JSON.stringify(p))) == JSON.stringify(JSON.parse_string(JSON.stringify(q)))
func again(a: Season) -> Season: var b := Season.new(); b.take(JSON.parse_string(JSON.stringify(a.kept()))); return b
func order(s: Dictionary, first: Array) -> Array: return first + (s.field + [""]).filter(func(n: String) -> bool: return n not in first)
func _init() -> void:
	seed(3)
	var a := Season.new(); a.last_cup.rounds = 5; a.last_cup.kind = 2; a.start_cup(); var s := a.cup
	check(s.rounds.size() == 5 and s.rounds[2].long and s.rounds[2].laps == 5 and not s.rounds[0].long, "five races, the third with a pit stop"); check(s.rounds.all(func(q: Dictionary) -> bool: return q.sky == Weather.DRY), "dry unless asked"); check(s.field.size() == 7 and Season.grid(s).size() == 8 and Season.grid(s)[4] == "", "I start in the middle")
	var x: String = s.field[0]; var y: String = s.field[1]
	s.results.append({order = order(s, [x, "", y]), fast = ""}); var t := Season.table(s)
	check(t[0].name == x and t[0].points == 15 and t[1].name == "" and t[1].points == 13, "15 for a win, 12 and one for the fastest lap"); check(Season.grid(s)[-1] == x and Season.grid(s)[-2] == "", "the leader starts last")
	s.results = [{order = order(s, [x, y]), fast = "-"}, {order = order(s, [y, x]), fast = "-"}]; t = Season.table(s); check(t[0].points == t[1].points and t[0].name == y, "the same points: the last race decides")
	s.quali = 1; check(Season.quali_left(s) == 1, "qualifying is still to come"); a.qualify(s, order(s, [y, "", x])); check(Season.quali_left(s) == 0 and Season.grid(s)[1] == "", "the grid is what the qualifying gave"); s.results.append({order = order(s, [x, y]), fast = "-"}); check(Season.quali_left(s) == 1 and not Season.qualified(s), "and the next race has its own"); s.results.pop_back()
	var told := [0]; a.changed.connect(func() -> void: told[0] += 1); a.save(); var b := again(a); check(told[0] == 1 and same(b.cup, a.cup) and Season.place(b.cup) == Season.place(a.cup), "saved and read again"); check(a.where() == "Championship, race 3 of 5", "a save says where you are: " + a.where())
	b = Season.new(); b.take({cup = {rounds = 3}, career = 5}); check(b.cup.is_empty() and b.career.stage == 0, "a broken save starts over")
	b = Season.new(); b.take({cup = {rounds = 3}, career = {series = {field = ["Nobody"]}}}); check(b.cup.is_empty() and b.career.series.is_empty() and b.career.has("best"), "so does a season that makes no sense")
	check(Season.PEOPLE.keys().all(func(n: String) -> bool: return n in Race.NAMES and ["hi", "sore", "even", "lost", "won", "sorry"].all(func(k: String) -> bool: return Season.PEOPLE[n].get(k, "") != "")), "every rival has something to say")
	check(range(12).all(func(i: int) -> bool: var c := Season.colours({field = Season.PEOPLE.keys().slice(0, 9)}, i).values(); return i not in c and c.all(func(q: int) -> bool: return c.count(q) == 1)), "nobody drives in anybody else's colours")
	a.career.top = [0.0]; a.career.won = [0.0]; check(a.prizes() == [0, 1] and a.yours("plate") == [0, 1] and a.yours("livery") == [0, 12] and a.yours("helmet") == [0], "what the Club brings")
	a.start_cup(); s = a.cup; for i in s.rounds.size(): s.results.append({order = order(s, [""]), fast = ""})
	check(Season.place(s) == 1 and Season.over(s), "won them all")
	if "races" in OS.get_cmdline_user_args(): _club()
	if "street" in OS.get_cmdline_user_args(): _street(int(OS.get_cmdline_user_args()[1]))
	b = Season.new(); b.career.best = 1; for k in 3: b.start_stage(k); var host: String = Season.STAGES[k].host; check(b.career.series.said.name == host and host in b.career.series.field and b.career.series.field.size() == Season.STAGES[k].field, "%s greets you in the %s and drives there" % [host, b.career.series.name]); check(Season.races_of(k).map(func(q: Dictionary) -> String: return q.track) == b.career.series.rounds.map(func(q: Dictionary) -> String: return q.track), "the races you see before are the ones you get")
	for from: int in [1, 0]:      # Again, and from another cup
		b.start_stage(from); s = b.career.series; var foe: String = s.field[0]; for i in s.rounds.size(): s.results.append({order = order(s, s.field.slice(0, 4)), fast = ""})
		s.minds = {foe: {sore = 1.4, heat = 3.0, met = 3, ahead = 1}}; b._promote(); check(Season.angry(s) == [foe], "%s is angry in the %s" % [foe, s.name])
		b.start_stage(1); s = b.career.series; check(s.results.is_empty() and s.minds[foe].sore == 0.0 and s.said.name == Season.STAGES[1].host and b.career.best == 1, "and calm when the National Cup starts"); check(foe in s.field and Season.rivals(s.minds) == [foe], "but still drives there")
	b.start_stage(1); s = b.career.series; var eases := []; for i in s.rounds.size(): eases.append(Season.ease_of(s)); s.results.append({order = order(s, []), fast = "-"})
	check(eases[0] > 0.02 and eases[-1] == 0.0 and range(1, eases.size()).all(func(i: int) -> bool: return eases[i] < eases[i - 1]), "the National Cup gets quicker race by race"); b.start_stage(0); check(Season.ease_of(b.career.series) == 0.0 and Season.ease_of(a.cup) == 0.0, "and the others don't"); b.start_stage(2); s = b.career.series; check(Season.quali_left(s) == 1, "one part of qualifying in the Street Cup"); for i in s.rounds.size() - 1: s.results.append({order = order(s, []), fast = "-"})
	check(Season.quali_left(s) == 3, "and three before its last race")
	print("all fine" if bad == 0 else "FAIL  %d wrong" % bad); quit(int(bad > 0))

func _club() -> void:
	var tr := Track.new(); var w := World.new(); root.add_child(w); w.track = tr
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json")); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], tr.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(tr, w); var a := Season.new(); a.start_stage(0); var s: Dictionary = a.career.series; var hurt := ""; var told := []
	r.said.connect(func(k: String, m: Dictionary) -> void: if k in ["grudge", "payback", "even", "calm"]: told.append([k, m.name]))
	while not Season.over(s):
		var k := Season.round_of(s); r.clear(); r.laps = s.rounds[k].laps; r.long = s.rounds[k].long; r.level = 0; r.damage = true; told.clear()
		for n: String in Season.grid(s): r.add(Racer.ME if n == "" else Racer.COMPUTER, n if n else "You", 5, 1, 1)
		r.line_up(); a.begin(s, r); r._make_ai(r.me); var angry := Season.angry(s)
		if k == 1: check(angry == [hurt] and r.temper.threat(r.racers.filter(func(q: Racer) -> bool: return q.name == hurt)[0], r.me) > 0, "%s is still angry on the next grid" % hurt)
		if k == 1: check(r.me.sim.steering == 0.0, "the kart is whole again")
		r.go(); var hit := k > 0; var first := false
		for f in 60 * 60 * 12:
			r.step(1.0 / 60)
			if not hit and r.time > 150.0: hit = true; var q: Racer = r.racers.filter(func(o: Racer) -> bool: return o != r.me and not o.finished)[0]; hurt = q.name; r.temper.struck(r.me, q, 6.5); r.me.sim.steering = 0.9
			if r.me.finished and not first: first = true; a.score(r); check(a.scored() and Season.round_of(s) == k + 1, "counted at the flag"); var n1 := JSON.stringify(s.results); check(not a.score(r) and JSON.stringify(s.results) == n1, "counting twice changes nothing")
			if r.phase == Race.OVER: break
		a.score(r); var o: Array = s.results[k].order; check(o == r.order.map(func(q: Racer) -> String: return "" if q == r.me else q.name), "the order of the table is the order at the end"); check(Season.round_of(s) == k + 1, "race %d counted once" % (k + 1))
		print("  race %d: %s  said %s  %s  sore %s" % [k + 1, o, s.said, told, s.minds.keys().map(func(n: String) -> Array: return [n.left(5), s.minds[n].sore, s.minds[n].heat])]); a.leave()
	print("  ", Season.table(s)); check(int(a.career.best) == int(Season.place(s) <= Season.UP), "the next stage opens for the top three"); check((0 in a.prizes()) == (Season.place(s) <= Season.UP) and s.prizes.size() == a.prizes().size(), "and the prize comes with it"); var b := again(a); check(same(b.career, a.career), "the campaign is saved")

func _street(k: int) -> void:
	var a := Season.new(); a.start_stage(2); var s: Dictionary = a.career.series; check(s.rounds[-1].hour == 4 and s.rounds[0].hour != 4, "the last race of the Street series is at night"); check(s.rounds.size() == Track.STREET.filter(Track.here).size() and s.rounds.all(func(q: Dictionary) -> bool: return q.track in Track.STREET) and s.field.size() == 11, "a race in every city, twelve karts"); check(s.rounds[-1].track == "new_orleans" and s.rounds[-1].long, "it ends with the long one in New Orleans")
	for i in k: s.results.append({order = Season.grid(s), fast = "-"})
	var tr := Track.new(s.rounds[k].track); var w := World.new(); root.add_child(w); w.track = tr; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(tr.path("world/world.json"))); w.walls = it.walls; w.boxes = it.boxes
	for p: Array in it.pit: w.pit.append(Vector3(p[0], tr.land(p[0], -p[1]), -p[1]))
	var r := Race.new(); root.add_child(r); w._lights(it); r.setup(tr, w); r.laps = s.rounds[k].laps; r.long = s.rounds[k].long; r.level = 4; r.damage = true; var saves := 0; var seen := {}
	for n: String in Season.grid(s): r.add(Racer.ME if n == "" else Racer.COMPUTER, n if n else "You", 5, 1, 1)
	r.line_up(); a.begin(s, r); r._make_ai(r.me); r.go(); var was := {}
	for f in 60 * 60 * 25:
		r.step(1.0 / 60)
		for q in r.racers:
			if q.ghost > 2.45 and was.get(q, 0.0) < 0.1: saves += 1
			was[q] = q.ghost
		if r.phase == Race.OVER: break
	a.score(r); check(r.phase == Race.OVER and Season.round_of(s) == k + 1, "race %d ran and counted" % (k + 1)); check(r.racers.filter(func(q: Racer) -> bool: return q.out).size() < 3, "nearly everybody gets home")
	if r.long: check(r.racers.filter(func(q: Racer) -> bool: return q.stops == 0).size() < 2, "they made their stop")
	print("  %s, %.0f s, %d rescues" % [tr.id, r.time, saves]); for q in r.order: print("  %d %-16s %.1f +%d best %.2f stops %d%s" % [q.place, q.name, q.time, q.penalty, q.best_lap, q.stops, " OUT" if q.out else ""])
