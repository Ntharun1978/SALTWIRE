extends Node
## The whole ending in the real town: door, three phases, desk, scene, credits, back in the world, relaunch.

var bot: TestBot = TestBot.new()
var route: BellwakeRoute = BellwakeRoute.new(bot)


func _ready() -> void:
	add_child(bot)


func _done(why: String) -> String:
	bot.stop()
	return why


func _relaunch() -> void:
	bot.release()
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(12)


func _hall() -> SortingHall:
	return route.region.hall as SortingHall


func _fight() -> String:
	await route.begin("play_ending", ["Q_41", "Q_42"] + HallKit.SIDES, {"bell_reply": true, "bell_lift": true})
	await route.stand(route.e(0, 102, 46), 0.0)
	var why: String = await bot.walk_path([route.pt("BF_PAD")], 1.0)
	if why != "":
		return why
	if not await route.help.wait_for(func() -> bool: return QuestBook.is_done("Q_43"), 4.0):
		return "Q_43 did not complete at the door"
	await bot.talk()
	why = await bot.walk_path([route.pt("BF_PAD") + Vector3(0, 0, -2.4)], 0.8)
	if why == "": why = await route.help.use("step_enter_hall")
	if why != "":
		return why
	if App.top_name() != "confirm" or App.stack.size() != 1:
		return "the door asks %d questions" % App.stack.size()
	App.stack[-1]._confirm()
	await bot.frames(3)
	if App.has_screen("confirm") or App.world.boss != _hall().registrar:
		return "the fight did not begin"
	var pilot: RegistrarPilot = RegistrarPilot.new(bot, _hall())
	var time: float = await pilot.play(300.0)
	print("  from the door: %.0f s, health %.0f" % [time, bot.p.health])
	return "" if QuestBook.is_done("B_BF") else "not won, last beat %s" % pilot.beats[-1]


func _to_desk() -> String:
	if not await route.help.wait_for(func() -> bool: return _hall().registrar.state == Boss.State.DORMANT, 20.0):
		return "the machine never settled"
	await bot.seconds(1.0)
	await bot.talk()
	var why: String = await bot.walk_path([_hall().to_global(Vector3(0, 0, -2.0)), _hall().spot("DESK") + Vector3(0, 0, 2.6)], 0.9)
	if why == "": why = await route.help.use("step_desk")
	if why == "" and App.top_name() != "decision":
		why = "the desk shows %s" % App.top_name()
	return why


func _shows(id: String) -> bool:
	var sets: Dictionary = route.region.endings._sets
	return ["A", "B", "C"].all(func(k: String) -> bool: return sets[k].visible == (k == id))


func test_from_the_door_through_every_ending_and_a_relaunch() -> String:
	var why: String = await _fight()
	if why != "":
		return _done(why)
	for id: String in Decision.OPTIONS:
		why = await _to_desk()
		if why != "":
			return _done("%s: %s" % [id, why])
		if not await HallKit.pick(id):
			return _done("%s could not be signed" % id)
		var after: AfterEnding = App.world.story.after
		if after.stage == null or not await route.help.wait_for(func() -> bool: return App.top_name() == "credits", 90.0):
			return _done("%s: the scene never led to the credits" % id)
		await bot.seconds(2.0)
		App.back()
		await bot.seconds(1.0)
		if not App.stack.is_empty() or Decision.step() != "done" or not bot.p.is_settled() or not bot.p.visible or not _shows(id):
			return _done("%s: back in the world: stack %s, step %s, settled %s, town %s" % [id, App.stack.size(), Decision.step(), bot.p.is_settled(), _shows(id)])
		# She can walk out of the hall again.
		why = await bot.walk_path([_hall().spot("ENTRY"), route.pt("BF_PAD")], 1.0)
		if why != "":
			return _done("%s: the way out: %s" % [id, why])
		App.world.safe_autosave()
		await _relaunch()
		await bot.seconds(1.0)
		if not _shows(id) or Decision.chosen() != id or not App.stack.is_empty() or App.world.story.after.stage != null:
			return _done("%s: after a relaunch the town shows it %s, the save says %s" % [id, _shows(id), Decision.chosen()])
		await bot.talk()
		await bot.walk_path([route.pt("BF_PAD") + Vector3(0, 0, -2.4), _hall().spot("ENTRY")], 1.0)
	return _done("")


func test_the_scheduled_ferry_can_be_ridden_or_ignored() -> String:
	await route.begin("ferry", ["Q_41", "Q_42", "Q_43", "B_BF", "Q_50A"], {"bell_reply": true})
	SaveStore.state["choices"]["ENDING"] = "A"
	SaveStore.state["choices"]["ENDING_STEP"] = "done"
	SaveStore.state["scenes_heard"].append("AFTER_A")
	var after: AfterEnding = App.world.story.after
	after.refresh()
	await route.stand(Data.point("quay", "DOCK"))
	await bot.seconds(QuayFerry.MOORED_S + QuayFerry.SAIL_S + 2.0)
	if after.ferry.leg != QuayFerry.Leg.AWAY or Geo.flat_distance(bot.p.global_position, Data.point("quay", "DOCK")) > 1.0:
		return _done("the ferry did not leave without her")
	if not await route.help.wait_for(func() -> bool: return after.ferry.leg == QuayFerry.Leg.MOORED, 60.0):
		return _done("the ferry never came back")
	var why: String = await bot.walk_path([Data.point("quay", "DOCK") + Vector3(0.6, 0, 2.4)], 0.6)
	if why == "": why = await route.help.use("step_ferry")
	if why != "":
		return _done(why)
	var there: bool = await route.help.wait_for(func() -> bool: return Geo.flat_distance(bot.p.global_position, route.pt("DOCK")) < 3.0 and bot.p.is_settled(), 40.0)
	return _done("" if there else "the ride ended at %s" % Geo.from_world(bot.p.global_position))
