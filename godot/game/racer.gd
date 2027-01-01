class_name Racer
extends RefCounted
## One kart in the race: whose it is, how far it got and what race control thinks of it.

enum { ME, COMPUTER, REMOTE }
enum { TRACK, LANE, PARKING, SERVICE, LEAVING }
var id := ""             ## The player's id, or c1, c2...
var name := ""
## A bot in an online race. On your own everybody else is one, and nobody needs telling.
func bot() -> bool: return Net._is_computer(id)
var who := COMPUTER
var number := 7
var livery := 0
var style := 0
var sim: KartSim
var view: KartView
var aside := Vector3.ZERO   ## How far from `sim` it is drawn, and how much it's turned from that. Only for karts driven elsewhere, see FarKart.draw
var askew := 0.0
var ai: AiDriver
var slot := 0
# How far
var s := 0.0
var lat := 0.0
var lap := 0             ## Laps begun. 0 is before the line
var done := 0.0          ## Metres in all: what the order is made from
var place := 1
var lap_from := 0.0
var half := false         ## Someone took over the kart in the middle of a lap, so that lap has no time
var last_lap := 0.0
var best_lap := 0.0
var foul := false       ## This lap was cut short, or marshals or the pits had a hand in it: it can't be a best lap
var last_foul := false
var foul_why := ""     ## What came first: limits, cut, rescue or pits
var last_why := ""
var sector_times: Array[float] = []
var finished := false
var out := false
var time := 0.0
# Race control
var penalty := 0         ## Seconds
var strikes := 0         ## Track limits
var off_for := 0.0
var off_counted := false
var off_speed := 0.0
var orange_lap := -1     ## The lap it got the black flag with the orange disc
var wait := 0.0          ## How long this one sleeps when the lights go out
var react := -1.0        ## How long I did
var fresh_hit := 0.0     ## Seconds since someone ran into it
var hit_by: Racer
var broke_by: Racer      ## Who bent something on this kart
var fails_at := 0.0      ## Metres into the race where something breaks by itself. 0 is never
var dead_for := 0.0      ## Seconds that it stays where it stopped, with an engine that has died
var told_tyres := false
var told_fuel := false
var told_stop := -1
# Pits
var pit := TRACK
var feet := Vector2.ZERO      ## Gas and brake while the pits drive the kart
var rev := 1800.0
var freed := 9.0        ## Seconds since the pits let go of it
var pit_i := 0
var box := -1            ## The box it goes to when it came in too late for its own
var pit_from := 0        ## The frame it came into the pit lane in
var in_pits := 0.0      ## Seconds it has been driving about where the pits are
var pit_out := false      ## On the second lane, the way out
var served := false
var way: PackedVector2Array      ## The line into or out of the box, and how far and how fast along it
var way_at := 0.0
var way_v := 0.0
var astray := 0.0       ## Seconds next to another part of the track than its own
var way_max := PackedFloat32Array()     ## The speed for each point of the way
var way_box := 0.0       ## Metres of it that belong to the box
var wants_pit := false
var for_sky := false      ## and only for the other kind of tyre
var hunch := 1.0          ## What a bot thinks a stop costs, next to what it does: some come in too readily, some stay out too long
var stops := 0
var clock := 0.0
var service := 0.0
var saved := 0.0         ## Seconds off the stop by hitting the green
var steps: Array[Dictionary] = []      ## What is done in the box, one after the other. what: up, wheel, repair, fuel or down; which: the wheel or the part; long: seconds. A wheel has the middle of its green too, and how it was hit
var steps_done := 0
var from_pose: Transform3D
var jobs: Array[String] = []
var fresh: Array[int] = [0, 1, 2, 3]      ## The wheels that get a new tyre in the box
var why := ""            ## Why they do: stop, worn, wet, dry, burst
var broken: Array[String] = []            ## What gets repaired, the worst first
var came_hot := false    ## With a hot tyre, when it came into the pits
var set_at := 0.0        ## Metres into the race where this set of tyres went on
var next_wets := false   ## The tyres it gets in the box, chosen on the way in
# Trouble
var stuck := 0.0
var slow_for := 0.0
var spun := false
var ghost := 0.0         ## Seconds in which nobody can hit it, after a rescue
# What kind of driver this is, for the bots. Craft.cast() sets these
var craft := {}          ## Its lines there
var rank := 0.5          ## 0 for the best bot of this race, 1 for the worst
var whole_for := 0.0     ## Seconds that it must have the whole physics, because something touched it
var seen := true         ## A player is near enough to see how it moves
var short := false       ## Far from everybody: KartSim.glide() moves it
var trim := 0.0         ## What a computer driver steers against a kart that pulls to one side
var talent := 0.0        ## Quicker or slower than the level says, today
var guard := 0.5         ## How much it covers the inside when someone is close behind
var calm := 0.5          ## How long it stands someone on its bumper before it makes a mistake
var fumbles_in := 30.0   ## Seconds until it gets a corner wrong
# How it goes about passing someone
var after: Racer         ## Who is in front
var itch := 0.0          ## Seconds it has sat behind them
var side := 0.0          ## Which way it goes past: 1 is left, 0 not yet
var side_for := 0.0
var rest := 0.0          ## Seconds it sits back after a try that came to nothing
var pressed := 0.0       ## Seconds someone has been right behind it
var cover := 0.0         ## The one move it may make to defend, in metres off the line
var cover_for := 0.0
var passes := 0          ## Karts I went past
var slip_time := 0.0

## Where it's drawn.
func pose() -> Transform3D: return Transform3D(Basis(Vector3.UP, askew) * sim.basis, sim.pos + aside)

## The step it is at in the box, and the seconds into it. After the last one: their number. `ahead`: so much after the last step of the race.
func step_now(ahead := 0.0) -> Vector2:
	var t := clock + ahead
	for i in steps.size():
		if t < steps[i].long: return Vector2(i, t)
		t -= steps[i].long
	return Vector2(steps.size(), t)

## The new wheels that went on at once, because you hit the green.
func hits() -> int: return steps.filter(func(q: Dictionary) -> bool: return q.get("hit", 0) == 1).size()
