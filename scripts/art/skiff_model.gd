class_name SkiffModel
extends Node3D
## Grey-box skiff.

func _ready() -> void:
	var k: MeshKit = MeshKit.new()
	k.box(Vector3(0, 0.15, 0), Vector3(1.5, 0.6, 3.8), Art.c("wood"))
	k.box(Vector3(0, 2.0, -0.4), Vector3(0.12, 3.6, 0.12), Art.c("wood_dark"))
	k.sheet(Vector3(0, 0.8, -0.3), Vector3(0, 0.8, 1.6), Vector3(0, 3.6, -0.3), Vector3(0, 3.6, -0.3), Art.c("cream"))
	add_child(k.node())


func set_sail(_open: float, _speed: float) -> void:
	pass
