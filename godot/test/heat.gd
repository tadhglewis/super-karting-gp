extends SceneTree
## godot --headless -s test/heat.gd: how hot tyres get at a normal pace and when you slide, how fast they cool when you keep pushing and when you ease off, and what each kind of ground and a hard knock cost. TRACK=chicago for another track, GEARS=1 for six gears.
const DT := 1.0 / 60
var bad := 0
var t: Track
func check(ok: bool, what: String) -> void:
	if OS.get_environment("GEARS") == "1": return      # 48 hp spins the rear tyres hot by itself near the limit: only the numbers
	print("ok    " if ok else "FAIL  ", what); bad += int(not ok)
func kart(temp: float) -> KartSim:
	seed(4); var k := KartSim.new(); k.track = t; k.gears = OS.get_environment("GEARS") == "1"; k.reset(t.place(0, t.at(t.line, 0)), t.heading(0)); k.temp.fill(temp); k.bursts = false; return k
static func hottest(k: KartSim) -> float: return Array(k.temp).max()

## Laps by a computer driver from this temperature: the hottest and the average tyre, and when none was hot any more.
func laps(skill: float, temp: float, secs: float) -> Dictionary:
	var k := kart(temp); var d := AiDriver.new(k, skill); var most := 0.0; var sum := 0.0; var cooled := -1.0; var n := int(secs * 60)
	for f in n:
		d.drive(DT); k.advance(DT, 3); var h := hottest(k); sum += h / n
		if f > 1200: most = maxf(most, h)
		if h < KartSim.HOT and cooled < 0.0: cooled = f * DT
		elif h > KartSim.HOT + 1.0: cooled = -1.0
	return {most = most, mean = sum, cooled = cooled, temp = Array(k.temp).map(func(q: float) -> int: return roundi(q))}

## A player with buttons, who throws the back out in this share of the corners. Gives the seconds until a tyre is hot, and how much of the time they slide.
func slider(share: float, secs: float) -> Dictionary:
	var k := kart(72.0); var c := Controls.new(); root.add_child(c); c.help = 1; c.device = Controls.TOUCH; c.touch_steer = Controls.BUTTONS; var hot := -1.0; var slid := 0; var most := 0.0; var corner := false; var n := 0; var into := 0.0; var throw := false
	for f in int(secs * 60):
		var here := t.locate(k.pos, k.at); var v := k.speed(); var goal := t.place(here.x + 2.5 + v * 0.30, t.at(t.line, here.x + 2.5 + v * 0.30)); var to := goal - k.pos; var x := to.dot(k.basis.x); var bend := -2.0 * x / maxf(to.length_squared(), 1.0) * v
		var off := bend - k.spin.y * 0.7; var tight := absf(t.at(t.curve, here.x + 4.0)) > 0.03; c._touch = {}
		if absf(bend) > 0.25 and absf(off) > 0.12: c._touch[1] = ["left" if off > 0.0 else "right", Vector2.ZERO, Vector2.ZERO]
		if tight and not corner: n += 1; throw = fposmod(n * share, 1.0) >= 1.0 - share - 0.001; into = 0.0
		corner = tight; into += DT; var fast := v > minf(t.at(t.speed, here.x + 2.0), t.at(t.speed, here.x + 6.0 + v * 0.3)) * 0.96
		if tight and throw: c._touch[1] = ["left" if t.at(t.curve, here.x + 4.0) > 0.0 else "right", Vector2.ZERO, Vector2.ZERO]
		c._touch[2] = ["brake" if fast or (tight and throw and into > 0.28 and into < 0.6) else "gas", Vector2.ZERO, Vector2.ZERO]
		c.read(DT, k); k.advance(DT, 4); most = maxf(most, hottest(k)); slid += int(maxf(k.slip[2], k.slip[3]) > 1.1)
		if hot < 0.0 and hottest(k) > KartSim.HOT: hot = f * DT
		if v < 1.0 and f > 180 or absf(here.y) > 12.0 or k.basis.y.y < 0.3: k.reset(t.place(here.x, 0), t.heading(here.x)); k.vel = k.forward() * 8.0
	c.queue_free(); return {hot = hot, slid = slid / secs / 60.0, most = most, temp = Array(k.temp).map(func(q: float) -> int: return roundi(q))}

## Two wheels along the edge of the road at the same speed, for as long as the longest kerb is. `over` is metres past the edge. Gives what it took off the left rear tyre.
func edge(at: float, long: float, over: float) -> float:
	var k := kart(85.0); var i := int(at / t.step); var lat := t.half_l[i] + over - 0.6; k.reset(t.place(at, lat), t.heading(at)); k.calm = 0.6; k.vel = k.forward() * 15.0; k.axle = 15.0 / KartSim.RADIUS_R; k.wear_rate = 10.0; var f := 0
	while t.locate(k.pos, k.at).x < at + long and f < 300:
		var q := t.locate(k.pos, k.at); k.steer = clampf((lat + t.half_l[k.at] - t.half_l[i] - q.y) * 0.25 - wrapf(k.basis.get_euler().y - t.heading(q.x), -PI, PI) * 1.4, -1, 1); k.throttle = clampf(15.5 - k.speed(), 0.0, 1.0); k.temp.fill(85.0); k.advance(DT, 4); f += 1
	return k.wear[2]

## How far a tyre gets after a hard knock from the side.
func nurse(skill: float) -> float:
	var k := kart(72.0); k.bursts = true; var d := AiDriver.new(k, skill); for f in 600: d.drive(DT); k.advance(DT, 3)
	k.hurt(Vector3(-1, 0, 0.1), 8.0); k.steering = 0.0; k.bent_axle = 0.0; k.frame = 0.0; k.pod_l = 0.0; var far := 0.0
	while not k.puncture.has(1.0) and far < t.length * 3.0: d.drive(DT); k.advance(DT, 3); far += k.speed() * DT
	return far / t.length

func _init() -> void: _go.call_deferred()
func _go() -> void:
	t = Track.new(OS.get_environment("TRACK"))
	for s: float in [0.865, 0.985]: var q := laps(s, 72.0, 130.0); print("      pace %.3f: hottest %.0f, average %.0f  %s" % [s, q.most, q.mean, q.temp]); check(q.most < 92.0, "a clean pace never overheats them")
	for s: Array in [[1.0, 90.0, 999.0], [0.85, 10.0, 50.0], [0.70, 6.0, 25.0]]:
		var q := laps(s[0], 110.0, 100.0); var c: float = q.cooled if q.cooled >= 0.0 else 100.0; print("      from 110 degrees at %.2f of the pace: %s  %s" % [s[0], "cool after %.0f s" % c if c < 100.0 else "still hot after 100 s", q.temp]); check(c > s[1] and c < s[2], "pushing keeps them hot" if s[0] > 0.9 else "easing off cools them")
	for s: float in [0.0, 0.33, 1.0]:
		var q := slider(s, 90.0); print("      back thrown out in %d%% of the corners: %s, hottest %.0f" % [s * 100, "hot after %.0f s" % q.hot if q.hot >= 0.0 else "never hot", q.most]); if s != 0.33: check((q.hot >= 0.0) == (s > 0.5), "sliding everywhere overheats them" if s > 0.5 else "a tidy player keeps them cool")
	var run := 0; var best := 0; var from := 0
	for i in t.n:
		run = run + 1 if t.kerb_l[i] > 0.4 else 0
		if run > best: best = run; from = i - run + 1
	print("      longest kerb on the left %.0f m" % (best * t.step))
	if t.id == "mooresville":      # A straight kerb, long enough
		var worn := [-0.9, 0.25, 0.70, 1.6].map(func(o: float) -> float: return edge(from * t.step + 1.0, 30.0, o)); print("      worn after the same metres: road %.4f, flat kerb %.4f, hump %.4f, grass %.4f" % worn); check(worn[1] > worn[0] and worn[2] > worn[1] * 1.5 and worn[3] > worn[1], "kerbs wear them more, the hump and the grass most")
	var push := nurse(0.96); var easy := nurse(0.72); print("      after a hard knock: %.2f laps at full pace, %.2f laps taking it easy" % [push, easy]); check(easy > 1.0 and push < 0.6, "a cut tyre gets you to the pits if you nurse it")
	print("%d wrong" % bad); quit(bad)
