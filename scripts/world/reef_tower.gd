class_name ReefTower
extends Node3D
## The island's landmark: an old lighthouse whose neck bends over the hollow, so it shines down into the reef.
## It hangs from the terrain, which stays visible when the rest of the island is put to rest.
## Once the guardian is free it lifts its head and turns like any other lighthouse.

const AT: Vector2 = Vector2(18, 27)
const HINGE: float = 34.6
const SIZE: float = 1.7
## Each arch: east and north of both feet, height of the crown, thickness.
const ARCHES: Array = [[-112, -14, 100, -48, 112.0, 12.0], [-66, 118, 70, -92, 86.0, 9.0], [-152, 22, -124, -72, 46.0, 7.0]]
const FEET: Array = [[-112, -14, 13.0], [100, -48, 13.0], [-66, 118, 10.0], [70, -92, 10.0], [-152, 22, 8.0], [-124, -72, 8.0]]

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
	region.terrain.add_child(_arches(region))
	return t


static func _arches(region: Region) -> MeshInstance3D:
	## Ribs of the old reef stand over the hollow.
	var k: MeshKit = MeshKit.new(77)
	for q: Array in ARCHES:
		var a: Vector3 = region.on_ground(q[0], q[1])
		var b: Vector3 = region.on_ground(q[2], q[3])
		var side: Vector3 = Geo.flat(b - a).normalized().cross(Vector3.UP)
		var pts: PackedVector3Array = []
		var rad: Array[float] = []
		for i: int in 27:
			var u: float = i / 26.0
			var rise: float = float(q[4]) * pow(sin(u * PI), 0.72)
			pts.append(a.lerp(b, u) + Vector3.UP * (rise - 5.0) + side * k.rng.randf_range(-1.0, 1.0) * float(q[5]) * 0.12)
			rad.append(float(q[5]) * (1.5 - 0.95 * sin(u * PI)) * k.rng.randf_range(0.84, 1.14))
		k.tube(pts, rad, 9, [Art.c("reef"), Art.c("reef_dark")], false, true)
	var n: MeshInstance3D = k.node(Art.shader("reef_ground"))
	n.top_level = true
	return n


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
