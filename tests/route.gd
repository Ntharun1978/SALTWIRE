class_name RouteBot
extends RefCounted
## The Release 1 route in stages, driven through the real buttons. Each stage returns "" or what went wrong.

var bot: TestBot


func _init(b: TestBot) -> void:
	bot = b


func q(e: float, n: float) -> Vector3:
	return Geo.to_world(e, n, 0)


func r(e: float, n: float) -> Vector3:
	return Data.origin("rainroot") + Geo.to_world(e, n, 0)


func quay(id: String) -> Vector3:
	return Data.point("quay", id)


func rain(id: String) -> Vector3:
	return Data.point("rainroot", id)


func use(label: String) -> String:
	## Presses Step, but only if it would do what we expect.
	await bot.frames(6)
	var now: String = bot.p.interactor.label()
	if now != Data.text(label):
		return "Step offers '%s' instead of '%s' at %s" % [now, Data.text(label), Geo.from_world(bot.p.global_position).snappedf(0.1)]
	await bot.tap("step")
	await bot.frames(4)
	return ""


func settle(limit: float = 12.0) -> void:
	## Lets queued scenes play out.
	for i: int in int(limit * 60.0):
		await bot.talk()
		await bot.frames(1)
		if SaveStore.state["scene_queue"].is_empty() and Dialogue.current == "" and i > 20:
			return


func wait_for(test: Callable, limit: float) -> bool:
	for i: int in int(limit * 60.0):
		if test.call():
			return true
		await bot.talk()
		await bot.frames(1)
	return false


func prologue() -> String:
	var story: QuayStory = App.world.story.quay
	await settle()
	if not await wait_for(func() -> bool: return story.step() == 1 and story._roll < 0.0, 8.0):
		return "the wheel never rolled out (step %d)" % story.step()
	var why: String = await bot.walk_path([story._wheel.global_position], 1.4)
	if why == "": why = await use("step_take")
	if why == "": why = await bot.walk_path([q(1.5, -4), quay("WALL_MAP")], 1.4)
	if why == "": why = await use("step_use")
	await settle()
	if why == "": why = await use("step_read")
	await settle()
	if why == "": why = await bot.walk_path([q(-4, -3), q(-6.4, 0), q(-12, 0), quay("CANAL_RING_E") + Vector3(0.8, 0, 0)], 1.4)
	if why != "":
		return why
	await settle()
	await bot.tap("thread")
	await bot.seconds(0.8)
	why = await bot.walk_path([quay("CANAL_RING_W") + Vector3(-3.5, 0, -2)], 1.0)
	if why != "":
		return why
	if not await wait_for(func() -> bool: return story.step() >= 5, 20.0):
		return "the seller never arrived (step %d)" % story.step()
	if not await wait_for(func() -> bool: return story.crossed >= 4, 20.0):
		return "only %d customers crossed" % (story.crossed - 1)
	why = await nipper()
	if why != "":
		return why
	why = await bot.walk_path([q(-46.5, 20.4), q(-56.0, 20.4)], 1.0)
	if why != "":
		return why
	await bot.tap("thread")
	if not await wait_for(func() -> bool: return story.step() >= 7, 14.0):
		return "the bell never rang (link %s, target %s)" % [bot.p.thread.link, bot.p.thread.target]
	why = await bot.walk_path([q(-46.5, 20.4), quay("CANAL_RING_W") + Vector3(-1, 0, 0), quay("CANAL_RING_E") + Vector3(1.4, 0, 0), q(-12, 0), q(-6.4, 0), q(-3.4, -3.0), quay("POST_H0") + Vector3(0, 0, 1.4)], 1.1)
	if why == "": why = await use("step_stamp")
	await settle()
	await bot.seconds(0.6)
	await bot.tap("step")
	await bot.frames(10)
	return why if why != "" or QuestBook.is_done("Q_00") else "Q_00 did not complete"


func nipper() -> String:
	var p: Player = bot.p
	for i: int in 60 * 60:
		await bot.talk()
		await bot.frames(1)
		if App.world.story.quay.step() >= 6:
			bot.release()
			return ""
		Input.action_release("dodge")
		var c: Creature = App.world.story.quay._nipper
		if c == null or not is_instance_valid(c) or c.is_released():
			bot.halt()
			Input.action_release("strike")
			continue
		_fight(p, c)
	return "the nipper was not freed (state %s, health %.0f)" % [App.world.story.quay._nipper.state, p.health]


func _fight(p: Player, c: Creature) -> void:
	var to: Vector3 = Geo.flat(c.global_position - p.global_position)
	if c.state == Creature.State.EXPOSED:
		bot.steer(to)
		if to.length() < 2.4:
			bot.halt()
			Input.action_press("strike")
		return
	Input.action_release("strike")
	if c.state == Creature.State.TELL and c.time > c.tell_length() * 0.74:
		bot.steer(to.rotated(Vector3.UP, PI / 2.0))
		if c.time > c.tell_length() - 0.12:
			Input.action_press("dodge")
	elif to.length() > 5.0:
		bot.steer(to)
	else:
		bot.halt()


func sail() -> String:
	var why: String = await bot.walk_path([q(-6.4, 0), q(-12, 0), quay("CANAL_RING_E") + Vector3(1.2, 0, 0), quay("CANAL_RING_W") + Vector3(-1, 0, 0), q(-46.5, 12), q(-55.8, 12)], 0.9)
	if why == "": why = await use("step_board")
	if why != "":
		return why
	var dock: Vector3 = App.world.regions["A"].berth()["pos"]
	var way: Array = [Vector3(-90, 0, -12), Vector3(-330, 0, -150), dock + Vector3(26, 0, 14), dock]
	for i: int in way.size():
		var ok: bool = await steer_boat(way[i], 14.0 if i < 3 else 5.0, i < 3)
		if not ok:
			return "the skiff got stuck at %s going to %s" % [Geo.from_world(App.world.skiff.global_position), Geo.from_world(way[i])]
	bot.release()
	if not await wait_for(func() -> bool: return bot.p.interactor.label() == Data.text("step_land"), 12.0):
		return "no Land prompt at the dock, %.1f m away" % App.world.skiff.global_position.distance_to(dock)
	await bot.tap("step")
	await bot.seconds(0.5)
	return "" if bot.p.skiff == null and bot.p.is_on_floor() else "did not land"


func steer_boat(goal: Vector3, near: float, fast: bool) -> bool:
	for i: int in 60 * 90:
		var d: Vector3 = Geo.flat(goal - App.world.skiff.global_position)
		if d.length() < near:
			return true
		bot.steer(d, 1.0 if d.length() > 25.0 or fast else 0.35)
		if fast and d.length() > 40.0:
			Input.action_press("strike")
		else:
			Input.action_release("strike")
		await bot.frames(1)
	return false


func name_puzzle() -> String:
	var why: String = await bot.walk_path([r(186, -120.5), rain("LIO") + Vector3(1.8, 0, 1.0)], 1.0)
	await settle()
	if why == "": why = await bot.walk_path([r(172, -106)], 1.0)
	# A wrong tile first. It costs nothing.
	if why == "": why = await bot.walk_path([r(170.3, -104.8)], 0.6)
	if why == "": why = await use("step_take")
	if why == "": why = await bot.walk_path([rain("LIO") + Vector3(1.0, 0, 2.0)], 1.0)
	if why == "": why = await use("step_look")
	if why == "" and App.world.story.rain.step() != 1:
		return "a wrong tile was accepted"
	if why == "": why = await bot.walk_path([r(172, -105)], 0.6)
	if why == "": why = await use("step_take")
	if why == "": why = await bot.walk_path([rain("LIO") + Vector3(1.0, 0, 2.0)], 1.0)
	if why == "": why = await use("step_look")
	await settle()
	return why if why != "" or App.world.story.rain.step() == 2 else "the fish tile was refused"


func mud_path() -> String:
	return await bot.walk_path([r(170, -106), r(150, -97), r(132, -92), r(114, -78), r(103, -64), rain("SLUICE_RING") + Vector3(1.4, 0, 0.6)], 1.6)


func canopy_path() -> String:
	var region: RegionRainroot = App.world.regions["A"]
	var why: String = await bot.walk_path([r(170, -106), r(150, -97), region.site("LADDER_CANOPY") + Vector3(1.0, 0, 0)], 1.0)
	if why != "":
		return why
	if bot.p.interactor.label() != Data.text("step_climb"):
		return "no Climb at the canopy ladder (%s)" % bot.p.interactor.label()
	if not await bot.climb_up(20.0):
		return "did not reach the canopy (%s)" % Geo.from_world(bot.p.global_position)
	return await bot.walk_path([region.site("CANOPY_A"), region.site("CANOPY_B"), region.site("CANOPY_C"), region.site("CANOPY_D"), rain("SLUICE_RING") + Vector3(1.4, 0, 0.6)], 1.0)


func sluice() -> String:
	# A relaunch puts Iri at the last safe spot. That is further back if a creature was near at the end.
	var from: Vector3 = Geo.from_world(bot.p.global_position)
	var why: String = await bot.walk_path([rain("SLUICE_RING") + Vector3(1.4, 0, 0.6)], 1.6)
	if why != "":
		return "%s (started at %s)" % [why, from]
	await bot.tap("thread")
	if not await wait_for(func() -> bool: return QuestBook.is_done("Q_A1"), 14.0):
		return "the drum never opened (target %s, at %s, started at %s)" % [bot.p.thread.target, Geo.from_world(bot.p.global_position), from]
	await settle()
	await bot.seconds(2.0)
	return await bot.walk_path([r(88, -64), r(78, -63), r(66, -50), r(56, -36), rain("MA_PAD")], 1.4)


func heron() -> String:
	await bot.walk_to(rain("MA_ARENA"), 7.0)
	var h: Hem = App.world.regions["A"].hem
	if App.world.boss != h:
		return "Hem did not start"
	await HemPilot.new(bot, h).play(240.0)
	if not QuestBook.is_done("B_MA"):
		return "Hem was not freed (health %.0f)" % bot.p.health
	return "" if await wait_for(func() -> bool: return h.perched and h.state == Boss.State.DORMANT, 20.0) else "Hem never perched"


func orchard() -> String:
	var region: RegionRainroot = App.world.regions["A"]
	await settle()
	var why: String = await bot.walk_path([region.site("HEM_PERCH") + Vector3(2.0, 0, 1.6)], 1.6)
	if why == "": why = await use("step_ride")
	await wait_for(func() -> bool: return bot.p.state == Player.State.GROUND, 5.0)
	if why == "": why = await bot.walk_path([region.site("AQUEDUCT_END"), r(-12, 36)], 1.2)
	if why != "":
		return why
	var story: RainrootStory = App.world.story.rain
	for i: int in 3:
		why = await bot.walk_path([story.baskets[i].global_position + Vector3(0, 0, 1.3)], 0.8)
		for turn: int in 5:
			if why != "" or story.face(i) == RainrootStory.WANTED[i]:
				break
			why = await use("step_turn")
			await bot.seconds(0.5)
		if why != "":
			return why
	await settle()
	return "" if story.baskets_match() else "the baskets do not match"


func cistern() -> String:
	var why: String = await bot.walk_path([r(-34, 52), rain("RAIN_LIFT")], 1.4)
	if why == "": why = await use("step_ride")
	await wait_for(func() -> bool: return bot.p.state == Player.State.GROUND, 8.0)
	if why == "": why = await bot.walk_path([rain("POST_A1") + Vector3(1.2, 0, -1.2)], 1.0)
	if why == "": why = await use("step_stamp")
	if why == "": why = await bot.walk_path([r(-61.5, 79.8)], 1.0)
	if why == "": why = await use("step_look")
	await settle()
	return why if why != "" or QuestBook.is_done("Q_A2") else "Q_A2 did not complete"


func root_clerk() -> String:
	await bot.walk_to(rain("GA_ARENA"), 9.0)
	var c: RootClerk = App.world.regions["A"].clerk
	if App.world.boss != c:
		return "the Clerk did not start"
	await ClerkPilot.new(bot, c).play(300.0)
	return "" if QuestBook.is_done("B_GA") else "the Clerk was not freed (health %.0f)" % bot.p.health


func order() -> String:
	await wait_for(func() -> bool: return App.world.regions["A"].clerk._set_free, 10.0)
	await settle()
	var why: String = await bot.walk_path([r(-72, 92.6)], 1.2)
	if why == "": why = await use("step_read")
	await settle()
	if not await wait_for(func() -> bool: return QuestBook.is_done("Q_A3"), 12.0):
		return "Q_A3 did not complete"
	if Data.max_release() > 1:
		return "" if await wait_for(func() -> bool: return Dialogue.heard("RADIO_1") or Dialogue.current == "RADIO_1", 20.0) else "Sela never called"
	if not await wait_for(func() -> bool: return App.has_screen("ending"), 20.0):
		return "no ending card (queue %s, current %s)" % [SaveStore.state["scene_queue"], Dialogue.current]
	App.pop_all()
	return why
