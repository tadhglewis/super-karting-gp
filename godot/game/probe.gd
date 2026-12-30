class_name Probe
extends Node
## What each thing in the picture costs this device: ?kw-debug=probe,full,level2 in the address, or node tools/gpu.mjs --debug=probe,full. It stops a race, leaves one thing out at a time, and draws the same moment over and over.
## Everything takes turns in a few rounds, so what else the device is doing weighs on all of them alike.

const ROUNDS := 4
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
	var parts := _parts(); var times := {}; for k: String in parts: times[k] = PackedFloat32Array()
	for r in ROUNDS + 1:      # The first round only gets everything ready
		var order := parts.keys(); if r: order.shuffle()
		for k: String in order:
			parts[k][0].call(); for i in 3: await get_tree().process_frame
			var from := Time.get_ticks_usec(); var n := 0
			while n < 8 and Time.get_ticks_usec() - from < 600000: await get_tree().process_frame; n += 1
			if r: times[k].append((Time.get_ticks_usec() - from) / 1000.0 / n)
			parts[k][1].call()
	var it := {race = "%s, %d karts, %s" % [c[0], c[1] + 1, "rain at night" if c[3] == 4 else "afternoon"], look = main.picture.label(), ms = {}}
	for k: String in times: times[k].sort(); it.ms[k] = snappedf(times[k][times[k].size() / 2], 0.01)
	return it

func _nothing() -> void: pass
func _seen(list: Array, on: bool) -> void: for n: Node3D in list: n.visible = on

## name: [leaves it out, brings it back]
func _parts() -> Dictionary:
	var w: World = main.world; var p: Picture = main.picture; var v := p.view; var by := {}
	for n: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
		if not n.visible: continue
		var m := n.material_override; if m == null and n is MeshInstance3D and n.mesh and n.mesh.get_surface_count(): m = n.mesh.surface_get_material(0)
		var which: Variant = w.mats.find_key(m); if which == null: which = "trees close by" if m is ShaderMaterial and m in w._trees else "other"
		if not by.has(which): by[which] = []
		by[which].append(n)
	by.karts = main.race.racers.map(func(r: Racer) -> Node3D: return r.view)
	var out := {everything = [_nothing, _nothing]}; var all := []; for k: String in by: all += by[k]; out[k] = [_seen.bind(by[k], false), _seen.bind(by[k], true)]
	out["all shapes"] = [_seen.bind(all, false), _seen.bind(all, true)]
	out.shadows = [w.sun.set_shadow.bind(false), w.sun.set_shadow.bind(true)]
	out["smooth edges"] = [v.set_msaa_3d.bind(Viewport.MSAA_DISABLED), v.set_msaa_3d.bind(v.msaa_3d)]
	if v.msaa_3d > Viewport.MSAA_2X: out["half the smooth edges"] = [v.set_msaa_3d.bind(Viewport.MSAA_2X), v.set_msaa_3d.bind(v.msaa_3d)]
	out["half the pixels"] = [p._size.bind(Vector2i(Vector2(v.size) * 0.7071)), p._size.bind(v.size)]
	out["finer shapes"] = [v.set_mesh_lod_threshold.bind(v.mesh_lod_threshold * 2.5), v.set_mesh_lod_threshold.bind(v.mesh_lod_threshold)]
	out.sky = [w.env.set_background.bind(Environment.BG_COLOR), w.env.set_background.bind(Environment.BG_SKY)]
	out["the whole race"] = [v.set_update_mode.bind(SubViewport.UPDATE_DISABLED), v.set_update_mode.bind(SubViewport.UPDATE_ALWAYS)]
	out["words and buttons"] = [main.hud.set_visible.bind(false), main.hud.set_visible.bind(true)]
	return out
