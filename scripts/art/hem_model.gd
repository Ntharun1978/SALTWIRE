class_name HemModel
extends Node3D
## The sailcloth heron: pearl canvas over wooden ribs, brass joints, a sailmaker's needle for a beak.

var neck: Array[Node3D] = []
var head: Node3D
var wings: Array[Node3D] = []
var tips: Array[Node3D] = []
var legs: Array[Node3D] = []
var shins: Array[Node3D] = []
var torso: Node3D
var clasp: MeshInstance3D
var needle_tip: Node3D
var stitches: MeshInstance3D
var _mats: Array[ShaderMaterial] = []
var _p: Dictionary = {"crouch": 0.0, "lean": 0.0, "neck": 0.35, "head": 0.0, "spread": 0.12, "sweep": 0.0, "lift": 0.0, "flap": 0.0}
var _walk: float = 0.0


func _part(k: MeshKit, parent: Node3D) -> MeshInstance3D:
	var m: ShaderMaterial = Art.own("solid")
	var n: MeshInstance3D = k.node(m)
	_mats.append(m)
	parent.add_child(n)
	return n


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n: Node3D = Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


func _ready() -> void:
	var cloth: Color = Art.c("pearl")
	var rib: Color = Art.c("wood_light")
	var brass: Color = Art.c("brass")
	torso = _joint(self, Vector3(0, 2.55, 0))
	var k: MeshKit = MeshKit.new(3)
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.18), Vector3.ZERO))
	k.lathe([Vector2(0.02, -1.5), Vector2(0.24, -1.25), Vector2(0.52, -0.7), Vector2(0.66, -0.05), Vector2(0.58, 0.55), Vector2(0.34, 1.0), Vector2(0.2, 1.25)], 12, [cloth.darkened(0.12), cloth, cloth, cloth, cloth, cloth, cloth], true, Vector2(1.0, 1.12))
	for y: float in [-0.95, -0.45, 0.05, 0.5, 0.88]:
		var r: float = 0.68 - absf(y + 0.05) * absf(y + 0.05) * 0.33
		k.ring(Vector3(0, y, 0), Vector3.UP, r, 0.028, rib, 14, 4)
	k.pop()
	k.ring(Vector3(0.0, -0.1, -0.05), Vector3.RIGHT, 0.30, 0.05, brass, 14, 5)
	# Tail: folded canvas pleats.
	for i: int in 5:
		var a: float = (i - 2) * 0.16
		k.sheet(Vector3(sin(a) * 0.2, 0.0, 1.1), Vector3(sin(a) * 0.2 + 0.14, 0.02, 1.15), Vector3(sin(a) * 1.5 + 0.2, -0.35, 2.7 - absf(a)), Vector3(sin(a) * 1.5 - 0.14, -0.32, 2.75 - absf(a)), cloth.darkened(0.05 * (i % 2)))
	_part(k, torso)
	var from: Node3D = _joint(torso, Vector3(0, 0.22, -1.1))
	for i: int in 4:
		var n: Node3D = from if i == 0 else _joint(neck[i - 1], Vector3(0, 0.62, 0))
		neck.append(n)
		var m: MeshKit = MeshKit.new(i)
		m.cyl(Vector3.ZERO, Vector3(0, 0.62, 0), 0.24 - i * 0.03, 0.21 - i * 0.03, cloth, 9)
		m.ring(Vector3(0, 0.0, 0), Vector3.UP, 0.245 - i * 0.03, 0.03, brass if i % 2 == 0 else rib, 10, 4)
		_part(m, n)
	head = _joint(neck[3], Vector3(0, 0.66, 0))
	var h: MeshKit = MeshKit.new(9)
	h.ball(Vector3(0, 0.02, -0.08), Vector3(0.21, 0.22, 0.36), cloth, 10, 6)
	h.sheet(Vector3(-0.02, 0.2, 0.1), Vector3(0.02, 0.2, 0.1), Vector3(0.05, 0.42, 0.85), Vector3(-0.05, 0.42, 0.85), cloth.darkened(0.1))
	for s: float in [-1.0, 1.0]:
		h.ring(Vector3(0.19 * s, 0.06, -0.16), Vector3(s, 0, 0), 0.085, 0.024, brass, 10, 4)
		h.ball(Vector3(0.185 * s, 0.06, -0.16), Vector3(0.04, 0.055, 0.055), Art.c("ink"), 6, 4)
	h.cyl(Vector3(0, -0.02, -0.38), Vector3(0, -0.05, -2.1), 0.095, 0.012, Art.c("steel"), 7)
	h.ring(Vector3(0, -0.02, -0.6), Vector3.RIGHT, 0.1, 0.022, Art.c("steel"), 10, 4)
	_part(h, head)
	needle_tip = _joint(head, Vector3(0, -0.05, -2.1))
	for s: float in [-1.0, 1.0]:
		var shoulder: Node3D = _joint(torso, Vector3(0.45 * s, 0.32, -0.35))
		wings.append(shoulder)
		_part(_wing_panel(s, 2.6, 1.9, 2.1, cloth, rib), shoulder)
		var tip: Node3D = _joint(shoulder, Vector3(2.6 * s, 0, 0))
		tips.append(tip)
		_part(_wing_panel(s, 2.7, 2.1, 0.5, cloth, rib), tip)
		var hip: Node3D = _joint(torso, Vector3(0.3 * s, -0.5, 0.15))
		legs.append(hip)
		var l: MeshKit = MeshKit.new(5)
		l.ball(Vector3.ZERO, Vector3(0.17, 0.2, 0.17), brass, 8, 5)
		l.cyl(Vector3.ZERO, Vector3(0, -1.05, 0.12), 0.09, 0.055, rib, 7)
		_part(l, hip)
		var knee: Node3D = _joint(hip, Vector3(0, -1.05, 0.12))
		shins.append(knee)
		var c: MeshKit = MeshKit.new(6)
		c.ball(Vector3.ZERO, Vector3.ONE * 0.09, brass, 7, 4)
		c.cyl(Vector3.ZERO, Vector3(0, -0.98, -0.12), 0.05, 0.045, brass, 6)
		for t: float in [-0.55, 0.0, 0.55]:
			c.cyl(Vector3(0, -0.96, -0.12), Vector3(sin(t) * 0.55, -1.02, -0.12 - cos(t) * 0.55), 0.04, 0.012, brass, 5)
		c.cyl(Vector3(0, -0.96, -0.12), Vector3(0, -1.02, 0.25), 0.04, 0.012, brass, 5)
		_part(c, knee)
	var b: MeshKit = MeshKit.new()
	b.ring(Vector3(0, -0.72, -0.1), Vector3.UP, 0.2, 0.075, brass, 12, 6)
	b.box(Vector3(0, -0.72, -0.34), Vector3(0.2, 0.26, 0.14), Art.c("brass_dark"))
	clasp = _part(b, shins[0])
	var st: MeshKit = MeshKit.new()
	for i: int in 9:
		st.box(Vector3(-0.5 - i * 0.5, 0.04, 0.35 + sin(i * 1.3) * 0.12), Vector3(0.05, 0.05, 0.3), Art.c("ink"))
	stitches = _part(st, wings[0])


func _wing_panel(s: float, span: float, root: float, tip: float, cloth: Color, rib: Color) -> MeshKit:
	## Canvas stretched between five ribs, sagging between them, scalloped at the trailing edge.
	var k: MeshKit = MeshKit.new(4)
	var rows: Array[PackedVector3Array] = []
	var back: Array[PackedVector3Array] = []
	var n: int = 12
	for i: int in n + 1:
		var t: float = float(i) / n
		var chord: float = lerpf(root, tip, t) * (1.0 - 0.16 * absf(sin(t * PI * 4.0)))
		var row: PackedVector3Array = []
		for j: int in 5:
			var u: float = j / 4.0
			row.append(Vector3(s * span * t, -0.16 * absf(sin(t * PI * 4.0)) * sin(u * PI) + 0.05, -0.1 + chord * u + t * 0.25))
		rows.append(row)
		var rev: PackedVector3Array = row.duplicate()
		rev.reverse()
		for j: int in 5:
			rev[j] = rev[j] - Vector3(0, 0.012, 0)
		back.append(rev)
	k.grid(rows if s < 0.0 else back, [cloth], false, true)
	k.grid(back if s < 0.0 else rows, [cloth.darkened(0.1)], false, true)
	for i: int in 5:
		var t: float = i / 4.0
		var chord: float = lerpf(root, tip, t)
		k.cyl(Vector3(s * span * t, 0.05, -0.12 + t * 0.25), Vector3(s * span * t, 0.02, -0.1 + chord + t * 0.25), 0.045, 0.02, rib, 5)
	k.cyl(Vector3(0, 0.05, -0.12), Vector3(s * span, 0.05, 0.13), 0.075, 0.05, rib, 6)
	k.ball(Vector3(0, 0.05, -0.12), Vector3.ONE * 0.13, Art.c("brass"), 8, 5)
	return k


func flash(v: float) -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("flash", v)


func show_clasp(open: bool, pulse: float) -> void:
	var m: ShaderMaterial = clasp.mesh.surface_get_material(0)
	m.set_shader_parameter("flash", (0.45 + 0.35 * sin(pulse * 9.0)) if open else 0.0)
	clasp.scale = Vector3.ONE * (1.35 if open else 1.0)


func drive(want: Dictionary, delta: float, rate: float = 9.0) -> void:
	## Eases every joint towards a pose.
	for key: String in want:
		_p[key] = lerpf(_p[key], want[key], 1.0 - exp(-rate * delta))
	_walk += delta
	var breath: float = sin(_walk * 1.7) * 0.03
	torso.position.y = 2.55 - float(_p["crouch"]) + breath + float(_p["lift"])
	torso.rotation.x = -float(_p["lean"])
	for i: int in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var spread: float = _p["spread"]
		var beat: float = sin(_walk * 9.0) * float(_p["flap"])
		wings[i].rotation = Vector3(0, -s * (1.0 - spread) * 1.25 + float(_p["sweep"]), s * (-(1.0 - spread) * 0.55 + 0.12 + beat * 0.55))
		tips[i].rotation = Vector3(0, -s * (1.0 - spread) * 1.7, s * (0.12 + beat * 0.4))
		var bend: float = clampf(float(_p["crouch"]) * 0.75, 0.0, 1.35)
		legs[i].rotation.x = -bend + float(_p["lean"]) + float(_p["lift"]) * 0.35
		shins[i].rotation.x = bend * 2.0 + float(_p["lift"]) * 0.25
	for i: int in 4:
		neck[i].rotation.x = float(_p["neck"]) * [-1.1, 0.9, 1.0, 0.7][i] + float(_p["head"]) * 0.33
	head.rotation.x = -float(_p["neck"]) * 1.4 + float(_p["lean"]) * 0.3 + float(_p["head"]) * 0.2
