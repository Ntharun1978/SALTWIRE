class_name RegistrarFace
extends Node3D
## The porcelain mask, its smile, its cracks and the scanning eye that waits behind it.

const W: float = 1.75
const H: float = 2.15

var mask: Node3D
var eye: Node3D
var _mouth: Node3D
var _lids: Node3D
var _open: MeshInstance3D
var _cracks: Node3D
var _halo: MeshInstance3D
var _iris: MeshInstance3D
var _time: float = 0.0
var _blink: float = 2.0
var _open_now: float = 0.0
var _smile_now: float = 1.0


func _ready() -> void:
	# The gimbal it rides on.
	var yoke: MeshKit = MeshKit.new(2)
	yoke.ring(Vector3(0, 0, -0.55), Vector3.BACK, 2.3, 0.13, Art.mat("brass", Art.BRASS), 30, 6)
	yoke.beam(Vector3(0, 0, -0.6), Vector3(0, 0, -2.2), 0.5, 0.5, Art.mat("brass_dark", Art.BRASS))
	for x: float in [-1.0, 1.0]:
		yoke.ball(Vector3(x * 2.3, 0, -0.5), Vector3.ONE * 0.24, Art.mat("brass_dark", Art.BRASS), 8, 5)
		yoke.cyl(Vector3(x * 2.3, 0, -0.5), Vector3(x * 1.6, 0, -0.3), 0.09, 0.09, Art.mat("brass", Art.BRASS), 6)
	for i: int in 26:
		var a: float = TAU * i / 26.0
		yoke.box(Vector3(cos(a) * 2.3, sin(a) * 2.3, -0.42), Vector3(0.16, 0.16, 0.08), Art.c("cream"))
	add_child(yoke.node())
	mask = Node3D.new()
	add_child(mask)
	mask.add_child(_shell().node())
	_mouth = Node3D.new()
	_mouth.position = Vector3(0, -0.72, _depth(0.0, -0.72) + 0.03)
	mask.add_child(_mouth)
	_mouth.add_child(_mouth_mesh().node(null, false))
	var o: MeshKit = MeshKit.new(1)
	o.ball(Vector3.ZERO, Vector3(0.42, 0.34, 0.05), Art.c("ink"), 14, 6)
	_open = o.node(null, false)
	_open.position = Vector3(0, -0.92, _depth(0.0, -0.92) + 0.0)
	mask.add_child(_open)
	_lids = Node3D.new()
	mask.add_child(_lids)
	_lids.add_child(_eyes().node(null, false))
	_cracks = Node3D.new()
	mask.add_child(_cracks)
	_cracks.add_child(_crack_mesh().node(null, false))
	_cracks.visible = false
	_make_eye()


static func _depth(x: float, y: float) -> float:
	## Height of the porcelain above its rim.
	var q: float = clampf(1.0 - pow(x / W, 2.0) - pow(y / H, 2.0), 0.0, 1.0)
	return 0.95 * pow(q, 0.45)


func _shell() -> MeshKit:
	var k: MeshKit = MeshKit.new(8)
	var rows: Array[PackedVector3Array] = []
	for i: int in 9:
		var r: float = sin(PI / 2.0 * (8 - i) / 8.0)
		var row: PackedVector3Array = []
		for j: int in 26:
			var a: float = TAU * j / 26.0
			var x: float = cos(a) * r * W
			var y: float = sin(a) * r * H
			# A narrow chin and a broad forehead.
			var px: float = x * (1.0 + 0.10 * y / H)
			row.append(Vector3(px, y, _depth(x, y) - (0.0 if r < 0.99 else 0.1)))
		rows.append(row)
	k.grid(rows, [Art.c("pearl")], true, true)
	k.ring(Vector3(0, 0, -0.02), Vector3.BACK, 1.0, 0.0, Art.mat("brass", Art.BRASS), 4, 3)
	var rim: PackedVector3Array = []
	for j: int in 31:
		var a: float = TAU * j / 30.0
		rim.append(Vector3(cos(a) * W * (1.0 + 0.10 * sin(a)), sin(a) * H, -0.08))
	k.tube(rim, [0.1], 6, [Art.mat("brass", Art.BRASS)], true, false)
	# Nose, brows and two painted cheeks.
	k.tube(PackedVector3Array([_on(0.0, 0.5), _on(0.02, 0.1) + Vector3(0, 0, 0.12), _on(0.0, -0.2) + Vector3(0, 0, 0.2), _on(0.0, -0.32)]), [0.06, 0.12, 0.17, 0.05], 8, [Art.c("pearl")])
	for s: float in [-1.0, 1.0]:
		var brow: PackedVector3Array = []
		for i: int in 7:
			var t: float = i / 6.0
			brow.append(_on(s * lerpf(0.32, 1.08, t), 0.98 + 0.2 * sin(t * PI) - 0.06 * t) + Vector3(0, 0, 0.02))
		k.tube(brow, [0.02, 0.05, 0.055, 0.05, 0.02], 5, [Art.c("ink")])
		_disc(k, Vector2(s * 0.98, -0.3), 0.32, Art.c("blush"))
		_disc(k, Vector2(s * 0.98, -0.3), 0.18, Art.c("blush_deep"), 0.02)
	_disc(k, Vector2(0, 1.5), 0.2, Art.c("plum"), 0.01)
	return k


func _on(x: float, y: float) -> Vector3:
	return Vector3(x, y, _depth(x, y))


func _disc(k: MeshKit, at: Vector2, r: float, col: Color, up: float = 0.0) -> void:
	for i: int in 14:
		var a: float = TAU * i / 14.0
		var b: float = TAU * (i + 1) / 14.0
		var lift: Vector3 = Vector3(0, 0, 0.03 + up)
		k.tri(_on(at.x, at.y) + lift, _on(at.x + cos(a) * r, at.y + sin(a) * r) + lift, _on(at.x + cos(b) * r, at.y + sin(b) * r) + lift, col, false)


func _eyes() -> MeshKit:
	## Two closed crescents with lashes. They never open. That is the unsettling part.
	var k: MeshKit = MeshKit.new(9)
	for s: float in [-1.0, 1.0]:
		var pts: PackedVector3Array = []
		for i: int in 9:
			var t: float = i / 8.0
			pts.append(_on(s * lerpf(0.36, 1.12, t), 0.42 + 0.26 * sin(t * PI)) + Vector3(0, 0, 0.03))
		k.tube(pts, [0.03, 0.06, 0.085, 0.095, 0.1, 0.095, 0.085, 0.06, 0.03], 6, [Art.c("ink")])
		for i: int in 3:
			var t: float = 0.62 + i * 0.19
			var p: Vector3 = _on(s * lerpf(0.36, 1.12, t), 0.42 + 0.26 * sin(t * PI)) + Vector3(0, 0, 0.03)
			k.cyl(p, p + Vector3(s * 0.13, 0.15 - i * 0.05, -0.02), 0.035, 0.01, Art.c("ink"), 4)
	return k


func _mouth_mesh() -> MeshKit:
	var k: MeshKit = MeshKit.new(10)
	var pts: PackedVector3Array = []
	for i: int in 13:
		var t: float = i / 12.0
		var x: float = lerpf(-0.86, 0.86, t)
		var y: float = -0.42 * sin(t * PI) + 0.16
		pts.append(Vector3(x, y, _depth(x, -0.72 + y) - _depth(0.0, -0.72) + 0.02))
	k.tube(pts, [0.02, 0.05, 0.07, 0.08, 0.085, 0.09, 0.09, 0.09, 0.085, 0.08, 0.07, 0.05, 0.02], 6, [Art.c("ink")])
	for s: float in [-1.0, 1.0]:
		var e: Vector3 = pts[0] if s < 0.0 else pts[12]
		k.cyl(e + Vector3(-0.1 * s, 0.1, 0.0), e + Vector3(0.08 * s, -0.06, 0.0), 0.02, 0.05, Art.c("ink"), 5)
	return k


func _crack_mesh() -> MeshKit:
	var k: MeshKit = MeshKit.new(11)
	for line: Array in [[Vector2(0.2, 2.0), Vector2(-0.1, 1.4), Vector2(0.25, 0.9), Vector2(0.02, 0.3), Vector2(0.4, -0.3), Vector2(0.1, -1.0), Vector2(0.35, -1.9)],
			[Vector2(0.25, 0.9), Vector2(0.8, 0.75), Vector2(1.6, 1.0)], [Vector2(0.4, -0.3), Vector2(1.0, -0.55), Vector2(1.55, -0.4)], [Vector2(0.02, 0.3), Vector2(-0.7, 0.05), Vector2(-1.6, 0.2)]]:
		var pts: PackedVector3Array = []
		for p: Vector2 in line:
			pts.append(_on(p.x, p.y) + Vector3(0, 0, 0.025))
		k.tube(pts, [0.02, 0.045, 0.05, 0.045, 0.05, 0.03, 0.015], 4, [Art.c("indigo")])
	return k


func _make_eye() -> void:
	## A lighthouse lens in a shuttered housing, for the last phase.
	eye = Node3D.new()
	add_child(eye)
	var k: MeshKit = MeshKit.new(13)
	k.push(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	k.lathe([Vector2(0.6, -0.7), Vector2(1.45, -0.3), Vector2(1.6, 0.25), Vector2(1.38, 0.34), Vector2(1.3, 0.1), Vector2(0.0, 0.05)], 24, [Art.mat("brass_dark", Art.BRASS), Art.c("plum"), Art.mat("brass", Art.BRASS), Art.mat("brass_dark", Art.BRASS), Art.c("ink")])
	k.pop()
	for i: int in 8:
		var a: float = TAU * i / 8.0
		k.push(Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO))
		k.box(Vector3(0, 1.62, 0.1), Vector3(0.5, 0.34, 0.12), Art.c("pearl"))
		k.pop()
	eye.add_child(k.node())
	var g: MeshKit = MeshKit.new(14)
	g.jitter = 0.0
	for r: Array in [[1.22, "lens_dim", 0.12], [0.92, "lens", 0.17], [0.55, "hall_warm", 0.22]]:
		g.cyl(Vector3(0, 0, r[2] - 0.05), Vector3(0, 0, r[2]), r[0], r[0], Art.c(r[1]), 22)
	_iris = g.node(HallArt.glow(), false)
	eye.add_child(_iris)
	_halo = HallArt.halo(Color(0.72, 0.78, 1.0, 0.55), 6.5)
	_halo.position.z = 0.5
	eye.add_child(_halo)
	eye.visible = false


func show_mask(on: bool, cracked: bool = false) -> void:
	mask.visible = on
	_cracks.visible = cracked


func show_eye(on: bool) -> void:
	eye.visible = on


func pose(smile: float, speak: float, delta: float) -> void:
	_time += delta
	_smile_now = lerpf(_smile_now, smile, 1.0 - exp(-6.0 * delta))
	_open_now = lerpf(_open_now, speak * (0.55 + 0.45 * absf(sin(_time * 11.0))), 1.0 - exp(-18.0 * delta))
	_mouth.scale = Vector3(lerpf(0.55, 1.0, clampf(absf(_smile_now), 0.0, 1.0)), _smile_now if absf(_smile_now) > 0.08 else 0.08, 1.0)
	_mouth.visible = _open_now < 0.35
	_open.visible = _open_now >= 0.12
	_open.scale = Vector3(0.7 + _open_now * 0.6, maxf(_open_now * 1.3, 0.05), 1.0)
	_blink -= delta
	_lids.scale.y = 1.0 + 0.05 * sin(_time * 2.0)
	_iris.rotation.z = _time * 0.4
