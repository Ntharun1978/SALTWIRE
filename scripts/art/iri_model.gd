class_name IriModel
extends Node3D
## Grey-box Iri. Replaced by the rig in T-030.

func _ready() -> void:
	var k: MeshKit = MeshKit.new()
	k.box(Vector3(0, 0.4, 0), Vector3(0.36, 0.8, 0.26), Art.c("ink"))
	k.box(Vector3(0, 1.05, 0.05), Vector3(0.6, 0.6, 0.36), Art.vermilion(), null, 0.6)
	k.ball(Vector3(0, 1.48, 0), Vector3(0.16, 0.18, 0.16), Art.c("skin"))
	k.ring(Vector3(0, 1.05, 0.28), Vector3.BACK, 0.15, 0.05, Art.c("brass"))
	add_child(k.node())


func cue(_clip: String) -> void:
	pass


func animate(_p: Node, _delta: float) -> void:
	pass
