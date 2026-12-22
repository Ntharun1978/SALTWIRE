extends Node3D
## Set-ups for tests/shots.gd.

func _ready() -> void:
	App.root_scene = self


func title() -> void:
	TestKit.fresh(get_tree(), "shots")
	App.push_screen("title")


func setup() -> void:
	App.push_screen("setup")


func settings() -> void:
	App.push_screen("settings")


func voyage() -> void:
	App.push_screen("voyage")


func _world(area: String, id: String, yaw_deg: float, back: float = 0.0, up: float = 0.0) -> void:
	if App.world == null:
		TestKit.fresh(get_tree(), "shots")
		App.router.mode = "touch"
		SaveStore.new_game(1)
		QuestBook.complete("Q_00")
		SaveStore.state["scene_queue"].clear()
		App.enter_world()
	for i: int in 5:
		await get_tree().physics_frame
	App.world.player.place(Data.point(area, id) + Vector3.UP * 0.1, deg_to_rad(yaw_deg))
	for i: int in 30:
		await get_tree().physics_frame
	if back > 0.0:
		var p: Vector3 = App.world.player.global_position
		App.world.player.camera.shot = {"from": p - Geo.yaw_dir(deg_to_rad(yaw_deg)) * back + Vector3.UP * up, "look": p + Vector3.UP * 2.0}
	else:
		App.world.player.camera.shot = {}
	for i: int in 50:
		await get_tree().physics_frame


func quay() -> void:
	await _world("quay", "SPAWN", 0)


func quay_wide() -> void:
	await _world("quay", "MARKET", -60, 45, 28)


func rain_dock() -> void:
	await _world("rainroot", "POST_A0", 60)


func rain_wide() -> void:
	await _world("rainroot", "MA_ARENA", 50, 230, 95)


func arena() -> void:
	await _world("rainroot", "MA_PAD", 60)


func clerk() -> void:
	await _world("rainroot", "GA_PAD", 38)
	App.world.player.camera.shot = {"from": Data.point("rainroot", "GA_ARENA") + Vector3(9, 4.5, 12), "look": Data.point("rainroot", "GA_ARENA") + Vector3.UP * 4.0}
	var c: RootClerk = App.world.regions["A"].clerk
	c.set_physics_process(false)
	for i: int in 60:
		c.model.pose(0.0, 1, false, 1.0 / 60.0)
		await get_tree().physics_frame


func hem() -> void:
	await _world("rainroot", "MA_PAD", 60)
	var h: Hem = App.world.regions["A"].hem
	App.world.player.camera.shot = {"from": h.global_position + Vector3(6, 3.2, 7), "look": h.global_position + Vector3.UP * 2.6}
	for i: int in 30:
		await get_tree().physics_frame


func quay_four_slips() -> void:
	await _season(Data.point("quay", "MARKET") + Vector3(-9, 8, 16), Data.point("quay", "WALL_MAP") + Vector3(-9, 4, 0))


func north_wedge() -> void:
	await _season(Data.point("quay", "POST_H0") + Vector3(0, 22, 40), Vector3(0, 30, -760))


func _season(from: Vector3, look: Vector3) -> void:
	await _world("quay", "SPAWN", 0)
	for x: String in "ABCD":
		for id: String in ["Q_%s1", "B_M%s", "Q_%s2", "B_G%s", "Q_%s3"]:
			QuestBook.complete(id % x)
	SaveStore.state["scene_queue"].clear()
	SaveStore.state["scenes_heard"].append_array(["RADIO_2", "RADIO_3"])
	App.world.story.quay.season.refresh()
	App.world.player.camera.shot = {"from": from, "look": look}
	for i: int in 20:
		await get_tree().physics_frame


func talk_jaya() -> void:
	await _world("rainroot", "JAYA", 0)
	App.world.player.place(Data.point("rainroot", "JAYA") + Vector3(1.4, 0.1, -1.4), 0.8)
	Dialogue.request("SA1_START")
	for i: int in 70:
		await get_tree().physics_frame


func hem_intro() -> void:
	await _world("rainroot", "MA_PAD", 0)
	QuestBook.complete("Q_A1")
	App.world.player.place(Data.point("rainroot", "MA_PAD") + Vector3.UP * 0.1, 0)
	App.world.fights.begin_boss(App.world.regions["A"].hem)
	for i: int in 70:
		await get_tree().physics_frame
