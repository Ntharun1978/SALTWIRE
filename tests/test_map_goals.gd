extends Node
## Every step of every letter names a place, says what to do there, and has a way that leads to it.

## Letter, what the save says, what has been heard, where Iri stands ("" is the dock), the place it must lead to.
const HOME: Array = [
	["Q_00", {"q00_step": 2}, [], "SPAWN", "WALL_MAP"],
	["Q_00", {"q00_step": 3}, [], "SPAWN", "WALL_MAP"],
	["Q_00", {"q00_step": 4}, [], "SPAWN", "CANAL_RING_E"],
	["Q_00", {"q00_step": 5}, [], "SPAWN", "NIPPER_1"],
	["Q_00", {"q00_step": 6}, [], "NIPPER_1", "BUOY_RING"],
	["Q_00", {"q00_step": 7}, [], "NIPPER_1", "POST_H0"],
]
const RAINROOT: Array = [
	["Q_A1", {}, [], "", "LIO"],
	["Q_A1", {}, ["A1_ARRIVE"], "", "NAME_TILE"],
	["Q_A1", {"a1_step": 1, "tile": "drum"}, ["A1_ARRIVE"], "", "NAME_TILE"],
	["Q_A1", {"a1_step": 1, "tile": "fish"}, ["A1_ARRIVE"], "", "LIO"],
	["Q_A1", {"a1_step": 2}, ["A1_ARRIVE"], "", "SLUICE_RING"],
	["B_MA", {}, [], "", "MA_ARENA"],
	["Q_A2", {"orchard_basket_1": "", "orchard_basket_2": "", "orchard_basket_3": ""}, [], "", "@HEM_PERCH"],
	["Q_A2", {"orchard_basket_1": "", "orchard_basket_2": "", "orchard_basket_3": ""}, [], "@AQUEDUCT_START", "ORCHARD"],
	["Q_A2", {"orchard_basket_1": "fish", "orchard_basket_2": "drum", "orchard_basket_3": "bird"}, [], "ORCHARD", "RAIN_LIFT"],
	["Q_A2", {"orchard_basket_1": "fish", "orchard_basket_2": "drum", "orchard_basket_3": "bird"}, [], "@LIFT_TOP", ""],
	["B_GA", {}, [], "", "RAIN_LIFT"],
	["B_GA", {}, [], "@LIFT_TOP", "GA_ARENA"],
	["Q_A3", {}, [], "", ""],
	["S_A1", {}, [], "", "JAYA"],
	["S_A1", {}, ["SA1_START"], "", "BOARD_LOW"],
	["S_A1", {"board_low": true}, ["SA1_START"], "", "BOARD_HIGH"],
	["S_A1", {"board_low": true, "board_high": true}, ["SA1_START"], "", "JAYA"],
	["S_A2", {}, [], "", "GARDENER"],
	["S_A2", {}, ["SA2_START"], "", "PLANTER_RING_1"],
]
const KILN: Array = [
	["Q_B1", {}, [], "", "RUMI"],
	["Q_B1", {"b1_step": 1}, [], "", "VENT_RING"],
	["Q_B1", {"b1_step": 2}, [], "", "WINDOW_IN"],
	["B_MB", {}, [], "", "MB_ARENA"],
	["Q_B2", {}, [], "", "CART_VENT"],
	["Q_B2", {"cart_rail": "left"}, [], "", ""],
	["Q_B2", {"cart_rail": "left", "cart_left": true}, [], "", "BOWLS"],
	["Q_B2", {"cart_rail": "left", "cart_left": true, "bowl": 1}, [], "", "EMPTY_WINDOW"],
	["B_GB", {"cart_rail": "left", "cart_left": true}, [], "", "POST_B1"],
	["B_GB", {"cart_rail": "left", "cart_left": true}, [], "POST_B1", "GB_ARENA"],
	["Q_B3", {}, [], "", "TABLE"],
	["Q_B3", {}, [], "GB_ARENA", "RAMP_TOP"],
	["Q_B3", {}, ["B3_LAUGH"], "", ""],
	["S_B1", {}, [], "", "DEV"],
	["S_B1", {"dev_step": 1}, ["SB1_START"], "", "SHADE_RING_1"],
	["S_B1", {"dev_step": 1, "kiln_shade_0": true}, ["SB1_START"], "", "SHADE_RING_3"],
	["S_B1", {"dev_step": 2}, ["SB1_START"], "", ""],
	["S_B2", {"cart_rail": "left", "cart_left": true}, [], "", "POTTER"],
	["S_B2", {"cart_rail": "left", "cart_left": true}, ["SB2_START"], "", ""],
	["S_B2", {"cart_rail": "left", "cart_left": true, "lens": 1}, ["SB2_START"], "", "NURSERY"],
]
const FOLD: Array = [
	["Q_C1", {}, [], "", "VENN"],
	["Q_C1", {}, ["C1_ARRIVE"], "", "HORN_RING"],
	["B_MC", {}, [], "", "MC_ARENA"],
	["Q_C2", {}, [], "", "@STAIR_LOW"],
	["Q_C2", {}, [], "@STAIR_TOP", "SCARF_BARS"],
	["Q_C2", {"organ_solved": true}, [], "", "HORN"],
	["B_GC", {}, [], "", "GC_ARENA"],
	["Q_C3", {}, [], "", ""],
	["S_C1", {}, [], "", "NIM"],
	["S_C1", {}, ["SC1_START"], "", "MAST_1"],
	["S_C1", {"nim_flag": true}, ["SC1_START"], "", "MAST_2"],
	["S_C1", {"nim_flag": true, "nim_arm_2": 0}, ["SC1_START"], "", "MAST_3"],
	["S_C1", {"nim_flag": true, "nim_arm_2": 0, "nim_boat": true}, ["SC1_START"], "", "NIM"],
	["S_C2", {}, [], "", "HAT_OWNER"],
	["S_C2", {}, ["SC2_START"], "", "HAT_WINCH"],
	["S_C2", {"hat_got": true}, ["SC2_START"], "HAT_WINCH", "HAT_OWNER"],
]
const DEEP: Array = [
	["Q_D1", {}, [], "", "KNOCK_LAMP"],
	["Q_D1", {"d1_step": 2}, [], "", "PALM_HALL"],
	["Q_D1", {"d1_step": 3}, [], "PALM_HALL", "LAMP_SOURCE_FISH"],
	["Q_D1", {"d1_step": 3, "d1_lamp_source_fish": true}, [], "PALM_HALL", "LAMP_SOURCE_BELL"],
	["Q_D1", {"d1_step": 4}, [], "", "MD_PAD"],
	["B_MD", {}, [], "", "MD_ARENA"],
	["Q_D2", {}, [], "MD_PAD", "@LIFT_TOP"],
	["Q_D2", {}, [], "GLASS_LIFT", "SWITCH_WALL"],
	["Q_D2", {}, ["D2_WALL"], "GLASS_LIFT", ""],
	["B_GD", {}, [], "MD_PAD", "@LIFT_TOP"],
	["B_GD", {}, [], "SWITCH_WALL", "GD_ARENA"],
	["Q_D3", {}, [], "GLASS_LIFT", "SWITCH_WALL"],
	["Q_D3", {}, ["D3_SWITCHES"], "GLASS_LIFT", ""],
	["Q_D3", {}, ["D3_SWITCHES", "D3_REGISTER"], "GLASS_LIFT", ""],
	["S_D1", {}, [], "", "OMI"],
	["S_D1", {}, ["SD1_START"], "", "OLD_SHUTTER"],
	["S_D1", {"sd1_shutter": true}, ["SD1_START"], "", "OMI_WINDOW"],
	["S_D1", {"sd1_shutter": true, "sd1_fitted": true, "sd1_closed": true, "sd1_open": true}, ["SD1_START"], "", "OMI"],
	["S_D2", {}, [], "", "@BOAT_NOTE"],
	["S_D2", {}, ["SD2_START"], "", "@BOAT_NOTE"],
]
const BELLWAKE: Array = [
	["Q_41", {}, [], "", "CRATES"],
	["Q_41", {"bell_crate": true}, [], "", "NURSE"],
	["Q_42", {}, [], "", ""],
	["Q_43", {}, [], "", "CABLE_RING_LOW"],
	["Q_43", {}, [], "LEDGE_BELL", "LEDGE_ROPE"],
	["B_BF", {"bell_lift": true}, [], "", "BF_PAD"],
	["Q_50A", {"bell_lift": true}, [], "", "BF_PAD"],
	["Q_50B", {"bell_lift": true}, [], "", "BF_PAD"],
	["Q_50C", {"bell_lift": true}, [], "", "BF_PAD"],
]
## Rings over water and signs behind glass are used from beside them, so the last stretch may be this long.
const REACH_M: float = 9.0

var bot: TestBot = TestBot.new()
var way: WayBot = WayBot.new(bot)


func _ready() -> void:
	add_child(bot)


func _place(area: String, id: String) -> Vector3:
	return Terrain.site(id.substr(1), area) if id.begins_with("@") else Data.point(area, id)


func _check(area: String, table: Array) -> String:
	var bad: PackedStringArray = []
	var now: String = ""
	for row: Array in table:
		# A new voyage for every row, so one step can not hide behind the last.
		now = "%s %s %s from %s" % [row[0], row[1], row[2], row[3]]
		await way.begin(row[0], area)
		App.world.process_mode = Node.PROCESS_MODE_DISABLED
		SaveStore.state["scenes_heard"] = SaveStore.state["scenes_heard"].filter(func(s: String) -> bool: return not s in ["A1_ARRIVE", "Q00_SCALE"]) + row[2]
		for key: String in row[1]:
			SaveStore.state["puzzle"][key] = row[1][key]
		if row[3] != "":
			bot.p.global_position = _place(area, row[3]) + Vector3.UP * 0.1
		var goal: Variant = App.world.story.place_of(row[0])
		var line: String = App.world.story.line_of(row[0])
		if line == "":
			bad.append(now + ": says nothing")
		if not goal is Vector3:
			bad.append(now + ": has no place")
		else:
			if row[4] != "" and Geo.flat_distance(goal, _place(area, row[4])) > 3.0:
				bad.append("%s: leads to %s and not to %s" % [now, Geo.from_world(goal - Data.origin(area)).snappedf(0.1), row[4]])
			var r: WayRoute = App.world.nav.find_now(goal)
			var close: float = bot.p.global_position.distance_to(goal) if not r.is_real() else r.points[-1].distance_to(goal)
			if close > REACH_M:
				bad.append("%s: ends %.0f m short at %s" % [now, close, Geo.from_world((r.points[-1] if r.is_real() else bot.p.global_position) - Data.origin(area)).snappedf(0.1)])
		bot.stop()
	return "%d of %d: %s" % [bad.size(), table.size(), " | ".join(bad)] if not bad.is_empty() else ""


func test_every_step_at_the_quay() -> String:
	return await _check("quay", HOME)


func test_every_step_on_rainroot() -> String:
	return await _check("rainroot", RAINROOT)


func test_every_step_on_the_kiln() -> String:
	return await _check("kiln", KILN)


func test_every_step_on_the_fold() -> String:
	return await _check("fold", FOLD)


func test_every_step_on_the_deep() -> String:
	return await _check("deep", DEEP)


func test_every_step_at_bellwake() -> String:
	return await _check("bellwake", BELLWAKE)


func test_letters_begin_at_the_bottom_when_iri_is_elsewhere() -> String:
	## The height of a cliff on one island says nothing about how far she has come on another.
	bot.regions = ["H", "A", "C"]
	bot.up_to = 5
	await bot.start("goals", ["Q_00", "Q_A1", "B_MA"], Data.point("fold", "HAT_OWNER"))
	App.world.region_now = "C"
	var goal: Vector3 = App.world.story.place_of("Q_A2")
	var line: String = App.world.story.line_of("Q_A2")
	bot.stop()
	if Geo.flat_distance(goal, Terrain.site("HEM_PERCH", "rainroot")) > 3.0:
		return "from The Fold the orchard letter leads to %s" % Geo.from_world(goal)
	return "" if line == Data.text("a2_goal_0") else "from The Fold the orchard letter says '%s'" % line


func test_tuck_and_the_way_agree_in_the_prologue() -> String:
	## The letter says to follow the bird, so the bird, the compass and the trail share one place.
	bot.regions = ["H"]
	bot.up_to = 5
	await bot.start("goals", [], Data.point("quay", "SPAWN"))
	var nav: Navigator = App.world.nav
	var bad: PackedStringArray = []
	for n: int in range(4, 8):
		QuestBook.set_puzzle("q00_step", n)
		if n == 7:
			bot.p.place(Data.point("quay", "NIPPER_1"), 0.0)
		SaveStore.state["scene_queue"].clear()
		for i: int in 240:
			await bot.talk()
			await bot.frames(1)
		var look: Variant = App.world.tuck._goal_look
		if not look is Vector3 or Geo.flat_distance(look, nav.aim()) > 1.0:
			bad.append("step %d: Tuck looks at %s, the compass points at %s" % [n, look, nav.aim()])
		elif nav.route == null or Geo.flat_distance(nav.route.goal, App.world.story.goal_point()) > 0.6:
			bad.append("step %d: the way does not go to the goal" % n)
	bot.stop()
	return " | ".join(bad)


func test_the_game_says_how_to_ask_for_the_way() -> String:
	## With the first walk the trail shows itself once, and a line names the button for the hands in use.
	bot.regions = ["H"]
	bot.up_to = 5
	await bot.start("goals", [], Data.point("quay", "SPAWN"))
	QuestBook.set_puzzle("q00_step", QuayStory.TAG)
	var heard: Array[String] = []
	var hear: Callable = func(t: String) -> void: heard.append(t)
	Events.toast.connect(hear)
	Events.scene_finished.emit("Q00_VOICE")
	var lit: bool = false
	for i: int in 240:
		await bot.frames(1)
		lit = lit or App.world.nav.trail.is_shown()
	Events.toast.disconnect(hear)
	bot.stop()
	if not Data.text("way_teach_" + App.router.mode) in heard:
		return "nobody says how to ask for the way: %s" % [heard]
	return "" if lit else "the trail did not show itself"
