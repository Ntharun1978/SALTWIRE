extends Node
## Read-only access to every JSON file in res://data.

const DIR: String = "res://data/"

var tuning: Dictionary = {}
var files: Dictionary = {}


func _init() -> void:
	for file_name: String in ResourceLoader.list_directory(DIR):
		_load_file(file_name)
	if files.is_empty():
		for file_name: String in DirAccess.get_files_at(DIR):
			_load_file(file_name)
	tuning = files.get("tuning", {})


func _load_file(file_name: String) -> void:
	if not file_name.ends_with(".json"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + file_name))
	if parsed == null:
		push_error("Could not parse %s" % file_name)
		return
	files[file_name.get_basename()] = parsed


func file(id: String) -> Variant:
	return files.get(id)


func tune(section: String, key: String) -> Variant:
	return tuning[section][key]


func boss(id: String) -> Dictionary:
	return files["bosses"].get(id, {})


func enemy(id: String) -> Dictionary:
	return files["enemies"].get(id, {})


func quest(id: String) -> Dictionary:
	return files["quests"].get(id, {})


func scene(id: String) -> Dictionary:
	for entry: Dictionary in files["dialogue"]["scenes"]:
		if entry["id"] == id:
			return entry
	return {}


func title() -> String:
	return tuning["project"]["working_title"]


func max_release() -> int:
	return int(tuning["project"]["max_release"])


func origin(area: String) -> Vector3:
	var o: Array = files["layout_r1"]["origins"][area]
	return Geo.to_world(o[0], o[1], o[2])


func has_point(area: String, id: String) -> bool:
	return files["layout_r1"][area].has(id)


func point(area: String, id: String) -> Vector3:
	## A layout point in Godot world space.
	var p: Array = files["layout_r1"][area][id]
	return origin(area) + Geo.to_world(p[0], p[1], p[2])


func text(key: String, args: Array = []) -> String:
	## Player-facing text from data/strings.json.
	var s: String = files.get("strings", {}).get(key, "")
	if s == "":
		push_warning("Missing text: " + key)
		return key
	return s % args if not args.is_empty() else s
