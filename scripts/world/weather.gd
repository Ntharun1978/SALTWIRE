class_name Weather
extends MultiMeshInstance3D
## Up to 60 specks in one draw call: climbing or falling rain, motes, spray. Follows the camera, or stays in a box.

const COUNT: int = 60

var follows: bool = true
## The island this weather belongs to. Out at sea it stops.
var home: Terrain


static func make(spec: Dictionary, seed_value: int) -> Weather:
	## {"tint", "power", "box": [x, y, z], "drift": [x, y, z], "stretch": [w, h], "wander", "size"}
	var w: Weather = Weather.new()
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(2, 2)
	mm.mesh = q
	mm.instance_count = COUNT
	mm.buffer = GroundCover.seeds(COUNT, seed_value)
	w.multimesh = mm
	w.custom_aabb = AABB(Vector3(-80, -80, -80), Vector3(160, 160, 160))
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: ShaderMaterial = Art.own("drops")
	m.set_shader_parameter("tint", Art.c(spec["tint"]))
	m.set_shader_parameter("power", spec["power"])
	m.set_shader_parameter("box", Vector3(spec["box"][0], spec["box"][1], spec["box"][2]))
	m.set_shader_parameter("drift", Vector3(spec["drift"][0], spec["drift"][1], spec["drift"][2]))
	m.set_shader_parameter("stretch", Vector2(spec["stretch"][0], spec["stretch"][1]))
	m.set_shader_parameter("wander", spec.get("wander", 0.0))
	w.material_override = m
	return w


func turn(sign_y: float) -> void:
	## Rain that climbed can fall again: pass -1.
	var d: Vector3 = material_override.get_shader_parameter("drift")
	material_override.set_shader_parameter("drift", Vector3(d.x, absf(d.y) * sign_y, d.z))


func _process(_delta: float) -> void:
	var c: Camera3D = get_viewport().get_camera_3d()
	if home != null and c != null:
		visible = Geo.flat_distance(c.global_position, home.centre) < home.half + 25.0
	if follows and c != null:
		global_position = c.global_position - c.global_basis.z * 14.0
	material_override.set_shader_parameter("middle", global_position)
