extends Node

func _start() -> void:
	TestKit.fresh(get_tree(), "quests")
	SaveStore.new_game(1)
	Dialogue.held = true


func test_complete_twice_grants_once() -> String:
	_start()
	TestKit.finish(["Q_00", "Q_A1", "B_MA", "Q_A2"])
	var first: bool = QuestBook.complete("B_GA")
	var before: String = JSON.stringify(SaveStore.state["claimed"]) + str(QuestBook.max_health()) + str(QuestBook.slip_count())
	var second: bool = QuestBook.complete("B_GA")
	var after: String = JSON.stringify(SaveStore.state["claimed"]) + str(QuestBook.max_health()) + str(QuestBook.slip_count())
	if not first or second or before != after:
		return "a repeat changed the rewards"
	return "" if QuestBook.max_health() == 110.0 and QuestBook.slip_count() == 1 and QuestBook.has_grant("tech_rootline") else "rewards are missing"


func test_requirements_and_release_gate() -> String:
	Data.tuning["project"]["max_release"] = 1
	var why: String = _gate()
	Data.tuning["project"]["max_release"] = 5
	if why != "":
		return why
	for id: String in ["Q_B1", "Q_C1", "Q_D1"]:
		if not QuestBook.is_open(id):
			return id + " is not open after Q_00 in the full game"
	return "" if not QuestBook.is_open("Q_40") else "the channel is open early"


func _gate() -> String:
	_start()
	if QuestBook.complete("B_MA"):
		return "a locked quest completed"
	QuestBook.complete("Q_00")
	for id: String in QuestBook.open_quests():
		if int(Data.quest(id)["release"]) > 1:
			return id + " leaked from a later release"
	return "" if QuestBook.has_post("POST_H0") and QuestBook.has_grant("skiff") else "Q_00 rewards are missing"


func test_rewards_are_on_disk_before_the_signal() -> String:
	_start()
	var seen: Array = []
	var check: Callable = func(_id: String) -> void:
		seen.append(SaveStore.read_file(SaveStore.path_for(1))["quests_done"].has("Q_00"))
	Events.quest_completed.connect(check)
	QuestBook.complete("Q_00")
	Events.quest_completed.disconnect(check)
	return "" if seen == [true] else "the signal came before the save"


func test_skipping_a_scene_applies_it_once() -> String:
	_start()
	Dialogue.held = false
	var count: Array = [0]
	var bump: Callable = func(id: String) -> void:
		if id == "Q00_SCALE":
			count[0] += 1
	Events.scene_finished.connect(bump)
	Dialogue.request("Q00_SCALE")
	await get_tree().process_frame
	await get_tree().process_frame
	if Dialogue.current != "Q00_SCALE":
		return "the scene did not start"
	Dialogue.skip()
	var again: bool = Dialogue.request("Q00_SCALE")
	await get_tree().process_frame
	Events.scene_finished.disconnect(bump)
	return "" if count[0] == 1 and Dialogue.heard("Q00_SCALE") and not again else "the scene event ran %d times" % count[0]


func test_skip_stops_at_a_choice() -> String:
	_start()
	Dialogue.held = false
	QuestBook.complete("Q_00")
	Dialogue.request("SA1_END")
	await get_tree().process_frame
	await get_tree().process_frame
	Dialogue.skip()
	if not Dialogue.waiting_for_choice:
		return "skip passed over the choice"
	Dialogue.choose(1)
	return "" if SaveStore.state["choices"].get("C_JAYA_MARK") == "A carved flower" else "the choice was not kept"


func test_protected_facts_wait() -> String:
	_start()
	for s: Dictionary in Data.file("dialogue")["scenes"]:
		for f: String in s.get("facts", []):
			if int(Data.file("dialogue")["facts"][f]) > 0 and Dialogue.can_play(s["id"]):
				return s["id"] + " can play with no slips"
	return ""


func test_ui_text_never_leaks_the_twist() -> String:
	var all: String = (FileAccess.get_file_as_string("res://data/strings.json") + FileAccess.get_file_as_string("res://data/presentation_r1.json")).to_lower()
	for word: String in ["voted", "votes", "chose to", "1,204 switches", "teo filed", "closed from inside", "closed from the inside"]:
		if word in all:
			return "found: " + word
	return ""


func test_seals_buy_and_swap() -> String:
	_start()
	TestKit.finish(["Q_00", "S_A1"])
	if QuestBook.buy_upgrade("sail"):
		return "one seal was enough"
	QuestBook.complete("S_A2")
	if not QuestBook.buy_upgrade("sail") or QuestBook.seals_free() != 0:
		return "two seals did not buy it"
	if QuestBook.fitting_value("skiff_speed_mult", 1.0) != 1.15:
		return "first fitting has no effect"
	QuestBook.fit("sail", "sure_keel")
	return "" if QuestBook.fitting_value("skiff_turn_mult", 1.0) == 1.3 and QuestBook.fitting_value("skiff_speed_mult", 1.0) == 1.0 and QuestBook.seals_free() == 0 else "swap failed"
