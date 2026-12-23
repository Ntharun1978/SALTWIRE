extends Node

func _start() -> void:
	TestKit.fresh(get_tree(), "save")
	DirAccess.make_dir_recursive_absolute(SaveStore.dir)


func _write(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_example_save_loads() -> String:
	_start()
	_write(SaveStore.path_for(1), SaveStore.encode(Data.file("save_example")))
	if not SaveStore.load_slot(1):
		return "the example save was rejected"
	return "" if SaveStore.state["tracked"] == "Q_A2" and QuestBook.is_done("B_MA") else "wrong content"


func test_damage_restores_backup() -> String:
	_start()
	SaveStore.new_game(1)
	SaveStore.state["playtime_s"] = 50.5
	SaveStore.commit("one")
	SaveStore.state["playtime_s"] = 99.0
	SaveStore.commit("two")
	var text: String = FileAccess.get_file_as_string(SaveStore.path_for(1))
	_write(SaveStore.path_for(1), text.replace("99", "98"))
	if not SaveStore.load_slot(1):
		return "no backup was used"
	if SaveStore.recovered_from == "":
		return "recovery was not reported"
	return "" if SaveStore.state["playtime_s"] == 50.5 else "wrong backup"


func test_truncated_and_missing_files() -> String:
	_start()
	if SaveStore.load_slot(2):
		return "an empty slot loaded"
	_write(SaveStore.path_for(2), "{\"schema\": 1, ")
	return "a truncated file loaded" if SaveStore.load_slot(2) else ""


func test_damaged_main_does_not_replace_good_backup() -> String:
	_start()
	SaveStore.new_game(1)
	SaveStore.state["playtime_s"] = 10.0
	SaveStore.commit("a")
	SaveStore.commit("b")
	_write(SaveStore.path_for(1), "junk")
	SaveStore.state["playtime_s"] = 11.0
	SaveStore.commit("c")
	_write(SaveStore.path_for(1), "junk")
	return "" if SaveStore.load_slot(1) and SaveStore.state["playtime_s"] == 10.0 else "the good backup was lost"


func test_schema_zero_migrates() -> String:
	_start()
	var old: Dictionary = {"schema": 0, "slot": 3, "difficulty": "story", "quests": ["Q_00", "Q_A1"], "playtime_s": 5}
	_write(SaveStore.path_for(3), SaveStore.encode(old))
	if not SaveStore.load_slot(3):
		return "schema 0 was rejected"
	var s: Dictionary = SaveStore.state
	return "" if int(s["schema"]) == 1 and s["quests_done"] == ["Q_00", "Q_A1"] and s["claimed"].size() == 2 and s["scene_queue"] == [] else "migration is incomplete"


func test_newer_schema_is_refused() -> String:
	_start()
	_write(SaveStore.path_for(1), SaveStore.encode({"schema": 9, "slot": 1}))
	return "a future save loaded" if SaveStore.load_slot(1) else ""


func test_large_numbers_round_trip() -> String:
	_start()
	SaveStore.new_game(1)
	SaveStore.state["safe_transform"] = {"pos": [-434.123456789, 0.1 + 0.2, -288], "yaw": 1.0 / 3.0}
	SaveStore.commit("x")
	return "" if SaveStore.load_slot(1) and SaveStore.recovered_from == "" else "float precision broke the checksum"
