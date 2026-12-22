class_name SeaSky
extends Node3D
## Sun, sky, haze and the sea. The sea plane follows the camera.

var sea: MeshInstance3D
var sun: DirectionalLight3D
var env: Environment


func _ready() -> void:
	var c: Dictionary = Data.file("colours_r1")["sky"]
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-128), 0)
	sun.light_color = Color(c["sun"])
	sun.light_energy = 1.25
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_blur = 1.2
	add_child(sun)
	var sky_mat: ShaderMaterial = Art.own("sky")
	for k: String in ["top", "low", "sun"]:
		sky_mat.set_shader_parameter(k, Color(c[k]))
	sky_mat.set_shader_parameter("middle", Color(c["mid"]))
	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(c["ambient"])
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color(c["fog"])
	env.fog_density = 0.0011
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sea = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2600, 2600)
	plane.subdivide_width = 90
	plane.subdivide_depth = 90
	sea.mesh = plane
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.extra_cull_margin = 10.0
	var m: ShaderMaterial = Art.own("sea")
	m.set_shader_parameter("deep", Color(c["sea_deep"]))
	m.set_shader_parameter("mid", Color(c["sea_mid"]))
	m.set_shader_parameter("shallow", Color(c["sea_shallow"]))
	m.set_shader_parameter("foam", Color(c["foam"]))
	sea.material_override = m
	add_child(sea)
	_apply_settings("")
	Events.settings_changed.connect(_apply_settings)


func _apply_settings(_key: String) -> void:
	sun.shadow_enabled = Settings.get_value("shadows")
	sea.material_override.set_shader_parameter("calm", 0.8 if Settings.get_value("reduced_motion") else 0.0)


func add_shore(slot: String, t: Terrain) -> void:
	sea.material_override.set_shader_parameter("ground_" + slot, t.depth_texture())
	sea.material_override.set_shader_parameter("rect_" + slot, Vector4(t.centre.x, t.centre.z, t.half * 2.0 + t.cell, 0))


func _process(_delta: float) -> void:
	var c: Camera3D = get_viewport().get_camera_3d()
	if c != null:
		sea.global_position = Vector3(snappedf(c.global_position.x, 28.0), 0.0, snappedf(c.global_position.z, 28.0))
