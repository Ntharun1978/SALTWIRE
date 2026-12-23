extends Node

const TOLERANCE: float = 0.02


func _all_files() -> Array:
	var out: Array = []
	for id: String in Audio.cues:
		for file: String in Audio.takes(id):
			out.append([id, file])
	return out


func test_every_cue_has_a_stream_of_the_right_length() -> String:
	# 33 for Release 1 and 57 for the other islands, folded together on load, plus the extra cues that weapons and
	# islands list in presentation_r*.json. Equal only if no id repeats.
	var extra: int = Data.file("presentation_r1")["extra_cues"].size()
	if Data.file("audio_r1").size() != 33 + 57 or extra < 3 or Audio.cues.size() != 33 + 57 + extra:
		return "%d cues are registered" % Audio.cues.size()
	for pair: Array in _all_files():
		var s: AudioStream = Audio.stream_for(pair[1])
		if s == null:
			return pair[1] + " has no sound file"
		var want: float = Audio.cues[pair[0]]["seconds"]
		if absf(s.get_length() - want) > TOLERANCE:
			return "%s lasts %.3f s, not %.3f" % [pair[1], s.get_length(), want]
	return ""


func test_only_beds_and_music_loop() -> String:
	for pair: Array in _all_files():
		var s: AudioStreamWAV = Audio.stream_for(pair[1])
		if not Audio.is_loop(pair[0]):
			if s.loop_mode != AudioStreamWAV.LOOP_DISABLED:
				return pair[1] + " would never stop"
			continue
		var frames: int = roundi(float(Audio.cues[pair[0]]["seconds"]) * s.mix_rate)
		if s.loop_mode != AudioStreamWAV.LOOP_FORWARD or s.loop_begin != 0 or s.loop_end != frames:
			return "%s loops %d to %d, not 0 to %d" % [pair[1], s.loop_begin, s.loop_end, frames]
	return ""


func test_footsteps_have_four_takes_and_do_not_repeat() -> String:
	for id: String in ["step_wood", "step_wet"]:
		if Audio.takes(id).size() != 4:
			return "%s has %d takes" % [id, Audio.takes(id).size()]
		var seen: Dictionary = {}
		var last: String = ""
		for i: int in 60:
			var now: String = Audio.pick_take(id)
			if now == last:
				return id + " played the same take twice in a row"
			last = now
			seen[now] = true
		if seen.size() != 4:
			return "%s used only %d takes" % [id, seen.size()]
	return ""


func test_every_cue_plays_on_its_bus() -> String:
	for id: String in Audio.cues:
		if Audio.is_loop(id):
			continue
		for p: AudioStreamPlayer in Audio._flat:
			p.stop()
		Audio.play(id)
		var p: AudioStreamPlayer = Audio._flat[0]
		if p.stream == null or p.bus != Audio.cues[id]["bus"]:
			return id + " did not reach its bus"
	for p: AudioStreamPlayer in Audio._flat:
		p.stop()
	OS.delay_msec(120)  # the mixer runs in real time and lets go of stopped sounds on its next pass
	await TestKit.frames(get_tree(), 3)
	return ""


func test_warnings_and_story_sounds_have_captions() -> String:
	## The words that a deaf player needs, in the square brackets of every other caption.
	for cue: Dictionary in Data.file("audio_r1"):
		var text: String = cue["caption"]
		if text != "" and not (text.begins_with("[") and text.ends_with("]") and text.length() <= 34):
			return "%s has the caption %s" % [cue["id"], text]
		if text == "" and (cue["sound"].begins_with("warning") or cue["sound"].begins_with("hit") or cue["id"].begins_with("tell_")):
			return cue["id"] + " warns without a caption"
	return ""


func _gain(id: String) -> float:
	return db_to_linear(Audio._layers[id].volume_db) if Audio._layers.has(id) else 0.0


func _quiet() -> void:
	Audio.stop_layers()
	await TestKit.frames(get_tree(), 100)
	OS.delay_msec(60)
	await TestKit.frames(get_tree(), 2)


func test_music_layers_share_one_clock() -> String:
	for id: String in ["quay_loop", "danger_layer"]:
		Audio.set_layer(id, 0.5)
		await TestKit.frames(get_tree(), 20)
	Audio.set_layer("travel_layer", 0.5)
	await TestKit.frames(get_tree(), 45)
	var half_way: float = _gain("travel_layer")
	await TestKit.frames(get_tree(), 50)
	var level: float = _gain("travel_layer")
	var ok: bool = Audio._layers.has("quay_loop") and Audio._layers.has("danger_layer")
	var lengths: Dictionary = {}
	for id: String in Audio.cues:
		if Audio.cues[id]["bus"] == "music" and id != "ending_loop":
			lengths[float(Audio.stream_for(id).loop_end) / Audio.stream_for(id).mix_rate] = true
	var ending: AudioStreamWAV = Audio.stream_for("ending_loop")
	await _quiet()
	if not Audio._layers.is_empty():
		return "layers did not fade out"
	if not ok:
		return "a layer did not start"
	if lengths.keys() != [24.0] or ending.loop_end != 48 * ending.mix_rate:
		return "loops last %s s and would drift apart" % [lengths.keys()]
	if half_way < 0.25 or half_way > 0.42:
		return "layer stood at %.2f half way through its fade" % half_way
	return "" if absf(level - 0.5) < 0.02 else "layer faded to %.2f in 1.6 s, not 0.5" % level


func test_region_music_crosses_over_without_a_dip() -> String:
	Audio.set_region_music("quay_loop", 0.7)
	await TestKit.frames(get_tree(), 95)
	Audio.set_region_music("kiln_loop", 0.7)
	var least: float = 1.0
	for i: int in 95:
		await TestKit.frames(get_tree(), 1)
		Audio.set_region_music("kiln_loop", 0.7)  # world.gd asks every frame
		least = minf(least, sqrt(_gain("quay_loop") ** 2 + _gain("kiln_loop") ** 2))
	var playing: Array = Audio._layers.keys()
	var level: float = _gain("kiln_loop")
	Audio.set_layer("boss_mid_loop", 0.0)
	var silent: bool = not Audio._layers.has("boss_mid_loop")
	await _quiet()
	if playing != ["kiln_loop"] or not silent:
		return "silent layers are still being decoded: %s" % [playing]
	return "" if least > 0.66 and absf(level - 0.7) < 0.02 else "music dipped to %.2f and ended at %.2f" % [least, level]


func test_each_kind_of_boss_brings_its_own_layer() -> String:
	var fights: Dictionary = Data.file("regions")["fight_music"]
	for id: String in Data.file("bosses"):
		if not Data.file("bosses")[id] is Dictionary or not fights.has(Data.boss(id).get("kind", "none")):
			return id + " has no fight music"
	for id: String in Data.file("regions")["regions"]:
		if not Audio.has_cue(Data.region(id)["music"]) or not Audio.is_loop(Data.region(id)["music"]):
			return id + " names music that does not exist"
	var bot: TestBot = TestBot.new()
	add_child(bot)
	await bot.start("audio", ["Q_00", "Q_A1"])
	bot.p.place(Data.point("rainroot", "MA_PAD") + Vector3.UP * 0.1, deg_to_rad(60))
	await bot.frames(20)
	var calm: Array = [Audio.layer_level("rainroot_loop"), Audio.layer_level("boss_mid_loop"), Audio.layer_level("danger_layer")]
	App.world.fights.begin_boss(App.world.regions["A"].hem)
	await bot.frames(5)
	var fight: Array = [Audio.layer_level("rainroot_loop"), Audio.layer_level("boss_mid_loop"), Audio.layer_level("danger_layer")]
	App.world.fights.leave()
	await bot.frames(5)
	var after: float = Audio.layer_level("boss_mid_loop")
	bot.stop()
	await _quiet()
	if calm != [0.7, 0.0, 0.0] or fight != [0.3, 0.8, 0.0]:
		return "levels were %s, then %s in the fight" % [calm, fight]
	return "" if after == 0.0 else "the boss layer stayed on after the fight"


func test_loops_play_through_the_seam() -> String:
	## Renders the last 0.2 s and the first 0.2 s through the engine, one file sample at a time, and compares that
	## with the start of the file. Then once more at the game's own mix rate, where only a click could go wrong.
	for id: String in Audio.cues:
		if not Audio.is_loop(id):
			continue
		var s: AudioStreamWAV = Audio.stream_for(id)
		var span: int = int(s.mix_rate * 0.2)
		var native: float = AudioServer.get_mix_rate() / s.mix_rate
		var across: AudioStreamPlayback = s.instantiate_playback()
		across.start(float(s.loop_end - span) / s.mix_rate)
		var joined: PackedVector2Array = across.mix_audio(native, span * 2)
		var opening: AudioStreamPlayback = s.instantiate_playback()
		opening.start(0.0)
		var first: PackedVector2Array = opening.mix_audio(native, span)
		if joined.size() != span * 2:
			return id + " stopped at the seam"
		var off: float = 0.0
		var size: float = 0.0
		var step: float = 0.0
		for i: int in range(1, span * 2):
			if i < span - 4 or i > span + 4:
				step = maxf(step, (joined[i] - joined[i - 1]).length())
		for i: int in span:
			off += (joined[span + i] - first[i]).length_squared()
			size += first[i].length_squared()
		if size <= 0.0 or off / size > 0.02:
			return "%s does not return to its first bar (error %.3f)" % [id, off / maxf(size, 1e-9)]
		for i: int in range(span - 4, span + 5):
			if (joined[i] - joined[i - 1]).length() > step * 1.5:
				return id + " clicks at the seam"
		var live: AudioStreamPlayback = s.instantiate_playback()
		live.start(float(s.loop_end) / s.mix_rate - 0.2)
		var heard: PackedVector2Array = live.mix_audio(1.0, int(AudioServer.get_mix_rate() * 0.4))
		var middle: int = int(AudioServer.get_mix_rate() * 0.2)
		for i: int in range(1, heard.size()):
			if absi(i - middle) <= 12 and (heard[i] - heard[i - 1]).length() > step * 1.5:
				return id + " clicks at the seam at the mix rate"
	return ""
