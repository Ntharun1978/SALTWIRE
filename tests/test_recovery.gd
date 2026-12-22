extends Node
## Focus loss, forced closes, difficulty and assists.

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _kill() -> void:
	## The process dies: nothing more is written, only the file survives.
	bot.release()
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(8)


func test_focus_loss_pauses_and_clears_input() -> String:
	await bot.start("recover", ["Q_00"], Data.point("quay", "SPAWN"))
	Input.action_press("move_up")
	App.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await get_tree().process_frame
	await get_tree().process_frame
	var ok: bool = App.has_screen("resume") and get_tree().paused and not Input.is_action_pressed("move_up")
	bot.stop()
	return "" if ok else "resume %s paused %s" % [App.has_screen("resume"), get_tree().paused]


func test_kill_after_a_win_keeps_every_reward() -> String:
	await bot.start("recover", ["Q_00", "Q_A1", "B_MA", "Q_A2"], Data.point("rainroot", "GA_PAD"))
	var c: RootClerk = App.world.regions["A"].clerk
	App.world.fights.begin_boss(c)
	c.half = 2
	c.health = 5.0
	c.open_clasp()
	c.take_hit(18, Vector3.ZERO)
	await _kill()
	var ok: bool = QuestBook.is_done("B_GA") and QuestBook.slip_count() == 1 and QuestBook.max_health() == 110.0 and "RADIO_1" in SaveStore.state["scene_queue"]
	var alive: bool = App.world.regions["A"].clerk.can_begin()
	var open: bool = QuestBook.is_open("Q_A3")
	bot.stop()
	return "" if ok and not alive and open else "saved %s, fight again %s, A3 open %s" % [ok, alive, open]


func test_kill_during_a_fight_restarts_outside_it() -> String:
	await bot.start("recover", ["Q_00", "Q_A1"], Data.point("rainroot", "MA_PAD"))
	await bot.seconds(0.5)
	App.world.safe_autosave()
	App.world.fights.begin_boss(App.world.regions["A"].hem)
	await bot.seconds(4.0)
	App.world.safe_autosave()
	await _kill()
	var ok: bool = App.world.boss == null and bot.p.is_on_floor() and not QuestBook.is_done("B_MA")
	bot.stop()
	return "" if ok else "restarted inside the fight"


func test_kill_during_travel_lands_somewhere_safe() -> String:
	await bot.start("recover", ["Q_00"], Data.point("rainroot", "POST_A0") + Vector3(-2, 0, -2))
	QuestBook.add_post("POST_A0")
	await bot.seconds(5.4)
	Travel.go_to_post("POST_H0")
	await bot.frames(20)
	Travel.moving = false
	await _kill()
	await bot.frames(20)
	var ok: bool = bot.p.is_on_floor() and bot.p.global_position.y > 0.2
	bot.stop()
	return "" if ok else "woke at %s" % bot.p.global_position


func test_difficulty_and_assists_change_what_they_say() -> String:
	await bot.start("recover", ["Q_00", "Q_A1"], Data.point("quay", "SPAWN"))
	var want: Dictionary = {"story": 4.8, "voyage": 8.0, "storm": 9.6}
	for d: String in want:
		SaveStore.state["difficulty"] = d
		if absf(bot.p.combat.damage_for("light") - want[d]) > 0.01:
			return "%s takes %.1f" % [d, bot.p.combat.damage_for("light")]
	SaveStore.state["difficulty"] = "storm"
	var h: Hem = App.world.regions["A"].hem
	var normal: float = h.tell_for("stitch")
	if normal != 1.2:
		return "Storm changed a warning"
	Settings.set_value("longer_tells", true)
	if h.tell_for("stitch") <= normal:
		return "longer warnings do nothing"
	Settings.set_value("slow_combat", true)
	if h.pace() >= 1.0:
		return "slower combat does nothing"
	Settings.set_value("invulnerable", true)
	bot.p.combat.hurt("heavy")
	var ok: bool = bot.p.health == 100.0
	bot.stop()
	return "" if ok else "Iri was hurt while she cannot be"


func test_every_open_quest_has_a_next_step_and_a_place() -> String:
	for done: Array in [["Q_00"], ["Q_00", "Q_A1"], ["Q_00", "Q_A1", "B_MA"], ["Q_00", "Q_A1", "B_MA", "Q_A2"], ["Q_00", "Q_A1", "B_MA", "Q_A2", "B_GA"]]:
		await bot.start("recover", done, Data.point("rainroot", "POST_A0") + Vector3(-2, 0, -2))
		await bot.frames(4)
		for id: String in QuestBook.open_quests():
			QuestBook.track(id)
			if App.world.story.goal_text() == "" or not App.world.story.goal_point() is Vector3:
				return "%s has no next step or place" % id
		bot.stop()
	return ""
