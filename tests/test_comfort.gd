extends Node
## Reduced motion, and finishing without sound.

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _calm() -> float:
	return App.world.sky.sea.material_override.get_shader_parameter("calm")


func test_reduced_motion_calms_camera_sea_text_and_travel() -> String:
	await bot.start("comfort", ["Q_00"], Data.point("quay", "SPAWN"))
	var bad: PackedStringArray = []
	var rig: CameraRig = bot.p.camera
	for reduced: bool in [false, true]:
		Settings.set_value("reduced_motion", reduced)
		rig._shake = 0.0
		Events.shake.emit(0.5)
		if (rig._shake > 0.0) == reduced:
			bad.append("shake with reduced %s" % reduced)
		if (_calm() > 0.5) != reduced:
			bad.append("sea with reduced %s" % reduced)
		var t: int = Engine.get_physics_frames()
		await App.travel_cover(true)
		await App.travel_cover(false)
		var took: float = (Engine.get_physics_frames() - t) / 60.0
		if (took < 0.8) != reduced:
			bad.append("travel cover took %.2f s with reduced %s" % [took, reduced])
	bot.stop()
	Settings.set_value("reduced_motion", false)
	return ", ".join(bad)


func test_slow_picture_lowers_the_detail_once() -> String:
	await bot.start("pace", ["Q_00"], Data.point("quay", "SPAWN"))
	var bad: PackedStringArray = []
	var was_max: int = Engine.max_fps
	Engine.max_fps = 30
	Settings.set_value("rich_detail", true)
	var pace: Pace = Pace.new()
	for i: int in 30 * 40:
		pace.watch(1.0 / 29.0)
	if not Settings.get_value("rich_detail"):
		bad.append("a good rate lowered the detail")
	for i: int in 20 * 30:
		pace.watch(1.0 / 20.0)
	if Settings.get_value("rich_detail"):
		bad.append("a slow rate kept the detail")
	var grass: MultiMesh = App.world.sky.plants[0]._kinds[0].multimesh
	if grass.visible_instance_count >= grass.instance_count / 2.0:
		bad.append("the grass is not thinner")
	if get_tree().root.msaa_3d != Viewport.MSAA_DISABLED:
		bad.append("the edges are still smoothed")
	pace.free()
	Engine.max_fps = was_max
	Settings.set_value("rich_detail", true)
	bot.stop()
	return ", ".join(bad)


func test_a_sharp_screen_does_not_cost_more_world() -> String:
	## 720 lines stay as they are, 1080 and 1440 draw the same world, and simple graphics draw less.
	var bad: PackedStringArray = []
	if App.world_scale(720, true) != 1.0:
		bad.append("720 lines are drawn at %.2f" % App.world_scale(720, true))
	for lines: int in [1080, 1440]:
		if absf(App.world_scale(lines, true) * lines - 900.0) > 1.0:
			bad.append("%d lines draw %.0f" % [lines, App.world_scale(lines, true) * lines])
	if App.world_scale(1080, false) >= App.world_scale(1080, true):
		bad.append("simple graphics draw as many lines")
	return ", ".join(bad)


func test_every_warning_sound_has_a_caption() -> String:
	## With the sound off, each cue that carries information must also say itself in words.
	var silent: PackedStringArray = []
	for id: String in Audio.cues:
		var cue: Dictionary = Audio.cues[id]
		if String(cue.get("sound", "")).to_lower().begins_with("warning") and String(cue.get("caption", "")) == "":
			silent.append(id)
	return "" if silent.is_empty() else "no caption: " + ", ".join(silent)
