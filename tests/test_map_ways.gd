extends Node
## The ways the chart draws can really be gone: a bot that knows only the route reaches every goal.

var bot: TestBot = TestBot.new()
var way: WayBot = WayBot.new(bot)


func _ready() -> void:
	add_child(bot)


func _go(id: String, area: String, from_quay: bool = false) -> String:
	await way.begin(id, area, from_quay)
	var goal: Vector3 = App.world.tracked_point()
	var r: WayRoute = way.way()
	var why: String = "" if r.whole else "ends %.0f m short, at %s" % [r.rest(), Geo.from_world(r.points[-1] if r.is_real() else Vector3.ZERO)]
	if why == "":
		why = await way.follow(r, goal)
	if why == "" and (bot.p.global_position if bot.p.skiff == null else App.world.skiff.global_position).distance_to(goal) > 6.0:
		why = "stopped at %s, goal %s" % [Geo.from_world(bot.p.global_position), Geo.from_world(goal)]
	bot.stop()
	return "" if why == "" else "%s: %s" % [id, why]


func _all(ids: Array, area: String) -> String:
	var bad: PackedStringArray = []
	for id: String in ids:
		var why: String = await _go(id, area)
		if why != "":
			bad.append(why)
	return " | ".join(bad)


func test_every_way_on_rainroot() -> String:
	return await _all(["Q_A1", "S_A1", "S_A2", "B_MA", "Q_A2", "B_GA", "Q_A3"], "rainroot")


func test_every_way_on_the_kiln() -> String:
	return await _all(["Q_B1", "S_B1", "B_MB", "Q_B2", "Q_B3"], "kiln")


func test_every_way_on_the_fold() -> String:
	return await _all(["Q_C1", "S_C1", "B_MC", "Q_C2", "S_C2", "B_GC", "Q_C3"], "fold")


func test_every_way_on_the_deep() -> String:
	return await _all(["Q_D1", "S_D1", "S_D2", "B_MD", "Q_D2", "B_GD", "Q_D3"], "deep")


func test_every_way_on_bellwake() -> String:
	return await _all(["Q_41", "Q_42", "Q_43"], "bellwake")


func test_the_way_from_the_square_to_each_island() -> String:
	## Down to the dock, over the canal, across the sea and up to the first letter.
	var bad: PackedStringArray = []
	for pair: Array in [["Q_A1", "rainroot"], ["Q_B1", "kiln"], ["Q_C1", "fold"], ["Q_D1", "deep"], ["Q_42", "bellwake"]]:
		var why: String = await _go(pair[0], pair[1], true)
		if why != "":
			bad.append(why)
	return " | ".join(bad)


func test_a_skiff_left_at_sea_is_called_to_the_dock() -> String:
	## Iri swam ashore or was washed up, and the skiff still floats where she left it.
	var bad: PackedStringArray = []
	for at: Array in [["Q_A1", "rainroot", true, Vector3(-150, 0, -40)], ["Q_B1", "kiln", false, Vector3(200, 0, -300)]]:
		await way.begin(at[0], at[1], at[2])
		App.world.skiff.moor(at[3], 1.0)
		await bot.frames(10)
		# From Kiln Sound back to the square, so that this way needs the skiff too.
		var goal: Vector3 = App.world.tracked_point() if at[2] else Data.point("quay", "SPAWN")
		var r: WayRoute = App.world.nav.find_now(goal)
		var why: String = "there is no way" if not r.whole else await way.follow(r, goal)
		if why != "":
			bad.append("%s: %s" % [at[1], why])
		bot.stop()
	return " | ".join(bad)


func test_the_samples_match_the_ground() -> String:
	## Fails when an island was rebuilt and tools/bake_ways.sh was not run again.
	bot.regions = []
	bot.up_to = 5
	await bot.start("ways", ["Q_00"], Data.point("quay", "SPAWN"))
	# The town rises from the sea only once the whistle has been answered.
	SaveStore.state["puzzle"]["bell_reply"] = true
	App.leave_world()
	App.enter_world()
	await bot.frames(6)
	App.world.player.process_mode = Node.PROCESS_MODE_DISABLED
	var bad: PackedStringArray = []
	for id: String in App.world.regions:
		var area: String = Data.area_of(id)
		var m: WayMap = load("res://data/ways_%s.res" % area)
		App.world.player.global_position = Data.point(area, "DOCK") + Vector3.UP * 0.2
		await bot.frames(6)
		var space: PhysicsDirectSpaceState3D = bot.get_viewport().world_3d.direct_space_state
		var off: int = 0
		var tried: int = 0
		for n: int in range(0, m.spots.size(), 23):
			var p: Vector3 = m.spots[n]
			tried += 1
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 1.5, 1))
			off += int(hit.is_empty() or absf(hit["position"].y - p.y) > 0.9)
		if off > tried * 0.03:
			bad.append("%s: %d of %d samples lie off the ground" % [area, off, tried])
	App.world.player.process_mode = Node.PROCESS_MODE_INHERIT
	bot.stop()
	return " | ".join(bad)
