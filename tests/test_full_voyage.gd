extends Node
## The whole story in one save, from the first scene to the credits, with the whole world loaded and the sound turned off.
## Another order of islands: VOYAGE=DCBA tools/check.sh test_full_voyage

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)
	bot.regions = []
	bot.up_to = 5


func test_every_island_in_one_voyage() -> String:
	TestKit.fresh(get_tree(), "voyage")
	SaveStore.new_game(1)
	Region.only = []
	for id: String in ["vol_music", "vol_effects", "vol_speech"]:
		Settings.set_value(id, 0.0)
	var order: String = OS.get_environment("VOYAGE") if OS.has_environment("VOYAGE") else "ABCD"
	var watch: ViewWatch = ViewWatch.new()
	add_child(watch)
	App.enter_world()
	await bot.frames(4)
	var why: String = await VoyageBot.new(bot).play(Array(order.split("")))
	var ok: bool = QuestBook.max_health() == 140.0 and QuestBook.is_done("Q_50B") and ["tech_rootline", "tech_heatstep", "tech_sailskin", "tech_shade"].all(func(t: String) -> bool: return QuestBook.has_grant(t))
	print("  %.0f minutes of play" % (float(SaveStore.state["playtime_s"]) / 60.0))
	watch.report()
	if why == "": why = watch.worst_in_a_fight()
	watch.queue_free()
	bot.stop()
	return why if why != "" or ok else "the voyage ends with health %.0f" % QuestBook.max_health()
