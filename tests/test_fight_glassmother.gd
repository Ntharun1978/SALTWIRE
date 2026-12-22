extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _mother() -> Glassmother:
	return App.world.regions["B"].mother


func _begin(difficulty: String = "voyage") -> void:
	bot.regions = ["H", "B"]
	bot.up_to = 5
	await bot.start("kiln_fight_glassmother", ["Q_00", "Q_B1", "B_MB", "Q_B2"])
	SaveStore.state["difficulty"] = difficulty
	bot.p.place(Data.point("kiln", "GB_PAD") + Vector3.UP * 0.1, deg_to_rad(-90))
	await bot.frames(20)


func _enter() -> bool:
	await bot.walk_to(Data.point("kiln", "GB_ARENA"), 12.0)
	await bot.frames(3)
	return App.world.boss == _mother()


func _fight(reaction: float, low: float, high: float, may_hurt: float) -> String:
	var h: Glassmother = _mother()
	var hurt: Array = [0.0]
	var note: Callable = func(a: float) -> void: hurt[0] += a
	Events.player_hurt.connect(note)
	if not await _enter():
		return "the fight did not start"
	var time: float = await MotherPilot.new(bot, h, reaction).play(high + 60.0)
	Events.player_hurt.disconnect(note)
	print("  Glassmother, %.2f s reaction: %.1f s, %d openings, %.0f damage taken" % [reaction, time, h.opening_count, hurt[0]])
	var won: bool = QuestBook.is_done("B_GB")
	bot.stop()
	if not won:
		return "not won in %.0f s, health %.0f, half %d" % [time, h.health, h.half]
	if hurt[0] > may_hurt:
		return "%.0f damage taken" % hurt[0]
	return "" if time >= low and time <= high else "the fight took %.1f s" % time


func test_perfect_fight_takes_two_to_three_minutes_without_the_camera() -> String:
	await _begin()
	return await _fight(0.0, 120.0, 210.0, 0.0)


func test_a_slower_hand_wins_too() -> String:
	await _begin()
	return await _fight(0.3, 120.0, 260.0, 80.0)


func test_a_baffle_always_stands_near_in_the_second_half() -> String:
	await _begin()
	var h: Glassmother = _mother()
	await bot.frames(5)
	for i: int in 24:
		var at: Vector3 = h.arena_centre + Geo.yaw_dir(TAU * i / 24.0) * 11.0
		h.ground.keep_two(at)
		await bot.frames(60)
		var best: float = INF
		for b: AnimatableBody3D in h.ground.baffles:
			if b.position.y > -0.1:
				var spot: Vector3 = b.global_position + Geo.flat(b.global_position - h.arena_centre).normalized() * 1.5
				if h.ground.covers(h.arena_centre, spot):
					best = minf(best, Geo.flat_distance(spot, at))
		if best > 9.0:
			bot.stop()
			return "at %d degrees the next cover is %.1f m away" % [i * 15, best]
	bot.stop()
	return ""


func test_the_image_never_hurts_and_heats_nothing() -> String:
	await _begin()
	var h: Glassmother = _mother()
	if not await _enter():
		return "the fight did not start"
	await bot.frames(170)
	h.half = 2
	var before: float = bot.p.health
	h.go_move("rest", Boss.State.ACT)
	h.ground.cool()
	h.image.sweep(1.0, 0.0)
	await bot.frames(150)
	var hot: int = 0
	for i: int in 4:
		hot += 1 if h.ground.is_hot(i) else 0
	var after: float = bot.p.health
	bot.stop()
	return "" if after == before and hot == 0 else "the image did %.0f damage and heated %d panels" % [before - after, hot]


func test_a_lost_fight_starts_again_with_cold_panels() -> String:
	await _begin()
	var h: Glassmother = _mother()
	if not await _enter():
		return "the fight did not start"
	h.half = 2
	h.health = 100.0
	h.ground.warm(0)
	h.ground.keep_two(bot.p.global_position)
	bot.p.combat.health = 1.0
	bot.p.combat.hurt("heavy")
	await bot.seconds(1.8)
	if not App.has_screen("defeat"):
		return "no defeat screen"
	App.stack.back()._retry()
	await bot.frames(5)
	var fresh: bool = App.world.boss == h and h.health == h.max_health and h.half == 1 and not h.ground.is_hot(0) and not false in h.ground._up
	var kept: bool = QuestBook.is_done("Q_B2")
	App.world.leave_encounter()
	await bot.seconds(1.0)
	var left: bool = App.world.boss == null and h.state == Boss.State.DORMANT
	bot.stop()
	if not fresh or not kept:
		return "retry did not reset the fight"
	return "" if left else "leaving the chamber did not end the fight"
