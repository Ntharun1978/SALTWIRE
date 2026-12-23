class_name Blare
extends Node3D
## A loud speaker on a post. Rings of noise roll out of it until a thread leads it into wool. It looks along local -Z.

var loud: Callable
var _horn: Node3D
var _waves: Array[MeshInstance3D] = []
var _t: float = 0.0
var _said: float = 0.0
var _level: float = 1.0


static func make(size: float, is_loud: Callable) -> Blare:
	var b: Blare = Blare.new()
	b.scale = Vector3.ONE * size
	b.loud = is_loud
	return b


func _ready() -> void:
	var k: MeshKit = MeshKit.new(4)
	k.cyl(Vector3.ZERO, Vector3(0, 1.7, 0), 0.16, 0.12, Art.c("fold_plum_deep"), 8)
	k.box(Vector3(0, 0.1, 0), Vector3(0.9, 0.2, 0.9), Art.c("fold_paper"))
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0, 0.9, 0), Vector3(s * 0.4, 0.1, 0.3), 0.08, 0.08, Art.c("wood"))
	add_child(k.node())
	_horn = Node3D.new()
	_horn.position = Vector3(0, 1.95, 0.4)
	add_child(_horn)
	var h: MeshKit = MeshKit.new(5)
	FoldKit.horn(h, 1.5, 0.78, Art.c("fold_plum"), Art.c("fold_horn_in"), 0.05, 14)
	h.ball(Vector3(0, 0, 0.12), Vector3(0.24, 0.24, 0.3), Art.c("brass_dark"), 9, 6)
	_horn.add_child(h.node())
	for i: int in 3:
		var w: MeshKit = MeshKit.new()
		w.ring(Vector3.ZERO, Vector3.FORWARD, 0.8, 0.035, Art.c("fold_cream"), 22, 4)
		var n: MeshInstance3D = w.node(null, false)
		_horn.add_child(n)
		_waves.append(n)


func _process(delta: float) -> void:
	_t += delta
	var on: bool = loud.call()
	_level = move_toward(_level, 1.0 if on else 0.0, delta * 1.4)
	_horn.scale = Vector3.ONE * (1.0 + 0.05 * sin(_t * 21.0) * _level)
	_horn.rotation.x = lerpf(-0.35, 0.0, _level)
	for i: int in 3:
		var u: float = fmod(_t * 0.7 + i / 3.0, 1.0)
		_waves[i].visible = _level > 0.05
		_waves[i].position.z = -1.6 - 3.2 * u
		_waves[i].scale = Vector3.ONE * (1.0 + 1.1 * u) * _level * (1.0 if u < 0.8 else (1.0 - u) * 5.0)
	_said += delta
	if on and _said > 5.0 and App.world.player.global_position.distance_to(global_position) < 28.0 and App.world.boss == null:
		_said = 0.0
		Audio.play("horn_call", global_position)
