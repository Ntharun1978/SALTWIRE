# A test returns "" when it passes, or a short reason when it fails.
extends Node

func test_tuning_loads() -> String:
	var text: String = FileAccess.get_file_as_string("res://data/tuning.json")
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		return "tuning.json is not a dictionary"
	return "" if data["move"]["run"] == 5.5 else "run speed changed"
