class_name FoldGate
extends Node3D
## A canvas door between two stone cheeks. Noise holds it stiff. In silence it folds up like a fan.
## The way through runs along local -Z.

const WIDE: float = 5.6
const TALL: float = 4.6

var open: float = 0.0
var _leaf: Node3D
var _body: StaticBody3D
var _want: float = 0.0
var _ripple: float = 0.0


static func make(solids: Solids, at: Vector3, yaw: float, cheeks: float, is_open: bool) -> FoldGate:
	var g: FoldGate = FoldGate.new()
	g.position = at
	g.rotation.y = yaw
	g.open = 1.0 if is_open else 0.0
	g._want = g.open
	var turn: Basis = Basis(Vector3.UP, yaw)
	for s: float in [-1.0, 1.0]:
		solids.block(at + turn * Vector3(s * (WIDE + cheeks) / 2.0, TALL / 2.0 - 1.0, 0), Vector3(cheeks, TALL + 2.0, 1.1), Art.c("fold_paper"), yaw, false, Art.c("fold_plum_deep"))
		solids.kit.at(at + turn * Vector3(s * (WIDE / 2.0 + 0.35), 0, 0), yaw)
		solids.kit.box(Vector3(0, TALL / 2.0, 0), Vector3(0.7, TALL + 0.8, 1.5), Art.c("fold_plum"))
		solids.kit.pop()
	solids.kit.at(at, yaw)
	solids.kit.box(Vector3(0, TALL + 0.55, 0), Vector3(WIDE + 2.4, 0.5, 1.3), Art.c("fold_plum_deep"))
	solids.kit.pop()
	return g


func _ready() -> void:
	_leaf = Node3D.new()
	_leaf.position.y = TALL + 0.3
	add_child(_leaf)
	var k: MeshKit = MeshKit.new(5)
	var n: int = 10
	for i: int in n:
		var y0: float = -TALL * i / n
		var y1: float = -TALL * (i + 1) / n
		var z0: float = 0.22 if i % 2 == 0 else -0.22
		k.sheet(Vector3(-WIDE / 2.0, y1, -z0), Vector3(WIDE / 2.0, y1, -z0), Vector3(WIDE / 2.0, y0, z0), Vector3(-WIDE / 2.0, y0, z0), Art.c("fold_sky") if i % 2 == 0 else Art.c("cream"))
	_leaf.add_child(k.node(FoldKit.cloth()))
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var s: CollisionShape3D = CollisionShape3D.new()
	var b: BoxShape3D = BoxShape3D.new()
	b.size = Vector3(WIDE, TALL, 0.6)
	s.shape = b
	s.position.y = TALL / 2.0
	_body.add_child(s)
	add_child(_body)
	_pose()


func set_open(on: bool) -> void:
	_want = 1.0 if on else 0.0


func _physics_process(delta: float) -> void:
	_ripple += delta
	if open != _want:
		open = move_toward(open, _want, delta / 1.6)
	_pose()


func _pose() -> void:
	_body.collision_layer = 0 if open > 0.5 else 1
	_leaf.scale = Vector3(1, lerpf(1.0, 0.09, smoothstep(0.0, 1.0, open)), 1.0 + open * 1.6)
	# The blare makes a closed door tremble.
	_leaf.rotation.x = sin(_ripple * 31.0) * 0.006 * (1.0 - open)
