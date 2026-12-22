extends Node

const TOLERANCE: float = 0.02


func _all_files() -> Array:
	var out: Array = []
	for id: String in Audio.cues:
		for file: String in Audio.takes(id):
			out.append([id, file])
	return out


func test_every_cue_has_a_stream_of_the_right_length() -> String:
	if Audio.cues.size() < 36:
		return "only %d cues are registered" % Audio.cues.size()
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


func test_music_layers_share_one_clock() -> String:
	var had: Dictionary = Audio._targets.duplicate()
	for id: String in ["quay_loop", "danger_layer"]:
		Audio.set_layer(id, 0.5)
		await TestKit.frames(get_tree(), 20)
	Audio.set_layer("travel_layer", 0.5)
	await TestKit.frames(get_tree(), 40)
	var level: float = db_to_linear(Audio._layers["travel_layer"].volume_db)
	var ok: bool = Audio._layers.has("quay_loop") and Audio._layers.has("danger_layer")
	var lengths: Dictionary = {}
	for id: String in ["quay_loop", "rainroot_loop", "travel_layer", "danger_layer"]:
		lengths[Audio.stream_for(id).loop_end] = true
	Audio.stop_layers()
	await TestKit.frames(get_tree(), 40)
	OS.delay_msec(60)
	await TestKit.frames(get_tree(), 2)
	if not Audio._layers.is_empty():
		return "layers did not fade out"
	for id: String in had:
		Audio.set_layer(id, had[id])
	if not ok:
		return "a layer did not start"
	if lengths.size() != 1:
		return "layers have different loop lengths and would drift apart"
	return "" if absf(level - 0.5) < 0.02 else "layer faded to %.2f in two thirds of a second, not 0.5" % level


func test_loops_play_through_the_seam() -> String:
	## Renders the last 0.2 s and the first 0.2 s as the game would, and compares that with the start of the file.
	for id: String in Audio.cues:
		if not Audio.is_loop(id):
			continue
		var s: AudioStreamWAV = Audio.stream_for(id)
		var span: int = int(s.mix_rate * 0.2)
		var across: AudioStreamPlayback = s.instantiate_playback()
		across.start(float(s.loop_end - span) / s.mix_rate)
		var joined: PackedVector2Array = across.mix_audio(1.0, span * 2)
		var opening: AudioStreamPlayback = s.instantiate_playback()
		opening.start(0.0)
		var first: PackedVector2Array = opening.mix_audio(1.0, span)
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
	return ""
