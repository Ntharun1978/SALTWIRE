extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func test_clerk_perfect_fight_lasts_two_minutes() -> String:
	await bot.start("boss", ["Q_00", "Q_A1", "B_MA", "Q_A2"])
	bot.p.place(Data.point("rainroot", "GA_PAD") + Vector3.UP * 0.1, deg_to_rad(40))
	await bot.frames(20)
	await bot.walk_to(Data.point("rainroot", "GA_ARENA"), 8.0)
	var c: RootClerk = App.world.regions["A"].clerk
	if App.world.boss != c:
		return "the fight did not start"
	var hurt: Array = [0.0]
	var note: Callable = func(a: float) -> void: hurt[0] += a
	Events.player_hurt.connect(note)
	var pilot: ClerkPilot = ClerkPilot.new(bot, c)
	var time: float = await pilot.play(260.0)
	Events.player_hurt.disconnect(note)
	print("  Clerk: %.1f s, %d openings, %.0f damage taken" % [time, c.opening_count, hurt[0]])
	var won: bool = QuestBook.is_done("B_GA")
	bot.stop()
	if not won:
		return "not won in %.0f s, health %.0f, half %d, state %d %s" % [time, c.health, c.half, c.state, c._move]
	return "" if time >= 120.0 and time <= 200.0 else "a perfect fight took %.1f s" % time
