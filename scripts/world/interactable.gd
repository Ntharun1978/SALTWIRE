class_name Interactable
extends Node3D
## A spot where Step does something. The owner passes what to do and when it is available.

signal used(player: Node)

var label_key: String = "step_use"
var radius: float = 2.2
var height: float = 2.0
var priority: int = 0
## Answered from the tiller of the skiff instead of on foot, such as a buoy.
var afloat: bool = false
## Stays available during a fight, such as Release.
var in_combat: bool = false
var enabled: Callable = Callable()


static func make(key: String, reach: float, action: Callable, when: Callable = Callable()) -> Interactable:
	var i: Interactable = Interactable.new()
	i.label_key = key
	i.radius = reach
	i.enabled = when
	if action.is_valid():
		i.used.connect(func(_p: Node) -> void: action.call())
	return i


func _ready() -> void:
	add_to_group("interact")


func is_usable() -> bool:
	return is_visible_in_tree() and (not enabled.is_valid() or enabled.call())


func use(player: Node) -> void:
	used.emit(player)
