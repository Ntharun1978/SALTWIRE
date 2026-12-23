extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _q(e: float, n: float) -> Vector3:
	return Geo.to_world(e, n, 0)


func test_every_quay_point_is_reachable_on_foot() -> String:
	await bot.start("regions", ["Q_00"], Data.point("quay", "SPAWN"))
	var pt: Callable = func(id: String) -> Vector3: return Data.point("quay", id)
	var why: String = await bot.walk_path([pt.call("POST_H0") + Vector3(0, 0, 1.2), pt.call("WALL_MAP"), pt.call("SELA_DESK"), pt.call("BENCH"), _q(-4, -3), _q(-6.4, 0), _q(-12, 0), pt.call("CANAL_RING_E") + Vector3(1.2, 0, 0)], 1.6)
	if why != "":
		return why
	await bot.tap("thread")
	await bot.seconds(0.7)
	why = await bot.walk_path([pt.call("CANAL_RING_W") + Vector3(-1.5, 0, 0), pt.call("MARKET"), pt.call("NIPPER_1"), _q(-46.5, 20.4), _q(-56.2, 20.6)], 1.0)
	if why != "":
		return why
	if Geo.flat_distance(bot.p.global_position, pt.call("BUOY_RING")) > 4.0:
		return "the buoy ring is out of reach from its pier"
	why = await bot.walk_path([_q(-46.8, 20.4), _q(-46.8, 27.5), pt.call("BELL_RING"), _q(-46.5, 26), _q(-46.5, 12), pt.call("DOCK")], 1.4)
	bot.stop()
	return why


func test_every_layout_point_has_ground() -> String:
	await bot.start("regions", ["Q_00"])
	for area: String in ["quay", "rainroot"]:
		bot.p.place(Data.point(area, "DOCK") + Vector3.UP * 0.1, 0.0)
		await bot.frames(3)
		for id: String in Data.file("layout_r1")[area]:
			if id in ["BUOY_RING"]:
				continue
			var at: Vector3 = Data.point(area, id)
			var hit: Dictionary = App.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 1.6, 1))
			if hit.is_empty():
				return "%s has nothing under it (ground %.1f, point %.1f)" % [id, App.world.ground_height(at), at.y]
			if absf(hit["position"].y - at.y) > 0.7:
				return "%s is %.2f m off the ground" % [id, at.y - hit["position"].y]
	bot.stop()
	return ""
