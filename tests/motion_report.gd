extends SceneTree
## Prints how well animals keep their feet and how smoothly they change what they do.
## godot --headless --path . --fixed-fps 60 --script res://tests/motion_report.gd -- nipper hem 40

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var length: float = 40.0
	var names: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.is_valid_float():
			length = a.to_float()
		else:
			names.append(a)
	for id: String in names:
		seed(7)
		var stage: Node = load("res://tests/motion_stage.gd").new()
		root.add_child(stage)
		await stage.enter(id)
		var probe: Node = load("res://tests/motion_probe.gd").new(stage)
		stage.add_child(probe)
		for i: int in int(length * 60.0):
			await stage.step()
		print("%s: %s\n    %s" % [id, probe.report(), probe.seen])
		stage.leave()
		stage.queue_free()
		await process_frame
	quit()
