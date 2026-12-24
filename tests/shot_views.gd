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


func talk_scene() -> void:
	## WHERE="quay,SELA_X" SCENE=Q00_NOTES LINE=2 WAIT=40: a line of any conversation, a moment after it began.
	var where: PackedStringArray = OS.get_environment("WHERE").split(",")
	await _world(where[0], where[1], 0)
	var who: String = OS.get_environment("WHO")
	for q: String in Data.scene(OS.get_environment("SCENE"))["needs"]:
		QuestBook.complete(q)
	for n: Npc in get_tree().get_nodes_in_group("people"):
		if n.who == who:
			App.world.player.place(n.global_position + Vector3(1.4, 0.1, -1.4).rotated(Vector3.UP, OS.get_environment("SIDE").to_float()), 0.8)
	Dialogue.request(OS.get_environment("SCENE"))
	for i: int in 20:
		await get_tree().physics_frame
	for i: int in OS.get_environment("LINE").to_int():
		Dialogue.advance()
	for i: int in OS.get_environment("WAIT").to_int():
		await get_tree().physics_frame


func hem_intro() -> void:
	await _world("rainroot", "MA_PAD", 0)
	QuestBook.complete("Q_A1")
	App.world.player.place(Data.point("rainroot", "MA_PAD") + Vector3.UP * 0.1, 0)
	App.world.fights.begin_boss(App.world.regions["A"].hem)
	for i: int in 70:
		await get_tree().physics_frame


func fly(from_enu: Array, look_enu: Array) -> void:
	## Free camera between two points in world metres (east, north, up), HUD hidden.
	if App.world == null:
		await _world("quay", "SPAWN", 0)
	if App.hud != null:
		App.hud.visible = false
	var from: Vector3 = Geo.to_world(from_enu[0], from_enu[1], from_enu[2])
	# The island under the camera wakes for Iri, not for the camera.
	App.world.player.place(Vector3(from.x, App.world.ground_height(from) + 0.1, from.z), 0.0)
	App.world.player.camera.shot = {"from": from, "look": Geo.to_world(look_enu[0], look_enu[1], look_enu[2])}
	for i: int in 55:
		await get_tree().physics_frame


func canal() -> void:
	await fly([-20, -40, 7], [-20, 20, 2])


func market() -> void:
	await fly([-47, -9, 5], [-34, 14, 2.5])


func town() -> void:
	await fly([-6, -30, 9], [30, 40, 9])


func harbour() -> void:
	await fly([-110, 40, 5], [-10, 14, 9])


func rain_sea() -> void:
	await fly([-300, 200, 6], [-690, 480, 28])


func canopy() -> void:
	await fly([-470, 326, 13], [-560, 370, 7])


func orchard() -> void:
	await fly([-606, 428, 20], [-660, 462, 17])


func cistern() -> void:
	await fly([-668, 482, 40], [-740, 540, 34])


func hem_arena() -> void:
	await fly([-556, 384, 15], [-590, 396, 9])


func forest_floor() -> void:
	await fly([-440, 290, 5], [-500, 330, 5])


func landmarks() -> void:
	await fly([120, 90, 24], [490, 600, 80])


func fold() -> void:
	await fly([240, -60, 14], [710, -350, 66])


func lantern() -> void:
	await fly([-160, -170, 14], [-520, -590, 50])


func skiff() -> void:
	await _world("quay", "DOCK", 90)
	if App.hud != null:
		App.hud.visible = false
	var s: Node3D = App.world.skiff
	s.global_position = Geo.to_world(-90, 20)
	s.rotation.y = 0.9
	s.set_physics_process(false)
	App.world.player.camera.shot = {"from": Geo.to_world(-96.5, 15, 2.2), "look": s.global_position + Vector3.UP * 1.3}
	for i: int in 70:
		s._model.set_sail(1.0, 13.0)
		await get_tree().physics_frame


func post() -> void:
	await fly([2.6, -3.2, 4.8], [-0.2, 1, 4.2])


func walkway() -> void:
	await fly([-478, 328.8, 14.6], [-505, 343.5, 10.5])


func aqueduct() -> void:
	await fly([-585, 432, 10.0], [-610, 426, 11.0])


func unshaded() -> void:
	## Prints the cost of the last view without its shadow pass.
	App.world.sky.sun.shadow_enabled = false


func plants() -> void:
	await fly([-611, 440, 15.6], [-618, 446, 14.4])


func budget() -> void:
	## Prints what each part of the world adds to the last view.
	var parts: Dictionary = {}
	for n: Node in App.world.find_children("*", "GeometryInstance3D", true, false):
		var key: String = ""
		var p: Node = n
		while p != App.world and p != null:
			key = p.get_script().get_global_name() if p.get_script() != null else key
			if p.get_parent() is Region or p.get_parent() == App.world:
				break
			p = p.get_parent()
		if not parts.has(key):
			parts[key] = []
		parts[key].append(n)
	for key: String in parts:
		var before: Array = await _cost()
		var was: Array[bool] = []
		for g: GeometryInstance3D in parts[key]:
			was.append(g.visible)
			g.visible = false
		var after: Array = await _cost()
		for i: int in was.size():
			parts[key][i].visible = was[i]
		print("  %-20s %4d nodes %4d calls %7d prims" % [key, was.size(), before[0] - after[0], before[1] - after[1]])


func _cost() -> Array:
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]


func healed() -> void:
	## Rainroot after its guardian, seen from the pool, with Jaya's and the gardener's gifts.
	await _world("rainroot", "MA_PAD", 60)
	for id: String in ["Q_A1", "B_MA", "Q_A2", "B_GA", "S_A1", "S_A2"]:
		QuestBook.complete(id)
	SaveStore.state["scene_queue"].clear()
	Dialogue.reset()
	App.world.player.camera.shot = {}
	for i: int in 150:
		await get_tree().physics_frame


func boards() -> void:
	await healed()
	await skiff()


func loading() -> void:
	App.push_screen("title")
	await App._cover.run(true, "unfolding")
	App._cover.show_progress(0.62)
	await get_tree().process_frame


func rain_sign() -> void:
	## The board on the dock that cannot make up its mind.
	await _world("rainroot", "DOCK", 60)
	App.hud.visible = false
	var b: DockSign = App.world.story.rain.sign_board
	App.world.player.camera.shot = {"from": b.to_global(Vector3(1.6, 2.3, 6.0)), "look": b.global_position + Vector3.UP * 1.6}
	for i: int in 60:
		await get_tree().physics_frame
