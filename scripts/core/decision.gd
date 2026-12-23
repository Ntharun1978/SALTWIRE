class_name Decision
## Q50, the choice at the desk. Rules and records only. The screen and the staged endings ask this script.
## The first confirmation freezes the voyage as it was in slot_N_before_choice.json. That file is never written again.
## A replay starts from it and brings along everything earned since, so no reward can be granted twice.

const OPTIONS: Array[String] = ["A", "B", "C"]
const LISTS: Array[String] = ["quests_done", "claimed", "slips", "posts", "bridges", "discoveries", "seals_earned", "scenes_heard"]


static func quest(id: String) -> String:
	return "Q_50" + id


static func is_ready() -> bool:
	return QuestBook.is_done("B_BF")


static func missing_carriers() -> Array[String]:
	## Names of the people whose side story is still open. Ending C needs all four.
	var out: Array[String] = []
	for entry: Array in Data.file("strings")["carriers"]:
		if not QuestBook.is_done(entry[0]):
			out.append(entry[1])
	return out


static func can_choose(id: String) -> bool:
	return id in OPTIONS and is_ready() and (id != "C" or missing_carriers().is_empty())


static func chosen() -> String:
	## The ending the world shows now, or "".
	return SaveStore.state.get("choices", {}).get("ENDING", "")


static func seen(id: String) -> bool:
	return SaveStore.state.get("choices", {}).has("ENDING_" + id)


static func step() -> String:
	## "scene" and "credits" are picked up again after a forced close. "" and "done" mean free play.
	return SaveStore.state.get("choices", {}).get("ENDING_STEP", "")


static func set_step(next: String) -> void:
	SaveStore.state["choices"]["ENDING_STEP"] = next
	SaveStore.commit("ending")


static func snapshot_path(slot: int = SaveStore.slot) -> String:
	return "%s/slot_%d_before_choice.json" % [SaveStore.dir, slot]


static func snapshot(slot: int = SaveStore.slot, voyage: Dictionary = SaveStore.state) -> Dictionary:
	## The frozen voyage, or {} if this voyage has none. A file left by an older voyage in the same slot does not count.
	var mark: String = voyage.get("choices", {}).get("BEFORE_CHOICE", "")
	var found: Dictionary = SaveStore.read_file(snapshot_path(slot))
	return found if mark != "" and not found.is_empty() and found["choices"].get("BEFORE_CHOICE", "") == mark else {}


static func confirm(id: String) -> bool:
	if not can_choose(id):
		return false
	if chosen() == "":
		if not _freeze():
			return false
	else:
		_rewind()
	var choices: Dictionary = SaveStore.state["choices"]
	choices["ENDING"] = id
	choices["ENDING_" + id] = Data.quest_title(quest(id))
	choices["ENDING_STEP"] = "scene"
	# complete() grants and saves once. For an ending seen before it changes nothing, so the choice is saved here.
	if not QuestBook.complete(quest(id)):
		SaveStore.commit("ending")
	if QuestBook.tracked().begins_with("Q_50"):
		QuestBook.track("")
	return true


static func _freeze() -> bool:
	## Writes the snapshot, checks it, and only then lets the choice go on.
	if SaveStore.state["choices"].has("BEFORE_CHOICE") and not snapshot().is_empty():
		return true
	SaveStore.state["choices"]["BEFORE_CHOICE"] = "%d-%d" % [Time.get_unix_time_from_system() as int, randi()]
	var file: FileAccess = FileAccess.open(snapshot_path(), FileAccess.WRITE)
	if file == null:
		SaveStore.state["choices"].erase("BEFORE_CHOICE")
		return false
	file.store_string(SaveStore.encode(SaveStore.state))
	file.close()
	if snapshot().is_empty():
		SaveStore.state["choices"].erase("BEFORE_CHOICE")
		return false
	SaveStore.commit("ending")
	return true


static func _rewind() -> void:
	## Back to the evening at the desk, with every flag earned since.
	var before: Dictionary = snapshot()
	if not before.is_empty():
		SaveStore.state = merged(before, SaveStore.state)


static func can_load_before(slot: int) -> bool:
	## "Load Before Decision" is offered once an ending has been chosen in that voyage.
	var voyage: Dictionary = SaveStore.peek(slot)
	return voyage.get("choices", {}).has("ENDING") and not snapshot(slot, voyage).is_empty()


static func load_before(slot: int) -> bool:
	## Continues the voyage at the desk with the question open again. What was earned since stays, and so do the old answers.
	if not can_load_before(slot) or not SaveStore.load_slot(slot):
		return false
	_rewind()
	for key: String in ["ENDING", "ENDING_STEP"]:
		SaveStore.state["choices"].erase(key)
	return SaveStore.commit("before_choice")


static func merged(before: Dictionary, now: Dictionary) -> Dictionary:
	var out: Dictionary = now.duplicate(true)
	for key: String in ["region", "safe_transform"]:
		out[key] = before[key]
	for key: String in LISTS:
		for item: Variant in before[key]:
			if not item in out[key]:
				out[key].append(item)
	for key: String in ["puzzle", "choices", "upgrades", "boss_rank"]:
		for id: String in before[key]:
			if not out[key].has(id):
				out[key][id] = before[key][id]
	return out


static func apologised() -> bool:
	## C_APOLOGY keeps the words Iri chose. The first option is the apology.
	return String(SaveStore.state.get("choices", {}).get("C_APOLOGY", "")).begins_with("I should have come home")
