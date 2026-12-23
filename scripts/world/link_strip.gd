class_name LinkStrip
extends MeshInstance3D
## A glowing ribbon along a list of points. Rebuilt when either end moves.

var width: float = 0.3


func _init(w: float = 0.3, dotted: bool = false) -> void:
	width = w
	material_override = Art.own("link")
	material_override.render_priority = MistBanks.OVER
	material_override.set_shader_parameter("dotted", dotted)
	material_override.set_shader_parameter("tint", Art.signal_yellow())
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


func set_reveal(v: float) -> void:
	material_override.set_shader_parameter("reveal", v)


func lay(points: PackedVector3Array, flat: bool = true) -> void:
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var n: int = points.size()
	var run: float = 0.0
	for i: int in n:
		var dir: Vector3 = (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side: Vector3 = dir.cross(Vector3.UP).normalized() * width / 2.0
		if not flat:
			side = side.rotated(dir, PI / 4.0)
		if i > 0:
			run += points[i].distance_to(points[i - 1])
		for s: float in [-1.0, 1.0]:
			v.append(points[i] + side * s)
			uv.append(Vector2(s * 0.5 + 0.5, float(i) / (n - 1)))
			uv2.append(Vector2(0, run))
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)
	mesh = m


static func arc(a: Vector3, b: Vector3, sag: float, steps: int = 20) -> PackedVector3Array:
	var out: PackedVector3Array = []
	var drop: float = a.distance_to(b) * sag
	for i: int in steps + 1:
		var t: float = float(i) / steps
		out.append(a.lerp(b, t) - Vector3.UP * drop * 4.0 * t * (1.0 - t))
	return out
