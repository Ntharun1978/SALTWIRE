extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _go(done: Array, at: Vector3, stages: Array, before: Callable = Callable()) -> String:
	await bot.start("play_rain", done, at)
	if before.is_valid():
		before.call()
		await bot.frames(3)
	var route: RouteBot = RouteBot.new(bot)
	for s: String in stages:
		var why: String = await Callable(route, s).call()
		if why != "":
			bot.stop()
			return s + ": " + why
	bot.stop()
	return ""


func test_mud_path_and_sluice() -> String:
	return await _go(["Q_00"], Data.point("rainroot", "DOCK"), ["name_puzzle", "mud_path", "sluice"])


func test_canopy_path() -> String:
	return await _go(["Q_00"], Data.point("rainroot", "LIO"), ["canopy_path"], func() -> void: QuestBook.set_puzzle("a1_step", 2))


func test_orchard_and_cistern() -> String:
	return await _go(["Q_00", "Q_A1", "B_MA"], Data.point("rainroot", "MA_PAD"), ["orchard", "cistern"])


func test_order_and_ending() -> String:
	return await _go(["Q_00", "Q_A1", "B_MA", "Q_A2", "B_GA"], Data.point("rainroot", "GA_PAD"), ["order"], func() -> void:
		SaveStore.state["scene_queue"].append("RADIO_1")
		App.world.regions["A"].clerk._set_free = true)


func test_the_dock_sign_changes_behind_her_back_until_the_names_return() -> String:
	await bot.start("play_rain", ["Q_00"], Data.point("rainroot", "DOCK"))
	var b: DockSign = App.world.story.rain.sign_board
	var eye: CameraRig = bot.p.camera
	var read: Array[String] = []
	for i: int in 3:
		eye.yaw = Geo.yaw_to(bot.p.global_position, b.global_position)
		await bot.frames(20)
		read.append(b.text())
		await bot.frames(20)
		if b.text() != read[-1]:
			return "it changed while she watched"
		eye.yaw += PI
		await bot.frames(20)
	if read[0] == read[1] or read[1] == read[2]:
		return "it did not change: %s" % [read]
	for id: String in ["Q_A1", "B_MA", "Q_A2", "B_GA"]:
		QuestBook.complete(id)
	if not QuestBook.is_done("B_GA"):
		return "the guardian is not free"
	await bot.frames(3)
	eye.yaw = Geo.yaw_to(bot.p.global_position, b.global_position)
	await bot.frames(20)
	eye.yaw += PI
	await bot.frames(20)
	var last: String = b.text()
	bot.stop()
	return "" if last == Data.text("dock_sign") else "it still says %s" % last
