extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	bot.regions = ["H", "D"]
	bot.up_to = 5
	add_child(bot)


func _eel() -> LocksmithEel:
	return App.world.regions["D"].eel


func _begin(difficulty: String = "voyage") -> void:
	await bot.start("boss", ["Q_00", "Q_D1"])
	SaveStore.state["difficulty"] = difficulty
	bot.p.place(Data.point("deep", "MD_PAD") + Vector3.UP * 0.1, 0.0)
	await bot.frames(20)


func _enter() -> bool:
	await bot.walk_to(Data.point("deep", "MD_ARENA"), 2.0)
	return App.world.boss == _eel()


func test_perfect_fight_lasts_a_minute_without_the_camera() -> String:
	await _begin()
	var e: LocksmithEel = _eel()
	var hurt: Array = [0.0]
	var note: Callable = func(a: float) -> void:
		hurt[0] += a
		print("  hurt %.0f %s %s t%.2f" % [a, e._move, e.state, e.time])
	Events.player_hurt.connect(note)
	if not await _enter():
		return "the fight did not start, Iri at %s" % Geo.from_world(bot.p.global_position)
	var pilot: EelPilot = EelPilot.new(bot, e)
	var time: float = await pilot.play(200.0)
	Events.player_hurt.disconnect(note)
	print("  Eel: %.1f s, %d openings, %.0f damage taken" % [time, e.opening_count, hurt[0]])
	var won: bool = QuestBook.is_done("B_MD")
	bot.stop()
	if not won:
		return "not won in %.0f s, health %.0f, half %d" % [time, e.health, e.half]
	return "" if time >= 60.0 and time <= 120.0 else "a perfect fight took %.1f s" % time
