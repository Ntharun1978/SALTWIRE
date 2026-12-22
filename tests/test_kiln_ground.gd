extends Node
## The shape of Kiln Sound: every point stands on something, and no slope lets Iri walk round a gate.

var bot: TestBot = TestBot.new()


func _ready() -> void:
	bot.regions = ["H", "B"]
	bot.up_to = 5
	add_child(bot)


func test_every_point_has_ground() -> String:
	await bot.start("kiln_ground", ["Q_00"])
	bot.p.place(Data.point("kiln", "DOCK") + Vector3.UP * 0.1, 0.0)
	await bot.frames(4)
	var bad: Array[String] = []
	for id: String in Data.file("layout_r1")["kiln"]:
		var at: Vector3 = Data.point("kiln", id)
		var hit: Dictionary = App.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 1.6, 1))
		if hit.is_empty() or absf(hit["position"].y - at.y) > 0.7:
			bad.append("%s %.2f" % [id, App.world.ground_height(at) - at.y])
	bot.stop()
	return "" if bad.is_empty() else "off the ground: " + ", ".join(bad)


func _flood(from: String, shut: Array) -> Dictionary:
	## Everywhere Iri can get on foot from a point: gentle slopes, short jumps and any drop. Shut gates are walls.
	var t: Terrain = App.world.regions["B"].terrain
	var start: Array = Data.file("layout_r1")["kiln"][from]
	var seen: Dictionary = {Vector2i(start[0], start[1]): true}
	var open: Array = seen.keys()
	var walls: Array = shut.map(func(id: String) -> Vector3: return Terrain.site(id, "kiln"))
	var height: Callable = func(c: Vector2i) -> float: return t.height_at(Data.origin("kiln") + Geo.to_world(c.x, c.y))
	var firm: Callable = func(c: Vector2i) -> bool: return t.slope_at(Data.origin("kiln") + Geo.to_world(c.x, c.y)) < 43.0
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		var h: float = height.call(c)
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]:
			var n: Vector2i = c + step
			if seen.has(n) or absi(n.x) > 250 or absi(n.y) > 250 or not firm.call(n):
				continue
			var up: float = height.call(n) - h
			if height.call(n) < -0.5 or up > 1.15 or (step.length() < 1.5 and up > 0.95):
				continue
			var at: Vector3 = Data.origin("kiln") + Geo.to_world(n.x, n.y)
			if walls.any(func(w: Vector3) -> bool: return Geo.flat_distance(at, w) < 6.0):
				continue
			seen[n] = true
			open.append(n)
	return seen


func _reached(seen: Dictionary, id: String) -> bool:
	var q: Array = Data.file("layout_r1")["kiln"][id]
	for dx: int in range(-2, 3):
		for dy: int in range(-2, 3):
			if seen.has(Vector2i(roundi(q[0]) + dx, roundi(q[1]) + dy)):
				return true
	return false


func test_gates_cannot_be_walked_around() -> String:
	await bot.start("kiln_ground", ["Q_00"])
	var a: Dictionary = _flood("POST_B0", ["CART_GATE", "UPPER_GATE", "WEIR"])
	var b: Dictionary = _flood("BOWLS", ["UPPER_GATE", "WEIR"])
	var c: Dictionary = _flood("GB_PAD", [])
	bot.stop()
	for id: String in ["RUMI", "FORGE", "VENT_RING", "MB_PAD", "CART", "LOOKOUT", "DISC_SINGING_SAND", "DISC_CRACKED_LENS", "TUNNEL_END", "STONES_START"]:
		if not _reached(a, id):
			return id + " cannot be reached on foot"
	for id: String in ["BOWLS", "POST_B1", "DISC_KILN_RIM", "GB_ARENA"]:
		if _reached(a, id):
			return id + " is open before the cart goes up"
	if _reached(b, "POST_B1") or not _reached(b, "NURSERY"):
		return "the bowl rooms lead to the wrong places"
	if not _reached(c, "GB_ARENA") or not _reached(c, "HEAT_1") or not _reached(c, "RAMP_END"):
		return "the chamber does not connect to the vents and the glass road"
	return "the kiln rim needs no Heatstep" if _reached(c, "DISC_KILN_RIM") else ""
