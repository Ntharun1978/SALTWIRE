extends SceneTree
## Prints the way to every letter from the town square and from the island's own dock.
## godot --headless --path . --script res://tools/way_report.gd

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var n: Node = load("res://tools/way_reporter.gd").new()
	root.add_child(n)
	await n.report()
	root.get_node("App").call("leave_world")
	await process_frame
	quit()
