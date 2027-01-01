class_name Craft
extends RefCounted
## What every bot is good and bad at, by name. The same driver is the same person in every race, on every track and in every room: a few win, most fight in the middle, and some are plain bad.
## All of them have the same kart and the same grip. This only says how much of it they dare to use, and where.
##
## pace: quicker or slower than the level of the race. 0.01 is about half a second a lap
## tight, fast: more or less of that in slow and in quick corners. late: brakes later than the others, and is slower out again for it
## street: on tracks between houses, less on the others. wet: in the rain. home, never: the track they know best, and the one they never got to grips with
## start: how quickly they are away. steady: how rarely they make a mistake, and how small it is. nerve: how soon they try to pass, and how close they sit. guard: how much they cover the inside
## calm: how long they stand someone on their bumper. grudge: 0 forgives everything, 1 nothing. It has to fit what they say about you (PEOPLE in Season)
const ALL := {
	"Dizzy Lindqvist": {pace = -0.030, wet = -0.010, home = "chicago", never = "new_castle", start = 0.4, steady = 0.05, nerve = 0.7, guard = 0.3, calm = 0.2, grudge = 0.15},
	"Marge Overtaker": {pace = 0.022, late = 0.006, home = "new_castle", never = "san_francisco", start = 0.8, steady = 0.95, nerve = 0.9, guard = 0.8, calm = 0.9, grudge = 0.95},
	"Slick Ricky": {pace = 0.008, fast = 0.008, street = 0.006, wet = -0.030, home = "savannah", never = "pittsburgh", start = 0.7, steady = 0.4, nerve = 0.7, guard = 0.5, calm = 0.4, grudge = 0.9},
	"Nonna Turbo": {pace = 0.018, tight = 0.006, wet = 0.015, home = "mooresville", never = "melbourne", start = 0.3, steady = 0.9, nerve = 0.4, guard = 0.6, calm = 0.8, grudge = 0.2},
	"No-Brakes Bruno": {pace = 0.002, late = 0.024, home = "pittsburgh", never = "chicago", start = 0.5, steady = 0.6, nerve = 0.8, guard = 0.9, calm = 0.6, grudge = 0.3},
	"Two-Stroke Tina": {pace = 0.005, fast = 0.012, tight = -0.010, home = "melbourne", never = "new_castle", start = 1.0, steady = 0.5, nerve = 0.8, guard = 0.4, calm = 0.3, grudge = 0.75},
	"Wide Load Walt": {pace = -0.024, late = -0.008, home = "new_castle", never = "san_francisco", start = 0.6, steady = 0.7, nerve = 0.2, guard = 1.0, calm = 0.7, grudge = 0.5},
	"Professor Annie": {pace = 0.020, tight = 0.006, late = -0.006, street = 0.006, home = "new_orleans", never = "chicago", start = 0.6, steady = 1.0, nerve = 0.5, guard = 0.4, calm = 0.9, grudge = 0.8},
	"Colin Kerb": {pace = -0.002, tight = 0.010, street = -0.010, home = "pittsburgh", never = "savannah", start = 0.5, steady = 0.3, nerve = 0.6, guard = 0.5, calm = 0.5, grudge = 0.35},
	"Late Lena": {pace = 0.012, late = 0.012, home = "san_francisco", never = "mooresville", start = 0.0, steady = 0.6, nerve = 0.9, guard = 0.3, calm = 0.6, grudge = 0.55},
	"Gravel Gus": {pace = -0.034, street = -0.008, home = "mooresville", never = "new_orleans", start = 0.4, steady = 0.1, nerve = 0.5, guard = 0.6, calm = 0.4, grudge = 0.45},
	"Hana Okabe": {pace = 0.006, tight = 0.022, fast = -0.010, home = "pittsburgh", never = "melbourne", start = 0.6, steady = 0.8, nerve = 0.7, guard = 0.7, calm = 0.8, grudge = 0.7},
	"Fiona Flint": {pace = 0.004, late = 0.020, fast = 0.006, home = "chicago", never = "pittsburgh", start = 0.9, steady = 0.1, nerve = 1.0, guard = 0.2, calm = 0.3, grudge = 0.85},
	"Larry Locke": {pace = -0.012, late = 0.018, home = "savannah", never = "new_castle", start = 0.5, steady = 0.1, nerve = 0.8, guard = 0.5, calm = 0.2, grudge = 0.6},
	"Uma Strand": {pace = -0.014, tight = -0.020, fast = 0.010, home = "melbourne", never = "pittsburgh", start = 0.5, steady = 0.5, nerve = 0.4, guard = 0.5, calm = 0.6, grudge = 0.1},
	"Barry Patch": {pace = -0.004, fast = 0.012, wet = -0.015, home = "chicago", never = "mooresville", start = 0.7, steady = 0.2, nerve = 0.9, guard = 0.4, calm = 0.3, grudge = 0.65},
	"Clive Pemberton": {pace = -0.010, tight = 0.004, home = "new_castle", never = "savannah", start = 0.1, steady = 0.7, nerve = 0.4, guard = 0.6, calm = 0.6, grudge = 0.45},
	"Drift Doris": {pace = -0.008, tight = 0.008, wet = 0.030, home = "san_francisco", never = "chicago", start = 0.5, steady = 0.3, nerve = 0.7, guard = 0.4, calm = 0.5, grudge = 0.4},
	"Pit Lane Pete": {pace = -0.018, home = "savannah", never = "melbourne", start = 0.5, steady = 0.8, nerve = 0.3, guard = 0.3, calm = 0.7, grudge = 0.05},
	"Greta Holm": {pace = 0.010, wet = 0.020, late = -0.006, home = "new_castle", never = "new_orleans", start = 0.4, steady = 0.9, nerve = 0.4, guard = 0.6, calm = 0.8, grudge = 0.5},
	"Sideways Sid": {pace = -0.022, tight = 0.006, wet = 0.025, home = "new_orleans", never = "mooresville", start = 0.6, steady = 0.1, nerve = 0.7, guard = 0.3, calm = 0.4, grudge = 0.25},
	"Vera Veloce": {pace = 0.018, fast = 0.008, street = 0.008, home = "savannah", never = "pittsburgh", start = 0.7, steady = 0.8, nerve = 0.7, guard = 0.7, calm = 0.7, grudge = 0.4},
	"Theo Swift": {pace = 0.0, fast = 0.018, tight = -0.018, late = -0.006, home = "melbourne", never = "san_francisco", start = 0.9, steady = 0.4, nerve = 0.7, guard = 0.4, calm = 0.4, grudge = 0.35},
	"Bea Bexley": {pace = -0.006, wet = 0.010, home = "mooresville", never = "chicago", start = 0.6, steady = 0.9, nerve = 0.3, guard = 0.5, calm = 0.9, grudge = 0.3},
	"Kai Kingsley": {pace = 0.024, late = 0.008, wet = -0.010, home = "chicago", never = "new_orleans", start = 0.9, steady = 0.7, nerve = 0.8, guard = 0.9, calm = 0.5, grudge = 0.85},
	"Slipstream Sue": {pace = 0.003, fast = 0.006, home = "melbourne", never = "pittsburgh", start = 0.4, steady = 0.8, nerve = 0.6, guard = 0.2, calm = 0.8, grudge = 0.2},
	"Monty Marbles": {pace = -0.028, tight = -0.006, home = "new_orleans", never = "savannah", start = 0.3, steady = 0.3, nerve = 0.3, guard = 0.5, calm = 0.4, grudge = 0.55},
	"Rosa Delgado": {pace = 0.014, fast = 0.008, home = "san_francisco", never = "new_castle", start = 0.8, steady = 0.5, nerve = 0.9, guard = 0.6, calm = 0.4, grudge = 0.8},
	"Oily Olaf": {pace = -0.026, wet = 0.020, home = "pittsburgh", never = "san_francisco", start = 0.3, steady = 0.4, nerve = 0.3, guard = 0.7, calm = 0.6, grudge = 0.5},
	"Penny Farthing": {pace = 0.012, late = -0.004, home = "new_orleans", never = "melbourne", start = 0.6, steady = 0.8, nerve = 0.6, guard = 0.6, calm = 0.7, grudge = 0.25},
	"Chad Sterling": {pace = -0.006, tight = 0.012, late = 0.010, street = 0.008, home = "san_francisco", never = "melbourne", start = 0.7, steady = 0.3, nerve = 0.9, guard = 0.4, calm = 0.3, grudge = 0.65},
	"Tyre Wall Tess": {pace = -0.016, street = -0.014, late = 0.010, home = "mooresville", never = "new_orleans", start = 0.7, steady = 0.15, nerve = 0.8, guard = 0.4, calm = 0.4, grudge = 0.7},
}
static func grudge(name: String) -> float: return ALL[name].grudge if ALL.has(name) else 0.5
const HOME := 0.010
const ACE := 0.022         ## Whoever is the best of a field is at least this good that day, so there is always someone to beat
const LAST := -0.032       ## and whoever is the worst this bad
const FEW := 4             ## With fewer bots than this it is left to chance

## Decides how good everyone is today. The seed of the race says how they slept, so every browser in a room comes to the same answer.
static func cast(bots: Array, track: Track, seed_: int) -> void:
	for r: Racer in bots:
		var c: Dictionary = ALL.get(r.name, {}); var luck := RandomNumberGenerator.new(); luck.seed = hash([r.name, seed_]); r.craft = c; r.guard = c.get("guard", 0.5); r.calm = c.get("calm", 0.5)
		r.talent = c.get("pace", 0.0) + c.get("street", 0.0) * (1.0 if track.city else -0.5) + (HOME if c.get("home") == track.id else 0.0) - (HOME if c.get("never") == track.id else 0.0) + clampf(luck.randfn(0.0, 0.006), -0.012, 0.012)
	var by := bots.duplicate(); by.sort_custom(func(a: Racer, b: Racer) -> bool: return a.talent > b.talent if a.talent != b.talent else a.name < b.name)
	if by.size() >= FEW: by[0].talent = maxf(by[0].talent, ACE); by[-1].talent = minf(by[-1].talent, LAST)
	for i in by.size(): by[i].rank = float(i) / maxf(by.size() - 1, 1)

## Metres ahead of a person that a bot would like to be, `gone` (0 to 1) into the race: the good ones get away first and can be caught near the end, the middle comes back to you, the bad ones drop off.
static func aim(rank: float, gone: float, length: float) -> float:
	var ace := lerpf(0.0, 55.0, smoothstep(0.0, 0.35, gone)) - 75.0 * smoothstep(0.45, 0.95, gone); var middle := 25.0 * smoothstep(0.0, 0.2, gone) - 65.0 * smoothstep(0.25, 1.0, gone); var last := -190.0 * smoothstep(0.0, 0.9, gone)
	return (lerpf(ace, middle, rank * 2.0) if rank < 0.5 else lerpf(middle, last, rank * 2.0 - 1.0)) * clampf(length / 1100.0, 0.8, 1.6)
