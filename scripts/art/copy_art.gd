class_name CopyArt
## Props of the second phase: balconies, copy drums on their platforms, cooling wheels, paper doubles and the ring of mirrors.


static func ledge(k: MeshKit) -> void:
	## A round balcony, 2 m in radius, its floor at zero. A bracket runs down to the wall behind it.
	k.lathe([Vector2(0.4, -1.5), Vector2(0.9, -0.9), Vector2(1.8, -0.42), Vector2(2.05, -0.3), Vector2(2.05, -0.02), Vector2(1.9, 0.0), Vector2(0.0, 0.0)], 22, [Art.mat("brass_dark", Art.BRASS), Art.c("wood_dark"), Art.c("wood"), Art.mat("brass", Art.BRASS), Art.mat("brass", Art.BRASS), Art.c("wood_light"), Art.c("wood_light")], false)
	k.ball(Vector3(0, -1.6, 0), Vector3(0.42, 0.3, 0.42), Art.mat("brass", Art.BRASS), 10, 6)


static func flag_pole(k: MeshKit) -> void:
	k.cyl(Vector3.ZERO, Vector3(0, 3.7, 0), 0.07, 0.045, Art.mat("brass", Art.BRASS), 7)
	k.ball(Vector3(0, 3.76, 0), Vector3.ONE * 0.11, Art.mat("brass", Art.BRASS), 8, 5)


static func flag(col: Color) -> MeshInstance3D:
	## Long two-tailed cloth. Vertex alpha 1 stays at the pole.
	var k: MeshKit = MeshKit.new(4)
	k.jitter = 0.03
	var steps: int = 8
	for i: int in steps:
		var x0: float = 2.3 * i / steps
		var x1: float = 2.3 * (i + 1) / steps
		for half: float in [0.0, 1.0]:
			var h0: float = _flag_edge(x0, half)
			var h1: float = _flag_edge(x1, half)
			var mid0: float = 0.5 + (0.28 if half > 0.0 else -0.28) * clampf((x0 - 1.5) / 0.8, 0.0, 1.0)
			var mid1: float = 0.5 + (0.28 if half > 0.0 else -0.28) * clampf((x1 - 1.5) / 0.8, 0.0, 1.0)
			var tone: Color = col if half > 0.0 else Art.c("cream")
			var c0: Color = Color(tone, 1.0 - x0 / 2.3)
			var c1: Color = Color(tone, 1.0 - x1 / 2.3)
			for v: Array in [[Vector3(x0, h0, 0), c0], [Vector3(x1, h1, 0), c1], [Vector3(x1, mid1, 0), c1], [Vector3(x0, h0, 0), c0], [Vector3(x1, mid1, 0), c1], [Vector3(x0, mid0, 0), c0]]:
				k._vert(v[0], Vector3.BACK, v[1])
	return k.node(Art.own("hall_flag"), false)


static func _flag_edge(x: float, half: float) -> float:
	return (1.0 - 0.06 * x) if half > 0.0 else 0.06 * x


static func deck(k: MeshKit) -> void:
	## A platform 2.9 m in radius, hung on three chains. Its floor is at zero.
	k.lathe([Vector2(0.0, -0.5), Vector2(2.2, -0.45), Vector2(2.95, -0.25), Vector2(3.0, 0.0), Vector2(2.8, 0.02), Vector2(0.0, 0.02)], 26, [Art.c("wood_dark"), Art.c("wood_dark"), Art.mat("brass", Art.BRASS), Art.mat("brass", Art.BRASS), Art.c("wood"), Art.c("wood")], false)
	for i: int in 3:
		var a: float = TAU * i / 3.0 + 0.5
		var p: Vector3 = Vector3(cos(a) * 2.8, 0.0, sin(a) * 2.8)
		k.cyl(p, p + Vector3(-p.x * 0.35, 13.0, -p.z * 0.35), 0.05, 0.05, Art.mat("brass_dark", Art.BRASS), 5)
		k.ball(p, Vector3.ONE * 0.16, Art.mat("brass", Art.BRASS), 8, 5)


static func drum(k: MeshKit) -> void:
	## The copy drum: a rolling press the height of a door, wrapped in the same face printed over and over.
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.28, 0.75, 0), Vector3(0.22, 1.5, 1.0), Art.mat("brass_dark", Art.BRASS), null, 0.7)
		k.push(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * 1.2, 1.45, 0)))
		k.cyl(Vector3(0, -0.06, 0), Vector3(0, 0.06, 0), 1.08, 1.08, Art.mat("brass", Art.BRASS), 22)
		k.pop()


static func roller() -> MeshKit:
	## The part that turns, axis along X, centred on zero.
	var k: MeshKit = MeshKit.new(17)
	k.push(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO))
	k.cyl(Vector3(0, -1.12, 0), Vector3(0, 1.12, 0), 0.94, 0.94, Art.c("cream"), 20)
	k.pop()
	for i: int in 5:
		k.push(Transform3D(Basis(Vector3.RIGHT, TAU * i / 5.0), Vector3.ZERO))
		for x: float in [-0.56, 0.56]:
			_print_face(k, Vector3(x, 0, 0.96), 0.4)
		k.pop()
	return k


static func _print_face(k: MeshKit, at: Vector3, r: float) -> void:
	## Two shut eyes and a smile, stamped in ink.
	k.push(Transform3D(Basis.IDENTITY, at))
	for s: float in [-1.0, 1.0]:
		k.tube(PackedVector3Array([Vector3(s * r * 0.25, r * 0.25, 0), Vector3(s * r * 0.5, r * 0.45, 0), Vector3(s * r * 0.75, r * 0.25, 0)]), [0.035], 4, [Art.c("ink")])
	k.tube(PackedVector3Array([Vector3(-r * 0.6, -r * 0.2, 0), Vector3(-r * 0.25, -r * 0.55, 0), Vector3(r * 0.25, -r * 0.55, 0), Vector3(r * 0.6, -r * 0.2, 0)]), [0.04], 4, [Art.c("ink")])
	k.pop()


static func hot_panel(k: MeshKit) -> void:
	## A ribbed plate on a stand, glowing between the ribs.
	k.box(Vector3(0, 0.1, 0), Vector3(1.0, 0.2, 0.6), Art.mat("brass_dark", Art.BRASS))
	for x: float in [-0.5, 0.5]:
		k.box(Vector3(x, 0.85, 0), Vector3(0.12, 1.5, 0.3), Art.mat("brass_dark", Art.BRASS))
	for i: int in 5:
		k.box(Vector3(0, 0.35 + i * 0.27, 0), Vector3(1.0, 0.09, 0.26), Art.c("wood_dark"))


static func hot_bars(k: MeshKit) -> void:
	k.jitter = 0.02
	k.box(Vector3(0, 0.9, 0), Vector3(0.94, 1.2, 0.12), Art.c("hot_plate"))


static func cooling_wheel(k: MeshKit) -> void:
	## Eight pale paddles in an iron ring, axis along Z.
	k.ring(Vector3.ZERO, Vector3.BACK, 1.5, 0.12, Art.c("steel"), 24, 6)
	k.ring(Vector3.ZERO, Vector3.BACK, 0.4, 0.12, Art.mat("brass", Art.BRASS), 14, 5)
	for i: int in 8:
		k.push(Transform3D(Basis(Vector3.BACK, TAU * i / 8.0) , Vector3.ZERO))
		k.push(Transform3D(Basis(Vector3.UP, 0.6), Vector3(0, 0.95, 0)))
		k.box(Vector3.ZERO, Vector3(0.52, 0.95, 0.06), Art.c("mist") if i % 2 == 0 else Art.c("pearl"), null, 1.25)
		k.pop()
		k.pop()


static func net(k: MeshKit, r: float) -> void:
	## A sagging fishing net a hand above the floor.
	for i: int in 13:
		var x: float = lerpf(-r, r, (i + 0.5) / 13.0)
		var half: float = sqrt(r * r - x * x)
		for turn: float in [PI / 4.0, -PI / 4.0]:
			k.push(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
			for j: int in 4:
				var z0: float = lerpf(-half, half, j / 4.0)
				var z1: float = lerpf(-half, half, (j + 1) / 4.0)
				k.beam(Vector3(x, _sag(Vector2(x, z0).length() / r), z0), Vector3(x, _sag(Vector2(x, z1).length() / r), z1), 0.05, 0.03, Art.c("cream"))
			k.pop()
	k.ring(Vector3(0, _sag(1.0), 0), Vector3.UP, r, 0.08, Art.mat("brass", Art.BRASS), 34, 5)


static func _sag(q: float) -> float:
	return 0.16 + 0.55 * q * q


static func double_body(k: MeshKit) -> void:
	## Iri folded out of one sheet: cape, hood and satchel, with no colour in it. Faces -Z like her.
	k.jitter = 0.09
	k.lathe([Vector2(0.44, 0.62), Vector2(0.36, 0.9), Vector2(0.2, 1.3), Vector2(0.12, 1.36)], 7, [Art.c("paper"), Art.c("mist"), Art.c("paper"), Art.c("cream")], false, Vector2(1.0, 0.75))
	k.ball(Vector3(0, 1.5, 0), Vector3(0.19, 0.21, 0.19), Art.c("cream"), 6, 4, false)
	k.tri(Vector3(-0.24, 1.5, 0.02), Vector3(0.24, 1.5, 0.02), Vector3(0, 1.84, 0.1), Art.c("paper"))
	k.tri(Vector3(0.24, 1.5, 0.02), Vector3(-0.24, 1.5, 0.02), Vector3(0, 1.84, 0.1), Art.c("mist"))
	k.box(Vector3(0.34, 0.8, 0.06), Vector3(0.14, 0.3, 0.3), Art.c("lilac"))


static func double_leg(k: MeshKit) -> void:
	k.box(Vector3(0, -0.32, 0), Vector3(0.12, 0.64, 0.14), Art.c("mist"), null, 1.3)
	k.box(Vector3(0, -0.62, -0.06), Vector3(0.13, 0.08, 0.26), Art.c("lilac"))


static func footprint() -> ArrayMesh:
	## One wet print, pointing towards -Z.
	var k: MeshKit = MeshKit.new(3)
	k.jitter = 0.0
	for p: Array in [[Vector3(0, 0, -0.12), Vector2(0.17, 0.24)], [Vector3(0, 0, 0.26), Vector2(0.13, 0.14)]]:
		for i: int in 10:
			var a: float = TAU * i / 10.0
			var c: float = TAU * (i + 1) / 10.0
			k.tri(p[0], p[0] + Vector3(cos(c) * p[1].x, 0, sin(c) * p[1].y), p[0] + Vector3(cos(a) * p[1].x, 0, sin(a) * p[1].y), Art.c("print"))
	return k.commit(HallArt.glow())


static func mirror(k: MeshKit) -> void:
	## A standing oval of glass, 2.9 m tall, facing +Z.
	k.jitter = 0.0
	for i: int in 26:
		var a: float = TAU * i / 26.0
		var c: float = TAU * (i + 1) / 26.0
		k.tri(Vector3.ZERO, Vector3(cos(a) * 1.0, sin(a) * 1.4, 0), Vector3(cos(c) * 1.0, sin(c) * 1.4, 0), Color.WHITE)


static func mirror_frame(k: MeshKit) -> void:
	var pts: PackedVector3Array = []
	for i: int in 27:
		var a: float = TAU * i / 26.0
		pts.append(Vector3(cos(a) * 1.05, sin(a) * 1.46, 0))
	k.tube(pts, [0.11], 6, [Art.mat("brass", Art.BRASS)], true, false)
	k.ball(Vector3(0, 1.62, 0), Vector3(0.24, 0.2, 0.12), Art.c("pearl"), 8, 5)
	# A shard of the smile still clings to each frame.
	k.tube(PackedVector3Array([Vector3(-0.5, -1.62, 0.06), Vector3(-0.2, -1.78, 0.1), Vector3(0.2, -1.78, 0.1), Vector3(0.5, -1.62, 0.06)]), [0.03, 0.08, 0.08, 0.03], 5, [Art.c("ink")])
