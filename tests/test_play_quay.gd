extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func test_q00_and_the_first_crossing() -> String:
	TestKit.fresh(get_tree(), "play_quay")
	SaveStore.new_game(1)
	App.enter_world()
	await bot.frames(4)
	var route: RouteBot = RouteBot.new(bot)
	var why: String = await route.prologue()
	if why == "":
		why = await route.sail()
	bot.stop()
	return why
