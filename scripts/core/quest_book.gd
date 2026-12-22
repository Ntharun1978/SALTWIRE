extends Node
## Quest state, rewards and known facts. complete() is the only function that grants anything.


func is_done(id: String) -> bool:
	return id in _list("quests_done")


func is_open(id: String) -> bool:
	var q: Dictionary = Data.quest(id)
	if q.is_empty() or is_done(id) or int(q["release"]) > Data.max_release():
		return false
	for r: String in q["requires"]:
		if not is_done(r):
			return false
	return slip_count() >= int(q.get("requires_slips", 0))


func complete(id: String) -> bool:
	## Applies every reward at once, saves, then tells the game. A second call changes nothing.
	if not is_open(id) or id in _list("claimed"):
		return false
	var next: Dictionary = SaveStore.state.duplicate(true)
	next["quests_done"].append(id)
	next["claimed"].append(id)
	var had_slips: int = next["slips"].size()
	for g: String in Data.quest(id)["grants"]:
		if g.begins_with("slip_") and not g in next["slips"]:
			next["slips"].append(g)
		elif g.begins_with("POST_") and not g in next["posts"]:
			next["posts"].append(g)
		elif g == "seal":
			next["seals_earned"].append(id)
	if next["slips"].size() > had_slips:
		var radio: String = "RADIO_%d" % next["slips"].size()
		if not radio in next["scenes_heard"] and not radio in next["scene_queue"]:
			next["scene_queue"].append(radio)
	SaveStore.state = next
	if next["tracked"] == id:
		next["tracked"] = _next_main(id)
	SaveStore.commit(id)
	Events.quest_completed.emit(id)
	Events.tracked_changed.emit(next["tracked"])
	return true


func _next_main(done_id: String) -> String:
	for id: String in open_quests():
		if done_id in Data.quest(id)["requires"] and not id.begins_with("S_"):
			return id
	for id: String in open_quests():
		if not id.begins_with("S_"):
			return id
	return ""


func open_quests() -> Array[String]:
	var out: Array[String] = []
	for id: String in Data.file("quests"):
		if is_open(id):
			out.append(id)
	return out


func track(id: String) -> void:
	if id == "" or is_open(id):
		SaveStore.state["tracked"] = id
		SaveStore.commit("tracked")
		Events.tracked_changed.emit(id)


func tracked() -> String:
	return SaveStore.state.get("tracked", "")


func slip_count() -> int:
	return _list("slips").size()


func has_grant(grant: String) -> bool:
	for id: String in _list("claimed"):
		if grant in Data.quest(id).get("grants", []):
			return true
	return false


func guardian_clears() -> int:
	var n: int = 0
	for id: String in Data.file("quests"):
		if "max_health_10" in Data.quest(id)["grants"] and is_done(id):
			n += 1
	return n


func max_health() -> float:
	return float(Data.tune("player", "health")) + guardian_clears() * float(Data.tune("player", "health_per_guardian"))


func known_facts() -> Array[String]:
	var out: Array[String] = []
	for id: String in _list("scenes_heard"):
		for f: String in Data.scene(id).get("facts", []):
			if not f in out:
				out.append(f)
	return out


# Seals and upgrades

func seals_free() -> int:
	var spent: int = 0
	for id: String in SaveStore.state.get("upgrades", {}):
		spent += int(Data.file("upgrades")[id]["cost"])
	return _list("seals_earned").size() - spent


func buy_upgrade(id: String) -> bool:
	var u: Dictionary = Data.file("upgrades").get(id, {})
	if u.is_empty() or SaveStore.state["upgrades"].has(id) or seals_free() < int(u["cost"]):
		return false
	SaveStore.state["upgrades"][id] = u["fittings"].keys()[0]
	SaveStore.commit("upgrade")
	Events.upgrade_changed.emit(id)
	return true


func fit(id: String, fitting: String) -> bool:
	if not SaveStore.state["upgrades"].has(id) or not Data.file("upgrades")[id]["fittings"].has(fitting):
		return false
	SaveStore.state["upgrades"][id] = fitting
	SaveStore.commit("fitting")
	Events.upgrade_changed.emit(id)
	return true


func fitting_value(key: String, fallback: float) -> float:
	## The value of one effect from whichever fittings are active.
	for id: String in SaveStore.state.get("upgrades", {}):
		var effects: Dictionary = Data.file("upgrades")[id]["fittings"].get(SaveStore.state["upgrades"][id], {})
		if effects.has(key):
			return float(effects[key])
	return fallback


# Small world facts: puzzle pieces, posts, bridges, discoveries, choices

func puzzle(key: String, fallback: Variant = null) -> Variant:
	var v: Variant = SaveStore.state.get("puzzle", {}).get(key)
	return fallback if v == null else v


func set_puzzle(key: String, value: Variant, save: bool = true) -> void:
	SaveStore.state["puzzle"][key] = value
	if save:
		SaveStore.commit("puzzle:" + key)
	Events.puzzle_changed.emit(key, value)


func has_post(id: String) -> bool:
	return id in _list("posts")


func add_post(id: String) -> void:
	if _add_unique("posts", id):
		SaveStore.commit(id)
		Events.post_stamped.emit(id)


func has_bridge(id: String) -> bool:
	return id in _list("bridges")


func add_bridge(id: String) -> void:
	if _add_unique("bridges", id):
		SaveStore.commit(id)
		Events.bridge_made_permanent.emit(id)


func has_discovery(id: String) -> bool:
	return id in _list("discoveries")


func add_discovery(id: String) -> bool:
	if not _add_unique("discoveries", id):
		return false
	SaveStore.commit(id)
	return true


func boss_rank(boss_id: String) -> int:
	## Locked at the first entry into each fight.
	var ranks: Dictionary = SaveStore.state["boss_rank"]
	if not ranks.has(boss_id):
		ranks[boss_id] = mini(guardian_clears(), Data.tune("boss", "rank_health").size() - 1)
		SaveStore.commit("rank")
	return int(ranks[boss_id])


func _add_unique(list: String, id: String) -> bool:
	if id in _list(list):
		return false
	SaveStore.state[list].append(id)
	return true


func _list(key: String) -> Array:
	return SaveStore.state.get(key, [])
