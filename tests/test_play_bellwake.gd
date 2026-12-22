extends Node
## Bellwake from the first whistle to the hall door, and the rules that keep it hidden, kind and safe.

var bot: TestBot = TestBot.new()
var route: BellwakeRoute = BellwakeRoute.new(bot)


func _ready() -> void:
	add_child(bot)


func _relaunch() -> void:
	## As if the app was closed after its last save: only the file on disk survives.
	bot.release()
	App.world.safe_autosave()
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(12)


func _done(why: String) -> String:
	bot.stop()
	return why


func test_from_the_reply_to_the_hall_door_with_relaunches() -> String:
	await route.begin("bell_route")
	await route.afloat(Data.origin("bellwake") + Geo.to_world(-30, -250))
	for stage: String in ["reply", "land", "medicine", "market", "platform", "hear_teo", "cable", "flue", "glide", "rope", "lamp", "top", "door"]:
		var began: float = float(SaveStore.state["playtime_s"])
		var why: String = await Callable(route, stage).call()
		if why != "":
			return _done(stage + ": " + why)
		print("  %s took %.0f s" % [stage, float(SaveStore.state["playtime_s"]) - began])
		# The skiff has no saved place of its own, so a relaunch at sea starts from the last dry one.
		await bot.seconds(0.5)
		if stage not in ["reply", "platform"]:
			var before: Vector3 = bot.p.global_position
			await _relaunch()
			if bot.p.global_position.distance_to(before) > 3.0:
				return _done("%s: the relaunch moved Iri from %s to %s" % [stage, Geo.from_world(before), Geo.from_world(bot.p.global_position)])
	var ok: bool = QuestBook.is_open("B_BF") and QuestBook.has_post("POST_E0") and QuestBook.has_post("POST_E1")
	return _done("" if ok else "the final encounter is not open")
