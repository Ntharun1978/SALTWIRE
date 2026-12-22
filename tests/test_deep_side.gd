extends Node
## Lantern Deep: both side stories, hidden places, camps and posts.

var bot: TestBot = TestBot.new()


func _ready() -> void:
	bot.regions = ["H", "D"]
	bot.up_to = 5
	add_child(bot)


func deep(id: String) -> Vector3:
	return Data.point("deep", id)


func island() -> RegionDeep:
	return App.world.regions["D"]


func at(e: float, n: float, up: float = 0.0) -> Vector3:
	return Data.origin("deep") + Geo.to_world(e, n, up)


func _stages(done: Array, start: Vector3, stages: Array, before: Callable = Callable()) -> String:
	await bot.start("deep_side", done, start)
	if before.is_valid():
		before.call()
	App.world.fights._awake = {"D_SHORE_cleared": true, "D_POOLS_cleared": true, "D_WEST_cleared": true}
	var route: DeepRoute = DeepRoute.new(bot)
	for s: String in stages:
		var why: String = await Callable(route, s).call()
		if why != "":
			bot.stop()
			return s + ": " + why
	bot.stop()
	return ""


func test_low_road() -> String:
	return await _stages(["Q_00"], deep("HALL"), ["tide_path"], func() -> void: QuestBook.set_puzzle("d1_step", 2))


func test_a_lamp_for_one_person() -> String:
	return await _stages(["Q_00"], deep("POST_D0") + Geo.to_world(2, 1, 0), ["omi"])


func test_model_boats() -> String:
	return await _stages(["Q_00", "Q_D1", "B_MD"], at(96, 133, 2.6), ["boats"])


func test_shade_opens_the_breathing_cave() -> String:
	return await _stages(["Q_00", "Q_D1", "B_MD", "Q_D2", "B_GD"], at(-110, 113, 3.2), ["shade_cave"])


func test_shade_is_needed() -> String:
	await bot.start("deep_rules", ["Q_00"], deep("SHADE_BEAM") + Geo.to_world(0.4, 1.4, 0.2))
	await bot.tap("thread")
	await bot.seconds(1.5)
	var open: bool = island().mirror_wall.is_open
	bot.stop()
	return "the wall opened without Shade" if open else ""


func test_two_open_discoveries() -> String:
	for q: Array in [["DISC_REEF_SHELF", at(105, 38, 16.8)], ["DISC_BRASS_EYELID", at(-164, -66, 2)]]:
		await bot.start("deep_rules", ["Q_00"], q[1])
		App.world.fights._awake = {"D_SOUTH_cleared": true}
		var why: String = await bot.walk_path([deep(q[0]) + Geo.flat(q[1] - deep(q[0])).normalized() * 1.7], 0.7)
		if why == "":
			why = await RouteBot.new(bot).use("step_look")
		var found: bool = QuestBook.has_discovery(q[0])
		bot.stop()
		if why != "" or not found:
			return "%s: %s" % [q[0], why]
	return ""


func test_every_point_has_a_floor() -> String:
	await bot.start("deep_rules", ["Q_00"], deep("DOCK"))
	await bot.frames(4)
	var space: PhysicsDirectSpaceState3D = bot.p.get_world_3d().direct_space_state
	var bad: PackedStringArray = []
	for id: String in Data.file("layout_r1")["deep"]:
		var p: Vector3 = deep(id)
		if id == "OMI_WINDOW":
			p += island().booth_line() * 1.0
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0, 1)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or absf(hit["position"].y - p.y) > 0.9:
			bad.append("%s %s" % [id, "none" if hit.is_empty() else "%.1f" % (hit["position"].y - p.y)])
	bot.stop()
	return ", ".join(bad)


func test_camps_can_be_freed() -> String:
	for id: String in ["D_POOLS", "D_WEST", "D_SOUTH", "D_REEF"]:
		var camp: Dictionary = Data.file("fights_r1")["camps"].filter(func(c: Dictionary) -> bool: return c["id"] == id)[0]
		await bot.start("deep_rules", ["Q_00"], at(camp["at"][0] + 6, camp["at"][1] - 6, 9))
		for other: Dictionary in Data.file("fights_r1")["camps"]:
			App.world.fights._awake[other["id"] + "_cleared"] = true
		for c: Creature in App.world.fights.creatures:
			c.queue_free()
		await bot.frames(2)
		for entry: Array in camp["creatures"]:
			App.world.fights.add_creature(entry[0], App.world.fights._camp_point(camp, entry), id)
		var free: bool = await CampPilot.new(bot).play(75.0)
		var health: float = bot.p.health
		var left: int = App.world.fights.creatures.filter(func(c: Creature) -> bool: return not c.is_released()).size()
		bot.stop()
		if not free:
			return "%s: %d left, health %.0f" % [id, left, health]
	return ""


func test_posts_and_travel() -> String:
	await bot.start("deep_rules", ["Q_00", "Q_D1", "B_MD"], deep("POST_D0") + Geo.to_world(1.2, 0.8, 0.2))
	var route: DeepRoute = DeepRoute.new(bot)
	for id: String in ["POST_D0", "POST_D1"]:
		bot.p.place(deep(id) + Geo.to_world(-0.6, 1.4, 0.2), 0.0)
		await bot.seconds(0.6)
		var why: String = await route.use("step_stamp")
		if why != "":
			bot.stop()
			return id + ": " + why
	await bot.seconds(5.5)
	for id: String in ["POST_D0", "POST_H0", "POST_D1"]:
		if not await Travel.go_to_post(id):
			var no: String = Travel.blocked_reason(id)
			bot.stop()
			return "travel to %s was refused: %s" % [id, no]
		await bot.seconds(1.0)
		if Geo.flat_distance(bot.p.global_position, Travel.pad(id)) > 3.0 or not bot.p.is_on_floor():
			var where: Vector3 = Geo.from_world(bot.p.global_position)
			bot.stop()
			return "landed at %s for %s" % [where, id]
	bot.stop()
	return ""
