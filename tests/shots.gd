extends SceneTree
## Renders named views to build/shots. Needs a display, real or virtual:
## xvfb-run -a godot --path . --script res://tests/shots.gd -- title settings
## Each view is a method on tests/shot_views.gd or on any tests/shots_<area>.gd.
## "figure.<name>" is a method on tests/figure_views.gd, the character studio.

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	var sets: Array[Node] = []
	for file: String in DirAccess.get_files_at("res://tests"):
		if file == "shot_views.gd" or (file.begins_with("shots_") and file.ends_with(".gd")):
			sets.append(load("res://tests/" + file).new())
			root.add_child(sets.back())
	var studio: Node = load("res://tests/figure_views.gd").new()
	root.add_child(studio)
	for id: String in OS.get_cmdline_user_args():
		_quiet()
		if id.begins_with("figure."):
			await studio.call(id.trim_prefix("figure."))
		for views: Node in sets:
			if views.has_method(id):
				await views.call(id)
				break
		for i: int in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/shots/%s.png" % id)
		var calls: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var tris: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("shot %s: %d draw calls, %d primitives, shadows included" % [id, calls, tris])
	quit()


func _quiet() -> void:
	root.get_node("Dialogue").reset()
