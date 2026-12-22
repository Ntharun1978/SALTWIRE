class_name HouseArt
extends Node3D
## One neighbourhood's window in the last phase. It asks with a knock, then shows an open palm or drops its bar.

var wake: float = 0.0
## 0 closed, 1 the palm is out.
var palm: float = 0.0
## 1 when the bar lies across.
var bar: float = 0.0
var knock: float = 0.0
## True once it has had its answer. The house then goes back under the floor, out of the picture.
var gone: bool = false
var _palm: Node3D
var _bar: Node3D
var _doors: Array[Node3D] = []
var _lamp: MeshInstance3D
var _halo: MeshInstance3D
var _lever: Node3D
var _time: float = 0.0
var _now: Vector3 = Vector3.ZERO


func setup(style: int) -> void:
	## Three households, three roofs: a gable, a round shell and a flat awning. The front faces +Z.
	var k: MeshKit = MeshKit.new(100 + style)
	var wall: Color = [Art.c("plaster"), Art.c("plaster_b"), Art.c("stone_warm")][style]
	var trim: Color = [Art.c("teal"), Art.c("plum"), Art.c("slate")][style]
	k.box(Vector3(0, 0.12, 0.1), Vector3(4.6, 0.24, 2.0), Art.c("stone_dark"), Art.c("stone"))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.65, 1.75, -0.3), Vector3(0.9, 3.1, 0.7), wall, null, 0.94)
		k.box(Vector3(s * 1.2, 1.9, 0.08), Vector3(0.16, 2.5, 0.16), trim)
	k.box(Vector3(0, 0.75, -0.3), Vector3(2.5, 1.1, 0.6), wall)
	k.box(Vector3(0, 1.34, 0.12), Vector3(2.7, 0.12, 0.6), Art.c("wood_light"))
	k.box(Vector3(0, 3.35, -0.3), Vector3(4.1, 0.5, 0.75), trim)
	k.box(Vector3(0, 2.2, -0.62), Vector3(2.4, 1.9, 0.08), Art.c("ink"))
	match style:
		0:
			k.cone_roof(Vector3(0, 3.6, -0.1), Vector3(3.8, 1.5, 1.5), Art.c("roof_b"), 0.5)
			k.box(Vector3(1.2, 4.6, -0.3), Vector3(0.4, 1.0, 0.4), Art.c("stone_dark"))
		1:
			for i: int in 7:
				var a: float = PI * i / 6.0
				k.beam(Vector3(cos(a) * 0.5, 3.6 + sin(a) * 0.4, -0.2), Vector3(cos(a) * 2.2, 3.6 + sin(a) * 1.9, 0.1), 0.62, 0.16, Art.c("lilac") if i % 2 == 0 else Art.c("cream"))
			k.ball(Vector3(0, 3.7, 0.0), Vector3(0.55, 0.45, 0.4), Art.mat("brass", Art.BRASS), 10, 6)
		_:
			for i: int in 6:
				var x: float = -2.1 + i * 0.84
				k.sheet(Vector3(x, 3.75, -0.5), Vector3(x, 3.2, 1.7), Vector3(x + 0.84, 3.2, 1.7), Vector3(x + 0.84, 3.75, -0.5), Art.c("cream") if i % 2 == 0 else Art.c("teal"))
			for s: float in [-1.0, 1.0]:
				k.cyl(Vector3(s * 2.0, 0.2, 1.6), Vector3(s * 2.0, 3.2, 1.6), 0.06, 0.06, Art.c("wood"), 6)
	add_child(k.node())
	for s: float in [-1.0, 1.0]:
		var d: MeshKit = MeshKit.new(110)
		d.box(Vector3(-s * 0.56, 0, 0), Vector3(1.1, 1.75, 0.08), trim.lightened(0.12))
		for i: int in 5:
			d.box(Vector3(-s * 0.56, -0.68 + i * 0.34, 0.05), Vector3(0.94, 0.1, 0.05), trim.darkened(0.2))
		var n: MeshInstance3D = d.node(null, false)
		n.position = Vector3(s * 1.14, 2.28, 0.02)
		add_child(n)
		_doors.append(n)
	_palm = Node3D.new()
	add_child(_palm)
	_palm.add_child(_hand().node(null, false))
	var b: MeshKit = MeshKit.new(112)
	b.box(Vector3.ZERO, Vector3(3.3, 0.34, 0.2), Art.c("wood_dark"))
	for x: float in [-1.2, 1.2]:
		b.box(Vector3(x, 0, 0.0), Vector3(0.2, 0.5, 0.3), Art.mat("brass", Art.BRASS))
	b.box(Vector3(0, 0, 0.14), Vector3(0.62, 0.62, 0.08), Art.c("steel"))
	b.beam(Vector3(-0.2, -0.2, 0.2), Vector3(0.2, 0.2, 0.2), 0.1, 0.06, Art.c("ink"))
	b.beam(Vector3(-0.2, 0.2, 0.2), Vector3(0.2, -0.2, 0.2), 0.1, 0.06, Art.c("ink"))
	_bar = b.node(null, false)
	add_child(_bar)
	var l: MeshKit = MeshKit.new(114)
	l.ball(Vector3(0, 2.4, -0.5), Vector3(1.0, 0.75, 0.05), Art.c("hall_warm"), 12, 6)
	l.ball(Vector3(-1.9, 2.9, 0.35), Vector3(0.17, 0.22, 0.17), Art.c("hall_warm"), 8, 6)
	l.ball(Vector3(1.9, 2.9, 0.35), Vector3(0.17, 0.22, 0.17), Art.c("hall_warm"), 8, 6)
	_lamp = l.node(Art.own("hall_glow"), false)
	add_child(_lamp)
	_halo = HallArt.halo(Color(1.0, 0.8, 0.55, 0.5), 5.5)
	_halo.position = Vector3(0, 2.5, 0.3)
	add_child(_halo)
	_lever = Node3D.new()
	_lever.position = Vector3(2.0, 0.24, 1.0)
	add_child(_lever)
	var v: MeshKit = MeshKit.new(115)
	v.cyl(Vector3.ZERO, Vector3(0, 1.05, 0), 0.06, 0.05, Art.mat("brass", Art.BRASS), 7)
	v.ball(Vector3(0, 1.12, 0), Vector3.ONE * 0.14, Art.c("cream"), 9, 6)
	_lever.add_child(v.node(null, false))
	pose(0.0)


func _hand() -> MeshKit:
	## A flat painted hand on a stick, palm out, as tall as the window.
	var k: MeshKit = MeshKit.new(111)
	var c: Color = Art.c("cream")
	k.box(Vector3(0, 0, 0), Vector3(0.7, 0.72, 0.14), c, null, 1.12)
	for i: int in 4:
		var x: float = -0.29 + i * 0.195
		var h: float = [0.52, 0.68, 0.62, 0.46][i]
		k.box(Vector3(x, 0.36 + h / 2.0, 0), Vector3(0.16, h, 0.12), c, null, 0.85)
	k.push(Transform3D(Basis(Vector3.BACK, -0.85), Vector3(0.36, -0.08, 0)))
	k.box(Vector3(0, 0.26, 0), Vector3(0.18, 0.56, 0.12), c, null, 0.8)
	k.pop()
	k.cyl(Vector3(0, -0.3, -0.05), Vector3(0, -1.0, -0.05), 0.07, 0.07, Art.c("wood"), 6)
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.08)))
	k.ring(Vector3.ZERO, Vector3.BACK, 0.2, 0.03, Art.c("teal"), 14, 4)
	k.pop()
	return k


func pose(delta: float) -> void:
	_time += delta
	position.y = move_toward(position.y, -6.0 if gone else 0.0, delta * (7.0 if gone else 5.0))
	visible = position.y > -5.9
	knock = move_toward(knock, 0.0, delta * 1.4)
	var ease: float = 1.0 - exp(-7.0 * delta)
	_now = _now.lerp(Vector3(wake, palm, bar), ease)
	var rattle: float = sin(_time * 34.0) * knock * 0.09
	for i: int in 2:
		var s: float = -1.0 if i == 0 else 1.0
		_doors[i].rotation.y = s * (1.9 * _now.y + 0.12 * _now.x * (1.0 - _now.z) + absf(rattle))
	_palm.visible = _now.y > 0.04
	_palm.position = Vector3(0, lerpf(0.9, 2.15, _now.y), 0.34)
	_palm.rotation.z = sin(_time * 2.2) * 0.09
	_palm.scale = Vector3.ONE * lerpf(0.6, 1.15, _now.y)
	_bar.visible = _now.z > 0.02
	_bar.position = Vector3(0, lerpf(4.4, 2.3, _now.z), 0.3)
	_bar.rotation.z = (1.0 - _now.z) * 0.5
	_lever.rotation.x = lerpf(-0.6, 0.6, float(get_meta("held", 0.0)))
	_lamp.mesh.surface_get_material(0).set_shader_parameter("power", 0.16 + 0.9 * _now.x)
	_halo.visible = _now.x > 0.05
