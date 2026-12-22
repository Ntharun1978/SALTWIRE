class_name BellNight
extends Node3D
## Night belongs to Bellwake. It falls with the reply and fades with distance, so the rest of the sea keeps its day.

## What the sea's colours turn into. The last four are the sky it mirrors.
const SEA: Dictionary = {
	"deep": "bell_sea_deep", "mid": "bell_sea_mid", "shallow": "bell_sea_mid", "foam": "bell_foam",
	"low": "bell_low", "middle_air": "bell_middle", "top": "bell_top", "sun": "bell_moon",
}
const MOON: Vector3 = Vector3(-0.52, 0.42, -0.74)

var region: RegionBellwake
## How far the reply has let the night in, 0 to 1.
var fallen: float = 0.0
var depth: float = 0.0
var _day: Dictionary = {}
var _dome: MeshInstance3D
## True while a staged scene brings its own sky.
var _held: bool = false
var _in_room: bool = false
var _mat: ShaderMaterial


func _ready() -> void:
	# After the sky has done its own work for this frame.
	process_priority = 100
	add_to_group("night")
	_dome = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = 1450.0
	s.height = 2900.0
	s.radial_segments = 32
	s.rings = 16
	_dome.mesh = s
	_mat = Art.own("bell_sky")
	_mat.render_priority = -100
	for id: String in ["low", "mid", "high"]:
		_mat.set_shader_parameter(id, Art.c({"low": "bell_low", "mid": "bell_middle", "high": "bell_top"}[id]))
	_mat.set_shader_parameter("moon_dir", MOON)
	_dome.material_override = _mat
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.extra_cull_margin = 2000.0
	_dome.visible = false
	add_child(_dome)


func hold(on: bool) -> void:
	## Gives the sky and the sea back as they were by day, until it is let go again.
	_held = on
	if on and not _day.is_empty():
		_blend(0.0)
		_blend_air(0.0)
		_dome.visible = false


func _process(_delta: float) -> void:
	if _held:
		return
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null:
		return
	var d: float = Geo.flat_distance(eye.global_position, region.middle())
	var spec: Dictionary = region.spec
	var want: float = fallen * smoothstep(float(spec["dusk_none_m"]), float(spec["dusk_full_m"]), d)
	_mat.set_shader_parameter("calm", 0.8 if Settings.get_value("reduced_motion") else 0.0)
	_dome.global_position = eye.global_position
	if want <= 0.001 and depth <= 0.001:
		return
	if _day.is_empty():
		_day = _read()
	depth = want
	_blend(depth)
	# A room such as the sorting hall has its own air. Only the view through its door stays dark.
	var room: bool = not App.world.sky.room.is_empty()
	if not room or not _in_room:
		_blend_air(0.0 if room else depth)
	_in_room = room
	_dome.visible = depth > 0.001
	_mat.set_shader_parameter("night", depth)
	if depth <= 0.001:
		_day.clear()


func _sea() -> ShaderMaterial:
	var sky: SeaSky = App.world.sky
	return sky.sea.material_override as ShaderMaterial


func _read() -> Dictionary:
	var sky: SeaSky = App.world.sky
	var out: Dictionary = {
		"sun": sky.sun.light_color, "sun_energy": sky.sun.light_energy, "ambient": sky.env.ambient_light_color,
		"ambient_energy": sky.env.ambient_light_energy, "fog": sky.env.fog_light_color, "fog_density": sky.env.fog_density,
		"back": sky.env.background_color, "back_energy": sky.env.background_energy_multiplier, "sea": {}, "glint": _sea().get_shader_parameter("sun_dir"),
	}
	for id: String in SEA:
		var v: Variant = _sea().get_shader_parameter(id)
		if v is Color:
			out["sea"][id] = v
	return out


func _blend_air(k: float) -> void:
	var sky: SeaSky = App.world.sky
	sky.sun.light_color = (_day["sun"] as Color).lerp(Art.c("bell_moon"), k)
	sky.sun.light_energy = lerpf(_day["sun_energy"], 0.42, k)
	sky.env.ambient_light_color = (_day["ambient"] as Color).lerp(Art.c("bell_air"), k)
	sky.env.ambient_light_energy = lerpf(_day["ambient_energy"], 0.40, k)
	sky.env.fog_light_color = (_day["fog"] as Color).lerp(Art.c("bell_haze"), k)
	sky.env.fog_density = lerpf(_day["fog_density"], 0.0016, k)


func _blend(k: float) -> void:
	var sky: SeaSky = App.world.sky
	sky.env.background_color = (_day["back"] as Color).lerp(Art.c("bell_night"), k)
	# The dome hides the ordinary sky. Dimming it keeps daylight out of the reflections.
	sky.env.background_energy_multiplier = lerpf(_day["back_energy"], 0.25, k)
	for id: String in _day["sea"]:
		_sea().set_shader_parameter(id, (_day["sea"][id] as Color).lerp(Art.c(SEA[id]) * (0.55 if id == "sun" else 1.0), k))
	if _day["glint"] is Vector3:
		_sea().set_shader_parameter("sun_dir", (_day["glint"] as Vector3).slerp(MOON.normalized(), k))
	_tint_islands(k)


func _tint_islands(k: float) -> void:
	## The other islands stand on the same evening horizon. Their material is shared and outlives this world.
	for id: String in ["fog", "mid"]:
		Art.shader("far").set_shader_parameter(id, Art.sky(id).lerp(Art.c("bell_low"), k))


func _exit_tree() -> void:
	_tint_islands(0.0)
