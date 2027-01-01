class_name Weather
extends RefCounted
## Rain, how much water lies on the road, and the line that dries first. Everything comes from the kind of weather, a seed and the length of the race,
## so every player works out the same for the same moment and nothing has to be sent. Dry weather changes nothing at all.

enum { DRY, CHANGING, WET }
const KINDS := ["Dry", "Changeable", "Rain"]
const HOURS := ["Afternoon", "Morning", "Midday", "Sunset", "Night"]
const LEVELS := 8          ## Speeds are worked out beforehand for this many amounts of grip
const LEAST := 0.45        ## and this is the lowest
var track: Track
var kind := DRY
var hour := 0
var seed_ := 0
var rain := 0.0           ## 0 none to 1 pouring
var film := 0.0           ## Water on the road, 0 dry to 1 standing
var line := 0.0           ## and on the racing line, where the karts sweep it away
var cloud := 0.0          ## How much of the sky has closed up: it does so before the rain comes
var pools := PackedVector4Array()    ## Where water stands: x, z, how wide, and 1. The low places of the scan
var _rain := PackedFloat32Array()    ## One a second
var _film := PackedFloat32Array()
var _line := PackedFloat32Array()
var _cloud := PackedFloat32Array()
var _speeds: Array[PackedFloat32Array] = []

func dry() -> bool: return kind == DRY

## `secs`: about how long the race takes.
func begin(t: Track, what: int, number: int, secs: float) -> void:
	if track != t: _speeds.clear(); pools.clear()      # Another track has other corners and other puddles
	track = t; kind = clampi(what, DRY, WET); seed_ = number; rain = 0.0; film = 0.0; line = 0.0; cloud = 0.0; _cloud.clear(); _rain.clear(); _film.clear(); _line.clear()
	if kind == DRY: return
	if _speeds.is_empty(): _speeds_for_wet(); _find_pools()
	var rng := RandomNumberGenerator.new(); rng.seed = number * 7919 + 17; var showers: Array[Vector4] = []      # From, until, how hard, how long it takes to come and go
	var fade := clampf(secs * 0.06, 8.0, 40.0)
	if kind == WET: showers.append(Vector4(-900.0, 1e9, rng.randf_range(0.55, 1.0), fade))
	else:
		match rng.randi() % 3:
			0: showers.append(Vector4(secs * rng.randf_range(0.15, 0.40), 1e9, rng.randf_range(0.5, 1.0), fade))      # It starts to rain
			1: showers.append(Vector4(-900.0, secs * rng.randf_range(0.02, 0.18), rng.randf_range(0.5, 0.9), fade))      # It has rained, and the track dries
			2: var from := secs * rng.randf_range(0.12, 0.30); showers.append(Vector4(from, from + maxf(secs * rng.randf_range(0.20, 0.35), 40.0), rng.randf_range(0.6, 1.0), fade))      # A shower comes over
	var n := int(minf(secs * 2.0, 5400.0)) + 120; var gust := rng.randf() * 100.0; var f := 0.0; var l := 0.0
	for i in range(-300, n):
		var r := 0.0
		for q in showers: r = maxf(r, q.z * smoothstep(q.x, q.x + q.w, i) * (1.0 - smoothstep(q.y, q.y + q.w, i)))
		r *= 0.86 + 0.14 * sin(i * 0.043 + gust) * sin(i * 0.017 + gust * 1.7)
		f = clampf(f + r * 0.050 * (1.0 - f) - 0.0060 * (1.0 - r), 0.0, 1.0)
		l = clampf(l + r * 0.050 * (1.0 - l) - 0.0060 * (1.0 - r) - 0.0110 * clampf(1.0 - r * 3.0, 0.0, 1.0), 0.0, f)
		if i >= 0: _rain.append(r); _film.append(f); _line.append(l)
	for i in _rain.size():      # Clouds come half a minute before the rain and take a minute to go
		var most := 0.0
		for q in showers: most = maxf(most, smoothstep(q.x - 35.0, q.x + 5.0, i) * (1.0 - smoothstep(q.y + fade * 0.5, q.y + fade + 60.0, i)))
		_cloud.append(maxf(0.30, most) if kind == CHANGING else 1.0)
	at(0.0)

## Moves to this moment of the race.
func at(time: float) -> void:
	if kind == DRY: return
	rain = _read(_rain, time); film = _read(_film, time); line = _read(_line, time); cloud = _read(_cloud, time)

static func _read(a: PackedFloat32Array, time: float) -> float:
	var x := clampf(time, 0.0, a.size() - 1.001); var i := int(x); return lerpf(a[i], a[i + 1], x - i)

## What a tyre holds with so much water under it, next to a slick on a dry road. The two are even at about a third.
static func grip(water: float, wets: bool) -> float: return 0.84 - 0.04 * water if wets else 1.0 - 0.46 * smoothstep(0.0, 0.85, water)

## Rubber holds best when it is dry and worst when it is wet, so in the rain the grip lies beside the usual line.
func here(on_line: bool, wets: bool) -> float: return (grip(line, wets) * (1.0 - 0.10 * line)) if on_line else 0.955 * grip(film, wets) * (1.0 + 0.045 * film)

## Standing water, 0 to 1, at a place.
func pool(x: float, z: float) -> float:
	var deep := 0.0
	for p in pools:
		var d := (p.x - x) * (p.x - x) + (p.y - z) * (p.y - z)
		if d < p.z * p.z: deep = maxf(deep, 1.0 - sqrt(d) / p.z)
	return smoothstep(0.1, 0.45, deep) * smoothstep(0.45, 0.8, film)

## Seconds that a lap takes longer than a dry one on slicks (measured with test/rain.gd).
static func cost(water: float, wets: bool) -> float: return 2.7 + 2.4 * absf(water - 0.35) if wets else 22.0 * smoothstep(0.10, 1.05, water)

## Seconds that the other kind of tyre would win over this many laps, fitted `ahead` seconds from now. Everyone sees a minute ahead, by the clouds; after that it stays as it is.
func gain(wets: bool, time: float, laps: float, ahead := 0.0) -> float:
	if kind == DRY: return 0.0
	var sum := 0.0; var one := 58.0 * track.lap
	for i in ceili(laps): var x := _read(_line, time + minf(ahead + i * one + one * 0.5, 60.0)); sum += (cost(x, wets) - cost(x, not wets)) * minf(laps - i, 1.0) * track.lap
	return sum

## The right tyres for the start.
func pick(time: float) -> bool: return kind != DRY and gain(false, time, 2.0) > 0.0

## Whether a computer driver comes in for the other kind of tyre. Careful ones go before it is needed, brave ones wait and see, so they are not all in the pits at once.
func swap(wets: bool, time: float, laps: float, price: float, nerve: float, ahead := 0.0) -> bool:
	if kind == DRY or gain(wets, time, laps, ahead) < price: return false
	return line < 0.27 - 0.22 * nerve if wets else _read(_line, time + 15.0) > 0.10 + 0.55 * nerve

## Seconds until it starts to rain, or -1 when it does already or won't within a minute.
func soon(time: float) -> float:
	if kind == DRY or rain > 0.03: return -1.0
	for i in range(0, 60, 2): if _read(_rain, time + i) > 0.05: return i
	return -1.0

## What the line allows with this much grip, m/s.
func speed(s: float, g: float) -> float:
	if g >= 0.999: return track.at(track.speed, s)
	var x := (clampf(g, LEAST, 1.0) - LEAST) / (1.0 - LEAST) * (LEVELS - 1); var i := mini(int(x), LEVELS - 2); return lerpf(track.at(_speeds[i], s), track.at(_speeds[i + 1], s), x - i)

## The speeds of the track are for a dry one. With less grip corners are slower and braking takes longer, but the straights stay as quick as the engine makes them.
func _speeds_for_wet() -> void:
	var side := PackedFloat32Array(); for i in track.n: side.append(track.speed[i] * track.speed[i] * absf(track.curve[i]))
	var sorted := side.duplicate(); sorted.sort(); var most := sorted[int(sorted.size() * 0.95)]
	for k in LEVELS:
		var g := lerpf(LEAST, 1.0, float(k) / (LEVELS - 1)); var v := PackedFloat32Array(); v.resize(track.n)
		for i in track.n: v[i] = track.speed[i] * sqrt(clampf(g * maxf(most / maxf(side[i], 0.01), 1.0), 0.0, 1.0))
		for turn in 2: for i in range(track.n - 1, -1, -1): var next := v[(i + 1) % track.n]; v[i] = minf(v[i], sqrt(next * next + 2.0 * 8.0 * g * track.step))
		_speeds.append(v)

## Water stands where the scan says the road is lower than what is around it.
func _find_pools() -> void:
	var found: Array[Vector4] = []
	for i in range(0, track.n, 2):
		for lat: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			if lat > track.half_l[i] - 0.6 or -lat > track.half_r[i] - 0.6: continue
			var p := track.points[i] + track.lefts[i] * lat; var h := track.land(p.x, p.z); var rim := 0.0
			for a in 8: var q := Vector2.from_angle(a * PI / 4.0) * 2.2; rim += track.land(p.x + q.x, p.z + q.y) / 8.0
			if rim - h > 0.004: found.append(Vector4(p.x, p.z, rim - h, 1.0))
	found.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z > b.z)
	for p in found:
		if pools.size() >= 12: break
		var alone := true
		for q in pools: if Vector2(p.x - q.x, p.y - q.y).length() < 30.0: alone = false
		if alone: pools.append(Vector4(p.x, p.y, clampf(0.9 + p.z * 60.0, 1.1, 2.1), 1.0))
