extends SceneTree
## Triangles and meshes of every *_model.gd that can stand alone, for docs/ASSETS.md.
## godot --headless --path . --script res://tests/count_models.gd

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	for file: String in DirAccess.get_files_at("res://scripts/art"):
		if not file.ends_with("_model.gd"):
			continue
		var s: GDScript = load("res://scripts/art/" + file)
		var o: Variant = s.new() if s.can_instantiate() else null
		if not o is Node3D:
			print("%s: built by others" % file)
			continue
		root.add_child(o)
		await process_frame
		var n: Vector2i = Vector2i.ZERO
		for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
			if m.mesh != null:
				n += Vector2i(1, m.mesh.get_faces().size() / 3)
		# One draw call each, however many copies they show.
		for m: MultiMeshInstance3D in o.find_children("*", "MultiMeshInstance3D", true, false):
			n += Vector2i(1, m.multimesh.mesh.get_faces().size() / 3 * m.multimesh.instance_count)
		print("%s: %d meshes, %d triangles" % [file, n.x, n.y])
		o.free()
	quit()
