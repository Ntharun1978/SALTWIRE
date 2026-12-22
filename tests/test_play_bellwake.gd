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


func test_the_town_is_hidden_until_the_reply_and_stays_open_after_a_relaunch() -> String:
	await route.begin("bell_hidden")
	var middle: Vector3 = route.region.middle()
	var outlines: int = App.world.map_outlines().size()
	if App.world.region_at(middle) == "E" or Travel.posts().has("POST_E0") or route.region.town.visible or route.region.awake:
		return _done("something of the town shows before the reply")
	await route.afloat(route.e(-30, -178))
	if route.region.turn_back(App.world.skiff.global_position) != Vector3.ZERO:
		return _done("the fog turns the skiff away at the buoys")
	await route.afloat(route.e(0, -110))
	if route.region.turn_back(App.world.skiff.global_position) == Vector3.ZERO:
		return _done("the fog lets a skiff in without a reply")
	route.region.reveal.reply(0)
	await bot.seconds(20.0)
	for again: int in 2:
		if App.world.region_at(middle) != "E" or not Travel.posts().has("POST_E0") or not route.region.town.visible or App.world.map_outlines().size() != outlines + 1:
			return _done("the town is not open after the reply (round %d)" % again)
		if route.region.reveal.beat != BellReveal.Beat.DONE or route.region.turn_back(route.e(0, -110)) != Vector3.ZERO:
			return _done("the fog is still there (round %d)" % again)
		await _relaunch()
	return _done("")


func test_the_other_answer_and_a_relaunch_half_way_through_the_platform() -> String:
	await route.begin("bell_boat", ["Q_41"], {"bell_reply": true})
	route.answer = 1
	await route.stand(route.e(0, 57, 1.2))
	var why: String = await route.platform(1)
	if why == "":
		await _relaunch()
		why = "" if route.region.brace.done() == 1 else "the first lashing was lost"
	if why == "": why = await route.platform(3)
	if why == "": why = await route.hear_teo()
	if why == "" and (BellwakeStory.answer_scene() != "Q42_BOAT" or not SaveStore.state["choices"].has("C_APOLOGY") or not Dialogue.heard("Q42_BOAT") or Dialogue.heard("Q42_SEAT")):
		why = "the answer was not kept: %s" % [SaveStore.state["choices"]]
	return _done(why)


func _fall(from: Vector3, way: Vector3) -> String:
	## Walk off a ledge and come to rest, on wood, in the net or in the water.
	var p: Player = bot.p
	var health: float = p.combat.health
	await route.stand(from)
	for i: int in 60 * 5:
		bot.steer(way)
		await bot.frames(1)
		if p.global_position.y < from.y - 3.0:
			break
	bot.halt()
	for i: int in 60 * 6:
		await bot.frames(1)
		if p.is_on_floor() or p.state == Player.State.SWIM:
			break
	await bot.frames(20)
	if p.global_position.y > from.y - 3.0:
		return "Iri did not fall from %s" % Geo.from_world(from)
	return "" if p.combat.health >= health and p.state != Player.State.DOWN else "the fall from %s hurt" % Geo.from_world(from)


func test_falls_are_safe_and_two_misses_bring_help() -> String:
	await route.begin("bell_falls", ["Q_41", "Q_42"], {"bell_reply": true, "bell_ledge": 1})
	route.climb.best = 1
	for spot: Array in [[1, Vector3.BACK], [3, Vector3.LEFT]]:
		route.climb.best = spot[0]
		route.climb.misses = 0
		QuestBook.set_puzzle("bell_misses", 0)
		for i: int in 2:
			if route.climb.helped(spot[0]):
				return _done("help came before the second miss on ledge %d" % spot[0])
			var why: String = await _fall(route.climb.top_of(spot[0]), spot[1])
			if why != "":
				return _done(why)
		if not route.climb.helped(spot[0]):
			return _done("no help after two misses on ledge %d (%d counted)" % [spot[0], route.climb.misses])
	# The rope crew takes Iri back up to where she was.
	var story: BellwakeStory = App.world.story.chapters["E"]
	await route.stand(story.haul_spot() + Vector3(-1.0, 0, 0.6))
	var stuck: String = await route.help.use("step_haul")
	if stuck != "":
		return _done(stuck)
	if not await route.help.wait_for(func() -> bool: return not route.climb.riding and route.climb.ledge_at(bot.p.global_position) == 3, 9.0):
		return _done("the crew left Iri at %s" % Geo.from_world(bot.p.global_position))
	# The searchlight: twice caught, then a sail hangs in its way.
	route.climb.best = 5
	route.climb.misses = 0
	QuestBook.set_puzzle("bell_misses", 0)
	for i: int in 2:
		await route.stand(route.e(-4, 80, 36.6))
		if not await route.help.wait_for(func() -> bool: return route.climb.riding, 4.0):
			return _done("the light never found Iri in the open")
		await route.help.wait_for(func() -> bool: return not route.climb.riding, 4.0)
	return _done("" if route.climb.helped(5) and route.climb.eye.is_blocked() else "no sail after being caught twice")


func test_the_ladders_and_the_lift_work_both_ways() -> String:
	await route.begin("bell_lift", ["Q_41", "Q_42"], {"bell_reply": true, "bell_ledge": 6, "bell_lift": true})
	for up: bool in [true, false]:
		var from: Vector3 = route.pt("LIFT_LOW" if up else "LIFT_TOP")
		var to: Vector3 = route.pt("LIFT_TOP" if up else "LIFT_LOW")
		await route.stand(from + Vector3(-1.6, 0, 0))
		var why: String = await route.help.use("step_ride")
		if why != "":
			return _done(why)
		await bot.seconds(1.0)
		if not await route.help.wait_for(func() -> bool: return not route.climb.riding and bot.p.is_on_floor(), 16.0):
			return _done("the lift never arrived")
		if bot.p.global_position.distance_to(to) > 4.0:
			return _done("the lift ended at %s" % Geo.from_world(bot.p.global_position - Data.origin("bellwake")))
	return _done("")


func test_every_place_has_a_floor_and_both_posts_can_be_reached() -> String:
	await route.begin("bell_floor", ["Q_41", "Q_42", "Q_43"], {"bell_reply": true, "bell_lift": true})
	await route.stand(route.pt("DOCK"))
	var bad: PackedStringArray = []
	for id: String in Data.file("layout_r1")["bellwake"]:
		if id.begins_with("BUOY") or id == "BF_ARENA":
			continue
		var at: Vector3 = route.pt(id)
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.8, at + Vector3.DOWN * 0.8, 1)
		var hit: Dictionary = bot.p.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or absf(hit["position"].y - at.y) > 0.12:
			bad.append(id)
	if not bad.is_empty():
		return _done("no floor at " + ", ".join(bad))
	for post: String in ["POST_E0", "POST_E1"]:
		QuestBook.add_post(post)
	for post: String in ["POST_E1", "POST_E0"]:
		if not await Travel.go_to_post(post):
			return _done("%s refused: %s" % [post, Travel.blocked_reason(post)])
		await bot.seconds(4.0)
		if bot.p.global_position.distance_to(Travel.pad(post)) > 6.0:
			return _done("travel to %s ended at %s" % [post, Geo.from_world(bot.p.global_position)])
	for ending: String in ["A", "B", "C", ""]:
		route.region.set_ending(ending)
		await bot.frames(5)
	return _done("")
