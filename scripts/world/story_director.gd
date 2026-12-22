class_name StoryDirector
extends Node
## Owns the two chapter scripts and answers what the player should do next.

var world: Node
var quay: QuayStory
var rain: RainrootStory
var _fog_said: float = -99.0
var _clock: float = 0.0


func _ready() -> void:
	quay = QuayStory.new()
	quay.world = world
	add_child(quay)
	rain = RainrootStory.new()
	rain.world = world
	add_child(rain)
	Events.scene_finished.connect(_on_scene)
	Events.quest_completed.connect(_on_quest)


func _process(delta: float) -> void:
	_clock += delta


func allows_stamp() -> bool:
	return QuestBook.is_done("Q_00") or quay.step() >= QuayStory.STAMP


func at_fog() -> void:
	if _clock - _fog_said > 12.0:
		_fog_said = _clock
		Events.toast.emit(Data.text("fog_turn"))


func on_landed(_region: String) -> void:
	pass


func _on_quest(id: String) -> void:
	if QuestBook.is_open(QuestBook.tracked()) or not QuestBook.tracked().is_empty():
		Events.toast.emit(Data.text("quest_done", [Data.quest(id)["title"]]))


func _on_scene(id: String) -> void:
	if id == "RADIO_1" and QuestBook.is_done("Q_A3") and Data.max_release() == 1:
		Dialogue.request("R1_END")
	elif id == "R1_END":
		App.push_screen("ending")


func goal_point() -> Variant:
	var id: String = QuestBook.tracked()
	if id == "" and not QuestBook.is_done("Q_00"):
		id = "Q_00"
	if id == "":
		return null
	return quay.goal() if id == "Q_00" else rain.goal(id)


func goal_text() -> String:
	var id: String = QuestBook.tracked()
	if not QuestBook.is_done("Q_00"):
		return Data.text("q00_goal_%d" % quay.step())
	if id == "":
		return ""
	var own: String = rain.goal_line(id)
	return own if own != "" else Data.quest(id)["next_step"]
