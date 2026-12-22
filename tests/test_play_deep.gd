extends Node
## Lantern Deep through the real buttons: the whole letter from the Quay to the closing scene.

var bot: TestBot = TestBot.new()


func _ready() -> void:
	bot.regions = ["H", "D"]
	bot.up_to = 5
	add_child(bot)


func _relaunch() -> void:
	bot.release()
	App.world.safe_autosave()
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(8)


func test_whole_letter_with_a_relaunch_after_every_stage() -> String:
	await bot.start("deep_route", ["Q_00"], Geo.to_world(-55.8, 12, 1.0))
	var route: DeepRoute = DeepRoute.new(bot)
	for stage: String in ["voyage", "post", "practice", "gate", "catwalk", "palms", "passage", "eel", "lift", "wall", "light", "switches"]:
		var began: float = float(SaveStore.state["playtime_s"])
		var why: String = await Callable(route, stage).call()
		if why != "":
			bot.stop()
			return stage + ": " + why
		print("  %s took %.0f s" % [stage, float(SaveStore.state["playtime_s"]) - began])
		await _relaunch()
	var ok: bool = QuestBook.slip_count() == 1 and QuestBook.has_grant("tech_shade") and QuestBook.max_health() == 110.0
	bot.stop()
	return "" if ok else "rewards are wrong: %s" % SaveStore.state["slips"]
