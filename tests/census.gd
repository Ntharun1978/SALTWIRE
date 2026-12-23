extends Node
## Lists what is in view, by owner. Any shot can print it: CENSUS=1 tools/shots.sh deep_hollow

func report() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var planes: Array[Plane] = cam.get_frustum()
	var count: Dictionary = {}
	var faces: Dictionary = {}
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or not _seen(g, planes):
			continue
		var far: float = cam.global_position.distance_to(g.global_transform * g.get_aabb().get_center())
		if g.visibility_range_end > 0.0 and far > g.visibility_range_end:
			continue
		var id: String = _owner(g)
		var calls: int = 1
		var tris: int = 0
		if g is MeshInstance3D and g.mesh != null:
			calls = g.mesh.get_surface_count()
			for s: int in calls:
				tris += _tris(g.mesh, s)
		elif g is MultiMeshInstance3D and g.multimesh != null and g.multimesh.mesh != null:
			calls = g.multimesh.mesh.get_surface_count()
			var n: int = g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count
			for s: int in calls:
				tris += _tris(g.multimesh.mesh, s) * n
		count[id] = count.get(id, 0) + calls
		faces[id] = faces.get(id, 0) + tris
	var ids: Array = count.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return count[a] > count[b])
	for id: String in ids.slice(0, 22):
		print("  %4d calls %5.1fk triangles before detail levels  %s" % [count[id], faces[id] / 1000.0, id])


func _tris(m: Mesh, s: int) -> int:
	if m is ArrayMesh:
		var n: int = m.surface_get_array_index_len(s)
		return (n if n > 0 else m.surface_get_array_len(s)) / 3
	return 100


func _owner(n: Node) -> String:
	var parts: PackedStringArray = PackedStringArray()
	while n != null and parts.size() < 3:
		if n.get_script() != null:
			parts.append(String(n.get_script().resource_path).get_file().get_basename())
		n = n.get_parent()
	return " < ".join(parts)


func _seen(g: GeometryInstance3D, planes: Array[Plane]) -> bool:
	var box: AABB = g.global_transform * g.get_aabb()
	for p: Plane in planes:
		if p.distance_to(box.get_support(-p.normal)) > 0.0:
			return false
	return true
