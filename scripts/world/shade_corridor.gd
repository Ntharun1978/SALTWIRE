class_name ShadeCorridor
extends Node3D
## Ten seconds of shade between a striped beam and a black mirror. Scanner cones and light cannot reach inside.

var from_ring: ThreadRing
var to_ring: ThreadRing
var left: float = 10.0
var _a: Vector3
var _b: Vector3
var _width: float
var _mat: ShaderMaterial


func setup(a: ThreadRing, b: ThreadRing) -> void:
	var f: Dictionary = Data.file("feel_r1")["techniques"]
	from_ring = a
	to_ring = b
	left = f["shade_s"]
	_width = f["shade_width"]
	_a = a.global_position
	_b = b.global_position
	add_to_group("shades")
	var d: Vector3 = _b - _a
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(_width, float(f["shade_height"]), d.length())
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = box
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = Art.own("shade")
	m.material_override = _mat
	add_child(m)
	m.global_transform = Transform3D(Basis.looking_at(d.normalized()), (_a + _b) / 2.0 + Vector3.UP * float(f["shade_height"]) / 2.0)


func holds(at: Vector3) -> bool:
	var line: Vector3 = Geo.flat(_b - _a)
	var t: float = clampf(Geo.flat(at - _a).dot(line) / line.length_squared(), 0.0, 1.0)
	return Geo.flat_distance(at, _a.lerp(_b, t)) < _width / 2.0 and absf(at.y - _a.lerp(_b, t).y) < 4.0


static func covers(tree: SceneTree, at: Vector3) -> bool:
	for s: ShadeCorridor in tree.get_nodes_in_group("shades"):
		if s.holds(at):
			return true
	return false


func _physics_process(delta: float) -> void:
	left -= delta
	_mat.set_shader_parameter("strength", clampf(left / 1.2, 0.0, 1.0))
	if left <= 0.0:
		queue_free()
