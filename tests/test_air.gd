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


func test_clouds_and_their_shadows_drift_together() -> String:
	## Both read the same number, so this checks that it moves with the wind, and slows down with reduced motion.
	await bot.start("air", ["Q_00"], Data.point("quay", "SPAWN"))
	var bad: PackedStringArray = []
	var air: SeaAir = App.world.sky.air
	var gone: Array[Vector2] = []
	for reduced: bool in [false, true]:
		Settings.set_value("reduced_motion", reduced)
		var from: Vector2 = air._clouds
		await bot.frames(60)
		gone.append(air._clouds - from)
	Settings.set_value("reduced_motion", false)
	if gone[0].length() <= 0.0 or absf(gone[0].angle_to(SeaAir.WIND)) > 0.01:
		bad.append("moved %v, not with the wind %v" % [gone[0], SeaAir.WIND])
	if gone[1].length() > gone[0].length() * 0.3:
		bad.append("reduced motion still moves %.3f of %.3f m" % [gone[1].length(), gone[0].length()])
	for file: String in ["paint.gdshaderinc", "sky_dome.gdshader"]:
		var code: String = FileAccess.get_file_as_string("res://scripts/art/" + file)
		if not code.contains("sky_drift"):
			bad.append("%s does not follow the shared drift" % file)
	bot.stop()
	return ", ".join(bad)


func test_the_festival_evening_keeps_its_own_sky() -> String:
	## The air paints the sky all the time, so it must know the evening, and let go of it afterwards.
	await bot.start("air", ["Q_00"], Data.point("quay", "SPAWN"))
	var bad: PackedStringArray = []
	var sky: SeaSky = App.world.sky
	await bot.frames(5)
	var day: Color = sky.dome.material_override.get_shader_parameter("top")
	var evening: EveningSky = EveningSky.new(sky)
	evening.set_evening(1.0)
	sky._painted.clear()  # As when the air is still changing while the ending begins.
	await bot.frames(30)
	for part: MeshInstance3D in [sky.dome, sky.sea]:
		for key: String in ["top", "middle_air", "low", "sun"]:
			var want: Color = Art.c(EveningSky.DOME[key])
			var got: Color = part.material_override.get_shader_parameter(key)
			if not got.is_equal_approx(want):
				bad.append("%s is %s in the evening, not %s" % [key, got.to_html(false), want.to_html(false)])
	evening.set_evening(0.0)
	await bot.frames(30)
	var back: Color = sky.dome.material_override.get_shader_parameter("top")
	if absf(back.r - day.r) + absf(back.g - day.g) + absf(back.b - day.b) > 0.03:
		bad.append("the day sky came back as %s, not %s" % [back.to_html(false), day.to_html(false)])
	bot.stop()
	return ", ".join(bad)
