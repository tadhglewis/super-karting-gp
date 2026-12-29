extends SceneTree
func _init() -> void:
	var k: Node = load("res://models/kart.glb").instantiate(); _d(k, "")
	quit()
func _d(n: Node, s: String) -> void:
	var t := s + n.name + " " + n.get_class()
	if n is Node3D: t += " " + str(n.position)
	if n is MeshInstance3D: for i in n.mesh.get_surface_count(): t += " %s:%d" % [n.mesh.surface_get_material(i).resource_name, n.mesh.surface_get_array_index_len(i) / 3]
	if n is MeshInstance3D: t += " aabb %s" % n.mesh.get_aabb()
	if n is Skeleton3D: for i in n.get_bone_count(): t += "\n   %s parent %d %s" % [n.get_bone_name(i), n.get_bone_parent(i), n.get_bone_global_rest(i)]
	print(t)
	for c in n.get_children(): _d(c, s + "  ")
