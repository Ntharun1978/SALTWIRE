class_name FloorMark
extends MeshInstance3D
## Chalk warning on the floor: a dashed lane, a filled circle, an expanding ring or a spiral.
## The fill grows with the tell, so timing is readable without sound or colour.

var _mat: ShaderMaterial


static func make(shape: String, size: Vector2) -> FloorMark:
	var f: FloorMark = FloorMark.new()
	var p: PlaneMesh = PlaneMesh.new()
	p.size = size
	f.mesh = p
	f._mat = Art.own("chalk")
	f._mat.set_shader_parameter("kind", {"lane": 0, "circle": 1, "ring": 2, "spiral": 3, "fan": 4, "seam": 5}[shape])
	f._mat.set_shader_parameter("size", size)
	f.material_override = f._mat
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.top_level = true
	f.visible = false
	f.sorting_offset = 2.0
	return f


func show_at(at: Vector3, face_yaw: float = 0.0, fill: float = 0.0) -> void:
	visible = true
	global_position = at + Vector3.UP * 0.09
	global_rotation = Vector3(0, face_yaw, 0)
	set_fill(fill)


func set_fill(v: float) -> void:
	_mat.set_shader_parameter("fill", clampf(v, 0.0, 1.0))


func param(id: String, v: Variant) -> void:
	_mat.set_shader_parameter(id, v)
