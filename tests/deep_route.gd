class_name DeepRoute
extends RouteBot
## Lantern Deep in stages, driven through the real buttons. Each stage returns "" or what went wrong.

func d(e: float, n: float, up: float = 0.0) -> Vector3:
	return Data.origin("deep") + Geo.to_world(e, n, up)


func deep(id: String) -> Vector3:
	return Data.point("deep", id)


func island() -> RegionDeep:
	return App.world.regions["D"]


func story() -> DeepStory:
	return App.world.story.chapters["D"]


func voyage() -> String:
	## Over from Spindle Quay in the skiff.
	var why: String = await use("step_board")
	if why != "":
		return why
	var berth: Vector3 = island().berth()["pos"]
	var way: Array = [q(-90, 20), q(-110, -120), q(0, -170), berth + Geo.to_world(70, 90, 0), berth + Geo.to_world(20, 22, 0), berth]
	for i: int in way.size():
		if not await steer_boat(way[i], 14.0 if i < 4 else 5.0, i < 4):
			return "the skiff got stuck at %s going to %s" % [Geo.from_world(App.world.skiff.global_position), Geo.from_world(way[i])]
	bot.release()
	if not await wait_for(func() -> bool: return bot.p.interactor.label() == Data.text("step_land"), 12.0):
		return "no Land prompt at the dock"
	await bot.tap("step")
	await bot.seconds(0.5)
	await settle()
	return "" if bot.p.skiff == null and bot.p.is_on_floor() and Dialogue.heard("D1_ARRIVE") else "did not land"


func post() -> String:
	var why: String = await bot.walk_path([d(138, 146), deep("POST_D0") + Geo.to_world(1.2, 0.8, 0)], 1.0)
	return why if why != "" else await use("step_stamp")


func practice() -> String:
	## A link to a barred lamp only bounces. The open palm turns the roundabout.
	var lamp: ShutterLamp = story().side.practice
	var why: String = await bot.walk_path([deep("PRACTICE_SOURCE") + Geo.to_world(0.8, 0.8, 0)], 0.8)
	if why != "":
		return why
	for want: ShutterLamp.Sign in [ShutterLamp.Sign.BARRED, ShutterLamp.Sign.PALM]:
		if not await wait_for(func() -> bool: return lamp.shown == want and lamp.clock < 0.3, 12.0):
			return "the practice lamp stands still"
		await bot.tap("thread")
		await bot.seconds(1.2)
		var done: bool = QuestBook.puzzle("d1_practice", false)
		if done != (want == ShutterLamp.Sign.PALM):
			return "sign %d and practice done is %s (target %s)" % [want, done, bot.p.thread.target]
	return ""


func gate() -> String:
	var why: String = await bot.walk_path([d(112, 128), d(98, 106), d(84, 84), d(75, 71.5), deep("KNOCK_LAMP") + Geo.to_world(1.2, 1.6, 0)], 1.0)
	if why == "": why = await use("step_knock")
	if why != "":
		return why
	# A rushed knock starts the wait again and nothing else.
	await bot.tap("thread")
	await bot.seconds(1.5)
	if story().step() != 0:
		return "the gate opened for a rushed knock"
	if not await wait_for(func() -> bool: return story().step() == 2, 4.0):
		return "nobody answered the knock"
	await settle()
	return await bot.walk_path([deep("NIGHT_GATE") + Geo.to_world(2, 2, 0), deep("HALL")], 1.2)


func dodge_pools(to: Vector3) -> String:
	## Waits before each well of light until it is dark, then runs through.
	var tide: DeepTide = story().tide
	var wells: Array = island().light_wells()
	for i: int in wells.size():
		var e: float = wells[i]
		var before: Vector3 = d(e + 3.4, _catwalk_n(e + 3.4))
		var beyond: Vector3 = d(e - 3.2, _catwalk_n(e - 3.2))
		var why: String = await bot.walk_path([before], 0.7)
		if why != "":
			return why
		var well: Dictionary = tide.pools[i]
		if not await wait_for(func() -> bool: return well["lit"] < 0.1 and _dark_for(tide, well) > 1.3, 12.0):
			return "the light never rests"
		why = await bot.walk_path([beyond], 0.7)
		if why != "":
			return why
	return await bot.walk_path([to], 1.0)


func _dark_for(tide: DeepTide, well: Dictionary) -> float:
	## Seconds until this pool reaches the catwalk again.
	var move: float = tide.tune["pool_move_s"]
	var whole: float = move + float(tide.tune["pool_rest_s"])
	var t: float = fposmod(tide._time / whole + float(well["shift"]), 1.0) * whole
	return whole - t + move * 0.4


func _catwalk_n(e: float) -> float:
	var stops: Array = ["CAT_A", "CAT_B", "CAT_C", "CAT_D", "CAT_E"].map(func(id: String) -> Vector3: return Geo.from_world(island().site(id) - Data.origin("deep")))
	for i: int in 4:
		if e <= stops[i].x and e >= stops[i + 1].x:
			return lerpf(stops[i].y, stops[i + 1].y, inverse_lerp(stops[i].x, stops[i + 1].x, e))
	return stops[0].y if e > stops[0].x else stops[4].y


func catwalk() -> String:
	var why: String = await bot.walk_path([deep("HALL"), deep("CATWALK")], 1.0)
	if why == "": why = await dodge_pools(island().site("CAT_E"))
	if why == "": why = await bot.walk_path([d(-38, 46), deep("PALM_HALL") + Geo.to_world(4, 1, 0)], 1.4)
	if why != "":
		return why
	if not await wait_for(func() -> bool: return story().step() == 3, 20.0):
		return "Una did not explain the palms (step %d)" % story().step()
	return ""


func tide_path() -> String:
	## Low road: shelf to shelf, and up the last ladder.
	var why: String = await bot.walk_path([deep("HALL"), d(50, 45), d(43, 41), d(35, 40.6)], 1.0)
	if why != "":
		return why
	for s: Vector3 in island().shelves():
		await wait_for(func() -> bool: return story().tide.wave == DeepTide.Wave.CALM and story().tide.clock < 1.0, 14.0)
		why = await bot.walk_path([s], 1.0)
		if why != "":
			return why
	await wait_for(func() -> bool: return story().tide.wave == DeepTide.Wave.CALM and story().tide.clock < 1.0, 14.0)
	why = await bot.walk_path([island().site("TIDE_EXIT") + Geo.to_world(0.6, 0, 0)], 0.6)
	if why == "" and not await bot.climb_up(16.0):
		why = "the last ladder cannot be climbed"
	if why == "": why = await bot.walk_path([d(-36, 43), deep("PALM_HALL")], 1.2)
	return why if why != "" or story().tide.carried == 0 else "the low road was not dry between waves"


func palms() -> String:
	## A wrong hand first. It costs nothing.
	var why: String = await bot.walk_path([d(-46.5, 38.0)], 0.8)
	if why == "": why = await _throw("LAMP_SOURCE_BELL", "PALM_SHUT")
	if why == "" and (story().linked("LAMP_SOURCE_BELL") or story().linked("LAMP_SOURCE_FISH")):
		return "a barred lamp took the link"
	if why == "": why = await _throw("LAMP_SOURCE_FISH", "PALM_FISH")
	if why == "": why = await _throw("LAMP_SOURCE_BELL", "PALM_BELL")
	await settle()
	return why if why != "" or story().step() == 4 else "the side door stayed shut (step %d)" % story().step()


func _throw(from: String, to: String) -> String:
	## Walks to the source, looks at the receiver and presses Thread.
	var away: Vector3 = Geo.flat(deep(from) - deep(to)).normalized()
	var why: String = await bot.walk_path([deep(from) + away * 1.0], 0.7)
	if why != "":
		return why
	# Turning the view towards a hand chooses it.
	bot.p.camera.yaw = Geo.yaw_to(bot.p.global_position, deep(to))
	await bot.frames(20)
	if bot.p.thread.target == null or bot.p.thread.target.ring_id != to:
		return "Thread aims at %s, not %s" % [bot.p.thread.target.ring_id if bot.p.thread.target != null else "nothing", to]
	await bot.tap("thread")
	await bot.seconds(1.0)
	await settle()
	return ""


func passage() -> String:
	var why: String = await bot.walk_path([d(-54, 34), deep("SIDE_DOOR"), d(-59, 23), deep("MD_PAD")], 1.2)
	await settle()
	return why if why != "" or QuestBook.is_done("Q_D1") else "Q_D1 did not complete"


func eel() -> String:
	await bot.walk_to(deep("MD_ARENA"), 2.0)
	var e: LocksmithEel = island().eel
	if App.world.boss != e:
		return "the Eel did not start"
	await EelPilot.new(bot, e).play(240.0)
	if not QuestBook.is_done("B_MD"):
		return "the Eel was not freed (health %.0f)" % bot.p.health
	await wait_for(func() -> bool: return e.state == Boss.State.DORMANT, 20.0)
	await settle()
	return ""


func lift() -> String:
	var why: String = await _to_lift()
	if why == "": why = await use("step_ride")
	await wait_for(func() -> bool: return bot.p.state == Player.State.GROUND and not story().riding, 9.0)
	return why if why != "" or bot.p.global_position.y < 5.0 else "the lift did not go down"


func _to_lift() -> String:
	## Over the planks between the platforms, then through the gate.
	var i: int = island().eel.course.platform_at(bot.p.global_position)
	var why: String = await bot.walk_path([island().platform(i), island().site("EEL_MID")], 1.4)
	if why == "": why = await bot.walk_path([island().platform(2), d(-47, -11.5), island().site("LIFT_TOP")], 1.2)
	return why


func wall() -> String:
	var why: String = await bot.walk_path([d(-36, -28.5), d(-27, -33)], 1.2)
	if why != "":
		return why
	if not await wait_for(func() -> bool: return Dialogue.heard("D2_WALL"), 15.0):
		return "nobody spoke at the wall"
	await settle()
	why = await bot.walk_path([story().una.global_position + Geo.to_world(-1.2, 1.2, 0)], 0.9)
	if why == "": why = await use("step_talk")
	await settle()
	if why != "" or not QuestBook.is_done("Q_D2"):
		return why if why != "" else "Q_D2 did not complete"
	why = await bot.walk_path([deep("POST_D1") + Geo.to_world(-0.6, 1.4, 0)], 0.9)
	if why == "": why = await use("step_stamp")
	if why == "": why = await bot.walk_path([d(-10.1, -28), deep("GD_PAD")], 1.2)
	return why


func light() -> String:
	await bot.walk_to(deep("GD_ARENA"), 9.5)
	var g: InwardLight = island().light
	if App.world.boss != g:
		return "the Light did not start"
	await LightPilot.new(bot, g).play(300.0)
	if not QuestBook.is_done("B_GD"):
		return "the Light was not freed (health %.0f)" % bot.p.health
	if not await wait_for(func() -> bool: return g.home.at_sea, 90.0):
		return "the Light never reached the reef (%s)" % Geo.from_world(g.spot)
	await settle()
	return ""


func switches() -> String:
	var why: String = await bot.walk_path([deep("GD_PAD"), d(-10.1, -28), deep("SWITCH_WALL") + Geo.to_world(0.5, 1.5, 0)], 1.2)
	if why == "": why = await use("step_look")
	await settle()
	if why == "": why = await bot.walk_path([d(-16, -32.4), story().register_spot() + Geo.to_world(-0.6, 0.9, 0)], 1.0)
	if why == "": why = await use("step_look")
	await settle()
	if why == "": why = await bot.walk_path([story().una.global_position + Geo.to_world(-1.2, 1.2, 0)], 0.9)
	if why == "": why = await use("step_talk")
	await settle(20.0)
	return why if why != "" or QuestBook.is_done("Q_D3") else "Q_D3 did not complete"


# The two side stories and the hidden places

func omi() -> String:
	var why: String = await bot.walk_path([deep("OMI") + Geo.to_world(1.4, -0.6, 0)], 0.9)
	if why == "": why = await use("step_talk")
	await settle()
	if why == "": why = await bot.walk_path([d(141.5, 118.5), d(146, 125), d(144, 136), d(140, 146), deep("OLD_SHUTTER") + Geo.to_world(1.0, -1.2, 0)], 1.0)
	if why == "": why = await use("step_take")
	if why == "": why = await bot.walk_path([d(140, 146), d(144, 136), d(146, 125), d(141.5, 118.5), d(134.5, 120), deep("OMI_WINDOW") + island().booth_line() * 1.6], 0.9)
	if why == "": why = await use("step_place")
	await settle()
	# Closed first, then open. The booth answers the second.
	if why == "": why = await use("step_turn")
	if why == "" and story().side._reply.visible:
		return "the booth answered a closed shutter"
	if why == "": why = await use("step_turn")
	await settle()
	return why if why != "" or (QuestBook.is_done("S_D1") and story().side._reply.visible) else "S_D1 did not complete"


func boats() -> String:
	## One wrong lamp first. The boat turns a circle and nothing is lost.
	var pool: BoatPool = story().side.boats
	var why: String = await bot.walk_path([island().site("BOAT_NOTE") + Geo.to_world(1.0, -1.0, 0)], 0.9)
	if why == "": why = await use("step_read")
	await settle()
	if why != "":
		return why
	why = await _light(2)
	if why != "" or pool.loops != 1 or pool.home() != 0:
		return why if why != "" else "a wrong lamp did not send the boat round"
	for n: int in 3:
		for side: String in BoatPool.ORDERS[n]:
			why = await _light(BoatPool.SIDES.find(side))
			if why != "":
				return why
	await wait_for(func() -> bool: return pool.home() == 3, 30.0)
	await settle()
	return "" if QuestBook.is_done("S_D2") and pool.loops == 1 else "S_D2 did not complete (%d home)" % pool.home()


func _light(i: int) -> String:
	var pool: BoatPool = story().side.boats
	if not await wait_for(func() -> bool: return not pool.moving, 25.0):
		return "the boat never arrived"
	var lamp: Vector3 = pool.lamps[i].global_position
	var out: Vector3 = Geo.flat(lamp - island().site("BOAT_POOL")).normalized()
	var why: String = await bot.walk_path([lamp + out * 1.3], 0.8)
	return why if why != "" else await use("step_light")


func shade_cave() -> String:
	## The striped beam and the black mirror open the bright wall for as long as it takes to walk in.
	var why: String = await bot.walk_path([deep("SHADE_BEAM") + Geo.to_world(0.4, 1.4, 0)], 0.9)
	if why != "":
		return why
	if island().mirror_wall.is_open:
		return "the wall was open before the shade"
	await bot.tap("thread")
	if not await wait_for(func() -> bool: return island().mirror_wall.is_open, 3.0):
		return "the wall did not let go (target %s)" % bot.p.thread.target
	why = await bot.walk_path([d(-115.6, 96), d(-117.4, 90), d(-118, 80), deep("DISC_BREATHING_CAVE") + Geo.to_world(0.4, 1.6, 0)], 1.0)
	return why if why != "" else await use("step_listen")
