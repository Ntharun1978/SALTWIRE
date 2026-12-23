class_name WayBot
extends RouteBot
## Goes wherever the route finder says and knows nothing else about the islands.

const NEAR_M: float = 0.9


func begin(id: String, area: String, from_quay: bool = false) -> void:
	## A new voyage in which one letter has just been opened and Iri stands on that island's dock, or in the town square.
	var home: String = SeaChart.quest_region(id)
	bot.regions = ["H", home]
	bot.up_to = 5
	var at: Vector3 = Data.point("quay", "SPAWN")
	await bot.start("ways", needs(id), at)
	for part: Array in [["orchard_basket_1", "fish"], ["orchard_basket_2", "drum"], ["orchard_basket_3", "bird"]]:
		QuestBook.set_puzzle(part[0], part[1] if QuestBook.is_done("Q_A2") else "")
	QuestBook.set_puzzle("organ_solved", QuestBook.is_done("Q_C2"))
	if QuestBook.is_done("Q_40"):
		QuestBook.set_puzzle("bell_reply", true)
	QuestBook.track(id)
	SaveStore.state["scene_queue"].clear()
	# Built again, so that every gate stands as the save says.
	SaveStore.state["bridges"].append("BR_H_CANAL")
	App.leave_world()
	App.enter_world()
	await bot.frames(6)
	if not from_quay:
		var berth: Dictionary = App.world.regions[home].berth()
		bot.p.place(Data.point(area, "DOCK") + Vector3.UP * 0.1, 0.0)
		App.world.skiff.global_position = berth["pos"]
		bot.p.place(berth["step"] + Vector3.UP * 0.1, 0.0)
	await bot.frames(20)


static func needs(id: String) -> Array:
	var out: Array = []
	if id != "Q_00":
		out.append("Q_00")
	if id[0] == "Q" and int(id.substr(2, 1)) >= 4 or id == "B_BF":
		for guardian: String in ["B_GA", "B_GB", "B_GC", "B_GD"]:
			_with_needs(guardian, out)
	for need: String in Data.quest(id)["requires"]:
		_with_needs(need, out)
	return out


static func _with_needs(id: String, out: Array) -> void:
	for need: String in Data.quest(id)["requires"]:
		_with_needs(need, out)
	if not id in out:
		out.append(id)


func way() -> WayRoute:
	return App.world.nav.find_now(App.world.tracked_point())


func follow(r: WayRoute, goal: Vector3) -> String:
	## Walks, sails and rides one route from its first point to its last.
	var i: int = 1
	while i < r.points.size():
		var why: String = ""
		match int(r.by[i]):
			WayRoute.By.WALK:
				if bot.p.skiff != null:
					why = await _land()
					if why == "":
						# The game asks again after every landing, and so does this.
						return await follow(App.world.nav.find_now(goal), goal)
				if why == "":
					why = await bot.walk_path([r.points[i]], NEAR_M)
			WayRoute.By.SAIL:
				if bot.p.skiff == null:
					if App.world.can_call_skiff():
						# The button follows a moment later. The skiff stops where the water is deep
						# enough, so the way is asked for again.
						if not await wait_for(func() -> bool: return bot.p.interactor.label() == Data.text("step_call"), 3.0):
							return "no Call skiff at %s" % Geo.from_world(bot.p.global_position)
						await bot.tap("step")
						await bot.frames(20)
						return await follow(App.world.nav.find_now(goal), goal)
					if Geo.flat_distance(bot.p.global_position, App.world.skiff.global_position) > 4.0:
						await bot.walk_path([App.world.skiff.global_position], 3.0)
					why = await use("step_board")
					await bot.frames(20)
				var last: bool = i + 1 >= r.points.size() or r.by[i + 1] != WayRoute.By.SAIL
				if why == "" and not await steer_boat(r.points[i], 5.0 if last else 9.0, not last):
					why = "the skiff got stuck at %s going to %s" % [Geo.from_world(App.world.skiff.global_position), Geo.from_world(r.points[i])]
				bot.release()
			WayRoute.By.RIDE:
				why = await _ride(r.points[i])
		if App.world.boss != null and bot.p.global_position.distance_to(goal) < 6.0:
			return ""
		if why != "":
			return "point %d of %d: %s" % [i, r.points.size(), why]
		i += 1
	return ""


func _land() -> String:
	if not await wait_for(func() -> bool: return bot.p.interactor.label() == Data.text("step_land"), 12.0):
		return "no Land prompt at the dock"
	await bot.tap("step")
	await bot.seconds(0.5)
	return "" if bot.p.skiff == null else "did not land"


func _ride(to: Vector3) -> String:
	## A ladder, a lift or a slide: press what is offered and wait until it lets go. A bridge is simply walked.
	await bot.frames(8)
	var offer: String = bot.p.interactor.label()
	if offer == Data.text("step_climb"):
		await bot.climb_up(20.0)
	elif offer in [Data.text("step_ride"), Data.text("step_slide")]:
		await bot.tap("step")
		await wait_for(func() -> bool: return bot.p.state == Player.State.GROUND, 12.0)
	else:
		return await bot.walk_path([to], 1.2)
	return "" if bot.p.global_position.distance_to(to) < 4.0 else "the ride ended at %s" % Geo.from_world(bot.p.global_position)
