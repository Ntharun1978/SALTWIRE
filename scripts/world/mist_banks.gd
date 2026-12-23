class_name MistBanks
extends MultiMeshInstance3D
## Low banks of fog that stand on water and in hollows, drift, and part around the eye. A dozen wide cards in one draw call.
## The vertex shader sets each card's foot on the ground, so nothing cuts through it and no depth buffer is read.

const COUNT: int = 13
const SPAN: float = 170.0
const SIDE: int = 7
const PRIORITY: int = -60
## Rings and links are drawn right after the banks and before all else that is see-through, so no bank ever pales them.
const OVER: int = -50

var _plain: ImageTexture


func _init() -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _card()
	mm.instance_count = COUNT
	mm.buffer = GroundCover.seeds(COUNT, 17)
	multimesh = mm
	custom_aabb = AABB(Vector3(-200, -40, -200), Vector3(400, 160, 400))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = Art.own("mist")
	material_override.render_priority = PRIORITY
	material_override.set_shader_parameter("span", SPAN)
	_plain = ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RH))


func follow(eye: Vector3, ground: GroundCover, thick: float, calm: float) -> void:
	visible = thick > 0.01 and Settings.get_value("rich_detail")
	if not visible:
		return
	global_position = eye
	var m: ShaderMaterial = material_override
	m.set_shader_parameter("middle", eye)
	m.set_shader_parameter("thick", thick)
	m.set_shader_parameter("calm", calm)
	if ground != null:
		var t: Terrain = ground.terrain
		m.set_shader_parameter("ground_map", ground.heights)
		m.set_shader_parameter("rect", Vector4(t.centre.x, t.centre.z, t.half * 2.0, t.count - 1))
	else:
		m.set_shader_parameter("ground_map", _plain)
		m.set_shader_parameter("rect", Vector4(eye.x, eye.z, 4000.0, 1.0))


func _card() -> ArrayMesh:
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var idx: PackedInt32Array = []
	for i: int in SIDE + 1:
		for j: int in 2:
			v.append(Vector3(float(i) / SIDE - 0.5, j, 0))
			uv.append(Vector2(float(i) / SIDE, j))
	for i: int in SIDE:
		idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 2, i * 2 + 1, i * 2 + 3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
