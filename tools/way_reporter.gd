extends Node
## See tools/way_report.gd.

func report() -> void:
	SaveStore.dir = "user://bake"
	Settings.path = "user://bake.cfg"
	var quests: Dictionary = Data.file("quests")
	SaveStore.new_game(1)
	QuestBook.complete("Q_00")
	SaveStore.state["bridges"].append("BR_H_CANAL")
	App.enter_world()
	for i: int in 5:
		await get_tree().physics_frame
	for id: String in quests:
		if id == "Q_00" or not quests[id] is Dictionary or not quests[id].has("requires"):
			continue
		_ready_for(id, quests)
		var home: String = App.world.story.region_of(id)
		for from: String in ["quay", "dock"]:
			var at: Vector3 = Data.point("quay", "SPAWN") if from == "quay" else App.world.regions[home].berth()["step"]
			App.world.player.place(at + Vector3.UP * 0.2, 0.0)
			App.world.skiff.global_position = App.world.regions["H" if from == "quay" else home].berth()["pos"]
			App.world.region_now = "H" if from == "quay" else home
			await get_tree().physics_frame
			var goal: Variant = App.world.story.place_of(id)
			if not goal is Vector3:
				print("%-6s %-5s no place" % [id, from])
				continue
			var r: WayRoute = App.world.nav.find_now(goal)
			var o: Vector3 = Data.origin(Data.area_of(home))
			var end: Vector3 = Geo.from_world((r.points[-1] if r.is_real() else at) - o).snappedf(0.1)
			print("%-6s %-5s %s %5.0f m walk %5.0f sail %5.0f rest %4.0f  %3d points %4.0f ms  ends %s goal %s" % [id, from, "WHOLE" if r.whole else "short", r.length(), r.metres_by(WayRoute.By.WALK), r.metres_by(WayRoute.By.SAIL), r.rest(), r.points.size(), r.cost_ms, end, Geo.from_world(goal - o).snappedf(0.1)])


	_time_the_frame()


func _time_the_frame() -> void:
	## What the main thread pays. The search itself runs beside it.
	var nav: Navigator = App.world.nav
	nav._take("", nav.find_now(App.world.tracked_point()))
	for part: Array in [["gathering a question", func() -> void: nav.question(App.world.tracked_point())], ["following the way", func() -> void: nav._look = 0.0; nav._follow(0.0)], ["laying the trail", func() -> void: nav.trail._lay()], ["placing the corner map", func() -> void: CornerMap.find_room(App.safe_rect(), App.hud.touch.logic.layout)]]:
		var t: int = Time.get_ticks_usec()
		for i: int in 50:
			part[1].call()
		print("%s: %.2f ms" % [part[0], (Time.get_ticks_usec() - t) / 50000.0])


func _ready_for(id: String, quests: Dictionary) -> void:
	SaveStore.new_game(1)
	SaveStore.state["bridges"].append("BR_H_CANAL")
	QuestBook.complete("Q_00")
	if id.begins_with("Q_4") or id.begins_with("Q_5") or id == "B_BF":
		for other: String in ["B_GA", "B_GB", "B_GC", "B_GD"]:
			_finish(other, quests)
	for need: String in quests[id]["requires"]:
		_finish(need, quests)
	if QuestBook.is_done("Q_40"):
		QuestBook.set_puzzle("bell_reply", true)
	for basket: Array in [["1", "fish"], ["2", "drum"], ["3", "bird"]]:
		QuestBook.set_puzzle("orchard_basket_" + basket[0], basket[1] if QuestBook.is_done("Q_A2") else "")
	QuestBook.set_puzzle("organ_solved", QuestBook.is_done("Q_C2"))
	if QuestBook.is_done("Q_B2"):
		QuestBook.set_puzzle("cart_rail", "left")
	SaveStore.state["scene_queue"].clear()


func _finish(id: String, quests: Dictionary) -> void:
	if QuestBook.is_done(id):
		return
	for need: String in quests[id]["requires"]:
		_finish(need, quests)
	QuestBook.complete(id)
