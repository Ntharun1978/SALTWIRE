extends Node3D
## Views of The Fold for tests/shots.gd.

var _done: Array = []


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
	if App.world != null and done != _done:
		App.leave_world()
		SaveStore.close()
	if App.world == null:
		_enter(done)
		_done = done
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
	await _look("DOCK", -45, [-590, 470, 12], [0, 0, 40])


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


func fold_cliffs() -> void:
	await _look("FORK", 170, [-150, 60, 9], [-110, 0, 20])


func fold_venn() -> void:
	await _look("VENN", 60, [-183, 125, 5.2], [-176, 112, 3.2])


func fold_masts() -> void:
	await _look("NIM", 20)


func _fight(b: Boss, pad: String, id: String, move: String, from: Array, look: Array) -> void:
	## The boss in the middle of one of its warnings.
	App.world.player.place(Data.point("fold", pad), 0.0)
	App.world.player.set_physics_process(false)
	App.world.player.camera.shot = {"from": _at(from), "look": _at(look)}
	App.world.fights.begin_boss(b)
	for i: int in 60 * 60:
		await get_tree().physics_frame
		if b.state == Boss.State.TELL and b.get("_move") == move and b.time > b.tell_for(move) * 0.6:
			break
	print("  %s: %s" % [id, b.get("_move")])


func fold_ram() -> void:
	await _look("MC_PAD", -70, [], [], ["Q_00", "Q_C1"], 0)
	await _fight(App.world.regions["C"].stage.ram, "MC_ARENA", "MC", "charge", [-43, 5, 18.6], [-28, 3, 17.4])


func fold_ray() -> void:
	await _look("GC_PAD", -130, [], [], ["Q_00", "Q_C1", "B_MC", "Q_C2"], 0)
	await _fight(App.world.regions["C"].bowl.ray, "GC_ARENA", "GC", "dive", [92, -72, 32], [122, -104, 42])


func fold_after() -> void:
	await _look("BALCONY", -40, [], [], ["Q_00", "Q_C1", "B_MC", "Q_C2", "B_GC", "Q_C3"])


func fold_after_near() -> void:
	await _look("DOCK", -45, [-330, 240, 30], [0, -10, 26], ["Q_00", "Q_C1", "B_MC", "Q_C2", "B_GC", "Q_C3"])


func fold_wave() -> void:
	await _look("GC_PAD", -130, [], [], ["Q_00", "Q_C1", "B_MC", "Q_C2"], 0)
	await _fight(App.world.regions["C"].bowl.ray, "GC_ARENA", "GC", "wave", [92, -72, 32], [122, -104, 40])


func fold_vanes() -> void:
	## The restored cliff: the Ray's kites stand on their poles as weather vanes.
	await _look("POST_C0", -100, [-170, 118, 6], [-120, 96, 12], ["Q_00", "Q_C1", "B_MC", "Q_C2", "B_GC", "Q_C3"])
