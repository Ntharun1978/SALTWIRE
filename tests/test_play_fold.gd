extends Node
## The Fold: every place can be reached on foot, the wind plays fair, and both routes work.

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)
	bot.regions = ["H", "C"]
	bot.up_to = 5


func _start(done: Array, id: String, yaw_deg: float = 0.0) -> void:
	await bot.start("fold", done, pt("DOCK") if id == "" else pt(id), deg_to_rad(yaw_deg))
	SaveStore.state["scenes_heard"].append_array(["C1_ARRIVE", "C2_SCARF", "C3_SAIL", "RADIO_1"])


func fold() -> RegionFold:
	return App.world.regions["C"]


func pt(id: String) -> Vector3:
	return Data.point("fold", id)


func _q(e: float, n: float) -> Vector3:
	return Data.origin("fold") + Geo.to_world(e, n, 0)


func test_every_fold_point_has_ground() -> String:
	await _start(["Q_00", "Q_C1", "B_MC"], "")
	await bot.seconds(3.0)
	var wrong: Array[String] = []
	for id: String in Data.file("layout_r1")["fold"]:
		var at: Vector3 = pt(id)
		var hit: Dictionary = App.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 1.6, 1))
		if hit.is_empty():
			wrong.append("%s has nothing under it (ground %.1f)" % [id, App.world.ground_height(at)])
		elif absf(hit["position"].y - at.y) > 0.7:
			wrong.append("%s is %.2f m off the ground" % [id, at.y - hit["position"].y])
	bot.stop()
	return ", ".join(wrong)


func test_sheltered_way_up_and_the_rest_on_foot() -> String:
	await _start(["Q_00", "Q_C1", "B_MC", "Q_C2"], "POST_C0")
	App.world.story.chapters["C"].region.stage.ram.set_physics_process(true)
	QuestBook.set_puzzle("organ_solved", true)
	fold().organ_gate.set_open(true)
	var why: String = await bot.walk_path([_q(-176, 115), pt("VENN") + Vector3(1.5, 0, 1.5), pt("FORK"), _q(-142, 72), _q(-132, 50), _q(-124, 24), _q(-108, 7), _q(-95, 17), _q(-84, 24), _q(-76, 20), _q(-62, 12), pt("MC_PAD"), _q(-49.3, 8.3), pt("MC_ARENA"), _q(-23.5, -2.7), _q(-9.4, -10.7), _q(6, -19.9), _q(12, -22), _q(20, -30), _q(32, -33.5), _q(54, -43.5), pt("POST_C1") + Vector3(0, 0, -2.0), _q(70, -53.4), pt("GC_PAD"), _q(98, -79)], 1.6)
	bot.stop()
	return why


func test_footbridge_from_the_fork() -> String:
	await _start(["Q_00"], "FORK")
	var f: RegionFold = fold()
	var pts: Array = [_q(-136, 108), _q(-124, 110), _q(-113, 103), pt("BRIDGE_N")]
	for t: float in [0.0, 0.1, 0.3, 0.5, 0.7, 0.9]:
		pts.append(f.bridge_point(t, -1.2))
	pts.append_array([pt("BRIDGE_S"), _q(-84, 24)])
	var why: String = await bot.walk_path(pts, 1.6)
	bot.stop()
	return why


func test_low_ways_lead_back_up() -> String:
	## Whoever steps off the footbridge or a cliff finds a path or a ladder.
	await _start(["Q_00"], "FORK")
	bot.p.place(_q(-96, 70) + Vector3.UP * 4.6, 0.0)
	await bot.frames(20)
	var why: String = await bot.walk_path([_q(-94, 66), _q(-100, 50), pt("SHORT_LOW"), _q(-120, 46), _q(-132, 50), _q(-124, 24)], 1.6)
	for id: String in ["LADDER_B", "LADDER_H"]:
		if why != "":
			break
		var top: Vector3 = fold().site(id)
		var mid: Vector3 = _q(-38, 6) if id == "LADDER_B" else _q(64, -48)
		var out: Vector3 = Geo.flat(top - mid).normalized()
		var foot: Vector3 = top + out * 1.6
		foot.y = App.world.ground_height(foot)
		bot.p.place(foot + Vector3.UP * 0.1, 0.0)
		await bot.frames(20)
		await bot.walk_to(foot - out * 0.6, 0.5, 2.0)
		if not await bot.climb_up() or bot.p.global_position.y < top.y - 0.5:
			why = "%s ends at %s" % [id, Geo.from_world(bot.p.global_position)]
	bot.stop()
	return why
