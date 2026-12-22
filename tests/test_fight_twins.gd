extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _twins() -> CinderTwins:
	return App.world.regions["B"].twins


func _begin(difficulty: String = "voyage") -> void:
	bot.regions = ["H", "B"]
	bot.up_to = 5
	await bot.start("kiln_fight_twins", ["Q_00", "Q_B1"])
	SaveStore.state["difficulty"] = difficulty
	bot.p.place(Data.point("kiln", "MB_PAD") + Vector3.UP * 0.1, deg_to_rad(-60))
	await bot.frames(20)


func _fight(reaction: float, low: float, high: float, may_hurt: float) -> String:
	var h: CinderTwins = _twins()
	var hurt: Array = [0.0]
	var note: Callable = func(a: float) -> void: hurt[0] += a; print('DBG ', h._move, ' ', h.time, ' ', bot.p.position-h.arena_centre, ' real ', h.global_position-h.arena_centre, h._turn)
	Events.player_hurt.connect(note)
	await bot.walk_to(Data.point("kiln", "MB_ARENA"), 6.0)
	if App.world.boss != h:
		return "the fight did not start"
	var time: float = await TwinsPilot.new(bot, h, reaction).play(high + 60.0)
	Events.player_hurt.disconnect(note)
	print("  Cinder Twins, %.2f s reaction: %.1f s, %d openings, %.0f damage taken" % [reaction, time, h.opening_count, hurt[0]])
	var won: bool = QuestBook.is_done("B_MB")
	bot.stop()
	if not won:
		return "not won in %.0f s, health %.0f, half %d" % [time, h.health, h.half]
	if hurt[0] > may_hurt:
		return "%.0f damage taken" % hurt[0]
	return "" if time >= low and time <= high else "the fight took %.1f s" % time


func test_perfect_fight_lasts_a_minute_without_the_camera() -> String:
	await _begin()
	return await _fight(0.0, 60.0, 120.0, 0.0)


func test_a_slower_hand_wins_too() -> String:
	await _begin()
	return await _fight(0.3, 60.0, 180.0, 70.0)


func test_the_image_is_harmless_and_points_at_the_prints() -> String:
	await _begin()
	var h: CinderTwins = _twins()
	var full: float = h.max_health
	h.image.take_hit(10.0, Vector3.ZERO)
	await bot.frames(3)
	var gone: bool = not h.image.model.visible
	var hint: bool = h.prints._hint > 0.0
	await bot.frames(100)
	var back: bool = h.image.model.visible
	bot.stop()
	if not gone or not hint:
		return "hitting the image does not show the prints"
	if not back:
		return "the image does not come back"
	return "" if h.health == full else "hitting the image hurt the hare"


func test_missed_steam_does_no_harm() -> String:
	## Second half: nobody links the vent. It blows off, nobody is hurt by it, and the pattern goes on.
	await _begin()
	var h: CinderTwins = _twins()
	await bot.walk_to(Data.point("kiln", "MB_ARENA"), 6.0)
	await bot.frames(150)
	h.half = 2
	h.health = h.max_health / 2.0
	h._open_vents()
	h.go_move("vent", Boss.State.ACT)
	var before: float = bot.p.health
	var frames: int = 0
	while h._move == "vent" and frames < 1200:
		frames += 1
		await bot.frames(1)
	var after: float = bot.p.health
	bot.stop()
	if frames < 400 or frames >= 1200:
		return "the steam stayed for %.1f s" % (frames / 60.0)
	return "" if after == before else "the steam did %.0f damage" % (before - after)


func test_a_lost_fight_starts_again_from_the_first_half() -> String:
	await _begin()
	var h: CinderTwins = _twins()
	await bot.walk_to(Data.point("kiln", "MB_ARENA"), 6.0)
	h.half = 2
	h.health = 60.0
	bot.p.combat.health = 1.0
	bot.p.combat.hurt("heavy")
	await bot.seconds(1.8)
	if not App.has_screen("defeat"):
		return "no defeat screen"
	App.stack.back()._retry()
	await bot.frames(5)
	var fresh: bool = App.world.boss == h and h.health == h.max_health and h.half == 1
	App.world.leave_encounter()
	await bot.seconds(1.0)
	var left: bool = App.world.boss == null and h.state == Boss.State.DORMANT and h.visible
	bot.stop()
	if not fresh:
		return "retry did not reset the fight"
	return "" if left else "leaving the yard did not end the fight"
