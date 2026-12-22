class_name BellramModel
extends Node3D
## A mountain goat built from old horn speakers. It faces -Z. Its chest is a round grille, its beard a bell clapper.

var body: Node3D
var chest: Node3D
var neck: Node3D
var head: Node3D
var clapper: Node3D
var tail: Node3D
var legs: Array[Node3D] = []
var shins: Array[Node3D] = []
var clasp: MeshInstance3D
var bell: MeshInstance3D
var wool: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _p: Dictionary = {"crouch": 0.0, "pitch": 0.0, "roll": 0.0, "neck": 0.0, "head": 0.0, "turn": 0.0, "chest": 0.0, "gait": 0.0, "tap": 0.0, "sit": 0.0, "lift": 0.0}
var _t: float = 0.0
var _stride: float = 0.0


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
	var skin: Color = Art.c("fold_horn")
	var dark: Color = Art.c("fold_horn_in")
	var cream: Color = Art.c("fold_cream")
	var brass: Color = Art.c("brass")
	body = _joint(self, Vector3(0, 1.62, 0))
	var k: MeshKit = MeshKit.new(3)
	# A barrel of bent staves, deep at the chest and narrow at the hips.
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	k.lathe([Vector2(0.18, -1.32), Vector2(0.5, -1.18), Vector2(0.6, -0.7), Vector2(0.56, -0.1), Vector2(0.7, 0.55), Vector2(0.74, 0.92), Vector2(0.6, 1.16)], 12, [skin.darkened(0.2), skin, skin, skin, cream, cream, cream], false, Vector2(0.94, 1.12))
	for y: float in [-0.9, -0.3, 0.4]:
		k.ring(Vector3(0, y, 0), Vector3.UP, 0.64 + 0.08 * y, 0.045, brass, 16, 5)
	k.pop()
	# Small horns stand along the spine like a rough coat.
	for i: int in 9:
		var z: float = -0.75 + i * 0.22
		var s: float = -1.0 if i % 2 else 1.0
		k.push(Transform3D(Basis.from_euler(Vector3(1.15 - i * 0.05, s * 0.5, 0)), Vector3(s * 0.2, 0.6 - i * 0.012, z)))
		FoldKit.horn(k, 0.55 - i * 0.02, 0.2 - i * 0.008, skin.lightened(0.08) if i % 3 else Art.c("fold_sky"), dark, 0.0, 8)
		k.pop()
	_part(k, body)
	_build_chest(cream, dark, brass)
	_build_head(skin, dark, cream, brass)
	tail = _joint(body, Vector3(0, 0.42, 1.24))
	var tk: MeshKit = MeshKit.new(6)
	tk.push(Transform3D(Basis(Vector3.RIGHT, 2.4), Vector3.ZERO))
	FoldKit.horn(tk, 0.42, 0.16, cream, dark, 0.2, 8)
	tk.pop()
	_part(tk, tail)
	for i: int in 4:
		var s: float = -1.0 if i % 2 == 0 else 1.0
		var front: bool = i < 2
		var hip: Node3D = _joint(body, Vector3(0.44 * s, -0.32, -0.72 if front else 0.78))
		legs.append(hip)
		var l: MeshKit = MeshKit.new(10 + i)
		l.ball(Vector3(0, 0.05, 0), Vector3(0.24, 0.32, 0.28), skin, 8, 5)
		l.cyl(Vector3(0, -0.05, 0), Vector3(0, -0.66, 0.05), 0.17, 0.09, skin, 8)
		_part(l, hip)
		var knee: Node3D = _joint(hip, Vector3(0, -0.66, 0.05))
		shins.append(knee)
		var c: MeshKit = MeshKit.new(14 + i)
		c.ball(Vector3.ZERO, Vector3.ONE * 0.12, brass, 7, 4)
		c.cyl(Vector3.ZERO, Vector3(0, -0.46, -0.05), 0.075, 0.07, cream, 7)
		# Square hooves, because they were music-stand feet.
		c.box(Vector3(0, -0.55, -0.08), Vector3(0.27, 0.2, 0.34), Art.c("fold_hoof"), null, 0.8)
		_part(c, knee)


func _build_chest(cream: Color, dark: Color, brass: Color) -> void:
	## The grille swells before the ram makes noise. The clasp sits in its middle.
	chest = _joint(body, Vector3(0, -0.06, -1.14))
	var k: MeshKit = MeshKit.new(4)
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	k.lathe([Vector2(0.0, 0.05), Vector2(0.4, 0.04), Vector2(0.56, -0.02), Vector2(0.62, -0.12)], 18, [dark, dark, cream, cream])
	k.pop()
	k.ring(Vector3(0, 0, -0.06), Vector3.FORWARD, 0.57, 0.065, brass, 20, 6)
	for i: int in 5:
		var x: float = (i - 2) * 0.19
		var h: float = sqrt(0.3 - x * x)
		k.box(Vector3(x, 0, -0.09), Vector3(0.055, h * 1.9, 0.05), brass)
	_part(k, chest)
	var c: MeshKit = MeshKit.new()
	c.ring(Vector3(0, 0, -0.16), Vector3.FORWARD, 0.24, 0.075, brass, 14, 6)
	c.box(Vector3(0, -0.2, -0.17), Vector3(0.2, 0.22, 0.12), Art.c("brass_dark"))
	clasp = _part(c, chest)


func _build_head(skin: Color, dark: Color, cream: Color, brass: Color) -> void:
	neck = _joint(body, Vector3(0, 0.42, -0.92))
	var n: MeshKit = MeshKit.new(5)
	n.cyl(Vector3(0, -0.1, 0.12), Vector3(0, 0.66, -0.34), 0.36, 0.2, skin, 10)
	for i: int in 3:
		n.ring(Vector3(0, 0.08 + i * 0.2, 0.02 - i * 0.12), Vector3(0, 0.75, -0.45), 0.33 - i * 0.05, 0.035, brass, 12, 4)
	_part(n, neck)
	head = _joint(neck, Vector3(0, 0.7, -0.38))
	var h: MeshKit = MeshKit.new(6)
	h.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 - 0.32), Vector3(0, 0.04, 0)))
	h.lathe([Vector2(0.06, -0.3), Vector2(0.26, -0.16), Vector2(0.27, 0.1), Vector2(0.18, 0.42), Vector2(0.15, 0.62), Vector2(0.0, 0.68)], 10, [skin, skin, skin, cream, cream, cream], true, Vector2(0.88, 1.0))
	h.pop()
	for s: float in [-1.0, 1.0]:
		h.ball(Vector3(0.21 * s, 0.09, -0.2), Vector3(0.045, 0.07, 0.07), Art.c("ink"), 7, 5)
		h.box(Vector3(0.235 * s, 0.17, -0.2), Vector3(0.05, 0.03, 0.2), skin.darkened(0.3))
		h.ball(Vector3(0.24 * s, 0.09, -0.21), Vector3(0.015, 0.022, 0.022), cream, 5, 3)
		h.sheet(Vector3(0.2 * s, 0.14, 0.02), Vector3(0.24 * s, 0.05, 0.08), Vector3(0.62 * s, 0.0, 0.16), Vector3(0.5 * s, 0.14, 0.1), skin)
		# The great horns curl back, down and forward again, and open into speaker mouths.
		var pts: PackedVector3Array = []
		var radii: Array = []
		for i: int in 13:
			var t: float = i / 12.0
			var a: float = 0.5 + t * 4.6
			var r: float = 0.4 + 0.12 * t
			pts.append(Vector3(s * (0.14 + 0.62 * t * t + 0.1 * t), 0.28 + sin(a) * r - 0.1, 0.42 - cos(a) * r - 0.12))
			radii.append(0.1 + 0.05 * t + 0.27 * pow(t, 6.0))
		h.tube(pts, radii, 12, [skin.lightened(0.06), Art.c("fold_plum"), skin.lightened(0.06), Art.c("fold_plum"), skin.lightened(0.06), Art.c("fold_plum"), skin.lightened(0.06), Art.c("fold_plum"), skin.lightened(0.06), skin.lightened(0.06), cream, cream, cream], true, false)
		var tip: Vector3 = (pts[12] - pts[11]).normalized()
		h.ring(pts[12], tip, 0.42, 0.035, brass, 18, 5)
		h.push(Transform3D(Basis.looking_at(tip), pts[12]))
		h.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
		h.lathe([Vector2(0.09, -0.34), Vector2(0.2, -0.12), Vector2(0.41, 0.01)], 14, [dark, dark, dark.lightened(0.12)])
		h.pop()
		h.pop()
		# Tufts of wool that stick to the horns after a good stop.
		var w: MeshKit = MeshKit.new(20)
		for i: int in 9:
			w.ball(pts[12] + Vector3(sin(i * 2.4) * 0.26, cos(i * 2.4) * 0.26, -0.03 + 0.05 * (i % 3)), Vector3.ONE * (0.15 + 0.04 * (i % 3)), Art.c("fold_wool") if i % 2 else cream, 7, 4)
		wool.append(_part(w, head))
	_part(h, head)
	clapper = _joint(head, Vector3(0, -0.22, -0.3))
	var b: MeshKit = MeshKit.new(7)
	b.cyl(Vector3.ZERO, Vector3(0, -0.24, 0), 0.025, 0.025, Art.c("wood_dark"), 5)
	b.lathe([Vector2(0.2, -0.56), Vector2(0.17, -0.5), Vector2(0.11, -0.32), Vector2(0.05, -0.22), Vector2(0.0, -0.2)], 12, [Art.c("brass_dark"), brass, brass, brass, brass])
	b.ball(Vector3(0, -0.6, 0), Vector3.ONE * 0.07, Art.c("fold_hoof"), 7, 4)
	bell = _part(b, clapper)
	show_wool(false)


func show_wool(on: bool) -> void:
	for w: MeshInstance3D in wool:
		w.visible = on


func flash(v: float) -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("flash", v)


func show_clasp(open: bool, pulse: float) -> void:
	(clasp.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("flash", (0.45 + 0.35 * sin(pulse * 9.0)) if open else 0.0)
	clasp.scale = Vector3.ONE * (1.5 if open else 1.0)


func drive(want: Dictionary, speed: float, delta: float, rate: float = 9.0) -> void:
	## Eases every joint towards a pose. `speed` is the ground speed in m/s and swings the legs.
	for key: String in _p:
		_p[key] = lerpf(_p[key], want.get(key, 0.0), 1.0 - exp(-rate * delta))
	_t += delta
	_stride += speed * delta * 1.5
	var go: float = clampf(speed / 9.0, 0.0, 1.0)
	var bound: float = absf(sin(_stride)) * 0.26 * go
	body.position.y = 1.62 - float(_p["crouch"]) * 0.5 + float(_p["lift"]) + bound + sin(_t * 2.1) * 0.015
	body.rotation = Vector3(-float(_p["pitch"]) + float(_p["sit"]) * 0.62 + sin(_stride * 2.0) * 0.07 * go, 0, float(_p["roll"]))
	body.position.z = float(_p["sit"]) * 0.3
	neck.rotation = Vector3(-float(_p["neck"]) - float(_p["sit"]) * 0.35, float(_p["turn"]) * 0.5, 0)
	head.rotation = Vector3(-float(_p["head"]), float(_p["turn"]) * 0.6, float(_p["turn"]) * -0.35)
	clapper.rotation = Vector3(float(_p["neck"]) + float(_p["head"]) + float(_p["pitch"]) + sin(_t * 3.1) * 0.1 + sin(_stride * 2.0) * 0.5 * go, 0, sin(_t * 2.3) * 0.12 + float(_p["turn"]) * 0.9)
	chest.scale = Vector3.ONE * (1.0 + float(_p["chest"]) * 0.42) + Vector3(0, 0, float(_p["chest"]) * 0.8)
	tail.rotation.x = -0.3 + sin(_t * 5.0) * 0.12
	var bend: float = float(_p["crouch"]) * 0.75
	for i: int in 4:
		var front: bool = i < 2
		var phase: float = _stride + (0.0 if front else 1.9) + (0.35 if i % 2 else 0.0)
		var swing: float = sin(phase) * 0.85 * go
		var tap: float = float(_p["tap"]) if i == 1 else 0.0
		var sit: float = 0.0 if front else float(_p["sit"])
		legs[i].rotation.x = swing + (bend if front else -bend) + tap * 1.25 + (float(_p["pitch"]) - float(_p["sit"]) * 0.62) + sit * 1.45
		shins[i].rotation.x = -(maxf(0.0, cos(phase)) * 1.1 * go) + (-bend if front else bend) * 1.9 - tap * 1.5 - sit * 1.3
