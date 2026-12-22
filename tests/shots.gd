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
	var census: Node = load("res://tests/census.gd").new()
	root.add_child(census)
	for id: String in OS.get_cmdline_user_args():
		_quiet()
		load("res://scripts/world/region.gd").only = []
		if id.begins_with("figure."):
			await studio.call(id.trim_prefix("figure."))
		if id.begins_with("spot"):
			await load("res://tests/spot_view.gd").show_spot(sets, int(id.trim_prefix("spot")))
		for views: Node in sets:
			if views.has_method(id):
				await views.call(id)
				break
		for i: int in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/shots/%s.png" % id)
		print("shot %s: %s" % [id, _cost()])
		if OS.has_environment("CENSUS"):
			census.report()
	quit()


func _quiet() -> void:
	root.get_node("Dialogue").reset()


func _cost() -> String:
	## Draw calls and thousands of triangles for the view, its shadows and the interface.
	var parts: PackedStringArray = PackedStringArray()
	var all: Vector2i = Vector2i.ZERO
	for kind: Array in [["scene", Viewport.RENDER_INFO_TYPE_VISIBLE], ["shadows", Viewport.RENDER_INFO_TYPE_SHADOW], ["interface", Viewport.RENDER_INFO_TYPE_CANVAS]]:
		var calls: int = root.get_render_info(kind[1], Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var tris: int = root.get_render_info(kind[1], Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		all += Vector2i(calls, tris)
		parts.append("%s %d calls %dk" % [kind[0], calls, tris / 1000])
	return "%d draw calls, %d triangles (%s)" % [all.x, all.y, ", ".join(parts)]
