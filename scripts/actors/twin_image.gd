class_name TwinImage
extends Node3D
## The hare that is only a projection. It has no weight, no shadow and no footprints, and it cannot hurt anyone.

var twins: CinderTwins
var model: HareModel
var _gone: float = 0.0


func _ready() -> void:
	add_to_group("hittable")
	model = HareModel.make(true)
	add_child(model)


func clasp_point() -> Vector3:
	return global_position + Basis(Vector3.UP, rotation.y) * Vector3(0, 1.1, -0.4)


func frame_point() -> Vector3:
	return clasp_point()


func hit_radius() -> float:
	return 1.2


func is_lockable() -> bool:
	return twins.is_lockable() and model.visible


func take_hit(_damage: float, _from: Vector3) -> void:
	_gone = 1.3
	model.visible = false
	twins.on_image_hit()


func tick(delta: float, wanted: bool) -> void:
	_gone = maxf(_gone - delta, 0.0)
	model.visible = wanted and _gone <= 0.0
