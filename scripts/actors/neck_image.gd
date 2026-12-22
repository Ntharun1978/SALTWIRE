class_name NeckImage
extends Node3D
## A second neck, cast on the back wall of the chamber. It repeats the sweep a beat late.
## It has no floor shadow, shakes no dust and never hurts. Panels it passes only light up along the edge.

const WALL_BEARING: float = 0.49
const SPAN: int = 9

var mother: Glassmother
var running: bool = false
var _aim: float = 0.0
var _side: float = 1.0
var _time: float = 0.0
var _flame: MeshInstance3D
var _neck: MultiMeshInstance3D
var _bell: MeshInstance3D
var _mat: ShaderMaterial
var _seen: float = 0.0


static func make(boss: Glassmother) -> NeckImage:
	var n: NeckImage = NeckImage.new()
	n.mother = boss
	return n


func _ready() -> void:
	_mat = Art.own("recording")
	_flame = Glassmother.make_flame(1.0)
	add_child(_flame)
	var k: MeshKit = MeshKit.new()
	k.lathe([Vector2(0.9, 0), Vector2(1.2, 0.25), Vector2(0.9, 0.5), Vector2(1.2, 0.75), Vector2(0.9, 1.0)], 10, [Art.c("glass_light")])
	_neck = MultiMeshInstance3D.new()
	_neck.multimesh = MultiMesh.new()
	_neck.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_neck.multimesh.mesh = k.commit(_mat)
	_neck.multimesh.instance_count = SPAN
	_neck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_neck.custom_aabb = AABB(Vector3(-24, -4, -24), Vector3(48, 16, 48))
	add_child(_neck)
	var b: MeshKit = MeshKit.new()
	b.lathe([Vector2(0.4, -0.2), Vector2(0.5, 0.6), Vector2(1.0, 1.4), Vector2(0.7, 1.3)], 12, [Art.c("glass_light")])
	_bell = b.node(_mat, false)
	add_child(_bell)
	global_position = mother.arena_centre + KilnFloor.ray(WALL_BEARING) * float(mother.tune["image_r"])
	stop()


func sweep(side: float, late: float) -> void:
	running = true
	_aim = Geo.yaw_to(global_position, mother.world.player.global_position)
	_side = -side
	_time = -late


func stop() -> void:
	running = false
	visible = false
	_flame.visible = false


func _physics_process(delta: float) -> void:
	_seen = move_toward(_seen, 1.0 if running else 0.0, delta * 3.0)
	visible = _seen > 0.02
	if not visible:
		return
	_time += delta
	var t: float = _time / float(mother.tune["sweep_s"])
	var arc: float = deg_to_rad(float(mother.tune["image_deg"])) / 2.0
	var a: float = _aim + _side * arc * (1.0 - 2.0 * clampf(t, 0.0, 1.0))
	var up: Vector3 = global_position + Vector3.UP * 6.4
	var tip: Vector3 = global_position + Geo.yaw_dir(a) * 4.0 + Vector3.UP * 2.6
	_lay(up, tip)
	_flame.visible = t > 0.0 and t < 1.0
	if _flame.visible:
		_flame.global_transform = Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(1, 1, float(mother.tune["reach_m"]) + 6.0)), tip)
		for i: int in 4:
			if absf(angle_difference(a, mother.ground.bearing_of(i, global_position, false))) < 0.07 and not mother.ground.is_hot(i):
				mother.ground.pretend(i)
	if t >= 1.15:
		running = false


func _lay(from: Vector3, tip: Vector3) -> void:
	var last: Vector3 = from
	for i: int in SPAN:
		var p: Vector3 = from.bezier_interpolate(from + Geo.flat(tip - from) * 0.9 + Vector3.UP * 0.8, tip + Vector3.UP * 1.6, tip, (i + 1.0) / SPAN)
		var y: Vector3 = p - last
		var dir: Vector3 = y.normalized()
		var side: Vector3 = dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized() * 0.42 * _seen
		_neck.multimesh.set_instance_transform(i, _neck.global_transform.affine_inverse() * Transform3D(Basis(side, y, side.cross(dir)), last))
		last = p
	var way: Vector3 = Geo.flat(tip - from).normalized()
	_bell.global_transform = Transform3D(Basis.looking_at(way) * Basis(Vector3.RIGHT, -PI / 2.0), tip)
