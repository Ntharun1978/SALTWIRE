class_name SwingTrail
extends MeshInstance3D
## A ribbon between two moving points, kept in world space and smoothed between frames.

const LIFE: float = 0.17
const FINE: int = 4

var _low: PackedVector3Array = []
var _high: PackedVector3Array = []
var _age: PackedFloat32Array = []
var _array: ArrayMesh = ArrayMesh.new()


func _init(strength: float = 0.75) -> void:
	mesh = _array
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 400, 8000))
	material_override = Art.own("trail")
	material_override.set_shader_parameter("tint", Art.c("cream"))
	material_override.set_shader_parameter("strength", strength)


func feed(low: Vector3, high: Vector3, on: bool, delta: float) -> void:
	if not on and _age.is_empty():
		visible = false
		return
	for i: int in _age.size():
		_age[i] += delta / LIFE
	while not _age.is_empty() and _age[0] >= 1.0:
		_age.remove_at(0)
		_low.remove_at(0)
		_high.remove_at(0)
	if on:
		if not _high.is_empty() and _high[-1].distance_to(high) > 3.0:
			clear()
		_low.append(low)
		_high.append(high)
		_age.append(0.0)
	_lay()


func clear() -> void:
	_low.clear()
	_high.clear()
	_age.clear()


func _lay() -> void:
	_array.clear_surfaces()
	var n: int = _age.size()
	visible = n > 1
	if n < 2:
		return
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	for i: int in n - 1:
		var a: int = maxi(i - 1, 0)
		var d: int = mini(i + 2, n - 1)
		for s: int in FINE + (1 if i == n - 2 else 0):
			var t: float = float(s) / FINE
			v.append(_low[i].cubic_interpolate(_low[i + 1], _low[a], _low[d], t))
			v.append(_high[i].cubic_interpolate(_high[i + 1], _high[a], _high[d], t))
			var age: float = lerpf(_age[i], _age[i + 1], t)
			uv.append(Vector2(age, 0))
			uv.append(Vector2(age, 1))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	_array.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
