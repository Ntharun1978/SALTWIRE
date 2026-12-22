extends Node
## Buses, one-shot cues, music layers and captions. The files come from tools/make_audio.py.

const BUSES: Array[String] = ["sfx", "voice", "ui", "ambience", "music"]
const VOICES: int = 12

var cues: Dictionary = {}
var played: Dictionary = {}
var _streams: Dictionary = {}
var _takes: Dictionary = {}
var _last_take: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _flat: Array[AudioStreamPlayer] = []
var _spatial: Array[AudioStreamPlayer3D] = []
var _layers: Dictionary = {}
var _targets: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	if AudioServer.get_bus_effect_count(0) == 0:
		# Catches the rare moment when a boss hit, a warning and all layers peak together.
		var guard: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
		guard.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, guard)
	for cue: Dictionary in Data.file("audio_r1"):
		cues[cue["id"]] = cue
	for cue: Dictionary in Data.file("presentation_r1").get("extra_cues", []):
		cues[cue["id"]] = cue
	for i: int in VOICES:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_flat.append(p)
		var q: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		q.unit_size = 12.0
		q.max_distance = 90.0
		add_child(q)
		_spatial.append(q)
	Events.settings_changed.connect(func(_k: String) -> void: apply_volumes())
	apply_volumes()


func _exit_tree() -> void:
	for p: Node in get_children():
		p.stop()
		p.stream = null
	_streams.clear()


func apply_volumes() -> void:
	var levels: Dictionary = {
		"sfx": Settings.get_value("vol_effects"), "ui": Settings.get_value("vol_effects"),
		"voice": Settings.get_value("vol_speech"), "ambience": Settings.get_value("vol_effects"),
		"music": Settings.get_value("vol_music"),
	}
	for bus: String in levels:
		var i: int = AudioServer.get_bus_index(bus)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(float(levels[bus]), 0.0001)))
		AudioServer.set_bus_mute(i, float(levels[bus]) <= 0.001)


func stream_for(id: String) -> AudioStream:
	if _streams.has(id):
		return _streams[id]
	var res: String = "res://assets/audio/%s.wav" % id
	var s: AudioStream = load(res) if ResourceLoader.exists(res) else null
	if s is AudioStreamWAV and is_loop(id):
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		# Loop files carry one extra sample, a copy of the first, because the engine plays loop_end itself.
		s.loop_end = roundi(s.get_length() * s.mix_rate) - 1
	_streams[id] = s
	return s


func is_loop(id: String) -> bool:
	return cues.has(id) and cues[id]["bus"] in ["music", "ambience"]


func takes(id: String) -> Array[String]:
	## File names for one cue: "step_wood", then "step_wood_2" and so on when they exist.
	if not _takes.has(id):
		var found: Array[String] = [id]
		while ResourceLoader.exists("res://assets/audio/%s_%d.wav" % [id, found.size() + 1]):
			found.append("%s_%d" % [id, found.size() + 1])
		_takes[id] = found
	return _takes[id]


func pick_take(id: String) -> String:
	## Random, but never the same take twice in a row.
	var all: Array[String] = takes(id)
	if all.size() == 1:
		return id
	var i: int = _rng.randi_range(0, all.size() - 1)
	if i == int(_last_take.get(id, -1)):
		i = (i + _rng.randi_range(1, all.size() - 1)) % all.size()
	_last_take[id] = i
	return all[i]


func has_cue(cue_id: String) -> bool:
	return ResourceLoader.exists("res://assets/audio/%s.wav" % cue_id)


func play(cue_id: String, at: Variant = null, pitch: float = 1.0) -> void:
	var cue: Dictionary = cues.get(cue_id, {})
	if cue.is_empty():
		push_error("Unknown cue " + cue_id)
		return
	played[cue_id] = int(played.get(cue_id, 0)) + 1
	if cue["caption"] != "":
		Events.caption.emit(cue["caption"])
	var stream: AudioStream = stream_for(pick_take(cue_id))
	if stream == null:
		return
	if at is Vector3:
		for p: AudioStreamPlayer3D in _spatial:
			if not p.playing:
				p.stream = stream
				p.bus = cue["bus"]
				p.pitch_scale = pitch
				p.global_position = at
				p.play()
				return
	else:
		for p: AudioStreamPlayer in _flat:
			if not p.playing:
				p.stream = stream
				p.bus = cue["bus"]
				p.pitch_scale = pitch
				p.play()
				return


func set_layer(cue_id: String, level: float) -> void:
	## Fades a looping layer in or out over half a second.
	_targets[cue_id] = level
	if level > 0.0 and not _layers.has(cue_id):
		var stream: AudioStream = stream_for(cue_id)
		played[cue_id] = int(played.get(cue_id, 0)) + 1
		if stream == null:
			return
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.stream = stream
		p.bus = cues[cue_id]["bus"]
		p.volume_db = -60.0
		add_child(p)
		var offset: float = 0.0
		for other: String in _layers:
			if cues[other]["bus"] == "music":
				offset = fmod(_layers[other].get_playback_position(), stream.get_length())
		p.play(offset)
		_layers[cue_id] = p


func layer_level(cue_id: String) -> float:
	return _targets.get(cue_id, 0.0)


func stop_layers() -> void:
	for id: String in _targets:
		_targets[id] = 0.0


func _process(delta: float) -> void:
	for id: String in _layers.keys():
		var p: AudioStreamPlayer = _layers[id]
		var now: float = move_toward(db_to_linear(p.volume_db), float(_targets.get(id, 0.0)), delta * 2.0)
		# Only on a real change: each write makes the mixer thread swap its settings for this sound.
		var db: float = linear_to_db(maxf(now, 0.001))
		if not is_equal_approx(db, p.volume_db):
			p.volume_db = db
		if now <= 0.001 and float(_targets.get(id, 0.0)) <= 0.0:
			p.queue_free()
			_layers.erase(id)
