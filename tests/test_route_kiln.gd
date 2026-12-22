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
	await bot.start("route", ["Q_00"])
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
