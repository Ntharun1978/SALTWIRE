extends Node
## Everything on Kiln Sound that is not the main route: side stories, discoveries, hazards, camps, posts and the second rail.

const MAIN: Array = ["Q_00", "Q_B1", "B_MB", "Q_B2", "B_GB", "Q_B3"]

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _begin(done: Array, id: String, off: Vector3 = Vector3.ZERO) -> KilnRoute:
	bot.regions = ["H", "B"]
	bot.up_to = 5
	await bot.start("kiln_play_kiln", done, Data.point("kiln", id) + off)
	SaveStore.state["scenes_heard"].append("B1_ARRIVE")
	return KilnRoute.new(bot)


func _end(why: String) -> String:
	bot.stop()
	return why


func _relaunch() -> void:
	bot.release()
	App.world.safe_autosave()
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(8)


# Side stories

func _dev(route: KilnRoute, short: bool) -> String:
	var side: KilnSide = App.world.story.chapters["B"].side
	var why: String = await bot.walk_path([side.dev.global_position], 1.8)
	if why == "": why = await route.base.use("step_talk")
	await route.base.settle()
	if why == "" and short:
		why = await bot.walk_path([route.at("SHADE_RING_1") + Vector3(-1.4, 0, 0.4)], 1.0)
		await bot.tap("thread")
		await bot.seconds(1.0)
		if why == "" and not side.has_shade(0):
			return "the first shade never went up (target %s)" % bot.p.thread.target
		if why == "": why = await bot.walk_path([route.k(-91, -134), route.at("SHADE_RING_3") + Vector3(-1.4, 0, 0.4)], 1.0)
		await bot.tap("thread")
		await bot.seconds(1.0)
		if why == "" and not side.has_shade(1):
			return "the second shade never went up"
	elif why == "":
		why = await bot.walk_path([route.at("TUNNEL_LEVER") + Vector3(-1.2, 0, -0.8)], 1.0)
		if why == "": why = await route.base.use("step_pull")
	if why != "":
		return why
	# Halfway there the app closes. Dev goes on from the last stop.
	var trail: Array[Vector3] = []
	for i: int in 60 * 240:
		if i == 60 * 20:
			await _relaunch()
			trail.clear()
			Settings.set_value("invulnerable", true)
			side = App.world.story.chapters["B"].side
		if side.dev_step() == 3:
			break
		# Iri walks in Dev's footsteps, a few metres behind.
		if trail.is_empty() or Geo.flat_distance(trail.back(), side.dev.global_position) > 1.0:
			trail.append(side.dev.global_position)
		while trail.size() > 1 and Geo.flat_distance(trail[0], bot.p.global_position) < 0.9:
			trail.remove_at(0)
		if trail.size() > 5 or Geo.flat_distance(side.dev.global_position, bot.p.global_position) > 8.0:
			bot.steer(trail[0] - bot.p.global_position)
		else:
			bot.halt()
		await bot.talk()
		await bot.frames(1)
	bot.halt()
	if side.dev_step() != 3:
		return "Dev stopped with heat %.2f at %s" % [side.heat, Geo.from_world(side.dev.global_position - Data.origin("kiln")).snappedf(0.1)]
	why = await bot.walk_path(trail, 1.8)
	if why == "": why = await route.base.use("step_talk")
	await route.base.settle()
	return why if why != "" or QuestBook.is_done("S_B1") else "S_B1 did not complete"


func test_the_medicine_reaches_the_forge_by_the_short_path() -> String:
	var route: KilnRoute = await _begin(["Q_00"], "POST_B0", Vector3(1.5, 0, 1))
	Settings.set_value("invulnerable", true)
	return _end(await _dev(route, true))


func test_the_medicine_reaches_the_forge_through_the_gallery_after_everything() -> String:
	var route: KilnRoute = await _begin(MAIN, "POST_B0", Vector3(1.5, 0, 1))
	Settings.set_value("invulnerable", true)
	var why: String = await _dev(route, false)
	var seals: int = SaveStore.state["seals_earned"].size()
	return _end(why if why != "" or seals >= 1 else "no seal for S_B1")


func test_the_lens_with_the_fish_in_it() -> String:
	var route: KilnRoute = await _begin(["Q_00", "Q_B1", "B_MB"], "POTTER", Vector3(1.4, 0, 1.2))
	var side: KilnSide = App.world.story.chapters["B"].side
	var why: String = await route.base.use("step_talk")
	await route.base.settle()
	for i: int in [0, 1]:
		if why == "": why = await bot.walk_path([side._lenses[i].global_position + Vector3(0, 0, 1.0)], 0.5)
		if why == "": why = await route.base.use("step_hold_up")
		if why == "" and not side._lenses[i].get_meta("mark").visible:
			return _end("no picture on the ground under lens %d" % i)
		if why == "": why = await route.base.use("step_take")
		if why == "": why = await bot.walk_path([route.k(34, 55), route.at("NURSERY") + Vector3(-5.0, 0, 0)], 1.0)
		if why == "": why = await route.base.use("step_place")
		if i == 0 and why == "" and QuestBook.puzzle("lens_fitted", false):
			return _end("the spider was accepted")
		if i == 0 and why == "": why = await bot.walk_path([route.k(34, 55)], 1.0)
	await route.base.settle()
	return _end(why if why != "" or QuestBook.is_done("S_B2") else "S_B2 did not complete")


# Discoveries

func test_two_discoveries_need_nothing_and_the_rim_needs_heatstep() -> String:
	var route: KilnRoute = await _begin(["Q_00"], "DISC_SINGING_SAND", Vector3(-6, 0.5, 0))
	Settings.set_value("invulnerable", true)
	var why: String = await bot.walk_path([route.at("DISC_SINGING_SAND")], 1.6)
	if why == "": why = await route.base.use("step_listen")
	bot.p.place(route.k(-108, -172) + Vector3.UP * 2.6, 0.0)
	await bot.frames(20)
	if why == "": why = await bot.walk_path([route.k(-88, -180), route.at("DISC_CRACKED_LENS")], 1.6)
	if why == "": why = await route.base.use("step_look")
	if why == "" and SaveStore.state["discoveries"].size() != 2:
		why = "%d discoveries" % SaveStore.state["discoveries"].size()
	if why != "":
		return _end(why)
	bot.p.place(route.at("HEAT_1") + Vector3(-4, 0.4, 3), 0.0)
	await bot.frames(30)
	await _lift(route, "HEAT_1", "HEAT_2")
	return _end("the first ledge can be reached without Heatstep" if bot.p.global_position.y > 29.0 else "")


func test_the_kiln_rim_with_heatstep() -> String:
	var route: KilnRoute = await _begin(MAIN, "HEAT_1", Vector3(-4, 0.4, 3))
	var why: String = ""
	for pair: Array in [["HEAT_1", "HEAT_2"], ["HEAT_2", "HEAT_3"], ["HEAT_3", "DISC_KILN_RIM"]]:
		if why == "" and not await _lift(route, pair[0], pair[1]):
			why = "no way from %s to %s (at %s)" % [pair[0], pair[1], Geo.from_world(bot.p.global_position - Data.origin("kiln")).snappedf(0.1)]
	if why == "": why = await bot.walk_path([route.at("DISC_KILN_RIM")], 1.8)
	if why == "": why = await route.base.use("step_look")
	return _end(why if why != "" or QuestBook.has_discovery("DISC_KILN_RIM") else "the rim was not noted")


func _lift(route: KilnRoute, from: String, to: String) -> bool:
	var goal: Vector3 = route.at(to)
	await bot.walk_to(route.at(from), 0.5, 6.0)
	await bot.tap("step")
	await bot.frames(9)
	await bot.tap("step")
	for i: int in 200:
		var gap: Vector3 = Geo.flat(goal - bot.p.global_position)
		bot.steer(gap, clampf(gap.length() / 2.0, 0.3, 1.0))
		if gap.length() < 0.6:
			bot.halt()
		await bot.frames(1)
		if i > 20 and bot.p.is_on_floor():
			break
	bot.halt()
	await bot.frames(10)
	return bot.p.global_position.y > goal.y - 0.6


# Hot glass

func test_hot_glass_hisses_for_two_seconds_before_it_burns() -> String:
	var route: KilnRoute = await _begin(["Q_00"], "BARGES_START")
	var pool: HotGlass = route._pools()[0]
	bot.p.place(pool.global_position + Vector3.UP * 0.2, 0.0)
	while pool.phase != HotGlass.Phase.COOL:
		await bot.frames(1)
	bot.p.combat.health = 100.0
	var warned: float = 0.0
	for i: int in 60 * 12:
		await bot.frames(1)
		if pool.phase == HotGlass.Phase.HISS:
			warned += 1.0 / 60.0
		if bot.p.health < 100.0:
			break
	if bot.p.health >= 100.0:
		return _end("it never burned")
	if warned < 1.95:
		return _end("only %.2f s of warning" % warned)
	# The shadow of the next barge is safe, whatever the glass does.
	var shade: Vector3 = route.k(8, -71.5)
	bot.p.place(Vector3(shade.x, App.world.ground_height(shade) + 0.2, shade.z), 0.0)
	await bot.frames(30)
	bot.p.combat.health = 100.0
	await bot.seconds(8.0)
	return _end("" if bot.p.health == 100.0 else "the shade under the barge burned (%s)" % Geo.from_world(bot.p.global_position - Data.origin("kiln")).snappedf(0.1))


func test_the_river_warns_and_later_cools_for_good() -> String:
	var route: KilnRoute = await _begin(["Q_00"], "STONES_START")
	var mid: Vector3 = route.k(-84, -42)
	bot.p.place(Vector3(mid.x, App.world.ground_height(mid) + 0.2, mid.z), 0.0)
	var time: float = 0.0
	while bot.p.health >= 100.0 and time < 6.0:
		await bot.frames(1)
		time += 1.0 / 60.0
	if time < 2.0 or time >= 6.0:
		return _end("the river burned after %.2f s" % time)
	bot.stop()
	route = await _begin(MAIN, "RAMP_END")
	bot.p.place(Vector3(mid.x, App.world.ground_height(mid) + 0.2, mid.z), 0.0)
	await bot.seconds(5.0)
	return _end("" if bot.p.health == QuestBook.max_health() else "the cooled river still burns")


# Everything else

func test_the_right_rail_shows_the_view_and_comes_back() -> String:
	var route: KilnRoute = await _begin(["Q_00", "Q_B1", "B_MB"], "CART_VENT", Vector3(-2.4, 0.1, 0.6))
	await bot.frames(20)
	var why: String = await route.throw_switch("SWITCH_R")
	if why == "": why = await bot.walk_path([route.region.cart.global_position + Vector3(-1.8, 0, 1.2)], 0.8)
	if why == "": why = await route.base.use("step_ride")
	if why == "" and not await route.base.wait_for(func() -> bool: return not route.region.cart.riding and bot.p.is_on_floor(), 24.0):
		why = "the cart never came back"
	if why == "" and not Dialogue.heard("B2_VIEW"):
		why = "nobody looked at the view"
	if why == "" and Geo.flat_distance(bot.p.global_position, route.at("CART")) > 6.0:
		why = "Iri was left at %s" % Geo.from_world(bot.p.global_position - Data.origin("kiln")).snappedf(0.1)
	return _end(why)


func test_the_writing_is_backwards_outside_and_right_inside() -> String:
	var route: KilnRoute = await _begin(["Q_00", "Q_B1"], "WINDOW_IN")
	var story: KilnStory = App.world.story.chapters["B"]
	var words: Label3D = story._writing
	var inside: Vector3 = route.at("WINDOW_IN") - words.global_position
	var good: bool = words.text == Data.text("window_words") and words.double_sided and words.global_basis.z.dot(Geo.flat(inside)) > 0.5
	return _end("" if good else "the writing faces the yard or is not finished: '%s'" % words.text)


func test_the_practice_pane_teaches_the_vent() -> String:
	var route: KilnRoute = await _begin(["Q_00"], "PRACTICE_VENT", Vector3(1.4, 0.2, 0.6))
	await bot.frames(20)
	await bot.tap("thread")
	var ok: bool = await route.base.wait_for(func() -> bool: return QuestBook.puzzle("kiln_practice", false), 12.0)
	return _end("" if ok else "the pane stayed clear (target %s)" % bot.p.thread.target)


func test_camps_keep_away_from_posts_and_lessons() -> String:
	await _begin(["Q_00", "Q_B1", "B_MB"], "POST_B0", Vector3(1.5, 0.2, 1))
	var count: int = 0
	for camp: Dictionary in Data.file("fights_r1")["camps"]:
		if camp["region"] != "B":
			continue
		count += 1
		var at: Vector3 = Data.origin("kiln") + Geo.to_world(camp["at"][0], camp["at"][1], 0)
		if App.world.ground_height(at) < 0.3:
			return _end(camp["id"] + " stands in the sea")
		for id: String in ["POST_B0", "POST_B1", "PRACTICE_VENT", "RUMI", "MB_ARENA", "GB_ARENA", "SHADE_RING_2", "FORGE"]:
			if Geo.flat_distance(at, Data.point("kiln", id)) < 26.0:
				return _end("%s is too close to %s" % [camp["id"], id])
	return _end("" if count == 4 else "%d camps" % count)


func test_misprint_and_drummer_can_be_beaten_unhurt() -> String:
	for kind: String in ["misprint", "drummer"]:
		var route: KilnRoute = await _begin(["Q_00", "Q_B1", "B_MB"], "MB_ARENA", Vector3(-4, 0.2, 0))
		var c: Creature = App.world.fights.add_creature(kind, route.at("MB_ARENA") + Vector3(4, 0.2, 0))
		var time: float = 0.0
		while time < 60.0 and is_instance_valid(c) and not c.is_released():
			await bot.frames(1)
			time += 1.0 / 60.0
			_spar(c)
		var health: float = bot.p.health
		var won: bool = not is_instance_valid(c) or c.is_released()
		print("  %s: %.1f s, %.0f damage taken" % [kind, time, 100.0 - health])
		bot.stop()
		if not won:
			return kind + " was not freed in a minute"
		if health < 84.0:
			return "%s did %.0f damage" % [kind, 100.0 - health]
	return ""


func _spar(c: Creature) -> void:
	var p: Player = bot.p
	Input.action_release("dodge")
	var to: Vector3 = Geo.flat(c.global_position - p.global_position)
	if c.state == Creature.State.EXPOSED:
		if to.length() > 2.2:
			bot.steer(to)
			Input.action_release("strike")
		else:
			bot.halt()
			Input.action_press("strike")
		return
	Input.action_release("strike")
	if c.state == Creature.State.TELL or c.state == Creature.State.ACT:
		var left: float = c.tell_length() - c.time
		bot.steer(to.rotated(Vector3.UP, PI / 2.0) if c is Misprint else -to)
		if c.state == Creature.State.TELL and left < 0.12:
			Input.action_press("dodge")
	elif to.length() > 4.5:
		bot.steer(to)
	else:
		bot.halt()


func test_posts_and_travel() -> String:
	await _begin(MAIN, "POST_B0", Vector3(1.5, 0.2, 1))
	for id: String in ["POST_H0", "POST_B0", "POST_B1"]:
		QuestBook.add_post(id)
	for id: String in ["POST_B1", "POST_H0", "POST_B0", "POST_B1"]:
		if not await Travel.go_to_post(id):
			return _end("cannot travel to %s (%s)" % [id, Travel.blocked_reason(id)])
		await bot.seconds(1.0)
		if not bot.p.is_on_floor() or Geo.flat_distance(bot.p.global_position, Travel.pad(id)) > 5.0:
			return _end("landed badly at %s: %s" % [id, Geo.from_world(bot.p.global_position)])
	return _end("")


func test_the_restored_island_after_a_relaunch() -> String:
	await _begin(MAIN, "POST_B1", Vector3(1.0, 0.2, 1))
	await _relaunch()
	var region: RegionKiln = App.world.regions["B"]
	var story: KilnStory = App.world.story.chapters["B"]
	var why: String = ""
	if region.is_hot() or not region.is_gate_open("ramp") or not region.is_gate_open("weir"):
		why = "the river is still shut"
	elif story.breakfast.visible or not QuestBook.puzzle("rumi_cup", false):
		why = "the breakfast is still running, or there is no cup"
	elif not region.mother.is_free() or region.mother.state != Boss.State.DORMANT or region.cart.pumps.size() != 2:
		why = "the guardian or the hares are not where they belong"
	return _end(why)
