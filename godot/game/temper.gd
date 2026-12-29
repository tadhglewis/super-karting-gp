class_name Temper
extends RefCounted
## What the computer drivers feel about whoever runs into them. Some are over it in half a minute, others remember it for the whole race and pay it back once:
## a dive down the inside, a door that closes, or a tap on the bumper. Then they are even. Never two on the same person at once, never out of a corner into the grass, and
## race control punishes them for it like anyone else.
## It only decides where they want to drive and how brave they are. They have the same kart and the same grip as before.

enum { NONE, HUNT, DIVE, SQUEEZE, TAP }
const SORE := 0.55          ## Above this they want something back
const FORGIVES := 0.42      ## Whose spite is less than this cools down
var race: Race
var _minds := {}            ## Racer to what is on their mind
var _truce := {}            ## Racer to until when it keeps well clear, now that it is settled
var _quiet := {}            ## Racer to the time until nobody else may go for them

func _init(r: Race) -> void: race = r
func clear() -> void: _minds.clear(); _quiet.clear(); _truce.clear()

## 0 forgives everything, 1 nothing. The same driver is always the same person.
static func spite(r: Racer) -> float: return fposmod(hash(r.name) / 1009.0, 1.0)

func mind(r: Racer) -> Dictionary: return _minds.get_or_add(r, {at = null, sore = 0.0, plot = NONE, since = 0.0, wait = 0.0, tries = 0, side = 1.0, told = false, hit = false, lap = 0})
## Who is after `r` right now, for the name over their kart: 0 nobody, 1 remembers, 2 on their way.
func threat(r: Racer, to: Racer) -> int:
	var m: Variant = _minds.get(r); return 0 if m == null or m.at != to or m.sore < SORE else (2 if m.plot > HUNT else 1)

## Someone ran into the back or the side of `front`.
func struck(behind: Racer, front: Racer, into: float) -> void:
	var b: Dictionary = mind(behind) if behind.ai and behind.who == Racer.COMPUTER else {}
	if not b.is_empty() and b.at == front and b.plot > HUNT: b.hit = true; return      # That was the payback
	if front.ai == null or front.who != Racer.COMPUTER or front.finished: return
	var m := mind(front); var person := behind.who != Racer.COMPUTER
	if m.at != behind and m.sore > (0.0 if not person else 1.4): return      # One enemy at a time, and people come first
	if m.at != behind: m.sore = 0.0; m.tries = 0; m.told = false; m.plot = NONE
	m.at = behind; m.lap = maxi(behind.lap, 1); m.sore = minf(m.sore + clampf(into * 0.17, 0.25, 1.0) * (1.0 if person else 0.35) + (0.3 if front.spun else 0.0), 2.0); m.wait = maxf(m.wait, 9.0 + 9.0 * spite(front))
	if behind == race.me and m.sore >= SORE and not m.told: m.told = true; race.said.emit("grudge", {name = front.name, long = spite(front) >= FORGIVES})

## A number between where they are on the track: more than 0 when `to` is ahead.
func _to(r: Racer, to: Racer) -> float: return fposmod(to.s - r.s + race.track.length * 0.5, race.track.length) - race.track.length * 0.5

## Runs for each computer driver. Gives how it changes what it wants: {side: metres off the line to be at (or NAN), top: m/s it may go behind them, brave: more or less speed, room: how close it passes}
func think(r: Racer, delta: float) -> Dictionary:
	var out := {side = NAN, top = 0.0, brave = 0.0, room = 1.45}
	var m: Variant = _minds.get(r)
	if m == null or m.at == null:
		if float(_truce.get(r, -9.0)) > race.time: out.brave = -0.015
		return out
	var o: Racer = m.at
	if o not in race.racers or o.finished or o.out or r.finished: _over(r, m, false); return out
	m.wait = maxf(m.wait - delta, 0.0); m.since += delta
	if spite(r) < FORGIVES and m.plot <= HUNT: m.sore = maxf(m.sore - delta / 38.0, 0.0)
	if m.sore < 0.12: _over(r, m, false); return out
	out.room = 1.30
	if o.pit != Racer.TRACK or o.ghost > 0.0 or r.spun or o.spun or r.wants_pit or o.sim.speed() < 7.0: if m.plot > HUNT: _stop(m); return out
	var d := _to(r, o); var T := race.track; var v := r.sim.speed(); var x := o.lat - r.lat; var here := absf(T.at(T.curve, r.s)); var soon := T.at(T.curve, r.s + 16.0); var line := T.at(T.line, r.s + 4.0)
	# Looks for them: hurries up from behind, dawdles a little ahead
	if m.sore >= SORE and absf(d) < 140.0 and spite(r) >= FORGIVES and m.wait < 4.0: out.brave = clampf(d / 14.0, -1.0, 1.0) * (0.040 if d > 0.0 else 0.055) if absf(d) > 3.0 else 0.0
	if m.plot <= HUNT:
		if m.sore < SORE or m.wait > 0.0 or race.time < 12.0 or float(_quiet.get(o, -99.0)) > race.time or (race.laps - r.lap < 1 and r.s > T.length - 130.0): return out
		var plot := NONE
		if d > 1.2 and d < 13.0 and absf(soon) > 0.030 and here < 0.030 and v > o.sim.speed() - 1.2: plot = DIVE; m.side = signf(soon)
		elif absf(d) < 1.9 and absf(x) < 3.4 and absf(x) > 1.15 and here < 0.018 and absf(T.at(T.curve, r.s + 10.0)) < 0.025 and v > 9.0: plot = SQUEEZE; m.side = signf(x)
		elif d > 1.6 and d < 5.0 and absf(x) < 0.9 and here < 0.014 and absf(T.at(T.curve, r.s + 12.0)) < 0.018 and v > 11.0: plot = TAP
		if plot == NONE: return out
		m.plot = plot; m.since = 0.0; m.hit = false; m.tries += 1; _quiet[o] = race.time + 24.0
		if o == race.me: race.said.emit("payback", {name = r.name, lap = m.lap, how = plot})
	if absf(d) < 2.0 and absf(x) < 1.26: m.hit = true      # They touched, however softly
	match m.plot:
		DIVE:      # Late on the brakes and down the inside, close enough to feel it
			out.side = clampf(o.lat + m.side * 1.34, -T.at(T.half_r, r.s) + 0.75, T.at(T.half_l, r.s) - 0.75) - line; out.top = 6.0; out.brave = 0.060; out.room = 1.22
			if d < -2.2 or m.hit and m.since > 1.6: _over(r, m, true)
			elif m.since > 4.2 or d > 15.0: _stop(m)
		SQUEEZE:   # Leans on them, but always leaves them their own width of road
			var edge := T.at(T.half_l, r.s) if m.side > 0.0 else T.at(T.half_r, r.s); var theirs := clampf(o.lat * m.side, -9.0, edge - 0.95)
			out.side = (theirs - 1.10) * m.side - line; out.room = 0.95; out.brave = 0.0
			if m.hit and m.since > 0.5 or m.since > 2.3: _over(r, m, true)
			elif absf(d) > 2.6 or here > 0.03: _stop(m)
		TAP:       # Just enough to be felt
			out.side = o.lat - line; out.top = 1.5; out.brave = 0.045
			if m.hit: _over(r, m, true)
			elif m.since > 3.5 or here > 0.02 or d > 7.0: _stop(m)
	return out

## It did not work out. Tries again later, three times at most.
func _stop(m: Dictionary) -> void:
	m.plot = NONE; m.wait = 8.0
	if m.tries >= 3: m.sore = 0.0

func _over(r: Racer, m: Dictionary, paid: bool) -> void:
	if paid and m.at == race.me: race.said.emit("even", {name = r.name, hit = m.hit})
	if paid: _truce[r] = race.time + 4.0
	_minds.erase(r)
