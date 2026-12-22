extends Node3D
## The sorting hall, the last fight, the decision and the endings.

var hall: SortingHall


func _ready() -> void:
	App.root_scene = self


func _open(phase: int = 1, begin: bool = true, pose_s: float = 0.0) -> void:
	if App.world == null:
		TestKit.fresh(get_tree(), "shots_registrar")
		App.router.mode = "touch"
		Region.only.assign(["H"])
		SaveStore.new_game(1)
		HallKit.grant()
		App.enter_world()
		hall = HallKit.hall(App.world)
	if begin:
		SaveStore.state["scenes_heard"].append("BF_START")
		QuestBook.set_puzzle("bf_phase", phase)
		hall.enter()
	else:
		HallKit.stand(hall, 0, -12.6, hall.registrar.global_position)
	await _wait(pose_s)


func _wait(seconds: float) -> void:
	# Nothing is drawn while time passes. Only the last moment counts.
	RenderingServer.render_loop_enabled = false
	for i: int in int(seconds * 60.0):
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true


func _until(test: Callable, limit: float = 20.0) -> void:
	RenderingServer.render_loop_enabled = false
	for i: int in int(limit * 60.0):
		if test.call():
			break
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true


func bf_hall() -> void:
	await _open(1, false, 1.5)


func bf_raise() -> void:
	await _open(1)
	HallKit.stand(hall, 1.5, -10.0, hall.registrar.global_position)
	await _until(func() -> bool: return hall.registrar.phases[0].beat == "press")
	await _wait(0.7)


func bf_press() -> void:
	await bf_raise()
	var tray: Vector3 = SortingHall.local("TRAY_BOWL")
	HallKit.stand(hall, tray.x, -tray.z, hall.registrar.global_position)
	await _wait(1.25)
