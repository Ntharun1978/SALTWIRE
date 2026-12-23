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
