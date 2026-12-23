class_name SeaAir
extends Node
## The air of the place the camera is in: haze, low mist, daylight. It follows the islands' `air` blocks with soft changes,
## and tells every shader once a frame through the global `air_...` numbers, see air.gdshaderinc.

## Numbers that fade from one place to the next.
const FADED: Array[String] = ["density", "mist", "mist_m", "mist_at", "banks", "cards", "clear_m", "glow", "damp", "bounce", "ambient_power", "sun_power", "sun_pitch", "sun_warm", "cloud_gap"]
## Palette colours that fade as well: the island's key, and the sky colour used where it names none.
const TONES: Dictionary = {"fog": "fog", "ambient": "ambient", "sun": "sun", "sky_top": "top", "sky_mid": "mid", "sky_low": "low"}
## One wind moves clouds, their shadows and the banks of mist. Metres a second.
const WIND: Vector2 = Vector2(3.7, 1.55)
const BANK_SHARE: float = 0.0004
## The shadows repeat after this many metres, see under_clouds(). A cloud roams 1300 m before it is replaced.
const SHADE_REPEAT: float = 10.0 / 0.0041
const ROAM: float = 1300.0

var sky: SeaSky
var now: Dictionary = {}
var _drift: Vector2 = Vector2.ZERO
var _clouds: Vector2 = Vector2.ZERO
var _roamed: float = 0.22
var _tones: Dictionary = {}
var _calm: float = 0.0
var _by_quest: Dictionary = {}


func _init(of: SeaSky) -> void:
	sky = of
	# After the night over Bellwake has had its say.
	process_priority = 200
	Events.quest_completed.connect(func(_id: String) -> void: _by_quest.clear())


func set_calm(amount: float) -> void:
	_calm = amount


func breathe(at: Vector3, delta: float, room: Dictionary, k: float) -> void:
	## Each island has its own air. The open sea keeps the clear one.
	var want: Dictionary = _sea().merged(_here(at), true)
	if not room.is_empty():
		want = {"mist": 0.0, "cards": 0.0, "banks": 0.0, "damp": 0.0, "glow": 0.0, "clear_m": 12.0}.merged(room, true).merged(want)
	elif App.world != null and App.world.boss != null:
		want = _thinned(want, Dressing.block("sea")["fight"], 1.0)
	elif App.world != null and is_instance_valid(App.world.skiff) and App.world.skiff.fog_push > 0.0:
		var back: Dictionary = Dressing.block("sea")["turned_back"]
		for id: String in back:
			want[id] = lerpf(float(want[id]), float(back[id]), App.world.skiff.fog_push)
	for id: String in FADED:
		now[id] = lerpf(float(now.get(id, want[id])), float(want[id]), k)
	var env: Environment = sky.env
	for id: String in TONES:
		var tone: Color = Art.c(want[id]) if want.has(id) else Art.sky(TONES[id])
		_tones[id] = (_tones.get(id, tone) as Color).lerp(tone, k)
	env.fog_light_color = _tones["fog"]
	env.fog_density = now["density"]
	env.ambient_light_color = _tones["ambient"]
	env.ambient_light_energy = now["ambient_power"]
	sky.sun.light_energy = now["sun_power"]
	sky.paint_sky(_tones, now["sun_pitch"])
	var warm: float = now["sun_warm"]
	sky.sun.light_color = (_tones["sun"] as Color) * Color(1.0, 1.0 - 0.17 * warm, 1.0 - 0.44 * warm)
	var moved: Vector2 = WIND * delta * (1.0 - _calm)
	_drift -= moved * BANK_SHARE
	_clouds = (_clouds + moved).posmod(SHADE_REPEAT)
	_roamed = fposmod(_roamed + moved.length() / ROAM, 1.0)


func _thinned(want: Dictionary, by: Dictionary, share: float) -> Dictionary:
	## Banks of mist open up over a fight, so every warning on the ground can be read.
	var out: Dictionary = want.duplicate()
	for id: String in by:
		out[id] = float(want[id]) * lerpf(1.0, float(by[id]), share)
	return out


func _sea() -> Dictionary:
	return _stage("sea", Dressing.block("sea")["air"])


func _here(at: Vector3) -> Dictionary:
	for g: GroundCover in sky.plants:
		if Geo.flat_distance(at, g.terrain.centre) < g.terrain.half + 10.0:
			return _stage(g.terrain.area, g.air)
	# Bellwake floats: it has no ground of its own, only a middle.
	if App.world != null and App.world.regions.has("E"):
		var town: Dictionary = Dressing.block("bellwake")
		if Geo.flat_distance(at, App.world.regions["E"].middle()) < float(town["air_reach_m"]):
			return _stage("bellwake", town["air"])
	return {}


func _stage(area: String, base: Dictionary) -> Dictionary:
	## The story clears or thickens the air. Worked out once for each finished quest.
	var key: String = "%s %d" % [area, base.hash()]
	if not _by_quest.has(key):
		var out: Dictionary = base.duplicate()
		for step: Array in Dressing.block(area).get("air_by_quest", []):
			if QuestBook.is_done(step[0]):
				out.merge(step[1], true)
		_by_quest[key] = out
	return _by_quest[key]


func _process(_delta: float) -> void:
	if now.is_empty():
		return
	var env: Environment = sky.env
	var haze: Color = env.fog_light_color.srgb_to_linear()
	var light: Color = sky.sun.light_color.srgb_to_linear() * float(now["glow"]) * sky.sun.light_energy
	var to_sun: Vector3 = sky.glow_from()
	env.fog_sun_scatter = 0.0
	RenderingServer.global_shader_parameter_set("air_haze", Vector4(haze.r, haze.g, haze.b, env.fog_density))
	RenderingServer.global_shader_parameter_set("air_glow", Vector4(light.r, light.g, light.b, 1.0 if Settings.get_value("rich_detail") else 0.0))
	RenderingServer.global_shader_parameter_set("air_sun", Vector4(to_sun.x, to_sun.y, to_sun.z, now["clear_m"]))
	RenderingServer.global_shader_parameter_set("air_mist", Vector4(now["mist_at"], maxf(now["mist_m"], 0.5), now["mist"], now["banks"] if Settings.get_value("rich_detail") else 0.0))
	RenderingServer.global_shader_parameter_set("sky_drift", Vector4(_clouds.x, _clouds.y, now["cloud_gap"], _roamed))
	RenderingServer.global_shader_parameter_set("air_drift", Vector4(_drift.x, _drift.y, now["damp"], now["bounce"]))
