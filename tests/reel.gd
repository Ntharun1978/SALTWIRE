extends SceneTree
## Plays one short scene through the real buttons for a gameplay film. See tools/make_film.sh
## godot --path . --write-movie out.avi --fixed-fps 30 --script res://tests/reel.gd -- hem
## Prints "CUT first last" with the numbers of the frames worth keeping.

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var clips: Node = load("res://tests/reel_clips.gd").new()
	root.add_child(clips)
	await clips.call(OS.get_cmdline_user_args()[0])
	quit()
