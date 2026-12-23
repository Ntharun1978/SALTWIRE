class_name Updraft
extends Node3D
## A striped column of rising air. "heat" answers a second jump with a 4 m lift. "wind" carries and refills a glide.

var kind: String = "heat"
var radius: float = 1.8
var height: float = 7.0
var enabled: Callable = Callable()
var _mat: ShaderMaterial
var _burst: float = 0.0
var _mesh: MeshInstance3D


static func make(what: String, wide: float = 0.0, tall: float = 0.0) -> Updraft:
	var f: Dictionary = Data.file("feel_r1")["techniques"]
	var u: Updraft = Updraft.new()
	u.kind = what
	u.radius = wide if wide > 0.0 else float(f["lift_radius" if what == "heat" else "wind_radius"])
	u.height = tall if tall > 0.0 else float(f["lift_height" if what == "heat" else "wind_height"])
	return u


func _ready() -> void:
	add_to_group("updrafts")
	_mesh = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = radius * (1.15 if kind == "wind" else 0.8)
	c.bottom_radius = radius
	c.height = height
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 20
	c.rings = 1
	_mesh.mesh = c
	_mesh.position.y = height / 2.0
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = Art.own("draft")
	_mat.set_shader_parameter("tint", Color(1.0, 0.86, 0.7) if kind == "heat" else Color(0.86, 0.95, 1.0))
	_mat.set_shader_parameter("rise", 1.6 if kind == "heat" else 2.6)
	_mesh.material_override = _mat
	add_child(_mesh)


func active() -> bool:
	return is_visible_in_tree() and (not enabled.is_valid() or enabled.call())


func holds(at: Vector3) -> bool:
	return active() and Geo.flat_distance(at, global_position) < radius + 0.25 and at.y > global_position.y - 0.5 and at.y < global_position.y + height


func puff() -> void:
	_burst = 1.0


func _process(delta: float) -> void:
	_mesh.visible = not enabled.is_valid() or enabled.call()
	_burst = move_toward(_burst, 0.0, delta * 1.6)
	_mat.set_shader_parameter("burst", _burst)
