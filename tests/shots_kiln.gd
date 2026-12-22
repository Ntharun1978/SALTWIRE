extends Node3D
## Views of Kiln Sound for tests/shots.gd.

const DONE: Array[String] = ["Q_00"]


func _begin(done: Array = []) -> void:
	if App.world == null:
		TestKit.fresh(get_tree(), "shots")
		App.router.mode = "touch"
		SaveStore.new_game(1)
		for id: String in DONE + done:
			QuestBook.complete(id)
		SaveStore.state["scene_queue"].clear()
		SaveStore.state["scenes_heard"].append_array(["Q00_SCALE", "B1_ARRIVE", "RADIO_1"])
		App.enter_world()
	for i: int in 5:
		await get_tree().physics_frame


func _e(e: float, n: float, u: float) -> Vector3:
	return Data.origin("kiln") + Geo.to_world(e, n, u)


func _look(stand: Vector3, from: Vector3, at: Vector3, done: Array = []) -> void:
	await _begin(done)
	App.world.player.place(stand, Geo.yaw_to(from, at))
	App.world.player.camera.shot = {"from": from, "look": at}
	for i: int in 80:
		await get_tree().physics_frame


func _behind(id: String, to: Vector3, done: Array = []) -> void:
	## The ordinary play camera.
	await _begin(done)
	var at: Vector3 = Data.point("kiln", id) + Vector3.UP * 0.1
	App.world.player.place(at, Geo.yaw_to(at, to))
	App.world.player.camera.shot = {}
	for i: int in 80:
		await get_tree().physics_frame


func kiln_far() -> void:
	## From the open water off the Quay, 750 m away.
	await _look(Data.point("quay", "SPAWN") + Vector3.UP * 0.1, Geo.to_world(150, 184, 9), _e(0, 0, 60))


func kiln_top() -> void:
	await _look(_e(-130, -158, 2.1), _e(-10, -20, 420), _e(0, 0, 0))


func kiln_wide() -> void:
	await _look(_e(-130, -158, 2.1), _e(-250, -250, 75), _e(0, 10, 20))


func kiln_dock() -> void:
	await _behind("POST_B0", _e(70, 100, 60))


func kiln_flats() -> void:
	await _look(_e(-96, -128, 1.0), _e(-101, -133, 2.7), _e(6, 40, 30))
