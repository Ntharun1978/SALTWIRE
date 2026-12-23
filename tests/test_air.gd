# The air of every place: thick enough to see, never so thick that it hides the way or a warning.
extends Node

const PLACES: Array[String] = ["sea", "quay", "rainroot", "kiln", "fold", "deep", "bellwake"]

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _hidden(air: Dictionary, metres: float) -> float:
	## The most that haze and the thickest bank can cover at a distance, eye and goal both down in the mist. See air().
	var run: float = maxf(metres - float(air["clear_m"]), 0.0)
	return 1.0 - exp(-run * (float(air["density"]) + float(air["mist"]) * 1.9))


func test_mist_never_hides_the_way_or_a_fight() -> String:
	var bad: PackedStringArray = []
	var sea: Dictionary = Dressing.block("sea")
	for place: String in PLACES:
		var block: Dictionary = Dressing.block(place)
		var stages: Array[Dictionary] = [(sea["air"] as Dictionary).merged(block["air"], true)]
		for step: Array in block.get("air_by_quest", []):
			if not Data.file("quests").has(step[0]):
				bad.append("%s: no quest %s" % [place, step[0]])
			stages.append(stages.back().merged(step[1], true))
		for air: Dictionary in stages:
			if _hidden(air, 40.0) > 0.5:
				bad.append("%s covers %.2f at 40 m" % [place, _hidden(air, 40.0)])
			var fight: Dictionary = air.duplicate()
			for id: String in sea["fight"]:
				fight[id] = float(air[id]) * float(sea["fight"][id])
			if _hidden(fight, 25.0) > 0.2 or float(fight["cards"]) > 0.0:
				bad.append("%s covers %.2f of a fight at 25 m" % [place, _hidden(fight, 25.0)])
	return ", ".join(bad)


func test_simple_graphics_leave_out_the_costly_air() -> String:
	await bot.start("air", ["Q_00"], Data.point("quay", "SPAWN"))
	var bad: PackedStringArray = []
	var life: Array[Node] = App.world.find_children("*", "SmallLife", true, false)
	if life.is_empty():
		bad.append("no smoke, spray or gulls")
	for rich: bool in [true, false, true]:
		Settings.set_value("rich_detail", rich)
		await bot.frames(2)
		if App.world.sky.banks.visible != rich:
			bad.append("banks with rich detail %s" % rich)
		if life.any(func(n: Node3D) -> bool: return n.visible != rich):
			bad.append("small life with rich detail %s" % rich)
	bot.stop()
	return ", ".join(bad)


func test_reduced_motion_slows_the_drifting_banks() -> String:
	await bot.start("air", ["Q_00"], Data.point("quay", "SPAWN"))
	var gone: Array[float] = []
	for reduced: bool in [false, true]:
		Settings.set_value("reduced_motion", reduced)
		var from: Vector2 = App.world.sky.air._drift
		await bot.frames(60)
		gone.append(App.world.sky.air._drift.distance_to(from))
	Settings.set_value("reduced_motion", false)
	bot.stop()
	return "" if gone[0] > 0.0 and gone[1] < gone[0] * 0.3 else "moved %.5f, reduced %.5f" % [gone[0], gone[1]]


func test_no_bank_of_mist_can_pale_a_ring_or_a_link() -> String:
	var bad: PackedStringArray = []
	var banks: MistBanks = MistBanks.new()
	var link: LinkStrip = LinkStrip.new()
	for what: String in ["ring", "link"]:
		var code: String = (load("res://scripts/art/%s.gdshader" % what) as Shader).code
		if not code.contains("FOG =") or not code.contains("ALPHA = 1.0"):
			bad.append("%s takes the full haze or is drawn before the banks" % what)
	if link.material_override.render_priority <= banks.material_override.render_priority:
		bad.append("the link is drawn before the banks")
	banks.free()
	link.free()
	await bot.start("air", ["Q_00"], Data.point("quay", "SPAWN"))
	var rings: Array[Node] = App.get_tree().get_nodes_in_group("rings")
	if rings.is_empty():
		bad.append("no ring to look at")
	for ring: Node in rings:
		if (ring as ThreadRing)._mat.render_priority <= MistBanks.PRIORITY:
			bad.append("%s is drawn before the banks" % ring.name)
	bot.stop()
	return ", ".join(bad)
