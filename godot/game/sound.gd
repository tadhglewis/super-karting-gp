class_name Sound
extends Node
## Engines, tyres, knocks, and the voice of race control.

signal speaking(text: String, secs: float)
const REV := [2400.0, 4200.0, 6800.0, 10200.0]      ## What the four recordings turn at
const DEEP := 0.76       ## The engine sounds this much lower than its revs say: a small two-stroke at 16000 turns is a mosquito
var race: Race
var volume := 0.8
var voice_on := true
var _on: Array[AudioStreamPlayer] = []
var _off: Array[AudioStreamPlayer] = []
var _loops := {}
var _others := {}
var _lines := {}
var _voice: AudioStreamPlayer
var _queue: Array = []
var _wait := 0.0
var _last := {}
var _shots: Array[AudioStreamPlayer] = []
var _k := 0
var _load := 0.0
var _hushed := false
var _flat := {}
var _near := 1.0
var _rev := 1800.0
var _drift := 0.0
var _duck := 1.0          ## The engines make room while somebody talks

static func loop(name: String) -> AudioStreamWAV:
	var w: AudioStreamWAV = load("res://sound/%s.wav" % name); w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = int(w.get_length() * w.mix_rate); return w

func _ready() -> void:
	for r: float in REV:
		_on.append(_player(loop("engine_%d_on" % r))); _off.append(_player(loop("engine_%d_off" % r)) if r > 2400.0 else null)
	for n: String in ["wind", "squeal", "rub", "grass", "kerb", "flap", "rim", "rain", "patter", "spray"]: _loops[n] = _player(loop(n))
	_voice = _player(null); _script()
	for i in 5: _shots.append(_player(null))

func _player(s: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -80.0; add_child(p); return p

static func db(x: float) -> float: return linear_to_db(maxf(x, 0.0001))

## Everything is still while the race is. Race control goes on in the middle of the word where it was.
func hush(quiet: bool) -> void:
	if quiet == _hushed: return
	_hushed = quiet; _voice.volume_db = _talk(); _voice.stream_paused = quiet
	for p: AudioStreamPlayer in _on + _off + _loops.values(): if p: p.stop() if quiet else p.play()
	for o: Array in _others.values(): for q in o:
		if is_instance_valid(q):
			if quiet: q.stop()
			else: q.play()

## The other karts are gone, and what they sounded with is gone with them.
func forget() -> void:
	for o: Array in _others.values(): for q in o: if is_instance_valid(q): q.queue_free()
	_others = {}; _flat = {}

func begin() -> void:
	forget(); quiet(); _hushed = true; hush(false); _near_in = 0.0
	for r in _nearest():
		var set: Array[AudioStreamPlayer3D] = []
		for n: String in ["engine_4200_on", "engine_10200_on"]:
			var p := AudioStreamPlayer3D.new(); p.stream = loop(n); p.unit_size = 3.0; p.max_db = 0.0; p.max_distance = 90.0; p.volume_db = -80.0; p.attenuation_filter_cutoff_hz = 20500.0; add_child(p); p.play(randf()); set.append(p)
		var q := AudioStreamPlayer3D.new(); q.stream = loop("squeal"); q.unit_size = 3.0; q.max_db = 0.0; q.max_distance = 45.0; q.volume_db = -80.0; add_child(q); q.play(randf()); set.append(q); _others[r] = set

func update(delta: float, inside: bool) -> void:
	if _hushed: return
	_speak(delta)
	if race.me == null: return
	_duck = move_toward(_duck, 0.42 if _voice.playing else 1.0, delta * 3.0)
	var s := race.me.sim; var v := s.speed(); _load = move_toward(_load, 0.0 if s.shifting > 0.0 else (s.throttle if s.rpm < s.most_revs() else 0.3), delta * (9.0 if not s.gears else 26.0)); _drift = lerpf(_drift, randf_range(-1.0, 1.0), minf(delta * 5.0, 1.0)); _rev = lerpf(_rev, s.revs(), 1.0 - exp(-delta * (16.0 if not s.gears else 38.0))); var rpm := _rev * DEEP * (1.0 + 0.012 * _drift)      # No engine holds one exact note
	if s.engine > 0.4: rpm *= 1.0 - 0.06 * s.engine * maxf(0.0, sin(race.time * 31.0) * sin(race.time * 7.3))
	var fast := clampf(v / 30.0, 0.0, 1.0); var loud := _duck * volume * (0.62 if inside else 0.52) * (0.62 + 0.45 * clampf(rpm / DEEP / KartSim.RPM_MAX, 0.0, 1.0))     # It gets louder as it revs, and everything else as it gets faster
	for i in REV.size():
		# Two neighbours overlap, each played faster or slower to fit
		var low: float = REV[i - 1] if i > 0 else 0.0; var high: float = REV[i + 1] if i < REV.size() - 1 else 99999.0; var w := 0.0
		if rpm <= REV[i]: w = 1.0 if i == 0 else clampf((rpm - low) / (REV[i] - low), 0.0, 1.0)
		else: w = 1.0 if i == REV.size() - 1 else clampf((high - rpm) / (high - REV[i]), 0.0, 1.0)
		w = sqrt(w); var pitch := clampf(rpm / REV[i], 0.35, 2.4)
		_on[i].pitch_scale = pitch; _on[i].volume_db = db(w * loud * (sqrt(_load) if _off[i] else 0.6 + 0.4 * _load))
		if _off[i]: _off[i].pitch_scale = pitch; _off[i].volume_db = db(w * loud * 0.62 * sqrt(1.0 - _load))
	var slide := 0.0; var grass := 0.0
	for i in 4:
		if s.load[i] <= 0.0: continue
		if s.ground[i] in [Track.ASPHALT, Track.KERB, Track.PAVED]: slide = maxf(slide, (0.30 * smoothstep(0.62, 1.0, s.slip[i]) + 0.70 * smoothstep(0.95, 1.9, s.slip[i])) * clampf(v / 9.0, 0.0, 1.0) * clampf(s.load[i] / 300.0, 0.3, 1.0))
		else: grass += 0.25
	_level("squeal", slide * (0.32 + 0.16 * s.hang) * (1.0 - 0.85 * s.water), 0.80 + v * 0.006 + slide * 0.08); _level("rub", fast * fast * 0.17 + slide * 0.07, 0.7 + v * 0.02); _level("wind", pow(clampf(v / 30.0, 0.0, 1.0), 2.0) * (0.34 if inside else 0.15) * (1.0 - 0.72 * s.tow), 0.75 + v * 0.017 - 0.12 * s.tow)
	_level("grass", grass * clampf(v / 12.0, 0.0, 1.0) * 0.40, 0.7 + v * 0.02); _level("kerb", s.kerb * s.kerb * clampf(v / 10.0, 0.0, 1.0) * 0.85, clampf(v / 9.0, 0.4, 3.2))
	var wet := s.water * clampf(v / 22.0, 0.0, 1.0); _level("rain", race.weather.rain * (0.24 if inside else 0.28), 1.0); _level("patter", race.weather.rain * (0.20 + 0.12 * fast) if inside else 0.0, 1.0); _level("spray", wet * 0.22, 0.72 + v * 0.014)
	# A tyre that comes apart flaps once a turn; a burst one lets the rim grind over the road
	var loose := 0.0; var bare := 0.0
	for i in 4: loose = maxf(loose, clampf((s.strain[i] - KartSim.WARN) * 2.5 + 0.35, 0.0, 1.0) if s.strain[i] > KartSim.WARN else s.puncture[i] * 0.55); bare = maxf(bare, s.puncture[i] * (1.0 if s.load[i] > 0.0 else 0.25))
	var drag := smoothstep(0.45, 0.9, s.bumper) * (0.55 + 0.45 * _drift)      # A bumper that hangs down scrapes along
	_level("flap", loose * clampf(v / 9.0, 0.0, 1.0) * 0.55, clampf(v / 15.0, 0.3, 2.2)); _level("rim", maxf(bare * 0.34, drag * 0.11) * clampf(v / 12.0, 0.0, 1.0), (0.75 if bare > 0.0 else 1.25) + v * 0.014)
	for q: Racer in race.racers:
		var flat := q.sim.puncture[0] + q.sim.puncture[1] + q.sim.puncture[2] + q.sim.puncture[3]
		if flat > float(_flat.get(q, 0.0)): var near := 1.0 if q == race.me else clampf(14.0 / maxf(q.sim.pos.distance_to(s.pos), 1.0), 0.0, 0.8); if near > 0.12: shot("bang", near, randf_range(0.94, 1.06))
		_flat[q] = flat
	_follow(delta)
	# All the others together stay well below your own engine, however many are around you
	var sum := 0.0
	for r: Racer in _others: sum += pow(clampf(3.0 / maxf(r.sim.pos.distance_to(s.pos), 1.5), 0.0, 1.0), 2.0)
	_near = lerpf(_near, minf(1.0, 0.75 / sqrt(maxf(sum, 0.01))), minf(delta * 6.0, 1.0)); var theirs := _duck * volume * 0.30 * _near
	for r: Racer in _others:
		var o: Array = _others[r]; var q := r.sim.revs() * DEEP; var hi := clampf((q - 4600.0) / 4200.0, 0.0, 1.0); var on := 0.55 + 0.45 * r.sim.throttle
		var way := r.sim.pos - s.pos; q *= 1.0 + clampf((s.vel - r.sim.vel).dot(way.normalized()) / 343.0, -0.16, 0.16) * smoothstep(2.0, 8.0, way.length())      # Higher as they come, lower as they go
		o[0].pitch_scale = clampf(q / 4200.0, 0.4, 2.2); o[1].pitch_scale = clampf(q / 10200.0, 0.4, 1.5); o[0].volume_db = db(theirs * sqrt(1.0 - hi) * on); o[1].volume_db = db(theirs * sqrt(hi) * on)
		var skid := clampf(maxf(maxf(r.sim.slip[1], r.sim.slip[2]), r.sim.slip[3]) - 0.85, 0.0, 1.0) * clampf(r.sim.speed() / 9.0, 0.0, 1.0) if r.pit == Racer.TRACK else 0.0; o[2].volume_db = lerpf(o[2].volume_db, db(theirs * 0.7 * skid), 0.3); o[2].pitch_scale = 0.84 + 0.006 * r.sim.speed()

## Only the karts nearest to you are heard: more than that is one hum anyway, and every voice costs.
const HEARD := 6
var _near_in := 0.0
func _nearest() -> Array[Racer]:
	var all: Array = []; var out: Array[Racer] = []; var me := race.me
	for r in race.racers: if r != me: all.append([r.sim.pos.distance_squared_to(me.sim.pos if me else Vector3.ZERO) * (0.8 if _others.has(r) else 1.0), r.slot, r])
	all.sort()
	for q: Array in all.slice(0, HEARD): out.append(q[2])
	return out

func _follow(delta: float) -> void:
	_near_in -= delta
	if _near_in <= 0.0 and race.racers.size() > HEARD + 1:
		_near_in = 0.25; var now := _nearest(); var free := _others.keys().filter(func(r: Racer) -> bool: return r not in now)
		for r in now:
			if _others.has(r) or free.is_empty(): continue
			var was: Racer = free.pop_back(); _others[r] = _others[was]; _others.erase(was)
			for p: AudioStreamPlayer3D in _others[r]: p.volume_db = -80.0
	for r: Racer in _others: for p: AudioStreamPlayer3D in _others[r]: p.position = r.sim.pos

func _level(n: String, loud: float, pitch: float) -> void: _loops[n].volume_db = lerpf(_loops[n].volume_db, db(loud * volume), 0.35); _loops[n].pitch_scale = pitch

var _kept := {}      ## Once read, a sound stays: reading it again and handing it to the browser takes time right when something happens
func shot(n: String, loud := 1.0, pitch := 1.0) -> void:
	if not _kept.has(n): _kept[n] = load("res://sound/%s.wav" % n)
	var p := _shots[_k % _shots.size()]; _k += 1; p.stream = _kept[n]; p.volume_db = db(loud * volume); p.pitch_scale = pitch; p.play()

## A pop in the pipe. Small ones are dry and high, big ones have a thump below.
var _pop_was := 0
func backfire(hard: float, near: float) -> void:
	var i := randi_range(1, 3); if i == _pop_was: i = i % 3 + 1
	_pop_was = i; shot("pop%d" % i if hard < 0.65 else "pop_big", (0.18 + 0.74 * hard) * near * _duck, randf_range(0.88, 1.14) * (1.12 - 0.20 * hard))

## Every line is in voice/script.json, and its clip is voice/<id>.ogg. To change a voice, only replace the clips.
func _script() -> void:
	for l: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://voice/script.json")).lines:
		if not ResourceLoader.exists("res://voice/%s.ogg" % l.id): continue
		if not _lines.has(l.event): _lines[l.event] = []
		_lines[l.event].append([l.id, l.text])

## Race control says something. Urgent lines push away what waits; the rest only comes when it is quiet.
## `still`: asked again when its turn comes, because a line can wait behind another and be wrong by then.
func say(key: String, urgent := false, still := Callable()) -> void:
	if not _lines.has(key): return
	var list: Array = _lines[key]; var i := randi() % list.size()
	if list.size() > 1 and _last.get(key) == i: i = (i + 1) % list.size()
	if urgent: _queue.clear()
	elif _queue.size() >= 2: return
	_last[key] = i; _queue.append([list[i], still])

func quiet() -> void: _queue.clear(); _voice.stop(); _wait = 0.0; speaking.emit("", 0.0)

func _talk() -> float: return db(volume * 1.25) if voice_on else -80.0      # The settings can change while it waits

func _speak(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _queue.is_empty(): return
	var next: Array = _queue.pop_front(); var l: Array = next[0]
	if next[1].is_valid() and not next[1].call(): return
	var clip: AudioStream = load("res://voice/%s.ogg" % l[0]); _wait = clip.get_length() + 0.35; speaking.emit(l[1], clip.get_length() + 0.9)
	if voice_on: _voice.stream = clip; _voice.volume_db = _talk(); _voice.play()
