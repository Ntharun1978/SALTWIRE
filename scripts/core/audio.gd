extends Node
## Buses, one-shot cues, music layers and captions.

const BUSES: Array[String] = ["sfx", "voice", "ui", "ambience", "music"]
const VOICES: int = 12

var cues: Dictionary = {}
var played: Dictionary = {}
var _streams: Dictionary = {}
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
	_streams[id] = s
	return s


func play(cue_id: String, at: Variant = null, pitch: float = 1.0) -> void:
	var cue: Dictionary = cues.get(cue_id, {})
	if cue.is_empty():
		push_error("Unknown cue " + cue_id)
		return
	played[cue_id] = int(played.get(cue_id, 0)) + 1
	if cue["caption"] != "":
		Events.caption.emit(cue["caption"])
	var stream: AudioStream = stream_for(cue_id)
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
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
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
		p.volume_db = linear_to_db(maxf(now, 0.001))
		if now <= 0.001 and float(_targets.get(id, 0.0)) <= 0.0:
			p.queue_free()
			_layers.erase(id)
