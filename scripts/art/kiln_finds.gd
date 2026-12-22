class_name KilnFinds
## Props for the side stories and discoveries: shade cloths, warped lenses, the shoal and the three hidden finds.


static func near_line(p: Vector3, a: Vector3, b: Vector3) -> float:
	var q: Vector2 = Vector2(p.x, p.z)
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(a.x, a.z), Vector2(b.x, b.z)))


static func awning(a: Vector3, b: Vector3, ground: Terrain) -> Node3D:
	## A striped cloth slung between two masts, with a row of cooled tiles underneath.
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(14)
	var side: Vector3 = Geo.flat(b - a).normalized().cross(Vector3.UP)
	const STEPS: int = 14
	for i: int in STEPS:
		var rows: Array[Vector3] = []
		for t: float in [float(i) / STEPS, float(i + 1) / STEPS]:
			var mid: Vector3 = a.lerp(b, t) + Vector3.UP * (3.5 - 0.7 * sin(t * PI))
			for s: float in [-1.0, 0.0, 1.0]:
				rows.append(mid + side * s * 2.3 - Vector3.UP * 0.22 * absf(s))
		var col: Color = Art.c("cobalt") if i % 2 else Art.c("salt")
		k.sheet(rows[0], rows[1], rows[4], rows[3], col)
		k.sheet(rows[1], rows[2], rows[5], rows[4], col)
	for end: Vector3 in [a, b]:
		for s: float in [-1.0, 1.0]:
			var foot: Vector3 = end + side * s * 2.35
			foot.y = ground.height_at(foot) - 0.2
			k.cyl(foot, Vector3(foot.x, end.y + 3.45, foot.z), 0.08, 0.06, Art.c("wood"), 6)
	n.add_child(k.node())
	return n


static func lens_stand(k: MeshKit) -> void:
	k.cyl(Vector3.ZERO, Vector3(0, 0.95, 0), 0.06, 0.05, Art.c("wood"), 6)
	k.box(Vector3(0, 0.98, 0), Vector3(0.7, 0.05, 0.5), Art.c("wood_light"))
	for i: int in 3:
		var a: float = TAU * i / 3.0
		k.beam(Vector3(0, 0.25, 0), Vector3(cos(a) * 0.35, 0.0, sin(a) * 0.35), 0.05, 0.05, Art.c("wood_dark"))


static func lens(shape: String) -> Node3D:
	## A warped disc of glass in a brass hoop. The flaw inside has a shape.
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(6)
	k.ring(Vector3.ZERO, Vector3.BACK, 0.36, 0.035, Art.c("brass"), 18, 5)
	k.push(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	k.lathe([Vector2(0.01, -0.07), Vector2(0.2, -0.05), Vector2(0.34, 0.0), Vector2(0.2, 0.06), Vector2(0.01, 0.09)], 16, [Art.c("glass_light")])
	k.pop()
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.075)))
	_shape(k, shape, 0.17, Art.c("glass_blue"))
	k.pop()
	n.add_child(k.node())
	return n


static func _shape(k: MeshKit, shape: String, r: float, col: Color) -> void:
	if shape == "spider":
		k.ball(Vector3.ZERO, Vector3(r * 0.5, r * 0.4, 0.02), col, 9, 4)
		for i: int in 8:
			var a: float = TAU * i / 8.0 + 0.3
			k.beam(Vector3.ZERO, Vector3(cos(a), sin(a) * 0.8, 0) * r * (1.0 + 0.25 * (i % 3)), r * 0.16, 0.02, col)
	else:
		Etch.draw(k, shape, r, col)


static func lens_shadow(shape: String) -> MeshInstance3D:
	## What the sun throws on the ground through a lens: a bright pool with the flaw drawn in it.
	var k: MeshKit = MeshKit.new(6)
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	for i: int in 24:
		var a: float = TAU * i / 24.0
		var b: float = TAU * (i + 1) / 24.0
		k.tri(Vector3.ZERO, Vector3(cos(a) * 1.3, sin(a), 0), Vector3(cos(b) * 1.3, sin(b), 0), Art.c("lamp_warm"), false)
	_shape(k, shape, 0.72, Art.c("glass_deep"))
	k.pop()
	return k.node(null, false)


static func shoal(count: int) -> MultiMeshInstance3D:
	## Fish of light on the nursery ceiling.
	var k: MeshKit = MeshKit.new()
	k.push(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	Etch.draw(k, "fish", 0.34, Art.c("glass_blue"))
	k.pop()
	var m: MultiMesh = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = k.commit()
	m.instance_count = count
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("time", 0.0)
	return n


static func swim(n: MultiMeshInstance3D, delta: float) -> void:
	var t: float = float(n.get_meta("time")) + delta
	n.set_meta("time", t)
	for i: int in n.multimesh.instance_count:
		var a: float = -t * (0.35 + 0.02 * (i % 4)) + i * 0.52
		var r: float = 1.5 + 1.2 * fposmod(i * 0.618, 1.0) + 0.2 * sin(t * 2.0 + i)
		var turn: Basis = Basis(Vector3.UP, -a + PI / 2.0 + 0.2 * sin(t * 5.0 + i))
		n.multimesh.set_instance_transform(i, Transform3D(turn, Vector3(cos(a) * r, 0, sin(a) * r)))


static func discovery(k: MeshKit, id: String) -> void:
	match id:
		"DISC_KILN_RIM":
			# A lookout's brass telescope on a basalt stub, pointing north.
			KilnParts.hex(k, Vector3.ZERO, 0.9, 0.5, Art.c("basalt"))
			k.cyl(Vector3(0, 0.9, 0), Vector3(0, 1.35, 0), 0.07, 0.07, Art.c("brass_dark"), 7)
			k.cyl(Vector3(0, 1.3, 0.5), Vector3(0, 1.62, -0.7), 0.09, 0.15, Art.c("brass"), 10)
			k.ring(Vector3(0, 1.62, -0.7), Vector3(0, 0.26, -1), 0.15, 0.03, Art.c("brass_dark"), 12, 4)
		"DISC_CRACKED_LENS":
			# Half a barge rib-cage with a lighthouse lens lying in the straw.
			for i: int in 5:
				var z: float = i * 0.9 - 1.8
				k.tube(PackedVector3Array([Vector3(-1.5, 1.5 - 0.1 * i, z), Vector3(-1.1, 0.4, z), Vector3(0, 0.02, z), Vector3(1.1, 0.4, z), Vector3(1.5, 1.2 - 0.16 * i, z)]), [0.07, 0.1, 0.11, 0.1, 0.06], 5, [Art.c("wood_dark")])
			k.beam(Vector3(0, 0.02, -2.4), Vector3(0, 0.02, 2.2), 0.24, 0.2, Art.c("wood"))
			k.push(Transform3D(Basis(Vector3.RIGHT, -1.1), Vector3(0, 0.45, 0.1)))
			k.lathe([Vector2(0.01, 0.16), Vector2(0.25, 0.12), Vector2(0.27, 0.04), Vector2(0.45, 0.08), Vector2(0.47, 0.0), Vector2(0.62, 0.03), Vector2(0.62, -0.08), Vector2(0.01, -0.08)], 18, [Art.c("glass_light"), Art.c("glass_light"), Art.c("glass_blue"), Art.c("glass_light"), Art.c("glass_blue"), Art.c("glass_light"), Art.c("brass_dark")], false)
			k.pop()
			k.box(Vector3(0.2, 0.2, 0.5), Vector3(0.9, 0.16, 0.6), Art.c("lilac"))
		"DISC_SINGING_SAND":
			# Ripples round three standing reeds of fused glass.
			for i: int in 5:
				k.ring(Vector3(0, -0.02, 0), Vector3.UP, 0.9 + i * 0.75, 0.09, Art.c("kiln_shore"), 26, 5)
			for i: int in 3:
				var a: float = TAU * i / 3.0
				var h: float = 1.5 + 0.5 * i
				k.tube(PackedVector3Array([Vector3(cos(a) * 0.3, -0.1, sin(a) * 0.3), Vector3(cos(a) * 0.36, h * 0.6, sin(a) * 0.3), Vector3(cos(a) * 0.52, h, sin(a) * 0.46)]), [0.12, 0.08, 0.05], 6, [Art.c("sea_glass"), Art.c("glass_light")])
