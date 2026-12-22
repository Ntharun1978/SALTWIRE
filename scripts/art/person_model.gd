class_name PersonModel
extends Node3D
## Grey-box townsperson. Replaced in T-030.

static func make(_look: Dictionary) -> PersonModel:
	return PersonModel.new()


func _ready() -> void:
	var k: MeshKit = MeshKit.new()
	k.box(Vector3(0, 0.45, 0), Vector3(0.36, 0.9, 0.28), Art.c("ink"))
	k.box(Vector3(0, 1.1, 0), Vector3(0.5, 0.6, 0.32), Art.c("apron"))
	k.ball(Vector3(0, 1.58, 0), Vector3(0.15, 0.18, 0.15), Art.c("skin_c"))
	add_child(k.node())


func play(_clip: String) -> void:
	pass


func look_at_point(_p: Vector3) -> void:
	pass
