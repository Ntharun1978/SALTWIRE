extends Node
## Kiln Sound from the quay to the empty breakfast table, through real input, with a relaunch after every stage.

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _relaunch() -> void:
	## As if the app was closed after its last save: only the file on disk survives.
	bot.release()
	App.world.safe_autosave()
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(8)


func test_the_whole_island_with_a_relaunch_after_every_stage() -> String:
	bot.regions = ["H", "B"]
	bot.up_to = 5
	await bot.start("kiln_route_kiln", ["Q_00"])
	QuestBook.add_bridge("BR_H_CANAL")
	await _relaunch()
	var route: KilnRoute = KilnRoute.new(bot)
	for stage: String in KilnRoute.STAGES:
		var began: float = float(SaveStore.state["playtime_s"])
		var why: String = await Callable(route, stage).call()
		if why != "":
			bot.stop()
			return stage + ": " + why
		print("  %s took %.0f s, health %.0f" % [stage, float(SaveStore.state["playtime_s"]) - began, bot.p.health])
		await _relaunch()
	var ok: bool = QuestBook.slip_count() == 1 and QuestBook.has_grant("tech_heatstep") and QuestBook.has_grant("world_B_restored") and QuestBook.max_health() == 110.0
	bot.stop()
	return "" if ok else "rewards are wrong: %s" % SaveStore.state["slips"]


func test_the_black_stepping_stones_are_a_way_too() -> String:
	bot.regions = ["H", "B"]
	bot.up_to = 5
	await bot.start("kiln_stones", ["Q_00"], Data.point("kiln", "RUMI") + Vector3(0, 0.1, 0))
	QuestBook.set_puzzle("b1_step", 1)
	var route: KilnRoute = KilnRoute.new(bot)
	route.by_barges = false
	var why: String = await route.window()
	var health: float = bot.p.health
	bot.stop()
	if why != "":
		return why
	return "" if health == 100.0 else "the stones cost %.0f health" % (100.0 - health)
