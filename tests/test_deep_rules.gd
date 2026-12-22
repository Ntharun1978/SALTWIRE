extends Node
## Lantern Deep: both side stories, hidden places, and the things that must stay safe, kind and secret.

var bot: TestBot = TestBot.new()


func _ready() -> void:
	bot.regions = ["H", "D"]
	bot.up_to = 5
	add_child(bot)


func deep(id: String) -> Vector3:
	return Data.point("deep", id)


func island() -> RegionDeep:
	return App.world.regions["D"]


func at(e: float, n: float, up: float = 0.0) -> Vector3:
	return Data.origin("deep") + Geo.to_world(e, n, up)


func _stages(done: Array, start: Vector3, stages: Array) -> String:
	await bot.start("deep_rules", done, start)
	App.world.fights._awake = {"D_SHORE_cleared": true, "D_POOLS_cleared": true, "D_WEST_cleared": true}
	var route: DeepRoute = DeepRoute.new(bot)
	for s: String in stages:
		var why: String = await Callable(route, s).call()
		if why != "":
			bot.stop()
			return s + ": " + why
	bot.stop()
	return ""


func test_a_lamp_for_one_person() -> String:
	return await _stages(["Q_00"], deep("POST_D0") + Geo.to_world(2, 1, 0), ["omi"])


func test_model_boats() -> String:
	return await _stages(["Q_00", "Q_D1", "B_MD"], at(96, 133, 2.6), ["boats"])


func test_shade_opens_the_breathing_cave() -> String:
	return await _stages(["Q_00", "Q_D1", "B_MD", "Q_D2", "B_GD"], at(-110, 113, 3.2), ["shade_cave"])


func test_shade_is_needed() -> String:
	await bot.start("deep_rules", ["Q_00"], deep("SHADE_BEAM") + Geo.to_world(0.4, 1.4, 0.2))
	await bot.tap("thread")
	await bot.seconds(1.5)
	var open: bool = island().mirror_wall.is_open
	bot.stop()
	return "the wall opened without Shade" if open else ""


func test_two_open_discoveries() -> String:
	for q: Array in [["DISC_REEF_SHELF", at(105, 38, 16.8)], ["DISC_BRASS_EYELID", at(-164, -66, 2)]]:
		await bot.start("deep_rules", ["Q_00"], q[1])
		App.world.fights._awake = {"D_SOUTH_cleared": true}
		var why: String = await bot.walk_path([deep(q[0]) + Geo.flat(q[1] - deep(q[0])).normalized() * 1.7], 0.7)
		if why == "":
			why = await RouteBot.new(bot).use("step_look")
		var found: bool = QuestBook.has_discovery(q[0])
		bot.stop()
		if why != "" or not found:
			return "%s: %s" % [q[0], why]
	return ""


func test_every_point_has_a_floor() -> String:
	await bot.start("deep_rules", ["Q_00"], deep("DOCK"))
	await bot.frames(4)
	var space: PhysicsDirectSpaceState3D = bot.p.get_world_3d().direct_space_state
	var bad: PackedStringArray = []
	for id: String in Data.file("layout_r1")["deep"]:
		var p: Vector3 = deep(id)
		if id == "OMI_WINDOW":
			p += island().booth_line() * 1.0
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0, 1)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or absf(hit["position"].y - p.y) > 0.9:
			bad.append("%s %s" % [id, "none" if hit.is_empty() else "%.1f" % (hit["position"].y - p.y)])
	bot.stop()
	return ", ".join(bad)


func test_the_tide_carries_and_never_hurts() -> String:
	for e: float in [-20.0, 9.0, 21.0]:
		await bot.start("deep_rules", ["Q_00"], at(e, 46, 1.3))
		var tide: DeepTide = App.world.story.chapters["D"].tide
		var rise: float = -1.0
		for i: int in 60 * 16:
			await bot.frames(1)
			await bot.talk()
			if tide.wave == DeepTide.Wave.RISE and rise < 0.0:
				rise = i / 60.0
			if tide.carried > 0 and not tide.riding:
				break
		await bot.seconds(0.6)
		await bot.talk()
		var spot: float = Geo.flat_distance(bot.p.global_position, deep("SAFE_LADDER"))
		var ok: bool = tide.carried == 1 and rise > 4.0 and spot < 3.0 and bot.p.health == 100.0
		if not ok:
			bot.stop()
			return "from %.0f: carried %d, marks rose at %.1f s, %.1f m from the ladder, health %.0f" % [e, tide.carried, rise, spot, bot.p.health]
		await bot.walk_to(deep("SAFE_LADDER") + Geo.to_world(0, -0.5, 0), 0.7)
		var up: bool = await bot.climb_up(16.0)
		var high: float = Geo.from_world(bot.p.global_position).z
		bot.stop()
		if not up or high < 9.0:
			return "the safe ladder leads to %.1f m" % high
	return ""


func test_shelves_stay_dry() -> String:
	await bot.start("deep_rules", ["Q_00"], deep("HALL"))
	var tide: DeepTide = App.world.story.chapters["D"].tide
	for s: Vector3 in island().shelves():
		bot.p.place(s + Vector3.UP * 0.1, 0.0)
		await bot.seconds(15.0)
		if tide.carried > 0 or bot.p.health < 100.0:
			bot.stop()
			return "the wave reached the shelf at %s" % Geo.from_world(s)
	bot.stop()
	return ""


func test_pools_of_light_burn_and_rest() -> String:
	await bot.start("deep_rules", ["Q_00"], deep("CATWALK"))
	var tide: DeepTide = App.world.story.chapters["D"].tide
	bot.p.place(island().site("CAT_B") + Vector3.UP * 0.2, 0.0)
	await bot.seconds(12.0)
	if bot.p.health < 100.0:
		return "the landing between two lights is not safe"
	var route: DeepRoute = DeepRoute.new(bot)
	bot.p.place(at(13, route._catwalk_n(13), 9.7), 0.0)
	await bot.seconds(12.0)
	var left: float = bot.p.health
	bot.stop()
	return "" if left < 99.0 and left > 40.0 else "standing in a light left %.0f health, %d pools" % [left, tide.pools.size()]


func test_scanner_is_grounded_by_cover() -> String:
	await bot.start("deep_rules", ["Q_00"], at(104, 88, 6))
	var camp: Vector3 = App.world.fights._camp_point({"region": "D", "at": [112, 92]})
	App.world.fights._awake = {"D_SHORE_cleared": true}
	var c: Scanner = App.world.fights.add_creature("scanner", camp, "D_SHORE")
	var screen: Vector3 = island().on_ground(108.5, 96.5)
	for i: int in 60 * 25:
		await bot.frames(1)
		# Keep the mirror between Iri and the lens.
		var behind: Vector3 = screen + Geo.flat(screen - c.global_position).normalized() * 1.1
		if Geo.flat_distance(behind, bot.p.global_position) > 0.35:
			bot.steer(behind - bot.p.global_position)
		else:
			bot.halt()
		if c._grounded:
			break
	var ok: bool = c._grounded and c.state == Creature.State.EXPOSED and c._exposed_length() == 4.0
	var health: float = bot.p.health
	bot.stop()
	return "" if ok and health > 85.0 else "grounded %s, health %.0f" % [ok, health]


func test_shade_blinds_a_scanner() -> String:
	await bot.start("deep_rules", ["Q_00", "Q_D1", "B_MD", "Q_D2", "B_GD"], deep("SHADE_BEAM") + Geo.to_world(0.4, 1.4, 0.2))
	App.world.fights._awake = {"D_WEST_cleared": true}
	var whole: float = bot.p.health
	var c: Scanner = App.world.fights.add_creature("scanner", at(-111, 113, 3.2))
	await bot.seconds(0.4)
	await bot.tap("thread")
	await bot.seconds(0.5)
	await bot.walk_to(deep("SHADE_BEAM").lerp(deep("BLACK_MIRROR"), 0.4), 0.5)
	for i: int in 60 * 9:
		await bot.frames(1)
		if c._grounded:
			break
	var health: float = bot.p.health
	var grounded: bool = c._grounded
	bot.stop()
	return "" if grounded and health == whole else "grounded %s, health %.0f" % [grounded, health]


func test_camps_can_be_freed() -> String:
	for id: String in ["D_POOLS", "D_WEST", "D_SOUTH", "D_REEF"]:
		var camp: Dictionary = Data.file("fights_r1")["camps"].filter(func(c: Dictionary) -> bool: return c["id"] == id)[0]
		await bot.start("deep_rules", ["Q_00"], at(camp["at"][0] + 6, camp["at"][1] - 6, 9))
		for other: Dictionary in Data.file("fights_r1")["camps"]:
			App.world.fights._awake[other["id"] + "_cleared"] = true
		for c: Creature in App.world.fights.creatures:
			c.queue_free()
		await bot.frames(2)
		for entry: Array in camp["creatures"]:
			App.world.fights.add_creature(entry[0], App.world.fights._camp_point(camp, entry), id)
		var free: bool = await CampPilot.new(bot).play(75.0)
		var health: float = bot.p.health
		var left: int = App.world.fights.creatures.filter(func(c: Creature) -> bool: return not c.is_released()).size()
		bot.stop()
		if not free:
			return "%s: %d left, health %.0f" % [id, left, health]
	return ""


func test_posts_and_travel() -> String:
	await bot.start("deep_rules", ["Q_00", "Q_D1", "B_MD"], deep("POST_D0") + Geo.to_world(1.2, 0.8, 0.2))
	var route: DeepRoute = DeepRoute.new(bot)
	for id: String in ["POST_D0", "POST_D1"]:
		bot.p.place(deep(id) + Geo.to_world(-0.6, 1.4, 0.2), 0.0)
		await bot.seconds(0.6)
		var why: String = await route.use("step_stamp")
		if why != "":
			bot.stop()
			return id + ": " + why
	await bot.seconds(5.5)
	for id: String in ["POST_D0", "POST_H0", "POST_D1"]:
		if not await Travel.go_to_post(id):
			var no: String = Travel.blocked_reason(id)
			bot.stop()
			return "travel to %s was refused: %s" % [id, no]
		await bot.seconds(1.0)
		if Geo.flat_distance(bot.p.global_position, Travel.pad(id)) > 3.0 or not bot.p.is_on_floor():
			var where: Vector3 = Geo.from_world(bot.p.global_position)
			bot.stop()
			return "landed at %s for %s" % [where, id]
	bot.stop()
	return ""


func test_retry_restores_both_arenas() -> String:
	await bot.start("deep_rules", ["Q_00", "Q_D1", "B_MD", "Q_D2"], deep("GD_PAD"))
	var g: InwardLight = island().light
	await bot.walk_to(deep("GD_ARENA"), 9.5)
	g.half = 2
	g.yard.slam(0)
	g.yard.slam(1)
	if g.yard.count() != 2:
		return "%d screens after two blows" % g.yard.count()
	g.yard.slam(2)
	if g.yard.count() != 3:
		return "a third blow left %d screens instead of raising one" % g.yard.count()
	bot.p.combat.health = 1.0
	bot.p.combat.protection = 0.0
	bot.p.combat.hurt("heavy")
	await bot.seconds(1.8)
	if not App.has_screen("defeat"):
		return "no defeat screen"
	App.stack.back()._retry()
	await bot.frames(5)
	var ok: bool = App.world.boss == g and bot.p.health >= 100.0 and g.yard.count() == 4 and g.half == 1 and Geo.flat_distance(bot.p.global_position, deep("GD_PAD")) < 3.0
	bot.stop()
	return "" if ok else "retry did not restore the four screens at the entrance"


func test_barred_lamps_never_take_the_pulse() -> String:
	await bot.start("deep_rules", ["Q_00", "Q_D1", "B_MD", "Q_D2"], deep("GD_PAD"))
	var g: InwardLight = island().light
	App.world.fights.begin_boss(g)
	g.half = 2
	g.go(Boss.State.ACT)
	g._move = "beam"
	g._catch(0)
	Events.pulse_returned.emit("LIGHT_PALM_%d" % (1 - g._palm))
	Events.pulse_returned.emit("LIGHT_PALM_%d" % g._palm)
	var kept: bool = g.state == Boss.State.ACT and g.is_waiting_for_light()
	await bot.seconds(float(g.tune["decoy_s"]) + 0.2)
	Events.pulse_returned.emit("LIGHT_PALM_%d" % g._palm)
	var opened: bool = g.is_exposed()
	bot.stop()
	return "" if kept and opened else "a barred lamp counted (%s), the palm counted (%s)" % [not kept, opened]


func test_nothing_tells_the_number_or_the_vote() -> String:
	## Before the fourth slip nobody on this island may name or hint at either.
	var words: Array[String] = ["1,204", "1204", "twelve hundred", "vote", "ballot", "count of", "town chose", "town decided"]
	for id: String in ["dialogue_r4", "strings_r4", "layout_r4", "fights_r4", "presentation_r4"]:
		var text: String = FileAccess.get_file_as_string("res://data/%s.json" % id).to_lower()
		for w: String in words:
			if w in text:
				return "%s says '%s'" % [id, w]
	return ""


func test_restored_world_after_a_relaunch() -> String:
	await bot.start("deep_rules", ["Q_00", "Q_D1", "B_MD", "Q_D2", "B_GD", "Q_D3"], deep("DOCK"))
	App.world.safe_autosave()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(8)
	var g: InwardLight = island().light
	var home: bool = Geo.flat_distance(g.model.global_position, deep("REEF_LIGHT")) < 1.0 and g.model.get_parent() == island().terrain
	var tower: bool = island().dress.tower.restored == 1.0
	var gates: bool = island().sea_gate.is_open and island().night_gate.is_open
	bot.stop()
	return "" if home and tower and gates else "crab home %s, tower %s, gates %s" % [home, tower, gates]


func test_the_lighthouse_is_seen_while_the_island_rests() -> String:
	await bot.start("deep_rules", ["Q_00"], Data.point("quay", "POST_H0") + Vector3(0, 0.2, 1.4))
	App.world.skiff.global_position = at(700, 620)
	App.world.skiff.board()
	await bot.seconds(1.0)
	var resting: bool = not island().awake
	var seen: bool = island().dress.tower.is_visible_in_tree()
	var far: float = Geo.flat_distance(bot.p.global_position, Data.origin("deep"))
	bot.stop()
	return "" if resting and seen and far > 800.0 else "resting %s, tower seen %s from %.0f m" % [resting, seen, far]
