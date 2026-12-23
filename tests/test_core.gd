extends Node

func test_every_data_file_has_a_value() -> String:
	var probes: Dictionary = {
		"tuning": Data.tune("move", "run") == 5.5, "quests": Data.quest("Q_00")["title"] == "The last shift",
		"bosses": Data.boss("MA")["health"] == 240, "enemies": Data.enemy("nipper")["health"] == 30,
		"upgrades": Data.file("upgrades")["sail"]["cost"] == 2, "layout_r1": Data.point("quay", "SPAWN") == Vector3(0, 3, 10),
		"hud": Data.file("hud")["min_hit_dp"] == 48, "palette": Data.file("palette")["min_delta_e"] == 20,
		"dialogue": Data.scene("Q00_SCALE")["lines"].size() == 3, "audio_r1": Data.file("audio_r1").size() == 33 + 57 and Data.file("audio_r1")[32]["id"] == "danger_layer",
		"save_example": Data.file("save_example")["slot"] == 1,
	}
	for id: String in probes:
		if not probes[id]:
			return id + " did not give the expected value"
	return ""


func test_axis_rule() -> String:
	return "" if Data.origin("rainroot") == Vector3(-620, 0, -410) else "north must be -Z"


func test_settings_survive_restart() -> String:
	TestKit.fresh(get_tree(), "settings")
	Settings.set_value("text_size", 1.3)
	Settings.set_value("left_handed", true)
	Settings.load_file()
	var ok: bool = Settings.get_value("text_size") == 1.3 and Settings.get_value("left_handed") == true
	TestKit.fresh(get_tree(), "settings")
	return "" if ok else "preferences were lost"


func test_all_text_keys_exist() -> String:
	## Finds Data.text("...") in the scripts and checks every fixed key.
	var strings: Dictionary = Data.file("strings")
	var re: RegEx = RegEx.create_from_string("Data\\.text\\(\"([A-Za-z0-9_]+)\"[,)]")
	for file_path: String in _scripts("res://scripts"):
		for m: RegExMatch in re.search_all(FileAccess.get_file_as_string(file_path)):
			if not strings.has(m.get_string(1)):
				return "%s uses missing text %s" % [file_path, m.get_string(1)]
	return ""


func test_scripts_stay_short() -> String:
	for file_path: String in _scripts("res://scripts"):
		var n: int = FileAccess.get_file_as_string(file_path).count("\n")
		if n > 420:
			return "%s has %d lines" % [file_path, n]
	return ""


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	return out
