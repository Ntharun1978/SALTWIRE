class_name DecisionDesk
extends Node3D
## The desk under the carousel after the fight. Opens the decision, and starts the staged ending once it is confirmed.

var hall: SortingHall
var spot: Interactable
var _asked: bool = false


static func make(in_hall: SortingHall) -> DecisionDesk:
	var d: DecisionDesk = DecisionDesk.new()
	d.hall = in_hall
	return d


func _ready() -> void:
	position = SortingHall.local("DESK") + Vector3(0, 0, 0.9)
	spot = Interactable.make("step_desk", 2.6, open, is_free)
	spot.priority = 2
	add_child(spot)


func is_free() -> bool:
	return Decision.is_ready() and hall.registrar.state == Boss.State.DORMANT and App.world.boss == null and not App.has_screen("decision")


func _process(_delta: float) -> void:
	# The Registrar speaks first, once, when Iri comes back to the desk.
	if not _asked and is_free() and hall.inside and Geo.flat_distance(App.world.player.global_position, global_position) < 9.0:
		_asked = true
		Dialogue.request("Q50_DESK" if Decision.chosen() == "" else "Q50_AGAIN")


func open() -> void:
	App.push_screen("decision", {"chosen": _choose})


func _choose(id: String) -> void:
	## The screen has asked twice by now. Nothing happens unless the voyage could be saved first.
	if Decision.confirm(id):
		App.world.story.after.play_ending()
	else:
		Events.toast.emit(Data.text("save_failed_note"))
