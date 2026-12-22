extends SceneTree
## Prints how long a voyage takes to start, and what each region costs.
func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var app: Node = root.get_node("App")
	var save: Node = root.get_node("SaveStore")
	load("res://tests/kit.gd").fresh(self, "measure")
	for ids: Array in [["H"], ["H", "A"], ["H", "E"], []]:
		load("res://scripts/world/region.gd").only = ids
		for turn: int in 2:
			save.new_game(1)
			var t: int = Time.get_ticks_msec()
			app.enter_world()
			var built: int = Time.get_ticks_msec() - t
			await process_frame
			await process_frame
			print("START %s take %d: %d ms, first frames %d ms" % [ids, turn, built, Time.get_ticks_msec() - t - built])
			app.leave_world()
			await process_frame
			await process_frame
	quit()
