class_name Tape
extends RefCounted
## Writes down a race as it happens, twenty times a second, and puts every kart back the way it was at any moment.
## What a KartView, Effects, Backfire and Sound look at is on it, so a replay looks and sounds like the race did. A lap of eight karts takes about 0.8 MB.

const RATE := 20.0
const SIZE := 84          ## Bytes for one kart at one moment
const PART := 400         ## Moments in one block: 20 seconds
const MOST := 24 << 20    ## Bytes. In a very long race the beginning goes first
const JUMP := 4.0         ## Metres between two moments: it was put back on the track, so nothing slides from one place to the other

var karts: Array[Dictionary] = []     ## r: whose, first: the moment it came, part: where its first block starts, parts: the blocks
var first := 0            ## The oldest moment that is still here
var count := 0            ## One past the newest
var green := -1           ## When the lights went out
var moments: Array[Dictionary] = []   ## What is worth seeing again: at, kind, text, r
var hits: Array[Dictionary] = []      ## at, where, hard, kind, vel
var lamps: Array = [[0, 0]]           ## Moment and how many red lights are on
var flags: Array = []                 ## Moment and what the flag panels show
var loose := {}                       ## A cone, or another thing that was hit, by its group and number: [moments, where it was, the thing]. Not by the thing itself, because Godot goes by what is in it, and that changes as it flies
var _since := 0.0
var _place := 0
var _held := 0
var _crash := -999

func clear() -> void:
	karts.clear(); moments.clear(); hits.clear(); flags.clear(); loose.clear(); lamps = [[0, 0]]; first = 0; count = 0; green = -1; _since = 0.0; _place = 0; _held = 0; _crash = -999

func empty() -> bool: return count - first < 20
func seconds() -> float: return (count - 1) / RATE
func start() -> float: return first / RATE
func now() -> float: return maxf(count - 1, 0) / RATE

func mark(kind: String, text: String, r: Racer, at := -1) -> void: moments.append({at = (at if at >= 0 else count) / RATE, kind = kind, text = text, r = r})

## Called after every step of a race.
func take(race: Race, delta: float) -> void:
	if race.phase == Race.WAITING: return
	_since += delta
	if count > 0 and _since < 1.0 / RATE - 0.0001: return
	_since = fmod(_since, 1.0 / RATE) if count > 0 else 0.0
	if _since > 1.0 / RATE - 0.0001: _since = 0.0
	if green < 0 and race.phase == Race.GREEN: green = count; lamps.append([count, 0]); if race.me: mark("start", "The start", race.me)
	for r: Racer in race.racers + ([race.guide.car] if race.guide.car and race.safety_from > 0.0 else []) as Array[Racer]:
		var k: Dictionary = {}
		for q in karts: if q.r == r: k = q; break
		if k.is_empty(): k = {r = r, first = count, part = count / PART, parts = [], dents = []}; karts.append(k)
		var p: int = count / PART - k.part
		while k.parts.size() <= p: var b := PackedByteArray(); b.resize(PART * SIZE); k.parts.append(b)
		_write(k.parts[p], count % PART * SIZE, r); _dent(k, r)
	if flags.is_empty() or flags[-1][1] != race.flags: flags.append([count, race.flags.duplicate()])
	for it: Dictionary in race.world.loose._awake:
		var which := [it.mm, it.i]; if not loose.has(which): loose[which] = [PackedInt32Array([-1]), [it.home], it]
		var kept: Array = loose[which]; if kept[0][-1] < count - 1: kept[0].append(count - 1); kept[1].append(kept[1][-1])      # It stood still until now
		kept[0].append(count); kept[1].append(it.t)
	_watch(race); count += 1
	if count % PART == 0 and karts.size() * (count - first) * SIZE > MOST: _forget()

## The oldest twenty seconds go.
func _forget() -> void:
	first = (first / PART + 1) * PART
	for k in karts: if k.part < first / PART: k.parts.pop_front(); k.part += 1; k.first = maxi(k.first, first)
	moments = moments.filter(func(m: Dictionary) -> bool: return m.at >= first / RATE); hits = hits.filter(func(h: Dictionary) -> bool: return h.at >= first / RATE)

## My passes, once the place has held for a second and a half.
func _watch(race: Race) -> void:
	var me := race.me
	if me == null or race.practice or green < 0 or me.finished or me.pit != Racer.TRACK: _held = 0; return
	if count - green < 80 or _place == 0: _place = me.place; return
	if me.place == _place: _held = 0; return
	_held += 1
	if _held < 30: return
	if me.place < _place: mark("pass", "Up to P%d" % me.place, me, count - 34)
	_place = me.place; _held = 0

func hit(race: Race, where: Vector3, hard: float, kind: int, mine: bool) -> void:
	var by: Racer = null
	for r in race.racers: if by == null or r.sim.pos.distance_squared_to(where) < by.sim.pos.distance_squared_to(where): by = r
	if by == null or hard < 1.2: return
	hits.append({at = count / RATE, where = where, hard = hard, kind = kind, vel = by.sim.vel, mine = mine})
	if kind != 1 and hard > (4.5 if mine else 7.0) and count - _crash > 60: _crash = count; mark("crash", "%s: contact" % by.name if not mine else "Contact", race.me if mine else by)

func _dent(k: Dictionary, r: Racer) -> void:
	var sum := 0.0; for d in r.sim.dents: sum += d.z
	if (k.dents.is_empty() and sum > 0.0) or (not k.dents.is_empty() and k.dents[-1][2] != sum): k.dents.append([count, r.sim.dents.duplicate(), sum])

static func _b(x: float) -> int: return clampi(roundi(x), 0, 255)
static func _w(x: float) -> int: return clampi(roundi(x), -32767, 32767)

func _write(b: PackedByteArray, o: int, r: Racer) -> void:
	var s := r.sim; var at_ := r.pose(); var q := at_.basis.get_rotation_quaternion()
	b.encode_float(o, at_.origin.x); b.encode_float(o + 4, at_.origin.y); b.encode_float(o + 8, at_.origin.z)
	b.encode_s16(o + 12, _w(q.x * 32767.0)); b.encode_s16(o + 14, _w(q.y * 32767.0)); b.encode_s16(o + 16, _w(q.z * 32767.0)); b.encode_s16(o + 18, _w(q.w * 32767.0))
	b.encode_s16(o + 20, _w(s.angle * 1e4)); b.encode_s16(o + 22, _w(s.twist * 1e5)); b.encode_u8(o + 24, _b(s.throttle * 255.0)); b.encode_u8(o + 25, _b(s.brake * 255.0)); b.encode_u16(o + 26, clampi(int(s.rpm), 0, 65535)); b.encode_s16(o + 28, _w(s.axle * 50.0)); b.encode_s16(o + 30, _w(s.wheel_l * 50.0))
	var under := 0; var burst := 0
	for i in 4:
		b.encode_u8(o + 32 + i, _b(s.slip[i] * 60.0)); b.encode_u8(o + 36 + i, _b(s.load[i] / 8.0)); b.encode_u8(o + 40 + i, _b(s.squash[i] * 8000.0)); b.encode_u8(o + 54 + i, _b(s.wear[i] * 255.0)); b.encode_u8(o + 58 + i, _b(s.temp[i])); b.encode_u8(o + 62 + i, _b(s.strain[i] * 150.0))
		under |= (s.ground[i] & 15) << (i * 4); if s.puncture[i] > 0.5: burst |= 1 << i
	b.encode_s8(o + 44, clampi(roundi(s.g_force.x * 30.0), -127, 127)); b.encode_s8(o + 45, clampi(roundi(s.g_force.y * 30.0), -127, 127)); b.encode_s8(o + 46, clampi(roundi(s.g_force.z * 30.0), -127, 127)); b.encode_u8(o + 47, _b(s.shake * 120.0)); b.encode_u8(o + 48, _b(s.kerb * 200.0))
	b.encode_u8(o + 49, _b(s.bumper * 255.0)); b.encode_u8(o + 50, _b(s.steering * 255.0)); b.encode_u8(o + 51, _b(s.bent_axle * 255.0)); b.encode_u8(o + 52, _b(s.engine * 255.0))
	b.encode_u8(o + 53, burst | (16 if s.steering_side > 0.0 else 0) | (32 if s.held else 0) | (64 if r.view.visible else 0) | (128 if s.wets else 0)); b.encode_s16(o + 66, _w(s.kick)); b.encode_u8(o + 68, clampi(r.place, 0, 255))
	b.encode_u8(o + 69, r.pit | (8 if "tyres" in r.jobs else 0) | (16 if not r.jobs.is_empty() else 0) | (32 if r.pit_out else 0) | (64 if r.finished else 0) | (128 if r.out else 0))
	b.encode_float(o + 70, r.done); b.encode_u16(o + 74, clampi(int(r.clock * 100.0), 0, 65535)); b.encode_u16(o + 76, clampi(int(r.service * 100.0), 0, 65535)); b.encode_u16(o + 78, under); b.encode_u8(o + 80, clampi(r.lap, 0, 255)); b.encode_u8(o + 81, clampi(r.penalty, 0, 255)); b.encode_u16(o + 82, FarKart.level(s.pod_l) | FarKart.level(s.pod_r) << 3 | FarKart.level(s.tail) << 6 | s.gear << 9)

func _where(k: Dictionary, f: int) -> Vector3:
	f = clampi(f, k.first, count - 1); var b: PackedByteArray = k.parts[f / PART - k.part]; var o := f % PART * SIZE; return Vector3(b.decode_float(o), b.decode_float(o + 4), b.decode_float(o + 8))

## Puts a kart the way it was at `t` seconds. Between two moments it goes on along a curve.
func put(k: Dictionary, t: float) -> bool:
	var x := clampf(t * RATE, first, count - 1); var r: Racer = k.r
	if x < k.first: return false
	r.aside = Vector3.ZERO; r.askew = 0.0; var f := mini(int(x), count - 1); var g := mini(f + 1, count - 1); var u := x - f; var s := r.sim; var p1 := _where(k, f); var p2 := _where(k, g)
	var b: PackedByteArray = k.parts[f / PART - k.part]; var o := f % PART * SIZE; var c: PackedByteArray = k.parts[g / PART - k.part]; var n := g % PART * SIZE
	if p1.distance_to(p2) > JUMP: u = 0.0; c = b; n = o; s.pos = p1; s.vel = Vector3.ZERO
	else:
		var p0 := _where(k, f - 1); var p3 := _where(k, g + 1)
		if p0.distance_to(p1) > JUMP or f == k.first: p0 = p1 * 2.0 - p2
		if p3.distance_to(p2) > JUMP or g == count - 1: p3 = p2 * 2.0 - p1
		var m1 := (p2 - p0) * 0.5; var m2 := (p3 - p1) * 0.5; var u2 := u * u; var u3 := u2 * u
		s.pos = p1 * (2 * u3 - 3 * u2 + 1) + m1 * (u3 - 2 * u2 + u) + p2 * (3 * u2 - 2 * u3) + m2 * (u3 - u2); s.vel = m1.lerp(m2, u) * RATE
	var q1 := Quaternion(b.decode_s16(o + 12), b.decode_s16(o + 14), b.decode_s16(o + 16), b.decode_s16(o + 18)).normalized(); var q2 := Quaternion(c.decode_s16(n + 12), c.decode_s16(n + 14), c.decode_s16(n + 16), c.decode_s16(n + 18)).normalized(); s.basis = Basis(q1.slerp(q2, u))
	s.angle = lerpf(b.decode_s16(o + 20), c.decode_s16(n + 20), u) / 1e4; s.twist = lerpf(b.decode_s16(o + 22), c.decode_s16(n + 22), u) / 1e5; s.throttle = lerpf(b.decode_u8(o + 24), c.decode_u8(n + 24), u) / 255.0; s.brake = lerpf(b.decode_u8(o + 25), c.decode_u8(n + 25), u) / 255.0; s.rpm = lerpf(b.decode_u16(o + 26), c.decode_u16(n + 26), u); s.axle = lerpf(b.decode_s16(o + 28), c.decode_s16(n + 28), u) / 50.0; s.wheel_l = lerpf(b.decode_s16(o + 30), c.decode_s16(n + 30), u) / 50.0; s.wheel_r = s.wheel_l
	var under := b.decode_u16(o + 78); var bits := b.decode_u8(o + 53)
	for i in 4:
		s.slip[i] = lerpf(b.decode_u8(o + 32 + i), c.decode_u8(n + 32 + i), u) / 60.0; s.load[i] = lerpf(b.decode_u8(o + 36 + i), c.decode_u8(n + 36 + i), u) * 8.0; s.squash[i] = lerpf(b.decode_u8(o + 40 + i), c.decode_u8(n + 40 + i), u) / 8000.0
		s.wear[i] = b.decode_u8(o + 54 + i) / 255.0; s.temp[i] = b.decode_u8(o + 58 + i); s.strain[i] = b.decode_u8(o + 62 + i) / 150.0; s.ground[i] = (under >> (i * 4)) & 15; s.puncture[i] = 1.0 if bits & (1 << i) else 0.0
	s.g_force = Vector3(b.decode_s8(o + 44), b.decode_s8(o + 45), b.decode_s8(o + 46)).lerp(Vector3(c.decode_s8(n + 44), c.decode_s8(n + 45), c.decode_s8(n + 46)), u) / 30.0; s.shake = b.decode_u8(o + 47) / 120.0; s.kerb = lerpf(b.decode_u8(o + 48), c.decode_u8(n + 48), u) / 200.0
	s.bumper = b.decode_u8(o + 49) / 255.0; s.steering = b.decode_u8(o + 50) / 255.0; s.bent_axle = b.decode_u8(o + 51) / 255.0; s.engine = b.decode_u8(o + 52) / 255.0; s.steering_side = 1.0 if bits & 16 else -1.0; s.held = bits & 32 != 0; s.wets = bits & 128 != 0; s.kick = lerpf(b.decode_s16(o + 66), c.decode_s16(n + 66), u)
	var how := b.decode_u8(o + 69); r.place = b.decode_u8(o + 68); r.pit = how & 7; r.jobs = []; if how & 8: r.jobs.append("tyres")
	if how & 16 and not how & 8: r.jobs.append("fuel")
	r.pit_out = how & 32 != 0; r.finished = how & 64 != 0; r.out = how & 128 != 0; r.done = lerpf(b.decode_float(o + 70), c.decode_float(n + 70), u); r.clock = lerpf(b.decode_u16(o + 74), c.decode_u16(n + 74), u) / 100.0; r.service = b.decode_u16(o + 76) / 100.0; r.lap = b.decode_u8(o + 80); r.penalty = b.decode_u8(o + 81); var hangs := b.decode_u16(o + 82); s.pod_l = (hangs & 7) / 7.0; s.pod_r = (hangs >> 3 & 7) / 7.0; s.tail = (hangs >> 6 & 7) / 7.0; s.gear = clampi(hangs >> 9 & 7, 1, 6)
	s.at = s.track.nearest(s.pos.x, s.pos.z, s.at); var here := s.track.locate(s.pos, s.at); r.s = fposmod(here.x, s.track.length); r.lat = here.y
	var dents: Array[Vector4] = []; for d: Array in k.dents: if d[0] <= f: dents = d[1]
	s.dents = dents; return bits & 64 != 0

## What was the last to happen before `t` in a list of [moment, what].
static func last(list: Array, t: float) -> Variant:
	var it: Variant = null; var f := t * RATE + 0.001
	for q: Array in list:
		if q[0] > f: break
		it = q[1]
	return it

func put_loose(t: float) -> void:
	var f := t * RATE
	for kept: Array in loose.values():
		var at: PackedInt32Array = kept[0]; var it: Dictionary = kept[2]; var i := maxi(at.bsearch(int(f), false) - 1, 0); var a: Transform3D = kept[1][i]; var j := mini(i + 1, at.size() - 1)
		if at[j] == at[i] + 1: a = a.interpolate_with(kept[1][j], clampf(f - at[i], 0.0, 1.0))
		it.mm.set_instance_transform(it.i, a)
