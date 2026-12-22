extends SceneTree
## Renders named views to build/shots. Needs a display, real or virtual:
## xvfb-run -a godot --path . --script res://tests/shots.gd -- title settings
## Each view is a method on tests/shot_views.gd.

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	var views: Node = load("res://tests/shot_views.gd").new()
	root.add_child(views)
	for id: String in OS.get_cmdline_user_args():
		await views.call(id)
		for i: int in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/shots/%s.png" % id)
		print("shot ", id)
	quit()
