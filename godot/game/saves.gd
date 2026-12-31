class_name Saves
extends RefCounted
## Which part of what the game remembers goes in the player's save, and which stays on this device. The save is one piece, {kart, season, laps}: DevsListened keeps it, on the player's account too.
## Everything else in `opt` of main.gd is about this device or the next race, and is in a file here.

const DEVICE := "device.json"
## Of `opt`: me, my kart, and what I have done.
const MINE := ["name", "number", "livery", "style", "helmet", "plate", "pressure", "sprocket", "gears", "best", "races", "wins", "last", "slide"]
static var folder := "user://"      ## A test has one of its own

static func read(file: String) -> Dictionary:
	if not FileAccess.file_exists(folder + file): return {}
	var it: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + file)); return it if it is Dictionary else {}

static func mine(opt: Dictionary) -> Dictionary: return _part(opt, true)
static func here(opt: Dictionary) -> Dictionary: return _part(opt, false)
static func _part(opt: Dictionary, is_mine: bool) -> Dictionary:
	var out := {}; for k: String in opt: if (k in MINE) == is_mine: out[k] = opt[k]
	return out

## What this device remembers. Until it has a file of its own, that is in the one from before there were saves on accounts, which had everything.
static func device() -> Dictionary: var it := read(DEVICE); return here(it if it else read("kart.json"))

static func keep_device(text: String) -> void: var f := FileAccess.open(folder + DEVICE, FileAccess.WRITE); if f: f.store_string(text)

## The save as it was in three files of its own, or null. Nothing writes to those any more, so what is in them stays.
static func before() -> Variant:
	var kart := mine(read("kart.json")); var season := read("season.json"); var laps := read("ghosts.json")
	return {kart = kart, season = season, laps = laps} if kart or season or laps else null
