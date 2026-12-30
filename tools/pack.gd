extends SceneTree
## godot --headless -s ../tools/pack.gd -- <id> <out.pck>, from the folder of an imported game: puts one track in a file of its own, for game/packs.gd. tools/small.gd has to run first.
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var id := a[0]; var p := PCKPacker.new(); var bad := p.pck_start(a[1])
	for at: String in ["res://tracks/%s/data" % id, "res://packed/tracks/%s/world" % id, "res://packed/tracks/%s/art" % id]:
		var files := DirAccess.get_files_at(at); if files.is_empty(): bad += 1; push_error("nothing in " + at)
		for f in files: if not f.ends_with(".import"): bad += p.add_file(at.path_join(f), ProjectSettings.globalize_path(at.path_join(f)))
	bad += p.flush(); print("pack ", id, "" if bad == 0 else " FAIL"); quit(1 if bad else 0)
