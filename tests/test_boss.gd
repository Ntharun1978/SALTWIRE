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


func test_damage_only_while_exposed_and_capped() -> String:
	await _begin()
	var h: Hem = _hem()
	App.world.fights.begin_boss(h)
	h.take_hit(50, Vector3.ZERO)
	if h.health != 240.0:
		return "armour took damage"
	h.open_clasp()
	for i: int in 8:
		h.take_hit(18, Vector3.ZERO)
	if h.health != 180.0 or h.state != Boss.State.CAPPED:
		return "one opening gave %.0f, state %d" % [240.0 - h.health, h.state]
	h.take_hit(18, Vector3.ZERO)
	if h.health != 180.0:
		return "Capped took a late hit"
	h.open_clasp()
	for i: int in 8:
		h.take_hit(18, Vector3.ZERO)
	if h.health != 120.0 or h.state != Boss.State.HALF_BREAK:
		return "the halfway line did not hold (%.0f)" % h.health
	bot.stop()
	return ""


func test_partial_openings_never_cross_halfway() -> String:
	await _begin()
	var h: Hem = _hem()
	App.world.fights.begin_boss(h)
	for i: int in 3:
		h.open_clasp()
		h.take_hit(18, Vector3.ZERO)
		h.take_hit(18, Vector3.ZERO)
		h.take_hit(18, Vector3.ZERO)
		if h.state == Boss.State.EXPOSED:
			h.go(Boss.State.PATTERN)
	var ok: bool = h.health == 120.0 and h.half == 1
	bot.stop()
	return "" if ok else "health %.0f half %d" % [h.health, h.half]


func test_rank_scales_health() -> String:
	await _begin()
	var want: Array = [240.0, 252.0, 264.0, 276.0]
	for r: int in 4:
		_hem().begin(r)
		if _hem().health != want[r]:
			return "rank %d gave %.0f" % [r, _hem().health]
	bot.stop()
	return ""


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


func test_loss_and_retry() -> String:
	await _begin()
	await bot.walk_to(Data.point("rainroot", "MA_ARENA"), 5.0)
	bot.p.combat.health = 1.0
	bot.p.combat.hurt("heavy")
	await bot.seconds(1.8)
	if not App.has_screen("defeat"):
		return "no defeat screen"
	App.stack.back()._retry()
	await bot.frames(5)
	var ok: bool = App.world.boss == _hem() and bot.p.health == 100.0 and _hem().health == 240.0 and bot.p.flasks == 3
	if not ok:
		return "retry did not reset the fight"
	App.world.leave_encounter()
	await bot.seconds(1.0)
	var left: bool = App.world.boss == null and _hem().state == Boss.State.DORMANT
	bot.stop()
	return "" if left else "leaving the arena did not end the fight"
