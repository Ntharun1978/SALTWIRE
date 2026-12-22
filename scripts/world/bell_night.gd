class_name BellNight
extends Node3D
## Night belongs to Bellwake. It falls with the reply and fades with distance, so the rest of the sea keeps its day.

var region: RegionBellwake
## How far the reply has let the night in, 0 to 1.
var fallen: float = 0.0
var depth: float = 0.0
var _day: Dictionary = {}
var _dome: MeshInstance3D
var _mat: ShaderMaterial


func _ready() -> void:
	# After the sky has done its own work for this frame.
	process_priority = 100
	_dome = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = 1450.0
	s.height = 2900.0
	s.radial_segments = 32
	s.rings = 16
	_dome.mesh = s
	_mat = Art.own("bell_sky")
	_mat.render_priority = -100
	_dome.material_override = _mat
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.extra_cull_margin = 2000.0
	_dome.visible = false
	add_child(_dome)


func _process(_delta: float) -> void:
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
		"back": sky.env.background_color, "sea": {},
	}
	for id: String in ["deep", "mid", "shallow", "foam"]:
		var v: Variant = _sea().get_shader_parameter(id) if _sea() != null else null
		if v is Color:
			out["sea"][id] = v
	return out


func _blend(k: float) -> void:
	var sky: SeaSky = App.world.sky
	var night: Color = Art.c("bell_night")
	sky.sun.light_color = (_day["sun"] as Color).lerp(Art.c("bell_moon"), k)
	sky.sun.light_energy = lerpf(_day["sun_energy"], 0.42, k)
	sky.env.ambient_light_color = (_day["ambient"] as Color).lerp(Art.c("bell_air"), k)
	sky.env.ambient_light_energy = lerpf(_day["ambient_energy"], 0.50, k)
	sky.env.fog_light_color = (_day["fog"] as Color).lerp(Art.c("bell_haze"), k)
	sky.env.fog_density = lerpf(_day["fog_density"], 0.0016, k)
	sky.env.background_color = (_day["back"] as Color).lerp(night, k)
	var tones: Dictionary = {"deep": night.darkened(0.45), "mid": night.darkened(0.12), "shallow": night.lightened(0.12), "foam": Art.c("bell_foam")}
	for id: String in _day["sea"]:
		_sea().set_shader_parameter(id, (_day["sea"][id] as Color).lerp(tones[id], k))
