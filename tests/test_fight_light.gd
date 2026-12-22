extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	bot.regions = ["H", "D"]
	bot.up_to = 5
	add_child(bot)


func _light() -> InwardLight:
	return App.world.regions["D"].light


func _begin(difficulty: String = "voyage") -> void:
	await bot.start("boss", ["Q_00", "Q_D1", "B_MD", "Q_D2"])
	SaveStore.state["difficulty"] = difficulty
	bot.p.place(Data.point("deep", "GD_PAD") + Vector3.UP * 0.1, 0.0)
	await bot.frames(20)


func _enter() -> bool:
	await bot.walk_to(Data.point("deep", "GD_ARENA"), 9.5)
	return App.world.boss == _light()


func test_perfect_fight_lasts_two_minutes_without_the_camera() -> String:
	await _begin()
	var g: InwardLight = _light()
	var hurt: Array = [0.0]
	var note: Callable = func(a: float) -> void:
		hurt[0] += a
		print("  hurt %.0f %s %s t%.2f a%.0f r%.1f" % [a, g._move, g.state, g.time, g.deg_of(bot.p.global_position), Geo.flat_distance(bot.p.global_position, g.arena_centre)])
	Events.player_hurt.connect(note)
	if not await _enter():
		return "the fight did not start, Iri at %s" % Geo.from_world(bot.p.global_position)
	var pilot: LightPilot = LightPilot.new(bot, g)
	var time: float = await pilot.play(300.0)
	Events.player_hurt.disconnect(note)
	print("  Light: %.1f s, %d openings, %.0f damage taken" % [time, g.opening_count, hurt[0]])
	var won: bool = QuestBook.is_done("B_GD")
	bot.stop()
	if not won:
		return "not won in %.0f s, health %.0f, half %d" % [time, g.health, g.half]
	return "" if time >= 120.0 and time <= 210.0 else "a perfect fight took %.1f s" % time
