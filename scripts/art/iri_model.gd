class_name IriModel
extends Node3D
## Iri Sen. Body in iri_body, motion in iri_anim, cape in iri_cape, weapons in iri_arms.

var rig: HumanRig
var pose: Pose = Pose.new()
var skin_mesh: MeshInstance3D


func _ready() -> void:
	var body: IriBody = IriBody.new()
	rig = body.build()
	add_child(rig)
	skin_mesh = rig.dress(body.kit, Art.own("figure"))
	set_meta("triangles", body.kit.triangles())
	rig.hold(pose)


func cue(_clip: String) -> void:
	pass


func animate(_p: Node, _delta: float) -> void:
	pass
