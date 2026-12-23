class_name StoryDirector
extends Node
## Owns the chapter scripts, one per region, and answers what the player should do next.

var world: Node
var chapters: Dictionary = {}
var quay: QuayStory:
	get: return chapters["H"]
var rain: RainrootStory:
	get: return chapters["A"]
var after: AfterEnding
var _fog_said: float = -99.0
var _clock: float = 0.0


func _ready() -> void:
	for id: String in world.regions:
		if not ResourceLoader.exists(Data.region(id)["story"]):
			continue
		var c: Chapter = load(Data.region(id)["story"]).new()
		c.world = world
		chapters[id] = c
		add_child(c)
	after = AfterEnding.new()
	after.world = world
	add_child(after)
	Events.scene_finished.connect(_on_scene)
	Events.quest_completed.connect(_on_quest)
	_catch_up.call_deferred()


func _process(delta: float) -> void:
	_clock += delta


static func region_of(quest: String) -> String:
	## Q_A1, B_GA and S_A2 belong to A. Q_00 is the Quay. Everything else happens at Bellwake.
	if quest == "Q_00":
		return "H"
	var letter: String = quest[3] if quest.begins_with("B_") else quest[2]
	return letter if letter in ["A", "B", "C", "D"] else "E"


func allows_stamp() -> bool:
	return quay.allows_stamp()


func at_fog() -> void:
	if _clock - _fog_said > 12.0:
		_fog_said = _clock
		Events.toast.emit(Data.text("fog_turn"))


func on_landed(_region: String) -> void:
	pass


func _on_quest(id: String) -> void:
	if QuestBook.is_open(QuestBook.tracked()) or not QuestBook.tracked().is_empty():
		Events.toast.emit(Data.text("quest_done", [Data.quest_title(id)]))


func _on_scene(id: String) -> void:
	if id == "RADIO_1" and QuestBook.is_done("Q_A3") and Data.max_release() == 1:
		Dialogue.request("R1_END")
	elif id == "R1_END":
		App.push_screen("ending")
	_catch_up()


func _catch_up() -> void:
	## The fourth radio scene opens the northern channel, also after a forced close in between.
	if Dialogue.heard("RADIO_4") and QuestBook.is_open("Q_40"):
		QuestBook.complete("Q_40")


func followed() -> String:
	return QuestBook.tracked() if QuestBook.is_done("Q_00") else "Q_00"


func goal_point() -> Variant:
	return place_of(followed())


func goal_text() -> String:
	return line_of(followed())


func place_of(id: String) -> Variant:
	## Where the next step of a letter happens, or null when it has no place.
	var home: String = region_of(id) if id != "" else ""
	return chapters[home].goal(id) if chapters.has(home) else null


func height_on(home: String) -> float:
	## How high Iri stands on an island. Seen from any other island its letters begin at the bottom.
	return world.player.global_position.y if world.region_now == home else 0.0


func line_of(id: String) -> String:
	## The next step of a letter in words.
	if id == "":
		return ""
	var home: String = region_of(id)
	var own: String = chapters[home].goal_line(id) if chapters.has(home) else ""
	return own if own != "" else Data.quest(id)["next_step"]
