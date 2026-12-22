extends SceneTree
## Thirty minutes of play in a loop: travel, walking, a camp, a boss retry, sailing, a relaunch. Logs what grows.
## godot --headless --path . --fixed-fps 60 --script res://tests/loop_30min.gd -- 30

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var minutes: float = float(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 30.0
	var loop: Node = load("res://tests/loop_body.gd").new()
	root.add_child(loop)
	var ok: bool = await loop.play(minutes)
	quit(0 if ok else 1)
