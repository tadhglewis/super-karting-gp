class_name TestPlayer
extends RefCounted
## One player of a test: their own race, their own net.gd and their own connection, but no picture. A computer driver holds the wheel.

static var track: Track
static var walls: Dictionary
var race: Race
var net: Net
var link := FakeLink.new()
var name := ""
var drive := func(_p: TestPlayer) -> void: pass       ## Called before each step, for a driver that does something special
var frozen := false       ## The page is asleep: nothing runs
var in_race := false
var late := false
var seen := {}

func _init(root: Node, room: FakeRoom, who: String, delay: float, jitter := 0.008, loss := 0.0) -> void:
	name = who; link.room = room; link.id = who; link.delay = delay; link.jitter = jitter; link.loss = loss; link.rng.seed = hash(who); link.clock_off = link.rng.randf_range(-90000.0, 90000.0)
	if track == null: track = Track.new(OS.get_environment("TRACK") if OS.get_environment("TRACK") else Track.FIRST); walls = JSON.parse_string(FileAccess.get_file_as_string(track.path("world/world.json")))
	var w := World.new(); w.track = track; w.walls = walls.walls; w.boxes = walls.boxes; w.set_process(false); root.add_child(w)
	for p: Array in walls.pit: w.pit.append(Vector3(p[0], track.land(p[0], -p[1]), -p[1]))
	w._lights(walls); race = Race.new(); root.add_child(race); race.setup(track, w); root.add_child(link)
	net = Net.new(); net.dl = link; net.track = track.id; net.cfg.track = track.id; net.race = race; net.look = {name = who, number = 7, livery = hash(who) % 12, style = 0}; net.set_physics_process(false); root.add_child(net)
	race.ended.connect(func() -> void: net.over()); net.race_on.connect(_begin); net.set_process(false)

func _begin(grid: Array, is_late: bool) -> void:
	race.clear(); race.judge = net.host(); race.practice = false; race.long = net.cfg.long; race.laps = int(net.cfg.laps); race.sky = int(net.cfg.sky); race.seed_ = net.seed_; race.level = [1, 2, 4][int(net.cfg.level)]; race.damage = net.cfg.damage; race.safety = net.cfg.safety; in_race = true; late = is_late
	if net.part: race.session = 1; race.parts = 1; race.stay = grid.size(); race.laps = 999; race.long = false
	for g: Dictionary in grid: race.add(Racer.ME if g.id == link.me.id else (Racer.COMPUTER if str(g.id).begins_with("c") and net.host() else Racer.REMOTE), str(g.name), int(g.number), int(g.livery), int(g.style), str(g.id))
	race.line_up()
	if net.has_method("begin"): net.begin(is_late)
	elif is_late: race.join_late(race.me); race.phase = Race.LIGHTS
	if race.me.ai == null: race._make_ai(race.me)

func of(id: String) -> Racer:
	for r in race.racers: if r.id == id: return r
	return null

func step(delta: float) -> void:
	if frozen: return
	if net.has_method("duty"): net.duty(delta)
	if in_race and race.me: drive.call(self); net.tick(delta); if race.me.ai == null: race._make_ai(race.me)
	if in_race and race.me: race.step(delta); net.draw(delta)
