extends SceneTree
## Walks a probe over every island and the sea and writes data/ways_<area>.res. See tools/bake_ways.sh.

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var baker: Node = load("res://tools/way_baker.gd").new()
	root.add_child(baker)
	await baker.bake(OS.get_cmdline_user_args())
	root.get_node("App").call("leave_world")
	await process_frame
	quit()
