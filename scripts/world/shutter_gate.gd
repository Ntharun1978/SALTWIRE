class_name ShutterGate
extends StaticBody3D
## A roller shutter across a passage. Whoever is behind it decides when it opens.

var wide: float = 5.0
var tall: float = 5.0
var is_open: bool = false
var _shown: float = 0.0
var _slats: Array[Node3D] = []
var _shape: CollisionShape3D


static func make(width: float, height: float, face: Vector3) -> ShutterGate:
	## `face` points along the passage.
	var g: ShutterGate = ShutterGate.new()
	g.wide = width
	g.tall = height
	g.rotation.y = atan2(face.x, face.z)
	return g


func _init() -> void:
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	_shape = CollisionShape3D.new()
	var b: BoxShape3D = BoxShape3D.new()
	b.size = Vector3(wide, tall, 0.4)
	_shape.shape = b
	_shape.position.y = tall / 2.0
	add_child(_shape)
	var f: MeshKit = MeshKit.new(5)
	for s: float in [-1.0, 1.0]:
		f.box(Vector3(wide / 2.0 * s, tall / 2.0, 0), Vector3(0.34, tall + 0.4, 0.6), Art.c("brass_dark"))
	f.box(Vector3(0, tall + 0.35, 0), Vector3(wide + 0.9, 0.7, 0.9), Art.c("shutter_dark"))
	f.cyl(Vector3(-wide / 2.0, tall + 0.4, 0.3), Vector3(wide / 2.0, tall + 0.4, 0.3), 0.3, 0.3, Art.c("shutter"), 10)
	add_child(f.node())
	var n: int = int(tall / 0.42)
	for i: int in n:
		var slat: Node3D = Node3D.new()
		var k: MeshKit = MeshKit.new(i)
		k.box(Vector3.ZERO, Vector3(wide - 0.3, tall / n - 0.03, 0.12), Art.c("shutter") if i % 3 else Art.c("shutter").darkened(0.12))
		if i == 2:
			k.box(Vector3(0, 0, 0.1), Vector3(0.9, 0.12, 0.1), Art.c("brass"))
		slat.add_child(k.node())
		add_child(slat)
		_slats.append(slat)
	_apply()


func set_open(on: bool, at_once: bool = false) -> void:
	if on == is_open and not at_once:
		return
	is_open = on
	if at_once:
		_shown = 1.0 if on else 0.0
	else:
		Audio.play("shutter_palm" if on else "shutter_bar", global_position, 0.7)
	_apply()


func _process(delta: float) -> void:
	var goal: float = 1.0 if is_open else 0.0
	if _shown != goal:
		_shown = move_toward(_shown, goal, delta * 0.85)
		_apply()


func _apply() -> void:
	if _shape == null:
		return
	_shape.disabled = is_open
	var step: float = tall / _slats.size()
	for i: int in _slats.size():
		var y: float = (i + 0.5) * step + _shown * tall
		_slats[i].position = Vector3(0, minf(y, tall + 0.3), 0.0)
		_slats[i].visible = y < tall + 0.25
