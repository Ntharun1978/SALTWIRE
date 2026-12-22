class_name ScarfBars
extends Node3D
## The clue anyone can replay: Venn's scarf as three raised bars. A short bar is a note, an open frame is a breath.
## It reads left to right for someone standing at local -Z.

## True is a short note, false is the space.
const PATTERN: Array[bool] = [true, true, false]

var _bars: Array[Node3D] = []
var _clock: float = -1.0
var _told: int = 0


func _ready() -> void:
	var k: MeshKit = MeshKit.new(9)
	k.box(Vector3(0, 0.45, 0), Vector3(3.2, 0.9, 0.8), Art.c("fold_plum"), Art.c("fold_plum_deep"))
	k.box(Vector3(0, 0.1, 0), Vector3(3.6, 0.2, 1.2), Art.c("fold_paper"))
	# The scarf hangs over the front with its knots.
	for i: int in 12:
		var x: float = -1.45 + i * 0.26
		k.sheet(Vector3(x, 0.3 + 0.05 * sin(i), -0.42), Vector3(x + 0.27, 0.3 + 0.05 * sin(i + 1.0), -0.42), Vector3(x + 0.27, 0.72, -0.44), Vector3(x, 0.72, -0.44), Art.c("fold_cream") if i % 2 else Art.c("fold_sky"))
	for i: int in 3:
		var x: float = (1 - i) * 0.95
		if PATTERN[i]:
			k.ball(Vector3(x, 0.52, -0.5), Vector3(0.17, 0.15, 0.13), Art.c("fold_cream"), 8, 5)
		else:
			k.ring(Vector3(x, 0.5, -0.5), Vector3.BACK, 0.17, 0.045, Art.c("fold_cream"), 14, 5)
	add_child(k.node())
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(3.2, 1.8, 0.8)
	shape.shape = box
	shape.position.y = 0.9
	body.add_child(shape)
	add_child(body)
	for i: int in 3:
		var m: MeshKit = MeshKit.new(20 + i)
		m.at(Vector3.ZERO, 0.0, 1.35)
		FoldKit.bars(m, [PATTERN[i]], Art.c("fold_cream"), Art.c("fold_cream"))
		m.pop()
		var n: MeshInstance3D = m.node()
		n.position = Vector3((1 - i) * 0.95, 0.88, 0)
		add_child(n)
		_bars.append(n)


func play() -> void:
	_clock = 0.0
	_told = 0


func is_playing() -> bool:
	return _clock >= 0.0


func _process(delta: float) -> void:
	if _clock >= 0.0:
		_clock += delta
		if _told < 3 and _clock > _told * 0.7:
			Audio.play(["reed_1", "reed_2", "reed_closed"][_told], global_position)
			_told += 1
		if _clock > 5.0:
			_clock = -1.0
	for i: int in 3:
		# The bars stand low until they are asked for, so the clue is never quite hidden.
		var up: float = 1.0 if _clock >= 0.0 and i < _told else 0.3
		_bars[i].scale.y = lerpf(_bars[i].scale.y, up, 1.0 - exp(-10.0 * delta))
