extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func test_never_passes_through_a_wall() -> String:
	await bot.start("cam", ["Q_00"], Data.point("quay", "SPAWN"))
	var lap: Array = [[0, -4], [9, 0], [9, 6], [3, 6], [-3, 5.5], [-5, 2], [-5, -9], [14, -9], [14, 10], [12.6, -4], [0, -10]]
	var space: PhysicsDirectSpaceState3D = App.world.get_world_3d().direct_space_state
	for q: Array in lap:
		var goal: Vector3 = Geo.to_world(q[0], q[1], 3)
		for i: int in 420:
			if Geo.flat_distance(goal, bot.p.global_position) < 1.0:
				break
			bot.steer(goal - bot.p.global_position)
			Look.add(Vector2(sin(i * 0.05) * 4.0, cos(i * 0.03) * 1.5))
			await bot.frames(1)
			var eye: Vector3 = bot.p.camera.cam.global_position
			var head: Vector3 = bot.p.global_position + Vector3.UP * 1.3
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(head, eye, 1))
			if not hit.is_empty() and hit["position"].distance_to(eye) > 0.05:
				bot.stop()
				return "a wall is between Iri and the camera at %s" % Geo.from_world(eye)
	bot.stop()
	return ""


func test_recentres_only_after_a_pause() -> String:
	await bot.start("cam", ["Q_00"], Data.point("quay", "SPAWN"))
	Look.add(Vector2(60, 0))
	await bot.frames(2)
	var turned: float = bot.p.camera.yaw
	Input.action_press("move_right")
	await bot.seconds(1.0)
	if absf(angle_difference(turned, bot.p.camera.yaw)) > 0.02:
		return "it moved before 1.5 s"
	bot.release()
	bot.stop()
	return ""
