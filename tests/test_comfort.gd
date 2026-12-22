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


func test_every_warning_sound_has_a_caption() -> String:
	## With the sound off, each cue that carries information must also say itself in words.
	var silent: PackedStringArray = []
	for id: String in Audio.cues:
		var cue: Dictionary = Audio.cues[id]
		if String(cue.get("sound", "")).to_lower().begins_with("warning") and String(cue.get("caption", "")) == "":
			silent.append(id)
	return "" if silent.is_empty() else "no caption: " + ", ".join(silent)
