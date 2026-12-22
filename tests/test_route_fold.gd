extends Node
## The Fold from an empty slot, through real input, with a relaunch after every stage.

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


func test_fold_from_a_clean_slot_with_a_relaunch_after_every_stage() -> String:
	TestKit.fresh(get_tree(), "route_fold")
	SaveStore.new_game(1)
	Region.only = ["H", "C"]
	App.enter_world()
	await bot.frames(4)
	var route: FoldRoute = FoldRoute.new(bot)
	for stage: String in ["prologue", "sail_east", "meet_venn", "cliff_path", "silence", "bellram", "organs", "horn", "ray", "voice"]:
		var began: float = float(SaveStore.state["playtime_s"])
		var why: String = await Callable(route, stage).call()
		if why != "":
			bot.stop()
			return stage + ": " + why
		print("  %s took %.0f s" % [stage, float(SaveStore.state["playtime_s"]) - began])
		await _relaunch()
	var ok: bool = QuestBook.slip_count() == 1 and QuestBook.has_grant("tech_sailskin") and QuestBook.max_health() == 110.0 and App.world.regions["C"].restored
	bot.stop()
	return "" if ok else "rewards are wrong: %s" % SaveStore.state["slips"]
