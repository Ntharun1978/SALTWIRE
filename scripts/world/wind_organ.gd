class_name WindOrgan
extends Node3D
## One of three organs that the wind plays. It is set to a long reed, a short reed or a closed shutter.
## The plate in front shows the setting as a tall bar, a short bar or an open frame.

enum Set {LONG, SHORT, SHUT}

var index: int = 0
var setting: Set = Set.LONG
var _reed: Node3D
var _shutter: Node3D
var _plates: Array[Node3D] = []
var _puff: float = 0.0
var _breath: float = 0.0


func _ready() -> void:
	var k: MeshKit = MeshKit.new(70 + index)
	k.box(Vector3(0, 0.55, 0.5), Vector3(2.7, 1.1, 1.3), Art.c("fold_plum"), Art.c("fold_plum_pale"))
	k.box(Vector3(0, 0.12, 0.4), Vector3(3.1, 0.24, 1.8), Art.c("fold_paper"))
	for i: int in 7:
		var x: float = (i - 3) * 0.36
		var high: float = 2.2 + 1.5 * absf(i - 3) / 3.0
		k.cyl(Vector3(x, 1.05, 0.8), Vector3(x, 1.05 + high, 0.8), 0.15, 0.15, Art.c("fold_cream") if i % 2 else Art.c("fold_sky"), 9)
		k.ring(Vector3(x, 1.05 + high, 0.8), Vector3.UP, 0.15, 0.03, Art.c("brass"), 10, 4)
		k.box(Vector3(x, 1.35, 0.66), Vector3(0.12, 0.1, 0.06), Art.c("fold_horn_in"))
	# A fan on top catches the wind.
	k.push(Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 3.0, 1.1)))
	FoldKit.fan(k, 2.1, 2.7, 8, [[0.35, Art.c("fold_plum")], [0.85, Art.c("fold_cream")], [1.0, Art.c("fold_sky")]], 0.06)
	k.pop()
	add_child(k.node())
	_reed = Node3D.new()
	_reed.position = Vector3(0, 1.1, 0.25)
	add_child(_reed)
	var r: MeshKit = MeshKit.new(80)
	r.cyl(Vector3.ZERO, Vector3(0, 2.0, 0), 0.24, 0.24, Art.c("brass"), 12)
	r.box(Vector3(0, 0.45, -0.2), Vector3(0.26, 0.2, 0.12), Art.c("fold_horn_in"))
	r.ring(Vector3(0, 2.0, 0), Vector3.UP, 0.24, 0.05, Art.c("brass_dark"), 12, 5)
	_reed.add_child(r.node())
	_shutter = Node3D.new()
	_shutter.position = Vector3(0, 1.1, 0.02)
	add_child(_shutter)
	var s: MeshKit = MeshKit.new(81)
	for i: int in 5:
		s.box(Vector3(0, 0.12 + i * 0.22, 0), Vector3(1.0, 0.19, 0.07), Art.c("fold_wool") if i % 2 else Art.c("fold_wool_dark"))
	_shutter.add_child(s.node())
	for i: int in 3:
		var p: MeshKit = MeshKit.new(82)
		match i:
			Set.LONG: p.box(Vector3(0, 0.36, 0), Vector3(0.3, 0.72, 0.1), Art.c("fold_cream"))
			Set.SHORT: p.box(Vector3(0, 0.18, 0), Vector3(0.3, 0.36, 0.1), Art.c("fold_cream"))
			Set.SHUT: _frame(p)
		var n: MeshInstance3D = p.node()
		n.position = Vector3(0, 0.22, -0.2)
		add_child(n)
		_plates.append(n)
	_pose(1.0)


static func _frame(k: MeshKit) -> void:
	for x: float in [-0.13, 0.13]:
		k.box(Vector3(x, 0.18, 0), Vector3(0.05, 0.36, 0.1), Art.c("fold_cream"))
	for y: float in [0.02, 0.34]:
		k.box(Vector3(0, y, 0), Vector3(0.3, 0.05, 0.1), Art.c("fold_cream"))


func change(to: Set, loud: bool = true) -> void:
	setting = to
	if loud:
		sound()


func sound() -> void:
	## Plays this organ's part. A shutter answers with a breath and nothing else.
	_puff = 1.0
	Audio.play(["reed_1", "reed_2", "reed_closed"][2 if setting == Set.SHUT else index % 2], global_position, 0.5 if setting == Set.LONG else 1.0)


func _process(delta: float) -> void:
	_breath += delta
	_puff = move_toward(_puff, 0.0, delta * 1.8)
	_pose(1.0 - exp(-8.0 * delta))


func _pose(rate: float) -> void:
	var high: float = {Set.LONG: 1.0, Set.SHORT: 0.42, Set.SHUT: 0.18}[setting]
	_reed.scale = Vector3(1.0 + 0.25 * _puff, lerpf(_reed.scale.y, high, rate), 1.0 + 0.25 * _puff)
	_shutter.scale.y = lerpf(_shutter.scale.y, 1.0 if setting == Set.SHUT else 0.12, rate)
	for i: int in 3:
		_plates[i].visible = i == setting
		_plates[i].scale = Vector3.ONE * (1.0 + 0.3 * _puff)
