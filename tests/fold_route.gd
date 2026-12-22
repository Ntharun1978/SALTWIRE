class_name FoldRoute
extends RouteBot
## The main route on The Fold in stages, driven through the real buttons. Each stage returns "" or what went wrong.


func f(e: float, n: float) -> Vector3:
	return Data.origin("fold") + Geo.to_world(e, n, 0)


func pt(id: String) -> Vector3:
	return Data.point("fold", id)


func region() -> RegionFold:
	return App.world.regions["C"]


func story() -> FoldStory:
	return App.world.story.chapters["C"]


func sail_east() -> String:
	var why: String = await bot.walk_path([q(-6.4, 0), q(-12, 0), quay("CANAL_RING_E") + Vector3(1.2, 0, 0), quay("CANAL_RING_W") + Vector3(-1, 0, 0), q(-46.5, 12), q(-55.8, 12)], 0.9)
	if why == "": why = await use("step_board")
	if why != "":
		return why
	var dock: Vector3 = region().berth()["pos"]
	var way: Array = [q(-95, 0), q(-95, -95), q(0, -130), q(200, -150), dock + Geo.to_world(-40, 40), dock]
	for i: int in way.size():
		var last: bool = i == way.size() - 1
		if not await steer_boat(way[i], 5.0 if last else 16.0, not last):
			return "the skiff got stuck at %s going to %s" % [Geo.from_world(App.world.skiff.global_position), Geo.from_world(way[i])]
	bot.release()
	if not await wait_for(func() -> bool: return bot.p.interactor.label() == Data.text("step_land"), 12.0):
		return "no Land prompt at the dock, %.1f m away" % App.world.skiff.global_position.distance_to(dock)
	await bot.tap("step")
	await bot.seconds(0.5)
	return "" if bot.p.skiff == null and bot.p.is_on_floor() else "did not land"


func meet_venn() -> String:
	var why: String = await bot.walk_path([pt("DOCK"), f(-188.8, 124.6), f(-187.4, 118.8)], 1.0)
	if why == "": why = await bot.walk_path([pt("POST_C0") + Geo.flat(pt("VENN") - pt("POST_C0")).normalized() * 1.8], 1.0)
	if why == "": why = await use("step_stamp")
	if why == "": why = await bot.walk_path([pt("VENN") + Vector3(-2.0, 0, -1.6)], 1.4)
	await settle()
	if why != "" or not Dialogue.heard("C1_ARRIVE"):
		return why if why != "" else "Venn said nothing"
	why = await bot.walk_path([pt("PRACTICE_HORN") + Vector3(-0.8, 0, -1.6)], 1.0)
	await bot.tap("thread")
	if not await wait_for(func() -> bool: return QuestBook.puzzle("c1_practice", false), 14.0):
		return "the practice pulse never landed (target %s)" % bot.p.thread.target
	await settle()
	return why


func cliff_path() -> String:
	return await bot.walk_path([f(-160, 104), pt("FORK"), f(-142, 72), f(-132, 50), f(-124, 24), f(-108, 7), f(-95, 17), pt("HORN_RING") + Vector3(-2.0, 0, 0.6)], 1.5)


func silence() -> String:
	await bot.tap("thread")
	if not await wait_for(func() -> bool: return QuestBook.is_done("Q_C1"), 14.0):
		return "the door never opened (target %s)" % bot.p.thread.target
	await settle()
	await bot.seconds(2.0)
	return await bot.walk_path([f(-76, 20), f(-62, 12), pt("MC_PAD")], 1.4)


func bellram() -> String:
	await bot.walk_to(pt("MC_ARENA"), 8.0)
	var b: Bellram = region().stage.ram
	if App.world.boss != b:
		return "the Bellram did not start"
	await BellramPilot.new(bot, b).play(240.0)
	if not QuestBook.is_done("B_MC"):
		return "the Bellram was not freed (health %.0f)" % bot.p.health
	return "" if await wait_for(func() -> bool: return region().stair.down >= 1.0, 20.0) else "the stairs stayed up"


func organs() -> String:
	await settle()
	var why: String = await bot.walk_path([f(-36, 4), f(-23.5, -2.7), f(-9.4, -10.7), f(6, -19.9), f(11, -22)], 1.4)
	await settle()
	for i: int in 3:
		if why == "": why = await bot.walk_path([pt("ORGAN_%d" % (i + 1)) + Geo.flat(pt("SCARF_BARS") - pt("ORGAN_%d" % (i + 1))).normalized() * 1.9], 0.8)
		for turn: int in 3:
			if why != "" or story().organs[i].setting == FoldStory.WANTED[i]:
				break
			why = await use("step_turn")
			await bot.seconds(0.4)
	if why != "":
		return why
	if not await wait_for(func() -> bool: return QuestBook.puzzle("organ_solved", false), 14.0):
		return "the reply never came"
	await settle()
	await bot.seconds(2.0)
	return ""


func horn() -> String:
	var why: String = await bot.walk_path([f(32, -33.5), f(54, -43.5), pt("POST_C1") + Geo.flat(pt("HORN") - pt("POST_C1")).normalized() * 1.8], 1.2)
	if why == "": why = await use("step_stamp")
	if why == "": why = await bot.walk_path([pt("HORN") + Vector3(-2.6, 0, 1.6)], 0.9)
	for i: int in 6:
		if why != "" or story().horn.is_right():
			break
		why = await use("step_turn")
		await bot.seconds(0.5)
	if why != "":
		return why
	return "" if await wait_for(func() -> bool: return QuestBook.is_done("Q_C2"), 20.0) else "Q_C2 did not complete"


func ray() -> String:
	await settle()
	var why: String = await bot.walk_path([f(70, -53.4), pt("GC_PAD")], 1.4)
	if why != "":
		return why
	await bot.walk_to(pt("GC_ARENA"), 9.0)
	var r: ChorusRay = region().bowl.ray
	if App.world.boss != r:
		return "the Chorus Ray did not start"
	await RayPilot.new(bot, r).play(300.0)
	return "" if QuestBook.is_done("B_GC") else "the Chorus Ray was not freed (health %.0f)" % bot.p.health


func voice() -> String:
	if not await wait_for(func() -> bool: return region().restored, 30.0):
		return "the kites never came to rest"
	await settle()
	var why: String = await bot.walk_path([story().last_speaker.global_position + Vector3(0, 0, 2.0)], 1.0)
	await settle()
	if why == "": why = await use("step_listen")
	await settle()
	return why if why != "" or QuestBook.is_done("Q_C3") else "Q_C3 did not complete"
