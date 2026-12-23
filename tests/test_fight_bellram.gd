extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)
	bot.regions = ["H", "C"]
	bot.up_to = 5


func _fight(lag: float, limit: float) -> Dictionary:
	await bot.start("bellram", ["Q_00", "Q_C1"], Data.point("fold", "MC_PAD"), deg_to_rad(-70))
	SaveStore.state["scenes_heard"].append("C1_ARRIVE")
	await bot.walk_to(Data.point("fold", "MC_ARENA"), 8.0)
	var b: Bellram = App.world.regions["C"].stage.ram
	if App.world.boss != b:
		bot.stop()
		return {"why": "the fight did not start"}
	var hurt: Array = [0.0]
	var note: Callable = func(a: float) -> void: hurt[0] += a
	Events.player_hurt.connect(note)
	var pilot: BellramPilot = BellramPilot.new(bot, b, lag)
	var time: float = await pilot.play(limit)
	Events.player_hurt.disconnect(note)
	print("  Bellram, reaction %.2f s: %.1f s, %d openings, %.0f damage taken, %d ties" % [lag, time, b.opening_count, hurt[0], pilot.ties])
	var out: Dictionary = {"why": "", "time": time, "hurt": hurt[0]}
	if not QuestBook.is_done("B_MC"):
		out["why"] = "not won in %.0f s, health %.0f, half %d, state %d %s" % [time, b.health, b.half, b.state, b._move]
	return out


func test_bellram_perfect_fight_lasts_a_minute() -> String:
	var r: Dictionary = await _fight(0.0, 200.0)
	if r["why"] != "":
		bot.stop()
		return r["why"]
	for i: int in 24:
		await bot.seconds(1.0)
		await bot.talk()
		if App.world.regions["C"].stair.down >= 1.0:
			break
	var stairs: float = App.world.regions["C"].stair.down
	bot.stop()
	if stairs < 1.0:
		return "the bell did not lower the stairs"
	return "" if r["time"] >= 60.0 and r["time"] <= 120.0 else "a perfect fight took %.1f s" % r["time"]


func test_bellram_can_be_won_with_slow_hands() -> String:
	var r: Dictionary = await _fight(0.35, 260.0)
	bot.stop()
	return r["why"]
