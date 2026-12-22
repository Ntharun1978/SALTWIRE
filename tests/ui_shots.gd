extends SceneTree
## Renders interface views. Works like tests/shots.gd, with a size and settings first:
## xvfb-run -a godot --path . --script res://tests/ui_shots.gd -- 16x9 [text=1.5] [contrast] [left] [keys] [fast] view...
## Sizes: 16x9, 20x9, 4x3, or any width x height in dp such as 568x320.

const SIZES: Dictionary = {"16x9": Vector2(711, 400), "20x9": Vector2(889, 400), "4x3": Vector2(1024, 768)}


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var dp: Vector2 = SIZES["16x9"]
	var tag: String = words[0]
	var pair: PackedStringArray = words[0].split("x")
	dp = SIZES.get(words[0], Vector2(float(pair[0]), float(pair[1])))
	var factor: float = 1280.0 / dp.x
	root.size = Vector2i(roundi(dp.x * factor), roundi(dp.y * factor))
	var app: Node = root.get_node("App")
	var prefs: Node = root.get_node("Settings")
	var views: Node = load("res://tests/ui_views.gd").new()
	root.add_child(views)
	for i: int in range(1, words.size()):
		var w: String = words[i]
		if w.begins_with("text="):
			prefs.set_value("text_size", float(w.trim_prefix("text=")))
			tag += "_t" + w.trim_prefix("text=")
		elif w == "contrast":
			prefs.set_value("high_contrast", true)
			tag += "_hc"
		elif w == "left":
			prefs.set_value("left_handed", true)
			tag += "_left"
		elif w == "keys":
			app.router.mode = "keyboard"
			views.mode = "keyboard"
			tag += "_keys"
		elif w == "fast":
			root.scaling_3d_scale = 0.35
		else:
			root.content_scale_factor = factor
			await views.call(w)
			root.content_scale_factor = factor
			for k: int in 20:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/shots/%s_%s.png" % [w, tag])
			print("shot ", w)
	quit()
