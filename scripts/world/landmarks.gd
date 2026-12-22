class_name Landmarks
extends Node3D
## Grey-box silhouettes of islands that are not built yet, each with a light.

func _ready() -> void:
	for id: String in Data.file("presentation_r1")["landmarks"]:
		if App.world.regions.has(id):
			continue
		var at: Array = Data.file("presentation_r1")["landmarks"][id]["at"]
		var k: MeshKit = MeshKit.new()
		k.box(Vector3(0, 30, 0), Vector3(120, 60, 120), Art.c("rock"), null, 0.4)
		var n: MeshInstance3D = k.node(null, false)
		add_child(n)
		n.global_position = Geo.to_world(at[0], at[1])
