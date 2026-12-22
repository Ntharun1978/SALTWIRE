class_name KilnRoute
extends RefCounted
## The whole of Kiln Sound in stages, driven through the real buttons. Each stage returns "" or what went wrong.

const STAGES: Array[String] = ["sail", "dock", "rumi", "window", "twins", "ride", "bowls", "upper_post", "mother", "ramp", "breakfast"]

var bot: TestBot
var base: RouteBot
var by_barges: bool = true
var region: RegionKiln:
	get: return App.world.regions["B"]


func _init(b: TestBot) -> void:
	bot = b
	base = RouteBot.new(b)


func k(e: float, n: float) -> Vector3:
	return Data.origin("kiln") + Geo.to_world(e, n, 0)


func at(id: String) -> Vector3:
	return Data.point("kiln", id)


func sail() -> String:
	var why: String = await bot.walk_path([base.q(-6.4, 0), base.q(-12, 0), base.quay("CANAL_RING_E") + Vector3(1.2, 0, 0), base.quay("CANAL_RING_W") + Vector3(-1, 0, 0), base.q(-46.5, 12), base.q(-55.8, 12)], 0.9)
	if why == "": why = await base.use("step_board")
	if why != "":
		return why
	var dock: Vector3 = region.berth()["pos"]
	var way: Array = [Vector3(-90, 0, -12), Vector3(-190, 0, -150), Vector3(-60, 0, -290), Vector3(200, 0, -350), dock + Vector3(-26, 0, 20), dock]
	for i: int in way.size():
		if not await base.steer_boat(way[i], 14.0 if i < 5 else 5.0, i < 4):
			return "the skiff got stuck at %s going to %s" % [Geo.from_world(App.world.skiff.global_position), Geo.from_world(way[i])]
	bot.release()
	if not await base.wait_for(func() -> bool: return bot.p.interactor.label() == Data.text("step_land"), 12.0):
		return "no Land prompt at the dock, %.1f m away" % App.world.skiff.global_position.distance_to(dock)
	await bot.tap("step")
	await bot.seconds(0.5)
	return "" if bot.p.skiff == null and bot.p.is_on_floor() else "did not land"


func dock() -> String:
	var why: String = await bot.walk_path([k(-139, -169), k(-131, -160), at("POST_B0") + Vector3(1.2, 0, 1.0)], 1.0)
	await base.settle()
	if why == "": why = await base.use("step_stamp")
	return why if why != "" or QuestBook.has_post("POST_B0") else "POST_B0 did not open"


func rumi() -> String:
	var why: String = await bot.walk_path([k(-119, -156), k(-107, -146), k(-91, -133), k(-70, -110), k(-62, -92), k(-50, -76), k(-42, -68), k(-41.4, -67.4)], 1.0)
	if why == "": why = await base.use("step_talk")
	await base.settle()
	return why if why != "" or App.world.story.chapters["B"].step() == 1 else "Rumi did not explain the vent"


func window() -> String:
	var why: String = await barges() if by_barges else await stones()
	if why == "": why = await bot.walk_path([at("VENT_RING") + Vector3(1.4, 0, 0.6)], 1.0)
	if why != "":
		return why
	await bot.frames(10)
	await bot.tap("thread")
	if not await base.wait_for(func() -> bool: return int(QuestBook.puzzle("b1_step", 0)) >= 2, 14.0):
		return "the window never steamed up (target %s)" % bot.p.thread.target
	why = await bot.walk_path([k(-23, -36), k(-24, -52.6), k(-30, -52.8), k(-30, -48), at("WINDOW_IN") + Vector3(1.0, 0, 1.0)], 0.9)
	if why != "":
		return why
	if not await base.wait_for(func() -> bool: return bot.p.interactor.label() == Data.text("step_read"), 8.0):
		return "nothing to read at the window (%s)" % bot.p.interactor.label()
	why = await base.use("step_read")
	await base.settle()
	return why if why != "" or QuestBook.is_done("Q_B1") else "Q_B1 did not complete"


func barges() -> String:
	## Through the cool shadows, stopping before every pool until it has cooled.
	var why: String = await bot.walk_path([k(-34, -66), k(-26, -68), k(-16, -72)], 1.4)
	if why != "":
		return why
	var stops: Array = [[Vector2(-6.4, -73), Vector2(6, -72)], [Vector2(9.4, -71.2), Vector2(19.6, -62.4)], [Vector2(21.6, -60.4), Vector2(28, -47)], [Vector2(28.8, -43), Vector2(25.4, -30)]]
	for i: int in stops.size():
		if not await bot.walk_to(k(stops[i][0].x, stops[i][0].y), 1.0):
			return "stuck before pool %d" % i
		var pool: HotGlass = _pools()[i]
		if not await base.wait_for(func() -> bool: return pool.phase == HotGlass.Phase.COOL and pool.time < 0.6, 12.0):
			return "pool %d never cooled" % i
		if not await bot.walk_to(k(stops[i][1].x, stops[i][1].y), 1.2):
			return "stuck in pool %d at %s" % [i, Geo.from_world(bot.p.global_position - Data.origin("kiln"))]
	return await bot.walk_path([k(16, -23), k(4, -21), k(-10, -18)], 1.4)


func _pools() -> Array:
	return bot.get_tree().get_nodes_in_group("hot_glass").filter(func(g: HotGlass) -> bool: return not g.is_river)


func stones() -> String:
	## Along the river on black stepping stones.
	var why: String = await bot.walk_path([k(-46, -64), k(-58, -61), k(-72, -56), k(-78, -51.5)], 1.2)
	if why != "":
		return why
	for s: Vector3 in region.works.stones:
		if not await hop(s):
			return "fell off the stones at %s" % Geo.from_world(bot.p.global_position - Data.origin("kiln")).snappedf(0.1)
	return await bot.walk_path([k(-64, -4), k(-54, -14), k(-42, -22), k(-26, -24)], 1.4)


func hop(to: Vector3) -> bool:
	var gap: float = 99.0
	for i: int in 60 * 6:
		var d: Vector3 = Geo.flat(to - bot.p.global_position)
		if d.length() < 0.5 and bot.p.is_on_floor():
			bot.halt()
			await bot.frames(8)
			return true
		bot.steer(d, clampf(d.length() / 1.5, 0.35, 1.0))
		if bot.p.is_on_floor() and d.length() > 1.3 and d.length() < gap - 0.01 and i % 8 == 7 and bot.p.global_position.y < to.y + 0.6:
			Input.action_press("step")
		elif i % 8 == 3:
			Input.action_release("step")
		await bot.frames(1)
	return false


func twins() -> String:
	var why: String = await bot.walk_path([k(-30, -47), k(-30, -52.8), k(-23.6, -52), k(-20, -34), k(-6, -20), k(4, -14), at("MB_PAD")], 1.2)
	await base.settle()
	if why != "":
		return why
	await bot.walk_to(at("MB_ARENA"), 6.0)
	var h: CinderTwins = region.twins
	if App.world.boss != h:
		return "the Cinder Twins did not start"
	await TwinsPilot.new(bot, h).play(240.0)
	if not QuestBook.is_done("B_MB"):
		return "the Cinder Twins were not freed (health %.0f)" % bot.p.health
	return "" if await base.wait_for(func() -> bool: return region.cart.pumps.size() == 2, 20.0) else "the hares never took the pumps"


func ride() -> String:
	await base.settle()
	var why: String = await bot.walk_path([k(42, 20), at("CART_VENT") + Vector3(3.0, 0, 0.2)], 0.8)
	if why == "": why = await throw_switch("SWITCH_L")
	if why == "": why = await bot.walk_path([region.cart.global_position + Vector3(-1.8, 0, 1.2)], 0.8)
	if why == "": why = await base.use("step_ride")
	if why != "":
		return why
	if not await base.wait_for(func() -> bool: return not region.cart.riding and bot.p.is_on_floor(), 16.0):
		return "the cart never arrived"
	await base.settle()
	return "" if bot.p.global_position.y > 15.0 else "still below the bowl rooms"


func throw_switch(id: String) -> String:
	## Holds Thread and drags the camera until the wanted switch is picked.
	await bot.frames(20)
	Input.action_press("thread")
	await bot.seconds(0.4)
	for i: int in 240:
		if bot.p.thread.target != null and bot.p.thread.target.ring_id == id:
			break
		Input.action_press("look_right")
		await bot.frames(1)
	Input.action_release("look_right")
	await bot.frames(2)
	if bot.p.thread.target == null or bot.p.thread.target.ring_id != id:
		Input.action_release("thread")
		return "cannot pick %s (target %s)" % [id, bot.p.thread.target]
	Input.action_release("thread")
	var want: String = "left" if id == "SWITCH_L" else "right"
	return "" if await base.wait_for(func() -> bool: return region.cart.rail() == want, 14.0) else "the %s rail never opened" % want


func bowls() -> String:
	var b: KilnBowls = App.world.story.chapters["B"].bowls
	var why: String = await bot.walk_path([k(9, 52.6), b.spot(0) + Vector3(0, 0, 1.3)], 0.6)
	# The first one is a stamped copy. It costs nothing to try.
	if why == "": why = await base.use("step_take")
	if why == "": why = await bot.walk_path([k(5.0, 53.6), k(2.4, 55.0), k(2.6, 62), at("EMPTY_WINDOW") + Vector3(0, 0, 1.4)], 0.9)
	if why == "": why = await base.use("step_place")
	if why == "" and QuestBook.puzzle("bowl_placed", false):
		return "a copy was accepted"
	if why == "": why = await bot.walk_path([k(2.6, 62), k(2.4, 55.0), k(5.0, 53.6), b.spot(KilnBowls.REAL) + Vector3(0, 0, 1.3)], 0.6)
	if why == "": why = await base.use("step_take")
	if why == "": why = await bot.walk_path([k(5.0, 53.6), k(2.4, 55.0), k(2.6, 62), at("EMPTY_WINDOW") + Vector3(0, 0, 1.4)], 0.9)
	if why == "": why = await base.use("step_place")
	await base.settle()
	return why if why != "" or QuestBook.is_done("Q_B2") else "Q_B2 did not complete"


func upper_post() -> String:
	await bot.seconds(2.2)
	var why: String = await bot.walk_path([k(4, 63), k(3.6, 69), k(9.6, 71), k(9, 78), k(14, 87), k(20, 92), at("POST_B1") + Vector3(0.8, 0, 1.4)], 1.1)
	if why == "": why = await base.use("step_stamp")
	return why if why != "" or QuestBook.has_post("POST_B1") else "POST_B1 did not open"


func mother() -> String:
	var why: String = await bot.walk_path([at("GB_PAD"), k(38, 100)], 1.4)
	if why != "":
		return why
	await bot.walk_to(at("GB_ARENA"), 12.0)
	var h: Glassmother = region.mother
	if App.world.boss != h:
		return "Glassmother did not start"
	await MotherPilot.new(bot, h).play(300.0)
	return "" if QuestBook.is_done("B_GB") else "Glassmother was not freed (health %.0f)" % bot.p.health


func ramp() -> String:
	## The river has set. It is the way back down.
	await base.wait_for(func() -> bool: return region.mother._set_free, 12.0)
	await base.settle()
	await bot.seconds(2.0)
	return await bot.walk_path([k(43, 111), k(37, 114), k(22, 118), k(4, 122), k(-16, 114), k(-28, 98), k(-34, 80), k(-38, 62), k(-52, 36), k(-66, 13), k(-62, -4), k(-54, -14), k(-42, -22)], 2.2)


func breakfast() -> String:
	var why: String = await bot.walk_path([k(-23, -30), k(-24, -52.6), k(-30, -52.8), k(-30, -48), k(-32, -45)], 1.0)
	if why == "": why = await base.use("step_talk")
	if why != "":
		return why
	if not await base.wait_for(func() -> bool: return Dialogue.heard("B3_LAUGH"), 20.0):
		return "the recording never reached the laugh"
	await base.settle()
	why = await bot.walk_path([at("TABLE") + Vector3(3.4, 0, 0.8)], 0.9)
	if why == "": why = await base.use("step_read")
	await base.settle()
	return why if why != "" or QuestBook.is_done("Q_B3") else "Q_B3 did not complete"
