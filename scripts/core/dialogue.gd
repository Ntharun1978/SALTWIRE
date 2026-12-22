extends Node
## Scene queue and playback. The panel in scripts/ui draws what this emits.

var current: String = ""
var line_index: int = -1
## The lines of the current scene that fit what the player has already done.
var lines: Array = []
var waiting_for_choice: bool = false
var log_lines: Array[Dictionary] = []
## The world raises this while a scene must not start, such as during a fight.
var held: bool = false
var _bark_time: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if current == "":
		_start_next()
	elif is_bark(current):
		_bark_time -= delta
		if _bark_time <= 0.0 and not get_tree().paused:
			advance()


func is_bark(id: String) -> bool:
	## Barks play over live action and never pause it.
	return id in Data.file("presentation_r1")["barks"]


func is_blocking() -> bool:
	return current != "" and not is_bark(current)


func can_play(id: String) -> bool:
	var s: Dictionary = Data.scene(id)
	if s.is_empty() or QuestBook.slip_count() < int(s.get("min_slips", 0)):
		return false
	for q: String in s["needs"]:
		if not QuestBook.is_done(q):
			return false
	return true


func lines_for(id: String) -> Array:
	## A line may carry a third entry: a quest that must be done, or "!" and one that must not be.
	return Data.scene(id)["lines"].filter(func(l: Array) -> bool:
		if l.size() < 3:
			return true
		var no: bool = l[2].begins_with("!")
		return QuestBook.is_done(l[2].trim_prefix("!")) != no)


func heard(id: String) -> bool:
	return id in SaveStore.state.get("scenes_heard", [])


func request(id: String) -> bool:
	## Queues a scene once. Returns false if it was heard, is queued, or may not play yet.
	if heard(id) or not can_play(id):
		return false
	var queue: Array = SaveStore.state["scene_queue"]
	if id in queue or id == current:
		return false
	queue.append(id)
	return true


func _start_next() -> void:
	for id: String in SaveStore.state.get("scene_queue", []):
		if not can_play(id) or (id.begins_with("RADIO") and not Travel.radio_ready()):
			continue
		if held and not is_bark(id):
			continue
		current = id
		lines = lines_for(id)
		line_index = -1
		waiting_for_choice = false
		Events.scene_started.emit(id)
		advance()
		return


func advance() -> void:
	if current == "" or waiting_for_choice:
		return
	var s: Dictionary = Data.scene(current)
	line_index += 1
	if line_index < lines.size():
		var line: Array = lines[line_index]
		log_lines.append({"who": line[0], "text": line[1], "scene": current})
		_bark_time = 1.6 + String(line[1]).length() * 0.045
		Events.line_shown.emit(line[0], line[1])
	elif s.has("choice") and not SaveStore.state["choices"].has(s["choice"]["id"]):
		waiting_for_choice = true
		Events.choice_requested.emit(s["choice"]["id"], s["choice"]["options"])
	else:
		_finish()


func skip() -> void:
	## Jumps to the end, but stops in front of a choice.
	if current == "" or waiting_for_choice:
		return
	for i: int in range(line_index + 1, lines.size()):
		log_lines.append({"who": lines[i][0], "text": lines[i][1], "scene": current})
	line_index = lines.size() - 1
	advance()


func hush() -> void:
	## Drops everything that is still being called out, for a moment that has to be silent.
	var queue: Array = SaveStore.state["scene_queue"]
	queue.assign(queue.filter(func(id: String) -> bool: return not is_bark(id)))
	if current != "" and is_bark(current):
		_finish()


func choose(option: int) -> void:
	if not waiting_for_choice:
		return
	var choice: Dictionary = Data.scene(current)["choice"]
	SaveStore.state["choices"][choice["id"]] = choice["options"][clampi(option, 0, choice["options"].size() - 1)]
	waiting_for_choice = false
	_finish()


func _finish() -> void:
	var id: String = current
	current = ""
	SaveStore.state["scene_queue"].erase(id)
	if not id in SaveStore.state["scenes_heard"]:
		SaveStore.state["scenes_heard"].append(id)
	SaveStore.commit(id)
	Events.scene_finished.emit(id)


func reset() -> void:
	current = ""
	line_index = -1
	waiting_for_choice = false
	held = false
	log_lines.clear()
