extends Node

var bot: TestBot = TestBot.new()

const MAIN: Array = ["Q_00", "Q_A1", "B_MA", "Q_A2", "B_GA", "Q_A3"]


func _ready() -> void:
	add_child(bot)


func _r(e: float, n: float) -> Vector3:
	return Data.origin("rainroot") + Geo.to_world(e, n, 0)


func _jaya(route: RouteBot) -> String:
	var side: RainrootSide = App.world.story.rain.side
	bot.p.place(route.rain("JAYA") + Vector3(1.2, 0.2, -1.2), 0.0)
	await bot.frames(20)
	var why: String = await route.use("step_talk")
	await route.settle()
	for id: String in ["BOARD_LOW", "BOARD_HIGH"]:
		if why != "":
			return why
		var ok: bool = await bot.walk_to(side._boards[id].global_position, 1.6) if id == "BOARD_LOW" else (await bot.walk_path([route.rain("JAYA"), _r(168, -139), _r(156, -136), side._boards[id].global_position], 1.5)) == ""
		if not ok:
			return "cannot walk to " + id
		why = await route.use("step_take")
	await route.settle()
	if why == "": why = await bot.walk_path([_r(156, -136), _r(168, -139), route.rain("JAYA") + Vector3(1, 0, -1)], 1.4)
	if why == "": why = await route.use("step_talk")
	await route.settle()
	return why if why != "" or QuestBook.is_done("S_A1") else "S_A1 did not complete"


func _garden(route: RouteBot) -> String:
	bot.p.place(route.rain("GARDENER") + Vector3(1.2, 0.2, 1.0), 0.0)
	await bot.frames(20)
	var why: String = await route.use("step_talk")
	await route.settle()
	if why == "": why = await bot.walk_path([route.rain("PLANTER_RING_1") + Vector3(1.6, 0, 0)], 1.2)
	await bot.tap("thread")
	await route.settle()
	return why if why != "" or QuestBook.is_done("S_A2") else "S_A2 did not complete"


func test_side_stories_before_and_after_the_guardian() -> String:
	for done: Array in [["Q_00"], MAIN]:
		await bot.start("side", done, Data.point("rainroot", "POST_A0") + Vector3(-2, 0, -2))
		Settings.set_value("invulnerable", true)
		var route: RouteBot = RouteBot.new(bot)
		var why: String = await _jaya(route)
		if why == "":
			why = await _garden(route)
		var seals: int = SaveStore.state["seals_earned"].size()
		QuestBook.complete("S_A1")
		var again: int = SaveStore.state["seals_earned"].size()
		var mark: bool = SaveStore.state["choices"].has("C_JAYA_MARK")
		bot.stop()
		if why != "":
			return why
		if seals != 2 or again != 2 or not mark:
			return "%d seals, then %d, choice %s" % [seals, again, mark]
	return ""


func test_three_discoveries_and_rope_slide() -> String:
	await bot.start("side", MAIN, Data.point("rainroot", "CROWN_RING_1") + Vector3(1.4, 0, 1.4), 1.0)
	var route: RouteBot = RouteBot.new(bot)
	await bot.tap("thread")
	await bot.seconds(0.8)
	if bot.p.thread.bridge == null:
		return "Rootline did not reach the crown"
	var why: String = await bot.walk_path([route.rain("CROWN_RING_1"), route.rain("CROWN_RING_2"), route.rain("DISC_CROWN_NEST") + Vector3(1.2, 0, 0.8)], 1.3)
	if why == "": why = await route.use("step_look")
	if why == "": why = await bot.walk_path([route.rain("DISC_CROWN_NEST") + Vector3(-2.4, 0, -1.0)], 0.9)
	if why == "": why = await route.use("step_slide")
	await bot.seconds(5.0)
	if why == "" and Geo.flat_distance(bot.p.global_position, Terrain.site("SLIDE_END")) > 5.0:
		why = "the slide ended somewhere else"
	for spec: Array in [["DISC_FERRY_PUNCH", "step_look"], ["DISC_GOURD_RAIN", "step_listen"]]:
		if why == "":
			bot.p.place(route.rain(spec[0]) + Vector3(1.2, 1.0, 0.6), 0.0)
			await bot.frames(30)
			why = await route.use(spec[1])
	var n: int = SaveStore.state["discoveries"].size()
	bot.stop()
	return why if why != "" or n == 3 else "%d discoveries" % n


func test_two_seals_buy_one_upgrade_with_two_free_fittings() -> String:
	await bot.start("side", ["Q_00", "S_A1", "S_A2"], Data.point("quay", "BENCH") + Vector3(1.2, 0, 0))
	if QuestBook.seals_free() != 2 or not QuestBook.buy_upgrade("dodge") or QuestBook.seals_free() != 0 or QuestBook.buy_upgrade("sail"):
		return "the bench took the wrong number of seals"
	var spec: Dictionary = Data.file("upgrades")["dodge"] if Data.file("upgrades").has("dodge") else {}
	var before: float = QuestBook.fitting_value("dodge_distance_set", 3.5)
	for f: String in spec.get("fittings", {}):
		QuestBook.fit("dodge", f)
	var after: Array = [QuestBook.fitting_value("dodge_distance_set", 3.5), QuestBook.fitting_value("dodge_recharge_add", 0.0)]
	QuestBook.fit("dodge", spec["fittings"].keys()[0])
	var swapped: Array = [QuestBook.fitting_value("dodge_distance_set", 3.5), QuestBook.fitting_value("dodge_recharge_add", 0.0)]
	var free: int = QuestBook.seals_free()
	bot.stop()
	return "" if after != swapped and free == 0 else "fittings do not swap: %s %s (before %s)" % [after, swapped, before]
