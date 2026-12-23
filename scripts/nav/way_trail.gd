class_name WayTrail
extends MeshInstance3D
## A trail of pale light over the next stretch of the way. It lies on the ground or the sea for a few seconds.

const LIFT: float = 0.12

var nav: Navigator
var _left: float = 0.0
var _again: float = 0.0


func _init() -> void:
	material_override = Art.own("way")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	visible = false
	sorting_offset = 1.0
	process_mode = Node.PROCESS_MODE_PAUSABLE


func play() -> void:
	_left = float(nav.tune["trail_s"])
	_again = 0.0


func is_shown() -> bool:
	return visible


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_again -= delta
	if _again <= 0.0 and nav.has_way():
		_again = 0.4
		_lay()
	visible = _left > 0.0 and nav.has_way() and mesh != null and nav.world.boss == null
	var full: float = float(nav.tune["trail_s"])
	var fade: float = clampf((full - _left) / 0.35, 0.0, 1.0) * clampf(_left / 1.2, 0.0, 1.0)
	material_override.set_shader_parameter("strength", fade)
	material_override.set_shader_parameter("near_m", nav.done_m + (2.5 if _afloat() else 0.6))


func _afloat() -> bool:
	return nav.world.player.skiff != null


func _lay() -> void:
	## Samples sit at whole steps along the way, so the ribbon stays still while Iri walks.
	var sea: bool = _afloat()
	var step: float = 2.0 if sea else 0.7
	var wide: float = 2.4 if sea else 0.95
	var end: float = minf(nav.route.length(), nav.done_m + float(nav.tune["trail_sea_m" if sea else "trail_m"]))
	var from: int = floori(nav.done_m / step)
	var points: PackedVector3Array = []
	var metres: PackedFloat32Array = []
	for i: int in range(from, ceili(end / step) + 1):
		var m: float = minf(i * step, end)
		points.append(_ground(nav.route.point_at(m), nav.route.by[nav.route.index_at(m)]))
		metres.append(m)
	if points.size() < 2:
		mesh = null
		return
	mesh = _ribbon(_eased(points), metres, wide)
	material_override.set_shader_parameter("far_m", end + 0.1)
	material_override.set_shader_parameter("gap_m", 6.0 if sea else 2.2)
	material_override.set_shader_parameter("hem_strength", 0.22 if sea else 0.6)
	material_override.set_shader_parameter("flow", 0.0 if Ui.calm() else 1.0)


func _ground(p: Vector3, how: int) -> Vector3:
	if how == WayRoute.By.SAIL:
		return Vector3(p.x, 0.3, p.z)
	if how == WayRoute.By.RIDE:
		return p + Vector3.UP * LIFT
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.3, p + Vector3.DOWN * 3.0, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	# Something that stands on the way, such as a post, is not the ground.
	var y: float = maxf(hit["position"].y if not hit.is_empty() and hit["position"].y < p.y + 0.8 else p.y, 0.02)
	return Vector3(p.x, y + LIFT, p.z)


static func _eased(p: PackedVector3Array) -> PackedVector3Array:
	## Rounds the corners a little. Heights only ever rise, so nothing sinks into a step.
	var out: PackedVector3Array = p.duplicate()
	for i: int in range(1, p.size() - 1):
		var mid: Vector3 = (p[i - 1] + p[i] * 2.0 + p[i + 1]) / 4.0
		out[i] = Vector3(mid.x, maxf(mid.y, p[i].y), mid.z)
	return out


static func _ribbon(p: PackedVector3Array, metres: PackedFloat32Array, wide: float) -> ArrayMesh:
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	for i: int in p.size():
		var ahead: Vector3 = p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]
		var side: Vector3 = Vector3(-ahead.z, 0, ahead.x).normalized() * wide / 2.0
		for s: float in [-1.0, 1.0]:
			v.append(p[i] + side * s)
			uv.append(Vector2(s * 0.5 + 0.5, 0))
			uv2.append(Vector2(metres[i], 0))
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)
	return m
