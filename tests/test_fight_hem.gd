extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _hem() -> Hem:
	return App.world.regions["A"].hem


func _begin(difficulty: String = "voyage") -> void:
	await bot.start("boss", ["Q_00", "Q_A1"])
	SaveStore.state["difficulty"] = difficulty
	bot.p.place(Data.point("rainroot", "MA_PAD") + Vector3.UP * 0.1, deg_to_rad(60))
	await bot.frames(20)


func test_perfect_fight_lasts_a_minute_without_the_camera() -> String:
	await _begin()
	var h: Hem = _hem()
	var hurt: Array = [0.0]
	var note: Callable = func(a: float) -> void: hurt[0] += a
	Events.player_hurt.connect(note)
	await bot.walk_to(Data.point("rainroot", "MA_ARENA"), 5.0)
	if App.world.boss != h:
		return "the fight did not start"
	var pilot: HemPilot = HemPilot.new(bot, h)
	var time: float = await pilot.play(200.0)
	Events.player_hurt.disconnect(note)
	print("  Hem: %.1f s, %d openings, %.0f damage taken" % [time, h.opening_count, hurt[0]])
	var won: bool = QuestBook.is_done("B_MA")
	bot.stop()
	if not won:
		return "not won in %.0f s, health %.0f, half %d" % [time, h.health, h.half]
	return "" if time >= 60.0 and time <= 120.0 else "a perfect fight took %.1f s" % time
