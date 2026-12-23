extends Node3D
## The hall in its real place above Bellwake, and the Quay after each ending.

var _world_open: bool = false


func _ready() -> void:
	App.root_scene = self


func _open(done: Array, puzzle: Dictionary = {}) -> void:
	if not _world_open:
		_world_open = true
		TestKit.fresh(get_tree(), "shots_afterwards")
		App.router.mode = "touch"
		Region.only.assign(["H", "E"])
		SaveStore.new_game(1)
		HallKit.grant()
		QuestBook.set_puzzle("bell_reply", true)
		for k: String in puzzle:
			QuestBook.set_puzzle(k, puzzle[k])
		SaveStore.state["scenes_heard"].append_array(["BF_START", "Q50_DESK", "Q50_AGAIN", "AFTER_A", "AFTER_B", "AFTER_C"])
		App.enter_world()
		_town().reveal.settle()
	if App.world.boss != null:
		App.world.fights.leave()
	for id: String in done:
		if not QuestBook.is_done(id):
			QuestBook.complete(id)
	SaveStore.state["scene_queue"].clear()


func _town() -> RegionBellwake:
	return App.world.regions["E"]


func _wait(seconds: float) -> void:
	## Nothing is drawn while time passes, software rendering is slow.
	var cam: Camera3D = App.world.player.camera.cam
	RenderingServer.render_loop_enabled = false
	get_viewport().scaling_3d_scale = 0.1
	cam.cull_mask = 0
	for i: int in int(seconds * 60.0):
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true
	get_viewport().scaling_3d_scale = 1.0
	cam.cull_mask = 0xFFFFF


func _stand(at: Vector3, look: Vector3, seconds: float = 1.5) -> void:
	App.world.player.place(at + Vector3.UP * 0.1, Geo.yaw_to(at, look))
	await _wait(seconds)


func real_door() -> void:
	await _open([])
	await _stand(_town().pt("BF_PAD") + Vector3(0, 0, 3.0), _town().pt("BF_ARENA"))


func real_hall() -> void:
	await _open([])
	var hall: SortingHall = _town().hall
	hall.enter()
	await _wait(6.0)


func real_after() -> void:
	await _open(["B_BF"])
	var hall: SortingHall = _town().hall
	for n: RegistrarPhase in hall.registrar.phases:
		n.show_props(false)
	await _stand(hall.to_global(Vector3(1.0, 0, 6.0)), hall.to_global(Vector3(-2, 0, 20)))


func _ending(id: String) -> void:
	await _open(["B_BF"] + HallKit.SIDES)
	SaveStore.state["choices"]["ENDING"] = id
	SaveStore.state["choices"]["ENDING_STEP"] = "done"
	App.world.story.after.refresh()


func after_a() -> void:
	await _ending("A")
	await _stand(Data.point("quay", "DOCK") + Vector3(3, 0, 1.0), Vector3(-70, 0, -4))


func after_b() -> void:
	await _ending("B")
	await _stand(Data.point("quay", "SELA_DESK") + Vector3(1.5, 0, 5.0), Data.point("quay", "SELA_DESK"))


func after_c() -> void:
	await _ending("C")
	await _stand(App.world.regions["H"].on_ground(-29.0, 6.0), App.world.regions["H"].on_ground(-36.0, 10.0))
