class_name StageIri
extends Node3D
## Iri in a staged ending. The real one stays at the desk, so nothing about her place or her save can go wrong.

class Mover:
	var sprinting: bool = false


class Hands:
	var id: String = "spool"
	var swing: Dictionary = {}
	var swing_kind: String = "chain"
	var chain: int = 0
	func weapon() -> String:
		return id


class Acting extends IriAnim:
	## The ordinary animation, with a bench to sit on.
	var part: String = "stand"
	func _choose(_p: Node) -> String:
		return part
	func _fill(p: Node, delta: float) -> void:
		super(p, delta)
		if mode == "sit":
			PersonClips._sit(goal, time)


var state: int = Player.State.GROUND
var velocity: Vector3 = Vector3.ZERO
var state_time: float = 0.0
var idle_time: float = 0.0
var world: Node = null
var mover: Mover = Mover.new()
var combat: Hands = Hands.new()
var model: IriModel
var _part: String = "stand"


func _ready() -> void:
	model = IriModel.new()
	add_child(model)
	model.anim = Acting.new(model, model.rig)
	play(_part)


func is_on_floor() -> bool:
	return true


func play(part: String) -> void:
	## stand, talk, sit or skiff.
	_part = part
	if model != null:
		(model.anim as Acting).part = part


func _process(delta: float) -> void:
	state_time += delta
	idle_time += delta
	model.animate(self, delta)
