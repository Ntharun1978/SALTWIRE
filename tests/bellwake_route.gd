class_name BellwakeRoute
extends RefCounted
## Q41 to the hall door in stages, through the real buttons. Each stage returns "" or what went wrong.

const DONE: Array[String] = ["Q_00", "Q_A1", "B_MA", "Q_A2", "B_GA", "Q_A3", "Q_B1", "B_MB", "Q_B2", "B_GB", "Q_B3", "Q_C1", "B_MC", "Q_C2", "B_GC", "Q_C3", "Q_D1", "B_MD", "Q_D2", "B_GD", "Q_D3", "Q_40"]

var bot: TestBot
var help: RouteBot
## Which answer Iri gives Teo.
var answer: int = 0

var region: RegionBellwake:
	get: return App.world.regions["E"]
var climb: BellClimb:
	get: return region.climb


func _init(b: TestBot) -> void:
	bot = b
	bot.regions = ["H", "E"]
	bot.up_to = 5
	help = RouteBot.new(b)


func e(east: float, north: float, up: float = 0.0) -> Vector3:
	return Data.origin("bellwake") + Geo.to_world(east, north, up)


func pt(id: String) -> Vector3:
	return Data.point("bellwake", id)


func begin(name_id: String, more: Array = [], puzzle: Dictionary = {}) -> void:
	## A voyage with four slips, before or after the reply.
	await bot.start(name_id, DONE + more)
	SaveStore.state["scene_queue"].clear()
	SaveStore.state["scenes_heard"].append_array(["RADIO_1", "RADIO_2", "RADIO_3", "RADIO_4"])
	for k: String in puzzle:
		QuestBook.set_puzzle(k, puzzle[k])
	if region.is_open():
		region.reveal.settle()


func stand(at: Vector3, yaw: float = 0.0) -> void:
	bot.p.place(at + Vector3.UP * 0.1, yaw)
	await bot.frames(20)


func afloat(at: Vector3) -> void:
	App.world.skiff.moor(at, 0.0)
	App.world.skiff.board()
	await bot.frames(40)


func reply() -> String:
	## From open water south of the buoys to the third note.
	var story: BellReveal = region.reveal
	if not await help.steer_boat(pt("BUOY_WEST") + Vector3(9, 0, 9), 7.0, false):
		return "never reached the buoy (%s)" % Geo.from_world(App.world.skiff.global_position)
	bot.release()
	if not await help.wait_for(func() -> bool: return bot.p.interactor.label() == Data.text("step_reply"), 6.0):
		return "no Reply at the buoy (%s)" % bot.p.interactor.label()
	await bot.tap("step")
	if not region.is_open():
		return "the reply did nothing"
	return "" if await help.wait_for(func() -> bool: return story.beat >= BellReveal.Beat.THIRD, 10.0) else "the third note never came"


func land() -> String:
	## Straight into town, without a stop.
	var dock: Vector3 = region.berth()["pos"]
	for way: Vector3 in [e(0, -150), e(-2, -80), dock + Vector3(1, 0, 8), dock]:
		if not await help.steer_boat(way, 12.0 if way != dock else 3.5, way.z > dock.z + 20.0):
			return "the skiff stuck at %s going to %s" % [Geo.from_world(App.world.skiff.global_position - Data.origin("bellwake")), Geo.from_world(way - Data.origin("bellwake"))]
	bot.release()
	if not await help.wait_for(func() -> bool: return bot.p.interactor.label() == Data.text("step_land"), 10.0):
		return "no Land at the pier"
	await bot.tap("step")
	await bot.seconds(0.5)
	return "" if bot.p.is_on_floor() and bot.p.skiff == null else "did not land"


func medicine() -> String:
	await help.settle()
	if not await help.wait_for(func() -> bool: return region.reveal.launch.moored, 50.0):
		return "the supply launch never came in"
	var why: String = await bot.walk_path([pt("CRATES") + Vector3(-1.2, 0, 0)], 1.0)
	if why == "": why = await help.use("step_take")
	if why == "": why = await bot.walk_path([e(0, -30), pt("NURSE") + Vector3(-1.6, 0, 0.4)], 1.0)
	if why == "": why = await help.use("step_talk")
	await help.settle()
	return why if why != "" or QuestBook.is_done("Q_41") else "Q_41 did not complete"


func market() -> String:
	## The three small scenes and the market post.
	var why: String = await bot.walk_path([pt("POST_E0") + Vector3(0, 0, 1.4)], 0.9)
	if why == "": why = await help.use("step_stamp")
	for stop: Array in [["BAKERY", Vector3(-1.0, 0, 0.6), "step_talk", "Q41_BAKER"], ["PARCEL_WALL", Vector3(0, 0, 1.6), "step_look", "Q41_PARCELS"], ["CHILDREN", Vector3(1.2, 0, 1.5), "step_talk", "Q41_CHILD"]]:
		if why == "" and stop[0] == "CHILDREN":
			why = await bot.walk_path([e(-24, -11), e(-30.5, -6)], 1.2)
		if why == "": why = await bot.walk_path([pt(stop[0]) + stop[1]], 1.1)
		if why == "": why = await help.use(stop[2])
		await help.settle()
		if why == "" and not Dialogue.heard(stop[3]):
			why = stop[3] + " did not play"
	return why


func platform(until: int = 3) -> String:
	## Brace, walk sideways, stand still while Teo ties.
	var why: String = ""
	if region.brace.done() == 0:
		why = await bot.walk_path([e(-30, 20), e(-30, 33), e(-15, 42), e(0, 43), e(0, 57)], 1.2)
	if why == "": why = await bot.walk_path([region.brace.spot(region.brace.start_along()) + Vector3(0, 0, 0.8)], 0.9)
	if why == "": why = await help.use("step_brace")
	if why != "":
		return why
	for i: int in 60 * 60:
		if region.brace.done() >= until:
			break
		if Dialogue.waiting_for_choice:
			Dialogue.choose(answer)
		elif Dialogue.is_blocking():
			Dialogue.advance()
		elif region.brace.tie > 0.0:
			bot.halt()
		else:
			bot.steer(Vector3.RIGHT)
		await bot.frames(1)
	bot.release()
	return "" if region.brace.done() >= until else "only %d of %d lashings hold" % [region.brace.done(), until]


func hear_teo() -> String:
	for i: int in 60 * 20:
		if QuestBook.is_done("Q_42") and Dialogue.current == "":
			return ""
		if Dialogue.waiting_for_choice:
			Dialogue.choose(answer)
		elif Dialogue.is_blocking():
			Dialogue.advance()
		await bot.frames(1)
	return "Q_42 did not complete (queue %s)" % [SaveStore.state["scene_queue"]]


func cable() -> String:
	var why: String = await bot.walk_path([e(20, 42), e(22.6, 33), pt("CABLE_RING_LOW") + Vector3(-1.0, 0, 1.0)], 1.0)
	if why != "":
		return why
	await bot.tap("thread")
	if not await help.wait_for(func() -> bool: return bot.p.thread.bridge != null and bot.p.thread.bridge.formed, 4.0):
		return "no thread to the ledge (target %s)" % bot.p.thread.target
	why = await bot.walk_path([pt("CABLE_RING_LOW") + Vector3(0, 0, 0.9), pt("CABLE_RING_HIGH") + Vector3(0, 0, -3.0)], 0.8)
	return why if why != "" or climb.best >= 1 else "the first ledge does not count"


func vent(from: int) -> String:
	## Jump over the stripes, jump again, steer onto the next ledge.
	var v: Array = region.spec["vents"][from - 1]
	var why: String = await bot.walk_path([e(v[0], v[1], v[2])], 0.5)
	if why != "":
		return why
	var goal: Vector3 = climb.top_of(from + 1)
	await bot.seconds(0.4)
	await bot.tap("step")
	await bot.frames(8)
	await bot.tap("step")
	for i: int in 150:
		if bot.p.global_position.y > goal.y - 0.1:
			bot.steer(goal - bot.p.global_position)
		await bot.frames(1)
		if climb.best > from:
			break
	bot.halt()
	await bot.frames(20)
	return "" if climb.best > from else "missed ledge %d (%s)" % [from + 1, Geo.from_world(bot.p.global_position - Data.origin("bellwake")).snappedf(0.1)]


func flue() -> String:
	var why: String = await vent(1)
	return why if why != "" else await vent(2)


func glide() -> String:
	var why: String = await bot.walk_path([e(16, 62, 22.4)], 0.8)
	if why != "":
		return why
	for i: int in 60 * 8:
		bot.steer(Vector3.LEFT)
		var east: float = bot.p.global_position.x
		if east < 9.6 and east > 8.0:
			Input.action_press("step")
		await bot.frames(1)
		if climb.best >= 4:
			break
	bot.release()
	await bot.frames(20)
	return "" if climb.best >= 4 else "did not cross under the bell (%s)" % Geo.from_world(bot.p.global_position - Data.origin("bellwake")).snappedf(0.1)


func rope() -> String:
	var why: String = await bot.walk_path([climb.rope_foot() + Vector3(0.6, 0, 1.0)], 1.0)
	if why == "": why = await help.use("step_hold_on")
	if why != "":
		return why
	return "" if await help.wait_for(func() -> bool: return climb.best >= 5 and not climb.riding, 9.0) else "the rope let go at %s" % Geo.from_world(bot.p.global_position)


func lamp() -> String:
	var why: String = await bot.walk_path([pt("BEAM_RING") + Vector3(-1.4, 0, 0)], 0.7)
	if why != "":
		return why
	await bot.tap("thread")
	if not await help.wait_for(func() -> bool: return not App.world.get_tree().get_nodes_in_group("shades").is_empty(), 4.0):
		return "no shade (target %s)" % bot.p.thread.target
	why = await bot.walk_path([pt("LEDGE_MIRROR")], 0.9)
	return why if why != "" or climb.best >= 6 else "the mirror ledge does not count"


func top() -> String:
	var why: String = await bot.walk_path([e(15, 82.6, 40.6), e(15, 97, 46), pt("LIFT_TOP") + Vector3(-1.4, 0, 0)], 1.0)
	if why == "": why = await help.use("step_lower")
	if why == "": why = await bot.walk_path([pt("POST_E1") + Vector3(0, 0, 1.4)], 0.9)
	if why == "": why = await help.use("step_stamp")
	return why


func door() -> String:
	var why: String = await bot.walk_path([e(0, 102, 46), pt("BF_PAD")], 1.0)
	if why != "":
		return why
	if not await help.wait_for(func() -> bool: return QuestBook.is_done("Q_43"), 4.0):
		return "Q_43 did not complete"
	why = await bot.walk_path([pt("BF_PAD") + Vector3(0, 0, -2.4)], 0.8)
	if why == "": why = await help.use("step_enter_hall")
	if why == "" and not App.has_screen("confirm"):
		why = "nobody asked before the final encounter"
	App.pop_all()
	return why
