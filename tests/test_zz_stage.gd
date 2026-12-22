extends Node
var bot: TestBot = TestBot.new()
func _ready() -> void:
	add_child(bot)
func test_stages() -> String:
	bot.regions = ["H", "B"]
	bot.up_to = 5
	var a: Array = OS.get_environment("STAGE").split(",")
	var before: Dictionary = {"sail": [[], "quay", "POST_H0"], "dock": [[], "kiln", "DOCK"], "rumi": [[], "kiln", "POST_B0"], "window": [[], "kiln", "RUMI"], "twins": [["Q_B1"], "kiln", "WINDOW_IN"], "ride": [["Q_B1", "B_MB"], "kiln", "MB_ARENA"], "bowls": [["Q_B1", "B_MB"], "kiln", "BOWLS"], "upper_post": [["Q_B1", "B_MB", "Q_B2"], "kiln", "EMPTY_WINDOW"], "mother": [["Q_B1", "B_MB", "Q_B2"], "kiln", "GB_PAD"], "ramp": [["Q_B1", "B_MB", "Q_B2", "B_GB"], "kiln", "GB_ARENA"], "breakfast": [["Q_B1", "B_MB", "Q_B2", "B_GB"], "kiln", "VENT_RING"]}
	var q: Array = before[a[0]]
	await bot.start("stage", ["Q_00"] + q[0], Data.point(q[1], q[2]) + Vector3(0, 0.1, 1.6 if a[0] == "ramp" else 0.0))
	SaveStore.state["scene_queue"].clear()
	if a[0] == "window":
		QuestBook.set_puzzle("b1_step", 1)
	if a[0] in ["bowls", "upper_post"]:
		QuestBook.set_puzzle("cart_left", true)
	bot.log_on = true
	var r: KilnRoute = KilnRoute.new(bot)
	r.by_barges = OS.get_environment("STONES") == ""
	for s: String in a:
		var why: String = await Callable(r, s).call()
		print("  STAGE ", s, " -> ", why if why != "" else "ok", "  ", Geo.from_world(bot.p.global_position - Data.origin("kiln")), " hp ", bot.p.health)
		if why != "":
			break
	bot.stop()
	return ""
