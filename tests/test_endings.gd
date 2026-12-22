extends Node
## The desk, the three endings, the credits and everything that has to survive a closed game.

var bot: TestBot = TestBot.new()
var hall: SortingHall


func _ready() -> void:
	add_child(bot)
	bot.regions = ["H"]
	bot.up_to = 5


func _open(sides: Array = []) -> void:
	await bot.start("endings", HallKit.FULL + ["B_BF"] + sides)
	SaveStore.state["scenes_heard"].append_array(["Q50_DESK", "Q50_AGAIN"])
	await _place_hall()


func _place_hall() -> void:
	hall = HallKit.hall(App.world)
	await bot.frames(4)
	HallKit.stand(hall, 0, 3.4, hall.spot("DESK"))
	await bot.frames(10)


func _kill() -> void:
	## The process dies: nothing more is written, only the files survive.
	SaveStore.close()
	App.pop_all()
	App.leave_world()
	App.continue_slot(1)
	SaveStore.state["scene_queue"].clear()
	App.pop_all()
	await _place_hall()


func _after() -> AfterEnding:
	return App.world.story.after


func _pick(id: String) -> bool:
	## Through the desk, the card and the confirmation, as a player does it.
	_desk().open()
	return await HallKit.pick(id)


func _desk() -> DecisionDesk:
	return hall.get_children().filter(func(n: Node) -> bool: return n is DecisionDesk)[0]


func _rewards() -> String:
	var s: Dictionary = SaveStore.state
	return JSON.stringify([s["seals_earned"], s["slips"], s["upgrades"], s["claimed"].filter(func(c: String) -> bool: return not c.contains("50"))])


func test_final_clear_is_saved_before_the_choice() -> String:
	await _open()
	var before: Dictionary = SaveStore.read_file(SaveStore.path_for(1))
	var clear: bool = "B_BF" in before["quests_done"] and not before["choices"].has("ENDING")
	await _kill()
	var free: bool = _desk().is_free() and Decision.chosen() == "" and _after().stage == null
	bot.stop()
	return "" if clear and free else "clear %s, desk free %s" % [clear, free]


func test_back_changes_nothing_and_ending_c_names_who_is_missing() -> String:
	await _open(["S_A1", "S_B1", "S_C1"])
	_desk().open()
	var names: Array[String] = Decision.missing_carriers()
	var screen: Control = App.stack[-1]
	var no_c: bool = HallKit.buttons(Data.text("decide_pick")).size() == 2
	var back: Array = HallKit.buttons(Data.text("decide_world"))
	var label: bool = screen.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("Omi"))
	back[0].pressed.emit()
	var left: bool = App.stack.is_empty() and Decision.chosen() == "" and not Decision.confirm("C")
	_desk().open()
	HallKit.buttons(Data.text("decide_pick"))[0].pressed.emit()
	await bot.frames(2)
	App.back()
	await bot.frames(2)
	var three: bool = App.top_name() == "decision"
	App.back()
	var still: bool = three and App.stack.is_empty() and Decision.chosen() == "" and not FileAccess.file_exists(Decision.snapshot_path())
	# She leaves, does the last side story and comes back.
	QuestBook.complete("S_D1")
	SaveStore.state["scene_queue"].clear()
	var picked: bool = await _pick("C")
	bot.stop()
	return "" if names == (["Omi"] as Array[String]) and no_c and label and left and still and picked else "names %s, no C %s, label %s, left %s, untouched %s, picked %s" % [names, no_c, label, left, still, picked]


func test_each_ending_plays_to_the_credits_and_changes_the_quay() -> String:
	for id: String in Decision.OPTIONS:
		await _open(HallKit.SIDES if id == "C" else [])
		if not await _pick(id):
			bot.stop()
			return "%s could not be picked" % id
		if App.top_name() != "finale" or _after().stage == null:
			bot.stop()
			return "%s did not start its scene" % id
		var stage: EndingStage = _after().stage
		var said: PackedStringArray = []
		for i: int in 60 * 80:
			await get_tree().process_frame
			if _after().stage == null:
				break
			if stage.text != "" and not stage.text in said:
				said.append(stage.text)
		var want: Array = Data.scene("END_" + id)["lines"].map(func(l: Array) -> String: return l[1])
		var all_said: bool = want.all(func(l: String) -> bool: return l in said)
		var credits: bool = App.top_name() == "credits" and Decision.step() == "credits"
		App.back()
		await bot.frames(5)
		var done: bool = Decision.step() == "done" and App.stack.is_empty() and App.world.player.state == Player.State.GROUND
		var quay: bool = {"A": _after().ferry != null, "B": _after().people.size() == 3, "C": _after().people.size() == 4}[id]
		bot.stop()
		if not (all_said and credits and done and quay):
			return "%s: said %s, credits %s, done %s, quay %s" % [id, all_said, credits, done, quay]
	return ""


func test_last_dock_scene_depends_on_the_apology() -> String:
	await _open()
	SaveStore.state["choices"]["C_APOLOGY"] = "I should have come home."
	var sorry: Array = EndingStage.shots("A").map(func(b: Dictionary) -> String: return b.get("cue", ""))
	SaveStore.state["choices"]["C_APOLOGY"] = "I was working."
	var early: Array = EndingStage.shots("A").map(func(b: Dictionary) -> String: return b.get("cue", ""))
	bot.stop()
	return "" if "ticket" in sorry and not "arrive" in sorry and "arrive" in early and not "ticket" in early and sorry[-1] == "whistle" and early[-1] == "whistle" else "%s / %s" % [sorry, early]


func test_forced_close_in_the_scene_and_in_the_credits() -> String:
	await _open()
	await _pick("B")
	await bot.seconds(3.0)
	await _kill()
	var held: bool = Decision.chosen() == "B" and Decision.step() == "scene"
	await bot.seconds(2.0)
	var again: bool = App.top_name() == "finale" and _after().stage != null
	App.back()
	await bot.frames(3)
	var rolling: bool = App.top_name() == "credits" and Decision.step() == "credits"
	await _kill()
	await bot.seconds(2.0)
	var resumed: bool = App.top_name() == "credits" and _after().stage == null
	App.back()
	await bot.frames(3)
	await _kill()
	await bot.seconds(2.0)
	var free: bool = App.stack.is_empty() and Decision.step() == "done" and Decision.chosen() == "B" and QuestBook.is_done("Q_50B")
	bot.stop()
	return "" if held and again and rolling and resumed and free else "held %s, scene again %s, credits %s, resumed %s, free %s" % [held, again, rolling, resumed, free]


func test_replaying_the_decision_grants_nothing_twice() -> String:
	await _open(HallKit.SIDES)
	await _pick("A")
	App.back()
	App.back()
	await bot.frames(3)
	var frozen: String = FileAccess.get_file_as_string(Decision.snapshot_path())
	# Something earned after the first ending must survive the replay.
	QuestBook.add_discovery("DISC_CROWN_NEST")
	var had: String = _rewards()
	var seen: PackedStringArray = []
	for id: String in ["B", "C", "A"]:
		if not await _pick(id):
			bot.stop()
			return "%s could not be picked again" % id
		App.back()
		App.back()
		await bot.frames(3)
		if _rewards() != had:
			bot.stop()
			return "%s changed the rewards from %s to %s" % [id, had, _rewards()]
	for id: String in Decision.OPTIONS:
		if Decision.seen(id) and QuestBook.is_done("Q_50" + id):
			seen.append(id)
	var kept: bool = QuestBook.has_discovery("DISC_CROWN_NEST")
	var same: bool = FileAccess.get_file_as_string(Decision.snapshot_path()) == frozen
	var now: String = Decision.chosen()
	bot.stop()
	return "" if seen == PackedStringArray(["A", "B", "C"]) and kept and same and now == "A" else "seen %s, kept %s, snapshot same %s, now %s" % [seen, kept, same, now]


func test_load_before_decision_opens_the_question_again() -> String:
	await _open()
	await _pick("B")
	App.back()
	App.back()
	await bot.frames(3)
	QuestBook.add_discovery("DISC_CROWN_NEST")
	var had: String = _rewards()
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.push_screen("load")
	var b: Button = App.stack[-1].find_child("Before1", true, false)
	var other: Button = App.stack[-1].find_child("Before2", true, false)
	if b == null or b.disabled or not other.disabled:
		bot.stop()
		return "Load does not offer Before Decision"
	b.pressed.emit()
	App.stack[-1]._confirm()
	while App.loading:
		await get_tree().process_frame
	SaveStore.state["scene_queue"].clear()
	App.pop_all()
	await _place_hall()
	await bot.seconds(1.5)
	var open: bool = Decision.chosen() == "" and Decision.seen("B") and _after().stage == null and _desk().is_free() and _rewards() == had
	var picked: bool = await _pick("A")
	App.back()
	App.back()
	await bot.frames(3)
	var both: bool = Decision.seen("A") and Decision.seen("B") and _rewards() == had
	bot.stop()
	return "" if open and picked and both else "open %s, picked %s, both kept %s" % [open, picked, both]


func test_practice_gives_nothing_and_returns_to_the_quay() -> String:
	await _open()
	await _pick("A")
	App.back()
	App.back()
	await bot.frames(3)
	var had: String = JSON.stringify([_rewards(), SaveStore.state["quests_done"], SaveStore.state["puzzle"]])
	if not _after().can_practise():
		bot.stop()
		return "no practice at the wheel"
	App.world.player.place(Data.point("quay", "WALL_MAP") + Vector3(0, 0.1, 1.4), 0.0)
	await bot.seconds(0.5)
	await bot.talk()  # Sela has something to say first.
	_after().start_practice()
	await bot.frames(3)
	var r: Registrar = hall.registrar
	var began: bool = r.practice and r.phase == 1 and App.world.boss == r
	App.world.fights.leave()
	await bot.frames(5)
	var home: bool = Geo.flat_distance(App.world.player.global_position, Data.point("quay", "WALL_MAP")) < 3.0
	_after().start_practice()
	r.phase = 3
	r._enter_phase()
	var pilot: RegistrarPilot = RegistrarPilot.new(bot, hall)
	await pilot.play(120.0)
	await bot.seconds(9.0)
	var back: bool = Geo.flat_distance(App.world.player.global_position, Data.point("quay", "WALL_MAP")) < 3.0 and not r.practice
	var same: bool = JSON.stringify([_rewards(), SaveStore.state["quests_done"], SaveStore.state["puzzle"]]) == had
	bot.stop()
	return "" if began and home and back and same else "began %s, left to the Quay %s, won to the Quay %s, unchanged %s" % [began, home, back, same]


func test_twelve_discoveries_open_tucks_route() -> String:
	await _open()
	var ids: Array = []
	for i: int in 11:
		ids.append("DISC_TEST_%d" % i)
	SaveStore.state["discoveries"].assign(ids)
	await bot.frames(3)
	var early: bool = QuestBook.puzzle("tuck_route", false)
	QuestBook.add_discovery("DISC_CROWN_NEST")
	await bot.frames(3)
	var open: bool = QuestBook.puzzle("tuck_route", false)
	bot.stop()
	return "" if not early and open else "with 11: %s, with 12: %s" % [early, open]
