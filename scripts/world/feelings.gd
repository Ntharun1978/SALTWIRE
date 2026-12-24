class_name Feelings
extends Node
## Gives everybody in a conversation the face that fits the line being spoken. data/moods.json holds one entry for each line:
## the mood of whoever speaks and, after a slash, of whoever listens.

const NEAR: float = 12.0
## How a listener looks when the entry names only the speaker's mood.
const REPLY: Dictionary = {"glad": "soft", "laugh": "glad", "wry": "soft", "worry": "worry", "sad": "soft", "grave": "worry", "stern": "worry", "soft": "soft", "startled": "startled"}

var world: Node


func _ready() -> void:
	Events.line_shown.connect(_on_line)
	Events.scene_finished.connect(func(_id: String) -> void: _calm())
	Events.boss_changed.connect(func(b: Node) -> void:
		if b != null:
			_iri().moment("startled", 1.1))
	Events.encounter_ended.connect(func(_id: String, result: String) -> void: _iri().moment("soft" if result == "won" else "worry", 3.0))


static func of(scene: String, line: int) -> PackedStringArray:
	## The moods of the speaker and the listener. `line` counts every line of the scene, also those that are left out.
	var all: PackedStringArray = str(Data.file("moods").get(scene, "")).split(" ", false)
	if line < 0 or line >= all.size():
		return ["calm", "calm"]
	var says: String = all[line].get_slice("/", 0)
	var hears: String = all[line].get_slice("/", 1) if "/" in all[line] else str(REPLY.get(says, "calm"))
	return [says if says != "" else "calm", hears]


static func show_on(face: FaceModel, mood: String, words: String) -> void:
	## Empty `words` for somebody who listens.
	face.feel(mood)
	face.say(words)


func _iri() -> IriLoose:
	return (world.player.visual as IriModel).anim.loose


func _on_line(who: String, text: String) -> void:
	if not is_inside_tree() or Dialogue.current == "" or world.player == null:
		return
	var line: Array = Dialogue.lines[Dialogue.line_index]
	var moods: PackedStringArray = of(Dialogue.current, Data.scene(Dialogue.current)["lines"].find(line))
	_iri().talk_mood = moods[0 if who == "Iri" else 1]
	(world.player.visual as IriModel).face.say(text if who == "Iri" else "")
	for n: Npc in _company():
		show_on(n.model.face, moods[0 if n.who == who else 1], text if n.who == who else "")


func _company() -> Array[Npc]:
	## Everybody near by who has a line in this scene.
	var out: Array[Npc] = []
	for n: Npc in get_tree().get_nodes_in_group("people"):
		if n.global_position.distance_to(world.player.global_position) < NEAR and Dialogue.lines.any(func(l: Array) -> bool: return l[0] == n.who):
			out.append(n)
	return out


func _calm() -> void:
	if not is_inside_tree() or world.player == null:
		return
	_iri().talk_mood = "calm"
	(world.player.visual as IriModel).face.hush()
	for n: Npc in get_tree().get_nodes_in_group("people"):
		n.model.face.hush()
