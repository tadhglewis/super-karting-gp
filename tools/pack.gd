extends SceneTree
## godot --headless -s ../tools/pack.gd -- <id> <out.pck>, from the folder of an imported game: puts one track in a file of its own, for game/packs.gd.
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var id := a[0]; var p := PCKPacker.new(); var bad := p.pck_start(a[1])
	for d: String in ["data", "world", "art"]:
		var at := "res://tracks/%s/%s" % [id, d]
		for f in DirAccess.get_files_at(at):
			var from := at.path_join(f)
			if f.ends_with(".import"):      # A picture: what Godot made of it, and the note that says where that is
				var c := ConfigFile.new(); c.load(from); var made: String = c.get_value("remap", "path"); bad += p.add_file(made, ProjectSettings.globalize_path(made)); bad += p.add_file(from, ProjectSettings.globalize_path(from))
			elif d != "art": bad += p.add_file(from, ProjectSettings.globalize_path(from))
	bad += p.flush(); print("pack ", id, "" if bad == 0 else " FAIL"); quit(1 if bad else 0)
