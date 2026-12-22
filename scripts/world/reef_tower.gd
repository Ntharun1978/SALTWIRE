class_name ReefTower
extends Node3D
## The island's landmark: an old lighthouse whose neck bends over the hollow, so it shines down into the reef.
## It hangs from the terrain, which stays visible when the rest of the island is put to rest.
## Once the guardian is free it lifts its head and turns like any other lighthouse.

const AT: Vector2 = Vector2(18, 27)
const HINGE: float = 34.6
const SIZE: float = 1.45

## 0 looks down into the hollow, 1 looks out to sea.
var restored: float = 0.0
var _want: float = 0.0
var _neck: Node3D
var _head: Node3D


static func make(region: Region) -> ReefTower:
	var t: ReefTower = ReefTower.new()
	region.terrain.add_child(t)
	t.global_position = region.on_ground(AT.x, AT.y)
	t.scale = Vector3.ONE * SIZE
	t._build(region.pt("GD_ARENA"))
	return t


func _build(aim: Vector3) -> void:
	var k: MeshKit = MeshKit.new(31)
	DeepProps.tower_stem(k)
	add_child(k.node())
	_neck = Node3D.new()
	_neck.position.y = HINGE
	_neck.rotation.y = Geo.yaw_to(global_position, aim)
	add_child(_neck)
	var reach: float = Geo.flat_distance(global_position, aim) / SIZE
	var n: MeshKit = MeshKit.new(32)
	DeepProps.tower_neck(n, reach)
	_neck.add_child(n.node())
	_head = Node3D.new()
	_head.position = Vector3(0, 2.4, -reach)
	_neck.add_child(_head)
	var h: MeshKit = MeshKit.new(33)
	DeepProps.tower_head(h)
	_head.add_child(h.node())
	var eye: MeshKit = MeshKit.new()
	eye.ball(Vector3(0, -0.6, 0), Vector3(2.3, 1.9, 2.3), Art.c("coldbeam"), 12, 7, false)
	var glass: ShaderMaterial = Art.own("lampglass")
	glass.set_shader_parameter("power", 1.25)
	_head.add_child(eye.node(glass, false))
	var cone: MeshInstance3D = CaveKit.shaft(Vector3(0, -2.0, 0), Vector3(0, -40, 0), 2.4, 8.0, Art.c("coldbeam"), 0.55)
	cone.material_override.set_shader_parameter("fall", 0.4)
	_head.add_child(cone)


func set_restored(on: bool, at_once: bool = false) -> void:
	_want = 1.0 if on else 0.0
	if at_once:
		restored = _want
		_turn()


func _turn() -> void:
	var t: float = smoothstep(0.0, 1.0, restored)
	_neck.rotation.x = 0.42 * t
	_head.rotation.x = lerpf(0.0, PI / 2.0 - 0.36, t)


func _process(delta: float) -> void:
	if restored != _want:
		restored = move_toward(restored, _want, delta * 0.16)
		_turn()
	if restored > 0.0:
		_neck.rotation.y += delta * 0.16 * restored
