class_name VoyageBot
extends RefCounted
## One unbroken voyage in one save: the Quay, four islands in any order, Bellwake, the Registrar, the choice and the credits.
## Between islands the app is closed and opened again. All input is real.

const ISLANDS: Dictionary = {
	"A": ["sail", "name_puzzle", "mud_path", "sluice", "heron", "orchard", "cistern", "root_clerk", "order"],
	"B": ["sail", "dock", "rumi", "window", "twins", "ride", "bowls", "upper_post", "mother", "ramp", "breakfast"],
	"C": ["sail_east", "meet_venn", "cliff_path", "silence", "bellram", "organs", "horn", "ray", "voice"],
	"D": ["voyage", "post", "practice", "gate", "catwalk", "palms", "passage", "eel", "lift", "wall", "light", "switches"],
	"E": ["reply", "land", "medicine", "market", "platform", "hear_teo", "cable", "flue", "glide", "rope", "lamp", "top", "door"],
}

var bot: TestBot
var base: RouteBot


func _init(b: TestBot) -> void:
	bot = b
	base = RouteBot.new(b)


func play(order: Array) -> String:
	## Returns "" or the stage that went wrong.
	var why: String = await base.prologue()
	if why != "":
		return "prologue: " + why
	# The last press of the prologue called the skiff. After a relaunch it is back at the dock.
	relaunch()
	await bot.seconds(1.0)
	for i: int in order.size():
		why = await _island(order[i])
		if why != "":
			return why
		if QuestBook.slip_count() != i + 1:
			return "%d slips after island %s" % [QuestBook.slip_count(), order[i]]
		why = await home()
		if why != "":
			return "home from %s: %s" % [order[i], why]
	if not await base.wait_for(func() -> bool: return QuestBook.is_done("Q_40"), 60.0):
		return "the fourth slip never opened the channel (queue %s)" % [SaveStore.state["scene_queue"]]
	why = await _north()
	if why == "": why = await _island("E")
	return why if why != "" else await _finale("B")


func _island(id: String) -> String:
	var route: RefCounted = base
	match id:
		"B": route = KilnRoute.new(bot)
		"C": route = FoldRoute.new(bot)
		"D": route = DeepRoute.new(bot)
		"E": route = BellwakeRoute.new(bot)
	var began: float = float(SaveStore.state["playtime_s"])
	for stage: String in ISLANDS[id]:
		if stage == ISLANDS[id][0] and id == "D":
			var to_boat: String = await _to_boat()
			if to_boat != "":
				return "%s, to the boat: %s" % [id, to_boat]
		var why: String = await Callable(route, stage).call()
		if why != "":
			return "%s, %s: %s" % [id, stage, why]
	print("  island %s took %.0f s, health %.0f of %.0f, %d slips" % [id, float(SaveStore.state["playtime_s"]) - began, bot.p.health, QuestBook.max_health(), QuestBook.slip_count()])
	return ""


func _to_boat() -> String:
	return await bot.walk_path([base.q(-6.4, 0), base.q(-12, 0), base.quay("CANAL_RING_E") + Vector3(1.2, 0, 0), base.quay("CANAL_RING_W") + Vector3(-1, 0, 0), base.q(-46.5, 12), base.q(-55.8, 12)], 0.9)


func home() -> String:
	## By cable to the Quay, then the app is closed and opened.
	await base.settle(30.0)
	await bot.seconds(1.0)
	if not await base.wait_for(func() -> bool: return Travel.blocked_reason("POST_H0") == "", 20.0):
		return Travel.blocked_reason("POST_H0")
	if not await Travel.go_to_post("POST_H0"):
		return "the cable did not run"
	await bot.seconds(1.0)
	await base.settle(40.0)
	relaunch()
	await bot.seconds(1.0)
	await base.settle(40.0)
	return "" if Geo.flat_distance(bot.p.global_position, Travel.landing_spot("POST_H0")) < 6.0 else "Iri woke up at %s" % Geo.from_world(bot.p.global_position)


func relaunch() -> void:
	## Only the file on disk survives.
	bot.release()
	App.world.safe_autosave()
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()


func _north() -> String:
	var why: String = await _to_boat()
	if why == "": why = await base.use("step_board")
	if why != "":
		return "north: " + why
	var goal: Vector3 = Data.origin("bellwake") + Geo.to_world(-30, -250)
	for at: Vector3 in [Vector3(-95, 0, 0), Vector3(-150, 0, goal.z * 0.45), goal]:
		if not await base.steer_boat(at, 16.0, true):
			return "north: the skiff got stuck at %s" % Geo.from_world(App.world.skiff.global_position)
	bot.release()
	return ""


func _finale(choice: String) -> String:
	## Through the hall door, the last fight, the desk, the scene, the credits and out into the world again.
	var region: RegionBellwake = App.world.regions["E"]
	var hall: SortingHall = region.hall
	await base.settle(10.0)
	var why: String = await bot.walk_path([Data.point("bellwake", "BF_PAD") + Vector3(0, 0, -2.4)], 0.8)
	if why == "": why = await base.use("step_enter_hall")
	if why != "":
		return "hall: " + why
	if App.top_name() != "confirm":
		return "hall: no question at the door"
	App.stack[-1]._confirm()
	await bot.frames(3)
	var pilot: RegistrarPilot = RegistrarPilot.new(bot, hall)
	print("  the Registrar took %.0f s" % await pilot.play(300.0))
	if not QuestBook.is_done("B_BF"):
		return "hall: not won, last beat %s" % pilot.beats[-1]
	if not await base.wait_for(func() -> bool: return hall.registrar.state == Boss.State.DORMANT, 20.0):
		return "hall: the machine never settled"
	await bot.seconds(1.0)
	await bot.talk()
	why = await bot.walk_path([hall.to_global(Vector3(0, 0, -2.0)), hall.spot("DESK") + Vector3(0, 0, 2.6)], 0.9)
	if why == "": why = await base.use("step_desk")
	if why != "" or not await HallKit.pick(choice):
		return "desk: %s, screen %s" % [why, App.top_name()]
	if not await base.wait_for(func() -> bool: return App.top_name() == "credits", 90.0):
		return "the scene never led to the credits"
	await bot.seconds(2.0)
	App.back()
	await bot.seconds(1.0)
	return "" if App.stack.is_empty() and Decision.step() == "done" and bot.p.is_settled() else "not back in the world after the credits"
