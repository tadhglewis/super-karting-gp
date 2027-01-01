class_name Track
extends RefCounted
## The circuit, from the laser scan: heights, what the ground is, and where the track goes. Everything here is fast enough to ask thousands of times a frame.

const GRASS := 0
const ASPHALT := 1
const PAVED := 2
const KERB := 3
const DIRT := 4
const WATER := 5
const KERB_WIDTH := 0.95
## The first half is a gentle slope to drive over. The outer half is a hump that throws a kart about: that is what too much kerb costs.
static func kerb_height(over: float) -> float:
	return 0.018 * smoothstep(0.0, 0.40, over) + 0.022 * smoothstep(0.46, 0.68, over) * (1.0 if over < 0.80 else maxf((KERB_WIDTH - over) / 0.15, 0.0)) - 0.018 * smoothstep(0.80, 0.95, over)

## Every track there is. The first is at the root of the project, the others each in a folder of their own in tracks/, laid out the same.
const ALL := {mooresville = "Mooresville", new_orleans = "New Orleans", savannah = "Savannah", chicago = "Chicago", melbourne = "Melbourne", san_francisco = "San Francisco", new_castle = "New Castle", pittsburgh = "Pittsburgh"}
const LATER: Array[String] = []      ## Still being rebuilt: players don't see them yet. #tracks behind the address of a web build shows them, and outside a browser they are always there
static var all_of_them := not OS.has_feature("web")
const FIRST := "mooresville"
const STREET := ["new_orleans", "savannah", "chicago", "melbourne", "san_francisco"]      ## Raced between houses
var id := FIRST
var n := 0
var length := 0.0
var step := 1.0
var lap := 1.0           ## How long a good lap takes, next to one of Mooresville
var points := PackedVector3Array()   ## Middle of the track
var lefts := PackedVector3Array()    ## Unit vectors to the left, flat
var heads := PackedVector3Array()    ## Unit vectors forward, flat
var half_l := PackedFloat32Array()
var half_r := PackedFloat32Array()
var kerb_l := PackedFloat32Array()
var kerb_r := PackedFloat32Array()
var line := PackedFloat32Array()     ## The racing line, metres to the left of the middle
var speed := PackedFloat32Array()    ## What the line allows, m/s
var curve := PackedFloat32Array()    ## 1/m, positive to the left
var grid := Vector4(0, 0, 1, 0)
var lane := PackedFloat32Array()     ## Where the middle between the two start lanes is
var corners: Array = []

var _near := PackedFloat32Array()
var _far := PackedFloat32Array(); var _wide := 400.0; var _nf := 200      ## The coarse heights: how far they reach each way, and how many there are on a side
var _ground := PackedByteArray()
var window := Vector4(-215, -80, 290, 285)   ## The part the scan is fine in: west, south, width, height
var _nw := 580
var _nh := 570
var _fine := 2.0         ## Heights to a metre there
var bricks := -Vector2.ONE      ## From where to where, in metres along the lap, the road is laid with bricks, and has cable car rails in it
var cable := -Vector2.ONE
var tarmac := Color(1, 1, 1)      ## How pale the asphalt is, next to Mooresville's
var kerb_a := Color(0.47, 0.455, 0.41)
var kerb_b := Color(0.32, 0.020, 0.014)
var tram := -Vector2.ONE
## How much of the haze there is here: 1 as everywhere, less where the far towers should keep their colours
var haze := 1.0
## How white the afternoon sun is: 0 golden as everywhere, 1 like midday, for a town of grey stone
var white := 0.0
## Whether Spanish moss, ferns and azaleas grow here (art/south.png)
var moss := false
## The water is a slow river with clay in it (shaders/river.gdshader)
var brown := false
## How light the asphalt of the streets outside the barriers is, where art/land.png tells them from the pavements
var streets := 1.0
var _tick := 0.001        ## Metres in one step of the stored heights
var _gw := 1160
var _gh := 1140
var _x0 := -215.0
var _y0 := -80.0
var _cells := {}

var _quick := PackedFloat32Array()
## What the racing line allows. The kart with gears takes corners like the other one, but pulls and brakes much harder in between.
func pace(gears: bool) -> PackedFloat32Array:
	if not gears: return speed
	if _quick.size() == n: return _quick
	var bend := PackedFloat32Array(); var v := PackedFloat32Array()
	for i in n:
		var a := _on_line(i - 4); var b := _on_line(i); var c := _on_line(i + 4); var k := absf((b - a).angle_to(c - b)) / maxf((a.distance_to(b) + b.distance_to(c)) * 0.5, 0.1)
		bend.append(k); v.append(minf(maxf(sqrt(19.2 / maxf(k, 0.0001)), speed[i]), 39.0))
	for turn in 3:
		for q in range(2 * n - 1, -1, -1): var i := q % n; var j := (i + 1) % n; var side := minf(1.0, pow(v[j] * v[j] * bend[j] / 19.2, 2.0)); v[i] = minf(v[i], sqrt(v[j] * v[j] + 2.0 * 10.0 * sqrt(1.0 - side * 0.92) * step))
		for q in 2 * n: var i := q % n; var j := (i - 1 + n) % n; v[i] = minf(v[i], sqrt(v[j] * v[j] + 2.0 * maxf(minf(9.0, 33000.0 / maxf(v[j], 4.0) / 178.0) - 0.0021 * v[j] * v[j], 0.0) * step))
	_quick = v; return _quick

func _on_line(i: int) -> Vector2: i = posmod(i, n); var p := points[i] + lefts[i] * line[i]; return Vector2(p.x, p.z)

static func file(which: String, path: String) -> String: return "res://" + path if which == FIRST else "res://tracks/%s/%s" % [which, path]
## Can it be raced here? True for one that still has to be fetched too: main.use_track does that.
static func here(which: String) -> bool: return (all_of_them or not which in LATER) and (loaded(which) or (ALL.has(which) and packs().has(which)))
## Is it on this device already?
static func loaded(which: String) -> bool: return ALL.has(which) and FileAccess.file_exists(file(which, "data/track.json"))
## The tracks of this build that come as a file of their own: {id: {file, size, sha}}. Written by tools/build.mjs.
static func packs() -> Dictionary:
	if _packs.is_empty(): _packs = {read = true}; if FileAccess.file_exists("res://data/packs.json"): _packs.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/packs.json")))
	return _packs
static var _packs := {}
var city := false
func path(p: String) -> String: return file(id, p)

func _init(which := FIRST) -> void:
	id = which if ALL.has(which) else FIRST; city = id in STREET; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path("data/track.json")))
	var b: Array = it.near; _x0 = b[0]; _y0 = b[2]; window = Vector4(b[0], b[2], b[1] - b[0], b[3] - b[2]); _fine = 1.0 / b[4]
	_nw = roundi(window.z * _fine); _nh = roundi(window.w * _fine); _gw = roundi(window.z * 4.0); _gh = roundi(window.w * 4.0)
	n = int(it.n); length = it.length; step = length / n
	half_l = PackedFloat32Array(it.l); half_r = PackedFloat32Array(it.r); kerb_l = PackedFloat32Array(it.kl); kerb_r = PackedFloat32Array(it.kr)
	line = PackedFloat32Array(it.line); speed = PackedFloat32Array(it.v); curve = PackedFloat32Array(it.curv); lane = PackedFloat32Array(it.lane); grid = Vector4(it.grid[0], it.grid[1], it.grid[2], it.grid[3])
	lap = 0.0; for v in speed: lap += step / v / 55.927
	for c: Array in it.corners: corners.append({at = int(c[0]), left = c[1] > 0, angle = c[2], from = int(c[3]), to = int(c[4])})
	for i in n: points.append(Vector3(it.c[i * 2], it.z[i], -it.c[i * 2 + 1]))
	for i in n:
		var d := points[(i + 1) % n] - points[(i - 1 + n) % n]; d.y = 0.0; d = d.normalized()
		heads.append(d); lefts.append(Vector3(d.z, 0, -d.x))
	if it.has("bricks"): bricks = Vector2(it.bricks[0], it.bricks[1])
	if it.has("cable"): cable = Vector2(it.cable[0], it.cable[1])
	if it.has("tram"): tram = Vector2(it.tram[0], it.tram[1])
	haze = it.get("haze", 1.0); white = it.get("white", 0.0); moss = it.has("moss"); brown = it.get("brown", false); streets = it.get("streets", 1.0)
	var look: Dictionary = it.get("look", {}); var tone := func(k: String, or_else: Color) -> Color: return Color(look[k][0], look[k][1], look[k][2]) if look.has(k) else or_else
	tarmac = tone.call("tarmac", tarmac); kerb_a = tone.call("kerb_a", kerb_a); kerb_b = tone.call("kerb_b", kerb_b)
	_tick = it.get("tick", 0.001); _near = _read(path("data/near.gz"), _nw * _nh); _wide = float(it.far[1]); _nf = roundi(_wide * 0.5); _far = _read(path("data/far.gz"), _nf * _nf)
	_ground = FileAccess.get_file_as_bytes(path("data/ground.gz")).decompress(_gw * _gh, FileAccess.COMPRESSION_GZIP)
	for i in n:
		var key := _cell(points[i].x, points[i].z)
		for dx in range(-1, 2): for dz in range(-1, 2):
			var k := key + dx + dz * 1000
			if not _cells.has(k): _cells[k] = PackedInt32Array()
			_cells[k].append(i)

static func _cell(x: float, z: float) -> int: return int(floorf((x + 500.0) / 16.0)) + int(floorf((z + 500.0) / 16.0)) * 1000

func _read(from: String, count: int) -> PackedFloat32Array:
	var raw := FileAccess.get_file_as_bytes(from).decompress(count * 2, FileAccess.COMPRESSION_GZIP); var out := PackedFloat32Array(); out.resize(count); var v := 0      # tools/pits.py packs them: each a step from the one before
	for i in count: v = (v + raw[i] + (raw[count + i] << 8)) & 0xffff; out[i] = v * _tick - 20.0
	return out

## Smooth height of the land, without kerbs.
func land(x: float, z: float) -> float:
	var u := (x - _x0) * _fine - 0.5; var v := (-z - _y0) * _fine - 0.5
	if u < 0.0 or v < 0.0 or u >= _nw - 1 or v >= _nh - 1: return _land_far(x, z)
	var i := int(u); var j := int(v); u -= i; v -= j; var k := j * _nw + i
	var a := _near[k]; var b := _near[k + 1]; var c := _near[k + _nw]; var d := _near[k + _nw + 1]
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v

func _land_far(x: float, z: float) -> float:
	var u := clampf((x + _wide) * 0.25 - 0.5, 0.0, _nf - 1.01); var v := clampf((-z + _wide) * 0.25 - 0.5, 0.0, _nf - 1.01)
	var i := int(u); var j := int(v); u -= i; v -= j; var k := j * _nf + i
	return lerpf(lerpf(_far[k], _far[k + 1], u), lerpf(_far[k + _nf], _far[k + _nf + 1], u), v)

func surface(x: float, z: float) -> int:
	var i := int((x - _x0) * 4.0); var j := int((-z - _y0) * 4.0)
	return _ground[j * _gw + i] if i >= 0 and j >= 0 and i < _gw and j < _gh else GRASS

## The nearest point of the middle line. With a hint it only looks around there.
func nearest(x: float, z: float, hint := -1) -> int:
	var best := -1; var bd := 1e12
	if hint >= 0:
		# Downhill from where it was: ahead first, and back when that is no nearer
		best = hint % n; var p := points[best]; bd = (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z); var way := 1; var left := 11
		while left > 0:
			var i := best + way; i = i - n if i >= n else (i + n if i < 0 else i)
			p = points[i]; var d := (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)
			if d < bd: bd = d; best = i; left -= 1
			elif way == 1 and left == 11: way = -1; left = 6
			else: break
		if bd < 196.0: return best
	bd = 1e12
	var near: Variant = _cells.get(_cell(x, z))
	if near == null: near = range(0, n, 4)
	for i: int in near:
		var p := points[i]; var d := (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)
		if d < bd: bd = d; best = i
	return best

## How far along (metres) and how far to the left of the middle.
func locate(p: Vector3, i: int) -> Vector2:
	var d := p - points[i]; return Vector2((i * step + d.dot(heads[i])), d.dot(lefts[i]))

## A place on the track: metres along, metres to the left.
func place(s: float, lat: float) -> Vector3:
	s = fposmod(s, length) / step; var i := int(s) % n; var f := s - floorf(s); var j := (i + 1) % n
	var p := points[i].lerp(points[j], f) + lefts[i].lerp(lefts[j], f) * lat
	p.y = land(p.x, p.z); return p

func heading(s: float) -> float:
	var h := heads[int(fposmod(s, length) / step) % n]; return atan2(-h.x, -h.z)

## How much of the time of a lap has gone by at `s`, 0 to 1. Half of the way is not half of the time.
func gone_by(s: float, gears: bool) -> float:
	var v := pace(gears); var here := 0.0; var all := 0.0
	for i in n:
		var t := 1.0 / maxf(v[i], 1.0); all += t
		if i * step < s: here += t
	return here / all

func at(values: PackedFloat32Array, s: float) -> float:
	s = fposmod(s, length) / step; var i := int(s) % n; return lerpf(values[i], values[(i + 1) % n], s - floorf(s))

## How steep the land is around `p`, going `way`: metres up for each metre on. It looks a bit ahead, so that a view turns in time.
func climb(p: Vector3, way: Vector3) -> float:
	var on := p + way * 8.0; var back := p - way * 3.0; return clampf((land(on.x, on.z) - land(back.x, back.z)) / 11.0, -0.35, 0.35)

## How a view from behind a kart leans on such a hill. Level on a way down, it would hang low and the kart would hide the road. On a way up half of it is enough: from a bit higher you see more.
static func lean(hill: float) -> Basis: return Basis(Vector3.RIGHT, atan(hill if hill < 0.0 else hill * 0.5))

func normal(x: float, z: float) -> Vector3:
	return Vector3(land(x - 0.6, z) - land(x + 0.6, z), 1.2, land(x, z - 0.6) - land(x, z + 0.6)).normalized()
