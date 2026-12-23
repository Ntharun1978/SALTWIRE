extends Node
## Versioned local snapshots with a checksum, backups and migration.

var dir: String = "user://saves"
var state: Dictionary = {}
var slot: int = 0
## Set when a load had to use a backup, so the UI can say so.
var recovered_from: String = ""


func blank_state(for_slot: int, difficulty: String) -> Dictionary:
	return {
		"schema": schema(), "slot": for_slot, "release": Data.max_release(), "playtime_s": 0.0,
		"difficulty": difficulty, "region": "H",
		"safe_transform": {"pos": [0, 3, 10], "yaw": 0.0},
		"tracked": "Q_00", "quests_done": [], "puzzle": {}, "slips": [], "posts": [], "bridges": [],
		"discoveries": [], "boss_rank": {}, "claimed": [], "seals_earned": [], "upgrades": {},
		"choices": {}, "scenes_heard": [], "scene_queue": [], "last_event": "", "saved_at": 0.0,
	}


func schema() -> int:
	return int(Data.tune("save", "schema"))


func new_game(for_slot: int, difficulty: String = "voyage") -> void:
	for file_path: String in _candidates(for_slot):
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(file_path)
	slot = for_slot
	recovered_from = ""
	state = blank_state(for_slot, difficulty)
	commit("new_voyage")


func commit(reason: String) -> bool:
	## Writes and checks a new snapshot before it replaces the previous valid one.
	if slot == 0 or state.is_empty():
		return false
	state["last_event"] = reason if reason != "autosave" else state.get("last_event", "")
	state["saved_at"] = Time.get_unix_time_from_system()
	DirAccess.make_dir_recursive_absolute(dir)
	var paths: Array[String] = _candidates(slot)
	var tmp: String = paths[0] + ".tmp"
	var ok: bool = _write(tmp, encode(state)) and not read_file(tmp).is_empty()
	if ok:
		if not read_file(paths[0]).is_empty():
			for i: int in range(paths.size() - 1, 0, -1):
				if FileAccess.file_exists(paths[i - 1]):
					DirAccess.copy_absolute(paths[i - 1], paths[i])
		ok = DirAccess.rename_absolute(tmp, paths[0]) == OK
	Events.saved.emit(reason, ok)
	return ok


func load_slot(n: int) -> bool:
	recovered_from = ""
	var paths: Array[String] = _candidates(n)
	for i: int in paths.size():
		var found: Dictionary = read_file(paths[i])
		if found.is_empty():
			continue
		state = found
		slot = n
		if i > 0:
			recovered_from = paths[i].get_file()
		return true
	return false


func peek(n: int) -> Dictionary:
	## The best valid snapshot in a slot, without loading it.
	for file_path: String in _candidates(n):
		var found: Dictionary = read_file(file_path)
		if not found.is_empty():
			return found
	return {}


func newest_slot() -> int:
	var best: int = 0
	var best_time: float = -1.0
	for n: int in range(1, int(Data.tune("save", "slots")) + 1):
		var s: Dictionary = peek(n)
		if not s.is_empty() and float(s.get("saved_at", 0.0)) > best_time:
			best = n
			best_time = float(s.get("saved_at", 0.0))
	return best


func close() -> void:
	state = {}
	slot = 0


func path_for(n: int) -> String:
	return "%s/slot_%d.json" % [dir, n]


func _candidates(n: int) -> Array[String]:
	var out: Array[String] = [path_for(n)]
	for i: int in range(1, int(Data.tune("save", "backups")) + 1):
		out.append("%s/slot_%d.bak%d.json" % [dir, n, i])
	return out


func encode(source: Dictionary) -> String:
	var body: Dictionary = _canonical(source)
	body.erase("checksum")
	body["checksum"] = checksum(body)
	return JSON.stringify(body, "\t", true, true)


func checksum(body: Dictionary) -> String:
	var copy: Dictionary = _canonical(body)
	copy.erase("checksum")
	return JSON.stringify(copy, "", true, true).sha256_text()


func _canonical(source: Dictionary) -> Dictionary:
	## A round trip through JSON, so numbers compare the same before and after disk.
	return JSON.parse_string(JSON.stringify(source, "", true, true))


func read_file(file_path: String) -> Dictionary:
	## Returns a valid, migrated snapshot or an empty dictionary.
	if not FileAccess.file_exists(file_path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK or not json.data is Dictionary:
		return {}
	var body: Dictionary = json.data
	if body.get("checksum", "") != checksum(body):
		return {}
	if int(body.get("schema", 0)) > schema():
		return {}
	return migrate(body)


func migrate(body: Dictionary) -> Dictionary:
	var out: Dictionary = body.duplicate(true)
	if int(out.get("schema", 0)) == 0:
		# Schema 0 was the first prototype. It kept quests in "quests" and had no scene queue.
		if out.has("quests"):
			out["quests_done"] = out["quests"]
			out.erase("quests")
		if not out.has("claimed"):
			out["claimed"] = out.get("quests_done", []).duplicate()
		out["schema"] = 1
	var blank: Dictionary = blank_state(int(out.get("slot", 1)), out.get("difficulty", "voyage"))
	for key: String in blank:
		if not out.has(key) or not _same_kind(out[key], blank[key]):
			out[key] = blank[key]
	return out


func _same_kind(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return true
	return typeof(a) == typeof(b)


func _write(file_path: String, text: String) -> bool:
	var f: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true
