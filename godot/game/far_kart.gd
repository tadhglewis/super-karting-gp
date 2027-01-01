class_name FarKart
extends RefCounted
## A kart that is driven in someone else's browser. What we hear is already old, so this works out where the kart is now: it goes on from the last we heard, with the same turning and braking.
## When new word comes and the guess was off, the picture slides over instead of jumping.

const SIZE := 24
const FAR := 0.60            ## Seconds. Older than this is no longer a guess but a wish, so a computer driver takes the wheel for the picture, and nobody can touch it
const SLIDE := 9.0           ## How fast a wrong guess is put right, per second
const SETTLE := 35.0         ## How fast the tyres stop a kart that was knocked round, per second. test/net/after.gd measures these three
const HOLD := 23.0           ## The most the tyres can pull it sideways, m/s²
const GRIP := 5.0            ## How fast a kart that slides goes where its nose points again, per second
const EASE := 18.0           ## How quickly the picture follows, per second. With less, a hit looks soft. With more, every correction is a jolt. test/net/look.gd measures it
const TOP := 50.0            ## m/s. Nobody is this fast, even downhill in the tow
var r: Racer
var track: Track
var k: Array = []
var t := 0.0                 ## When it was there, on the clock everyone shares
var heard := 0.0             ## When we last heard something new
var trip := 60.0             ## How long word takes, in ms
var lies := 0
var felt: Array = []         ## What karts of ours got from this one lately, and it hasn't told us about: [time, racer, impulse]
var given: Array = []        ## The other way round: what it told us about and we took, but haven't seen ourselves
var walls := {}              ## The race's
var _pos := Vector3.ZERO
var _turn := Basis.IDENTITY
var _vel := Vector3.ZERO
var _spin := 0.0
var _pull := 0.0
var _err := Vector3.ZERO
var _err_turn := Quaternion.IDENTITY
var _nudges: Array = []      ## Hits it can't have told us about yet: [time, speed, turning]
var _alone: AiDriver
var _claims: Array = []
var _spare := 9.0            ## Metres that a kart may be ahead of what is possible, for a push or a bad moment. It fills up again by driving like a kart

var own: Array = []          ## They were gone and a computer kept their seat: the last they said themselves, from keep(). What they did meanwhile is measured from there

func _init(who: Racer, tr: Track, first: Array, now: float) -> void:
	r = who; track = tr; heard = now; t = now
	if first.size() == SIZE: _take(first, now)
	else: _pos = r.sim.pos; _turn = r.sim.basis

func age(now: float) -> float: return maxf((now - t) / 1000.0, 0.0)

func _stamp(x: Variant, now: float) -> float:
	var ago := fposmod(fmod(now, 1e9) - float(x), 1e9); return now - (ago if ago < 5e8 else ago - 1e9)

func _take(n: Array, now: float) -> void:
	k = n; t = minf(_stamp(k[0], now), now); _pos = Vector3(k[1], k[2], k[3]) / 100.0; _turn = Basis(Quaternion(k[4], k[5], k[6], k[7]).normalized()); _vel = Vector3(k[8] / 100.0, 0, k[9] / 100.0); _spin = k[10] / 100.0; _pull = clampf(k[11] / 10.0, -14.0, 4.0)

## Whether what they say can be true: nobody is faster than a kart, jumps along the lap, or takes a penalty back. What can't be true is ignored, so it's no use to anyone.
func believe(n: Array, now: float, race: Race) -> bool:
	if n.size() != SIZE or not n.all(func(x: Variant) -> bool: return (x is float or x is int) and absf(x) < 2e9): return false
	if absf(Vector4(n[4], n[5], n[6], n[7]).length() - 2000.0) > 60.0: return false
	var at := _stamp(n[0], now); var p := Vector3(n[1], n[2], n[3]) / 100.0; var v := Vector2(n[8], n[9]).length() / 100.0
	if at > now + 250.0 or not Rect2(track.window.x, track.window.y, track.window.z, track.window.w).grow(40.0).has_point(Vector2(p.x, -p.z)) or v > TOP or absf(n[10]) > 2500.0: return false
	var done: float = n[16] / 10.0; var i := track.nearest(p.x, p.z); var along := track.locate(p, i).x
	if int(n[20]) == Racer.TRACK and absf(fposmod(along - done + track.length * 0.5, track.length) - track.length * 0.5) > 60.0: return false
	if race.session and (n[19] > 0 and n[19] / 1000.0 < 40.0 * track.lap or n[18] > 0 and n[18] / 1000.0 < race.until - 1.0): return false
	if n[18] > 0 and (not r.finished or own and race.phase == Race.GREEN):
		if not race.session and done < race.laps * track.length - 6.0: return false
		if absf(n[18] / 1000.0 - (race.time - maxf(now - at, 0.0) / 1000.0)) > 2.5 and not _while_gone(n[18] / 1000.0, now, race): return false
	if k.is_empty() or race.phase != Race.GREEN: return true
	if own and n[17] >= own[3] and maxf(p.distance_to(own[1]), done - own[2]) < _most((at - own[0]) / 1000.0): return true
	var secs := maxf((at - t) / 1000.0, 0.0)
	var over := maxf(p.distance_to(_pos), done - k[16] / 10.0 - 3.0) - TOP * secs
	if over > _spare or n[17] < k[17]: return false
	_spare = minf(_spare - over, 9.0); return true

## The last they said: [when, place, metres into the race, penalty]. Who said nothing yet stood on the grid.
func keep(now: float, race: Race) -> Array: return [t, _pos, k[16] / 10.0, k[17]] if k else [now - race.time * 1000.0, _pos, 0.0, 0]

## The most metres in a time without a word. Nobody does a lap in less than 40 s times the length of the track's lap, and a long straight is a bit faster than that
func _most(secs: float) -> float: return minf(TOP * secs + 9.0, track.length / (40.0 * track.lap) * secs + 120.0)

## They crossed the line while we couldn't hear them, so we hear of it late. True if that was after their last word, and they could be there by then.
func _while_gone(finish: float, now: float, race: Race) -> bool:
	var last := own if own else keep(now, race); var from: float = race.time - (now - last[0]) / 1000.0
	return finish > from - 0.5 and finish < race.time + 0.5 and (race.session > 0 or last[2] + _most(finish - from + 0.5) > race.laps * track.length)

## Where it is now, without the picture's sliding: [place, turn, speed, turning].
## A kart that was just hit turns fast, but its tyres stop that within a moment. So the turning goes back to between what it was, as far as the tyres can hold that, and what the front wheels ask for; and a kart that slides sideways comes back to where its nose points.
func _guess(now: float) -> Array:
	var a := minf(age(now), FAR); var p := _pos; var v := _vel; var h0 := _pos.y - track.land(_pos.x, _pos.z); var n := int(a / 0.02) + 1; var h := a / n; var speed := v.length(); var w := _spin; var yaw := 0.0; var nose := -_turn.z; nose.y = 0.0; nose = nose.normalized(); var from := now - a * 1000.0; var wheel := tan(k[12] / 100.0 * 0.40) / (KartSim.A + KartSim.B); var fade := exp(-h * SETTLE); var got := PackedByteArray(); got.resize(_nudges.size())
	for i in n:
		for q in _nudges.size():
			if got[q] == 0 and _nudges[q][0] <= from + h * 1000.0 * (i + 1): got[q] = 1; v += _nudges[q][1]; w += _nudges[q][2]; speed = v.length()
		var most := HOLD / maxf(speed, 3.0); var ask := clampf(wheel * speed / (1.0 + speed * speed * 0.0016), -most, most) * 0.5 + clampf(_spin, -most, most) * 0.5; w = ask + (w - ask) * fade; yaw += w * h
		if speed > 0.1:
			var slide := v.signed_angle_to(nose.rotated(Vector3.UP, yaw), Vector3.UP); if absf(slide) > PI * 0.5: slide = 0.0
			var way := clampf(ask + slide * GRIP, -most, most); var to := clampf(speed + _pull * h, 0.0, TOP); v = v.rotated(Vector3.UP, way * h * 0.5) * (to / speed); p += v * h; v = v.rotated(Vector3.UP, way * h * 0.5); speed = to
			if walls and r.pit == Racer.TRACK:
				var back := Basis(Vector3.UP, yaw) * _turn.z; var hit := _wall(p, back, p - v * h)
				if hit: p += hit[0]; var into := -v.dot(hit[1]); if into > 0.0: v += hit[1] * into * 1.2; v *= 0.9; speed = v.length()
	p.y = track.land(p.x, p.z) + h0; return [p, Basis(Vector3.UP, yaw) * _turn, v, w]

## How far a kart at `p` has to move to be out of a wall, and which way that is. `good` is a place on the right side of it, so that it never comes out behind.
func _wall(p: Vector3, back: Vector3, good: Vector3) -> Array:
	var list: Variant = walls.get(Vector2i(floori(p.x / 6.0), floori(p.z / 6.0))); if list == null or p.y - track.land(p.x, p.z) > 1.1: return []
	var most := 0.0; var way := Vector2.ZERO; var g := Vector2(good.x, good.z)
	for w: Array in list:
		var a: Vector2 = w[0]; var b: Vector2 = w[1]; var along := b - a; var long := along.length_squared(); if long < 0.0001: continue
		var n := along.orthogonal().normalized(); if (g - a).dot(n) < 0.0: n = -n
		for c: float in Race.CIRCLES:
			var q := Vector2(p.x + back.x * c, p.z + back.z * c); var u := (q - a).dot(along) / long; if u < 0.0 or u > 1.0: continue
			var deep: float = Race.RADIUS + w[3] - (q - a).dot(n); if deep > most and deep < 6.0: most = deep; way = n
	return [Vector3(way.x, 0, way.y) * most, Vector3(way.x, 0, way.y)] if most > 0.0 else []

## Where the last we heard would have led, at another moment.
func _guess_at(when: float) -> Array: return _guess(maxf(when, t))

## What it now says about its speed can have the hit in it already, as its own browser felt the same one. Then ours no longer counts, or it would be hit twice in our picture.
func _forget_felt(without: Vector3) -> void:
	var all := Vector3.ZERO; for q: Array in _nudges: if q[0] <= t: all += q[1]
	if all.length() < 0.05: return
	var left := 1.0 - clampf((_vel - without).dot(all) / all.length_squared(), 0.0, 1.0)
	for q: Array in _nudges: if q[0] <= t: q[1] *= left; q[2] *= left

func place_at(when: float) -> Vector3: return r.sim.pos - r.sim.vel * ((heard_at - when) / 1000.0)
var heard_at := 0.0          ## The time of the last step

## Takes off `list` what is the same push as `j`, and gives back what is left of `j`.
static func _match(list: Array, mine: Racer, j: Vector3, when: float) -> Vector3:
	var size := j.length(); if size < 0.01: return Vector3.ZERO
	var way := j / size
	for q: Array in list:
		if q[1] != mine or absf(q[0] - when) > Net.SAME: continue
		var there: float = (q[2] as Vector3).dot(way); if there <= 0.0: continue
		var both := minf(there, size); q[2] = (q[2] as Vector3) * (1.0 - both / there); size -= both
		if size <= 0.01: return Vector3.ZERO
	return way * size

func not_felt(mine: Racer, j: Vector3, when: float) -> Vector3: return _match(felt, mine, j, when)
## How much of this touch it told us before we saw it, from 0 to 1.
func had_already(mine: Racer, j: Vector3, now: float) -> float: return 1.0 - _match(given, mine, j, now).length() / maxf(j.length(), 0.01) if given else 0.0

## We just touched it. It can't have told us yet, so its picture moves at once.
func nudge(now: float, j: Vector3, arm: Vector3, push: Vector3) -> void:
	var dv := j / r.sim.mass(); var dw := clampf(arm.cross(j).y / 26.0, -3.0, 3.0); dv.y = 0.0; r.sim.vel += dv; r.sim.spin.y += dw; _err += push
	if _nudges and now - _nudges.back()[0] < 40.0: _nudges.back()[1] += dv; _nudges.back()[2] += dw
	else: _nudges.append([now, dv, dw])

func may_claim(now: float) -> bool:
	_claims = _claims.filter(func(x: float) -> bool: return now - x < 1000.0); _claims.append(now); return _claims.size() <= 24

func step(n: Array, now: float, delta: float, race: Race) -> void:
	heard_at = now; walls = race._grid; felt = felt.filter(func(q: Array) -> bool: return now - q[0] < 900.0); given = given.filter(func(q: Array) -> bool: return now - q[0] < Net.SAME)
	var s := r.sim
	if n.size() == SIZE and (k.is_empty() or n[0] != k[0]):
		if believe(n, now, race): _hear(n, now, now + delta * 1000.0, race)
		elif n[0] != _doubted: _doubted = n[0]; lies += 1
	if k.is_empty(): return
	if age(now) > FAR and race.phase == Race.GREEN and r.pit == Racer.TRACK and (r.who == Racer.REMOTE): _by_itself(delta, race); return
	# After this step, like our own karts
	var g := _guess(now + delta * 1000.0); _err *= exp(-delta * SLIDE); _err_turn = _err_turn.slerp(Quaternion.IDENTITY, 1.0 - exp(-delta * SLIDE))
	s.pos = g[0] + _err; s.basis = (Basis(_err_turn) * (g[1] as Basis)).orthonormalized(); s.vel = g[2]; s.spin = Vector3(0, g[3], 0)
	if r.pit == Racer.TRACK: var hit := _wall(s.pos, s.basis.z, g[0]); if hit: s.pos += hit[0]
	_dress(delta)
	r.done = k[16] / 10.0 + s.vel.length() * minf(age(now), FAR); r.lap = maxi(floori(r.done / track.length) + 1, 0)
	if _err.length() > 1.2 or int(k[23]) & 2: r.ghost = maxf(r.ghost, 0.05)
var _doubted: Variant = null

func _hear(n: Array, now: float, then: float, race: Race) -> void:
	var s := r.sim; var first := k.is_empty(); var before := Transform3D(s.basis, s.pos)
	if not _alone and not first: var g := _guess(then); before = Transform3D(Basis(_err_turn) * (g[1] as Basis), g[0] + _err)
	var kept := _nudges; _nudges = []; var own := _guess_at(_stamp(n[0], now)) if not first else []; _nudges = kept
	_take(n, now); if own and _nudges: _forget_felt(own[2])
	heard = now; trip = lerpf(trip, clampf(now - t, 0.0, 1000.0), 0.1); _alone = null
	_nudges = _nudges.filter(func(q: Array) -> bool: return q[0] + trip + 60.0 > t)
	var g2 := _guess(then); _err = before.origin - (g2[0] as Vector3); _err_turn = (before.basis.orthonormalized() * (g2[1] as Basis).orthonormalized().inverse()).get_rotation_quaternion()
	if first or _err.length() > 14.0: _err = Vector3.ZERO; _err_turn = Quaternion.IDENTITY
	r.penalty = maxi(r.penalty, int(k[17])); r.best_lap = k[19] / 1000.0; r.pit = clampi(int(k[20]), 0, 4); r.stops = int(k[21]); s.held = r.pit == Racer.SERVICE; s.bumper = k[22] / 20.0
	s.wets = int(k[23]) & 64 != 0; r.box = (int(k[23]) >> 7 & 31) - 1; s.gear = clampi(int(k[23]) >> 21 & 7, 1, 6)
	for i in 4: s.puncture[i] = 1.0 if int(k[23]) & (4 << i) else 0.0
	_loose(s)
	if own and race.phase == Race.GREEN: r.finished = false; r.penalty = int(k[17])      # What the computer did meanwhile isn't theirs: they drove on themselves
	own = []
	if int(k[18]) > 0 and not r.finished: r.finished = true; r.time = k[18] / 1000.0; if race.closing < 0.0: race.closing = race.patience()

## Where it's drawn. What we hear comes late, so each word puts right where the kart is, how fast it goes and how it's turned, and in a fight that's a jolt every time. A real kart is too heavy for that.
## So the picture follows on a spring, and it's never drawn inside another kart. Touching still goes by where the kart is.
func draw(delta: float, race: Race) -> void:
	var s := r.sim; var yaw := s.basis.get_euler().y
	if k.is_empty() or _alone or r.pit != Racer.TRACK or _seen == Vector3.INF or _seen.distance_squared_to(s.pos) > 9.0: _seen = s.pos; _seen_vel = s.vel; _seen_yaw = yaw; _seen_spin = s.spin.y; r.aside = Vector3.ZERO; r.askew = 0.0; return
	_seen += _seen_vel * delta; var pull := ((s.pos - _seen) * EASE + (s.vel - _seen_vel) * 2.0) * EASE * delta; _seen_vel += pull; _seen += pull * delta; _seen.y = s.pos.y; _seen_vel.y = 0.0
	_seen_yaw += _seen_spin * delta; var twist := (angle_difference(_seen_yaw, yaw) * EASE + (s.spin.y - _seen_spin) * 2.0) * EASE * delta; _seen_spin += twist; _seen_yaw += twist * delta; r.askew = angle_difference(yaw, _seen_yaw)
	var back := Basis(Vector3.UP, r.askew) * s.basis.z
	if r.ghost <= 0.0: for o in race.racers:
		if o == r or o.ghost > 0.0 or o.pit != Racer.TRACK or o.sim.pos.distance_squared_to(_seen) > 9.0: continue
		var deep := 0.0; var way := Vector3.ZERO; var there := o.sim.pos + o.aside; var theirs := Basis(Vector3.UP, o.askew) * o.sim.basis.z
		for a: float in Race.CIRCLES: for b: float in Race.CIRCLES:
			var d := _seen + back * a - there - theirs * b; d.y = 0.0; var l := d.length()
			if l > 0.001 and Race.RADIUS * 2.0 - l > deep: deep = Race.RADIUS * 2.0 - l; way = d / l
		if deep > 0.0: _seen += way * deep; var into := (o.sim.vel - _seen_vel).dot(way); if into > 0.0: _seen_vel += way * into
	var hit := _wall(_seen, back, s.pos); if hit: _seen += hit[0]
	r.aside = _seen - s.pos
var _seen := Vector3.INF
var _seen_vel := Vector3.ZERO
var _seen_yaw := 0.0
var _seen_spin := 0.0

## What others see and hear of it: the wheel, the pedals, the engine, the tyres.
func _dress(delta: float) -> void:
	var s := r.sim; s.steer = k[12] / 100.0; s.angle = lerpf(s.angle, s.steer * 0.40, minf(delta * 12.0, 1.0)); s.throttle = k[13] / 10.0; s.brake = k[14] / 10.0; s.rpm = lerpf(s.rpm, k[15] * 50.0, minf(delta * 14.0, 1.0)); s.at = track.nearest(s.pos.x, s.pos.z, s.at)
	var f := s.vel.dot(s.forward()); s.wheel_l = f / KartSim.RADIUS_F; s.wheel_r = s.wheel_l; s.axle = f / KartSim.RADIUS_R; var side := minf(absf(s.vel.dot(s.basis.x)) / maxf(s.vel.length(), 3.0) / 0.115, 5.0); s.slip[2] = side; s.slip[3] = side
	for i in 4: s.load[i] = 450.0; s.ground[i] = track.surface(s.pos.x, s.pos.z)
	s.g_force = s.g_force.lerp(Vector3(-s.spin.y * f / 9.81, 0, _pull / 9.81), 0.1)

## How loose a part is, in eight steps for the wire. The last one is for a part that is gone.
static func level(x: float) -> int: return 7 if x >= KartSim.OFF else clampi(roundi(x * 7.0), 0, 6)
func _loose(s: KartSim) -> void: var f := int(k[23]); s.pod_l = (f >> 12 & 7) / 7.0; s.pod_r = (f >> 15 & 7) / 7.0; s.tail = (f >> 18 & 7) / 7.0

## Puts the kart itself where they said it was, ready to be driven.
func sit() -> void:
	var s := r.sim; s.reset(_pos, 0.0); s.pos = _pos; s.basis = _turn.orthonormalized(); s.vel = _vel; s.spin = Vector3(0, _spin, 0); s.held = false; s.settle(); _dress(1.0); s.rpm = maxf(k[15] * 50.0, 1800.0); s._last_vel = s.vel; s.bumper = k[22] / 20.0
	s.wets = int(k[23]) & 64 != 0; r.box = (int(k[23]) >> 7 & 31) - 1; s.gear = clampi(int(k[23]) >> 21 & 7, 1, 6)
	for i in 4: s.puncture[i] = 1.0 if int(k[23]) & (4 << i) else 0.0
	_loose(s)
	r.done = k[16] / 10.0; r.s = fposmod(r.done, track.length); r.lap = maxi(floori(r.done / track.length) + 1, 0); r.penalty = int(k[17]); r.best_lap = k[19] / 1000.0; r.stops = int(k[21]); r.lat = track.locate(s.pos, s.at).y

## Silence. The kart drives on along the track instead of standing there or flying straight on, and nobody can run into it.
func _by_itself(delta: float, race: Race) -> void:
	var s := r.sim
	if _alone == null: var y := s.pos.y - track.land(s.pos.x, s.pos.z); s.twist = 0.0; s.twist_speed = 0.0; s.held = false; _alone = AiDriver.new(s, 0.82); var here := track.locate(s.pos, s.at); _alone.offset = clampf(here.y - track.at(track.line, here.x), -4.0, 4.0); if y < 0.1: s.pos.y += 0.2
	if r.finished: _alone.go_home()
	_alone.drive(delta); s.advance(delta, 2); race._walls(r); r.done += maxf(s.vel.dot(track.heads[s.at]), 0.0) * delta; r.lap = maxi(floori(r.done / track.length) + 1, 0); r.ghost = maxf(r.ghost, 0.3); _err = Vector3.ZERO
