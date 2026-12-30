class_name Probe
extends Node
## What each thing in the picture costs this device: ?kw-debug=probe,full,level2 in the address, or node tools/gpu.mjs --debug=probe,full. It stops a race, leaves one thing out at a time, and draws the same moment over and over.
## The whole picture is timed right before each of them, so what else the device is doing weighs on both alike.

const ROUNDS := 7
const CASES := [["mooresville", 7, Weather.DRY, 0], ["mooresville", 19, Weather.WET, 4], ["new_orleans", 19, Weather.WET, 4], ["melbourne", 19, Weather.DRY, 0]]
var main: Node

func _init(m: Node) -> void: main = m

func run() -> void:
	var out := []
	for c: Array in CASES:
		main.opt.merge({track = c[0], cars = c[1], sky = c[2], hour = c[3], laps = 5, kind = 0, level = 1, camera = 0, quali = 0}, true); await main._solo()
		if main.state != "race": break
		main.race._make_ai(main.race.me); while main.race.phase != Race.GREEN or main.race.time < 9.0: await get_tree().process_frame
		main.set_process(false); main.set_physics_process(false); main.picture.ease = 1.0; main.picture.resize(); main.world.air.update(0.0, main.cam); out.append(await _case(c)); main.set_process(true); main.set_physics_process(true)
		main.race.clear(); main.home()
		if OS.has_feature("web"): JavaScriptBridge.eval("window.kwProbeSoFar=" + JSON.stringify(out))
	print(JSON.stringify(out)); if OS.has_feature("web"): JavaScriptBridge.eval("window.kwProbe=" + JSON.stringify(out))

func _case(c: Array) -> Dictionary:
	var parts := _parts(); var whole := PackedFloat32Array(); var less := {}; for k: String in parts: less[k] = PackedFloat32Array()
	for r in ROUNDS + 1:      # The first round only gets everything ready
		var order := parts.keys(); if r: order.shuffle()
		for k: String in order:
			var with := await _time(); parts[k][0].call(); var without := await _time(); parts[k][1].call()
			if r: whole.append(with); less[k].append(without - with)
	var it := {race = "%s, %d karts, %s" % [c[0], c[1] + 1, "rain at night" if c[3] == 4 else "afternoon"], look = main.picture.label(), ms = {everything = _mid(whole)}, unsure = {}}
	for k: String in less: it.ms[k] = snappedf(it.ms.everything + _mid(less[k]), 0.01); it.unsure[k] = snappedf((less[k][less[k].size() * 3 / 4] - less[k][less[k].size() / 4]) * 0.5, 0.1)
	return it

func _time() -> float:
	for i in 3: await get_tree().process_frame
	var t := PackedFloat32Array(); var last := Time.get_ticks_usec()
	for i in 8: await get_tree().process_frame; var now := Time.get_ticks_usec(); t.append((now - last) / 1000.0); last = now
	return _mid(t)
func _mid(t: PackedFloat32Array) -> float: t.sort(); return snappedf(t[t.size() / 2], 0.01)

const GROUPS := {ground = ["ground", "far"], road = ["track", "kerb"], trees = ["tree", "trees close by", "palm", "south", "plant", "hedge"], people = ["crowd", "folk"], grass = ["tuft"], "barriers and things" = ["tyres", "block", "props", "cars", "cone", "sail", "banner", "bits", "cloth", "fence"]}

func _seen(list: Array, on: bool) -> void: for n: Node3D in list: n.visible = on

## name: [leaves it out, brings it back]
func _parts() -> Dictionary:
	var w: World = main.world; var p: Picture = main.picture; var v := p.view; var by := {}
	for n: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
		if not n.visible: continue
		var m := n.material_override; if m == null and n is MeshInstance3D and n.mesh and n.mesh.get_surface_count(): m = n.mesh.surface_get_material(0)
		var which: Variant = w.mats.find_key(m); if which == null: which = "trees close by" if m is ShaderMaterial and m in w._trees else "other"
		var group := "buildings and the rest"; for g: String in GROUPS: if which in GROUPS[g]: group = g
		which = group
		if not by.has(which): by[which] = []
		by[which].append(n)
	by.karts = main.race.racers.map(func(r: Racer) -> Node3D: return r.view)
	var out := {}; var all := []; for k: String in by: all += by[k]; out[k] = [_seen.bind(by[k], false), _seen.bind(by[k], true)]
	out["all of these"] = [_seen.bind(all, false), _seen.bind(all, true)]
	out.shadows = [w.sun.set_shadow.bind(false), w.sun.set_shadow.bind(true)]
	out["smooth edges"] = [v.set_msaa_3d.bind(Viewport.MSAA_DISABLED), v.set_msaa_3d.bind(v.msaa_3d)]
	if v.msaa_3d > Viewport.MSAA_2X: out["half the smooth edges"] = [v.set_msaa_3d.bind(Viewport.MSAA_2X), v.set_msaa_3d.bind(v.msaa_3d)]
	out["half the pixels"] = [p._size.bind(Vector2i(Vector2(v.size) * 0.7071)), p._size.bind(v.size)]
	out["finer shapes"] = [v.set_mesh_lod_threshold.bind(v.mesh_lod_threshold * 2.5), v.set_mesh_lod_threshold.bind(v.mesh_lod_threshold)]
	out.sky = [w.env.set_background.bind(Environment.BG_COLOR), w.env.set_background.bind(Environment.BG_SKY)]
	out["the whole race"] = [v.set_update_mode.bind(SubViewport.UPDATE_DISABLED), v.set_update_mode.bind(SubViewport.UPDATE_ALWAYS)]
	out["words and buttons"] = [main.hud.set_visible.bind(false), main.hud.set_visible.bind(true)]
	return out
