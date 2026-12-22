extends Node3D
## Views of The Fold for tests/shots.gd.

func _ready() -> void:
	App.root_scene = self


func _enter(done: Array) -> void:
	TestKit.fresh(get_tree(), "shots_fold")
	App.router.mode = "touch"
	SaveStore.new_game(1)
	for id: String in done:
		QuestBook.complete(id)
	SaveStore.state["scene_queue"].clear()
	SaveStore.state["scenes_heard"].append_array(["C1_ARRIVE", "MC_START", "GC_START", "RADIO_1", "RADIO_2"])
	Region.only = ["H", "C"]
	App.enter_world()


func _look(id: String, yaw_deg: float, from: Array = [], look: Array = [], done: Array = ["Q_00"], wait: int = 50) -> void:
	## `from` and `look` are east, north and up on the island.
	if App.world == null:
		_enter(done)
	for i: int in 5:
		await get_tree().physics_frame
	App.world.player.place(Data.point("fold", id) + Vector3.UP * 0.1, deg_to_rad(yaw_deg))
	App.world.player.camera.shot = {} if from.is_empty() else {"from": _at(from), "look": _at(look)}
	for i: int in 30 + wait:
		await get_tree().physics_frame
	print("  %d draw calls, %d triangles" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


func _at(p: Array) -> Vector3:
	return Data.origin("fold") + Geo.to_world(p[0], p[1], p[2])


func fold_sea() -> void:
	await _look("DOCK", -45, [-720, 380, 9], [0, 0, 40])


func fold_near() -> void:
	await _look("DOCK", -45, [-330, 240, 30], [0, -10, 26])


func fold_top() -> void:
	await _look("DOCK", -45, [-150, -330, 230], [20, -10, 0])


func fold_dock() -> void:
	await _look("POST_C0", -60)


func fold_bridge() -> void:
	await _look("BRIDGE_N", -165)


func fold_under() -> void:
	await _look("BRIDGE_N", -165, [-140, 60, 8], [-90, 60, 15])


func fold_band() -> void:
	await _look("MC_PAD", -70, [-66, 24, 27], [-32, 0, 17])


func fold_organs() -> void:
	await _look("SCARF_BARS", 180, [10, -14, 32], [22, -40, 27])


func fold_bowl() -> void:
	await _look("GC_PAD", -130, [70, -50, 52], [112, -94, 31])


func fold_horn() -> void:
	await _look("POST_C1", -60)
