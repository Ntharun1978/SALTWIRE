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
	_fold_releases()
	tuning = files.get("tuning", {})


func _load_file(file_name: String) -> void:
	if not file_name.ends_with(".json"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + file_name))
	if parsed == null:
		push_error("Could not parse %s" % file_name)
		return
	files[file_name.get_basename()] = parsed


func _fold_releases() -> void:
	## layout_r2.json adds to layout_r1.json, strings_r3.json adds to strings.json, and so on.
	var late: Array = files.keys().filter(func(k: String) -> bool: return RegEx.create_from_string("_r[2-9]$").search(k) != null)
	late.sort()
	for id: String in late:
		var stem: String = id.left(-3)
		var base: String = stem + "_r1" if files.has(stem + "_r1") else stem
		if not files.has(base):
			push_error("%s has no base file" % id)
			continue
		files[base] = _joined(files[base], files[id])
		files.erase(id)


static func _joined(a: Variant, b: Variant) -> Variant:
	if a is Array and b is Array:
		return a + b
	if a is Dictionary and b is Dictionary:
		for k: String in b:
			a[k] = _joined(a[k], b[k]) if a.has(k) else b[k]
		return a
	return b


func region(id: String) -> Dictionary:
	return files["regions"]["regions"][id]


func area_of(id: String) -> String:
	return region(id)["area"]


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


func quest_title(id: String) -> String:
	## Fights are listed under the name of who is waiting there.
	var q: Dictionary = quest(id)
	return boss(q["boss"])["name"] if q.has("boss") else q["title"]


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
