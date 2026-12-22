class_name MisprintModel
extends Node3D
## A sheet of wet newsprint folded into a dog. Set free, it unfolds and lies flat like any other page.

var _trunk: Node3D = Node3D.new()
var _head: Node3D = Node3D.new()
var _jaw: Node3D = Node3D.new()
var _tail: Node3D = Node3D.new()
var _ears: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _page: Node3D = Node3D.new()
var _walk: float = 0.0


func _ready() -> void:
	add_child(_trunk)
	_trunk.position.y = 0.62
	var paper: Color = Art.c("news")
	var ink: Color = Art.c("news_ink")
	var k: MeshKit = MeshKit.new(5)
	# A long tent of paper: two sloping flanks, a sharp spine, a folded chest and an open hem.
	var spine: Array[Vector3] = [Vector3(0, 0.34, -0.52), Vector3(0, 0.26, 0.0), Vector3(0, 0.36, 0.55)]
	for s: float in [-1.0, 1.0]:
		for i: int in 2:
			var low_a: Vector3 = Vector3(s * (0.30 - i * 0.05), -0.16 + i * 0.05, -0.55 + i * 0.55)
			var low_b: Vector3 = Vector3(s * (0.25 + i * 0.05), -0.11 - i * 0.03, i * 0.58)
			k.sheet(spine[i], spine[i + 1], low_b, low_a, paper if i == 0 else paper.darkened(0.07))
			_print(k, spine[i], spine[i + 1], low_b, low_a, s, ink, i)
	k.sheet(spine[0], Vector3(0.30, -0.16, -0.55), Vector3(0, -0.24, -0.72), Vector3(-0.30, -0.16, -0.55), paper.darkened(0.1))
	k.sheet(spine[2], Vector3(0.3, -0.14, 0.58), Vector3(0, -0.05, 0.7), Vector3(-0.3, -0.14, 0.58), paper.darkened(0.14))
	k.ring(Vector3(0, 0.36, 0.12), Vector3(0, 1, 0.1), 0.11, 0.03, Art.c("brass"), 12, 5)
	_trunk.add_child(_own(k))
	_head.position = Vector3(0, 0.30, -0.56)
	_trunk.add_child(_head)
	var h: MeshKit = MeshKit.new(6)
	h.box(Vector3(0, 0.12, -0.12), Vector3(0.30, 0.26, 0.30), paper, null, 0.75)
	h.box(Vector3(0, 0.06, -0.40), Vector3(0.18, 0.13, 0.32), paper.darkened(0.05), null, 0.7)
	h.box(Vector3(0, 0.12, -0.57), Vector3(0.10, 0.07, 0.05), ink)
	for s: float in [-1.0, 1.0]:
		h.box(Vector3(s * 0.10, 0.17, -0.265), Vector3(0.05, 0.075, 0.03), ink)
		h.box(Vector3(s * 0.151, 0.03, -0.12), Vector3(0.01, 0.02, 0.2), ink)
	_head.add_child(_own(h))
	_jaw.position = Vector3(0, 0.0, -0.24)
	_head.add_child(_jaw)
	var j: MeshKit = MeshKit.new()
	j.box(Vector3(0, -0.02, -0.14), Vector3(0.15, 0.04, 0.27), paper.darkened(0.16))
	_jaw.add_child(_own(j))
	for s: float in [-1.0, 1.0]:
		var ear: Node3D = Node3D.new()
		ear.position = Vector3(s * 0.12, 0.24, -0.08)
		var e: MeshKit = MeshKit.new()
		e.sheet(Vector3(-0.06, 0, 0), Vector3(0.07, 0, 0.04), Vector3(s * 0.12, -0.22, 0.05), Vector3(s * 0.10, -0.24, -0.02), paper.darkened(0.12))
		e.sheet(Vector3(-0.03, 0.005, 0.0), Vector3(0.04, 0.005, 0.02), Vector3(s * 0.105, -0.12, 0.03), Vector3(s * 0.09, -0.12, 0.0), ink)
		ear.add_child(_own(e))
		_head.add_child(ear)
		_ears.append(ear)
	for i: int in 4:
		var hip: Node3D = Node3D.new()
		var s: float = -1.0 if i % 2 == 0 else 1.0
		hip.position = Vector3(s * 0.2, 0.02, -0.42 if i < 2 else 0.44)
		var m: MeshKit = MeshKit.new(i)
		m.sheet(Vector3(-0.09, 0.05, -0.08), Vector3(0.09, 0.05, 0.08), Vector3(0.05, -0.32, 0.12), Vector3(-0.05, -0.32, -0.0), paper.darkened(0.04 * i))
		m.sheet(Vector3(-0.05, -0.32, 0.0), Vector3(0.05, -0.32, 0.12), Vector3(0.05, -0.62, 0.0), Vector3(-0.05, -0.62, -0.09), paper.darkened(0.12))
		m.box(Vector3(0, -0.6, -0.07), Vector3(0.12, 0.05, 0.18), ink)
		hip.add_child(_own(m))
		_trunk.add_child(hip)
		_legs.append(hip)
	_tail.position = Vector3(0, 0.33, 0.55)
	_trunk.add_child(_tail)
	var t: MeshKit = MeshKit.new()
	t.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.12, 0.2), Vector3(0, 0.34, 0.28), Vector3(0, 0.44, 0.18), Vector3(0, 0.34, 0.12)]), [0.05, 0.045, 0.04, 0.035, 0.03], 6, [paper.darkened(0.08)])
	_tail.add_child(_own(t))
	var p: MeshKit = MeshKit.new(8)
	KilnParts.newspaper(p, Vector2(1.7, 1.25))
	_page.add_child(_own(p))
	_page.visible = false
	add_child(_page)


func _print(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, side: float, ink: Color, part: int) -> void:
	## Lines of type that follow the fold, with one blurred headline.
	var out: Vector3 = Vector3(side * 0.012, 0.008, 0)
	for row: int in 5:
		var v0: float = 0.16 + row * 0.155
		var v1: float = v0 + (0.075 if row == 0 else 0.035)
		var u1: float = 0.92 - fposmod(row * 0.37 + part * 0.2, 0.3)
		var q: Array[Vector3] = []
		for uv: Vector2 in [Vector2(0.08, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(0.08, v1)]:
			q.append(a.lerp(b, uv.x).lerp(d.lerp(c, uv.x), uv.y) + out)
		k.sheet(q[0], q[1], q[2], q[3], ink if row == 0 else ink.lerp(Art.c("news"), 0.4))


func _own(k: MeshKit) -> MeshInstance3D:
	var n: MeshInstance3D = k.node()
	n.material_override = Art.own("solid")
	return n


func pose(state: String, t: float, tell: float, speed: float, leap: float, delta: float) -> void:
	_walk += speed * delta * 5.0
	var stride: float = minf(speed * 0.22, 0.7)
	var want: Vector3 = Vector3(0, 0.62 + absf(sin(_walk)) * 0.05 * minf(speed, 1.0), 0)
	var tip: float = 0.0
	var head: float = 0.05 * sin(t * 2.0)
	var jaw: float = 0.0
	var legs: Array[float] = []
	for i: int in 4:
		legs.append(sin(_walk + (PI if i in [1, 2] else 0.0)) * stride)
	var squash: Vector3 = Vector3.ONE
	match state:
		"IDLE": head = 0.45 + 0.1 * sin(t * 1.3)
		"NOTICE":
			head = -0.35
			jaw = 0.25
		"TELL":
			# Front down, haunches up, quivering: the oldest invitation to jump out of the way there is.
			var f: float = smoothstep(0.0, 0.45, t / tell)
			want.y = 0.62 - 0.20 * f
			tip = 0.30 * f
			head = -0.5 * f
			for i: int in 4:
				legs[i] = (-0.9 if i < 2 else 0.35) * f
			want.x = sin(t * 46.0) * 0.012 * f
		"ACT":
			want.y = 0.62 + 1.05 * sin(leap * PI)
			tip = lerpf(-0.55, 0.45, leap)
			jaw = 0.8
			for i: int in 4:
				legs[i] = lerpf(-1.3 if i < 2 else 1.2, -0.4 if i < 2 else 0.2, leap)
		"EXPOSED":
			# Splat. It tries to peel one corner after another off the floor.
			want.y = 0.20
			squash = Vector3(1.35, 0.5, 1.2)
			head = 0.5 - 0.8 * maxf(sin(t * 5.0), 0.0)
			for i: int in 4:
				legs[i] = (-1.45 if i < 2 else 1.45) + 0.25 * maxf(sin(t * 9.0 + i * 1.7), 0.0)
		"RELEASED":
			var f: float = smoothstep(0.0, 0.9, t)
			want.y = lerpf(0.4, 0.03, f)
			squash = Vector3(lerpf(1.3, 2.0, f), lerpf(0.5, 0.02, f), lerpf(1.2, 0.8, f))
			_page.visible = true
			_page.scale = Vector3(maxf(f, 0.02), 1.0, maxf(f, 0.02))
			_page.position = Vector3(0, 0.06 + 0.5 * sin(f * PI), 0)
			_page.rotation = Vector3(0.4 * sin(f * PI), 0.5 * f, 0)
			_trunk.visible = f < 0.85
	var ease_in: float = 1.0 - exp(-18.0 * delta)
	_trunk.position = _trunk.position.lerp(want, ease_in)
	_trunk.scale = _trunk.scale.lerp(squash, ease_in)
	_trunk.rotation.x = lerpf(_trunk.rotation.x, tip, ease_in)
	_head.rotation.x = lerpf(_head.rotation.x, head, ease_in)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, jaw, ease_in)
	_tail.rotation = Vector3(0.0, sin(t * (12.0 if state in ["NOTICE", "TELL"] else 3.0)) * 0.5, 0.0)
	for i: int in 4:
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, legs[i], ease_in)
	for i: int in 2:
		_ears[i].rotation.x = lerpf(_ears[i].rotation.x, -1.0 if state in ["TELL", "ACT"] else 0.1 * sin(t * 3.0 + i), ease_in)
