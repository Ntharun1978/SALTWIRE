class_name BellStair
extends Node3D
## The upper stairs. They hang from the top landing until the ram's bell pulls them down.

const WIDTH: float = 3.8

var down: float = 0.0
var _flight: StaticBody3D
var _bell: Node3D
var _length: float
var _slope: float
var _hook: Vector3


static func make(low: Vector3, top: Vector3, hook: Vector3, is_down: bool) -> BellStair:
	var b: BellStair = BellStair.new()
	b.position = top
	b.rotation.y = Geo.yaw_to(top, low)
	b._length = low.distance_to(top)
	b._slope = asin((top.y - low.y) / b._length)
	b._hook = hook
	b.down = 1.0 if is_down else 0.0
	return b


func _ready() -> void:
	_flight = StaticBody3D.new()
	_flight.collision_layer = 1
	_flight.collision_mask = 0
	add_child(_flight)
	var k: MeshKit = MeshKit.new(11)
	var steps: int = 26
	for i: int in steps:
		var z: float = -_length * (i + 0.5) / steps
		k.push(Transform3D(Basis(Vector3.RIGHT, _slope), Vector3(0, 0.02, z)))
		k.box(Vector3(0, -0.06, 0), Vector3(WIDTH, 0.14, _length / steps + 0.12), Art.c("wood_light") if i % 2 else Art.c("cream"))
		k.pop()
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * WIDTH / 2.0, -0.16, 0), Vector3(s * WIDTH / 2.0, -0.16, -_length), 0.2, 0.34, Art.c("fold_plum"))
	_flight.add_child(k.node())
	var c: CollisionShape3D = CollisionShape3D.new()
	var b: BoxShape3D = BoxShape3D.new()
	b.size = Vector3(WIDTH, 0.3, _length + 0.3)
	c.shape = b
	c.position = Vector3(0, -0.15, -_length / 2.0)
	_flight.add_child(c)
	_bell = Node3D.new()
	_bell.top_level = true
	var m: MeshKit = MeshKit.new(12)
	m.lathe([Vector2(0.62, -1.15), Vector2(0.56, -1.0), Vector2(0.42, -0.55), Vector2(0.34, -0.2), Vector2(0.16, -0.04), Vector2(0.0, 0.0)], 14, [Art.c("brass_dark"), Art.c("brass"), Art.c("brass"), Art.c("brass"), Art.c("brass_dark")])
	m.ball(Vector3(0, -1.2, 0), Vector3.ONE * 0.15, Art.c("fold_plum_deep"), 8, 5)
	m.cyl(Vector3.ZERO, Vector3(0, 7.0, 0), 0.04, 0.04, Art.c("wood_dark"), 5)
	_bell.add_child(m.node())
	add_child(_bell)
	_pose()


func lower() -> void:
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(v: float) -> void:
		down = v
		_pose(), down, 1.0, 2.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func bell_point() -> Vector3:
	return _hook + Vector3.UP * lerpf(4.6, 1.5, down)


func _pose() -> void:
	# Up means folded back against the sky, so nobody can step onto it.
	_flight.rotation.x = lerpf(1.15, -_slope, down)
	_bell.visible = down > 0.0
	_bell.global_position = bell_point()
