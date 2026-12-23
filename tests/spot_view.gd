extends RefCounted
## What a player sees at a place that ViewWatch reported. See tools/spots.sh

static func show_spot(sets: Array[Node], n: int) -> void:
	var v: PackedFloat64Array = OS.get_environment("SPOTS").split(";")[n - 1].split_floats(",")
	var views: Node = sets.filter(func(s: Node) -> bool: return s.has_method("town"))[0]
	await views.town()
	App.world.player.camera.shot = {}
	App.world.player.place(Geo.to_world(v[0], v[1], v[2] + 0.1), 0.0)
	App.world.player.camera.shot = {"from": Geo.to_world(v[3], v[4], v[5]), "look": Geo.to_world(v[0], v[1], v[2] + 1.3)}
	for i: int in 90:
		await App.get_tree().physics_frame
	App.pop_all()
