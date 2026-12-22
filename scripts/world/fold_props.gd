class_name FoldProps
## Hand-made props for the side stories and the hidden finds of The Fold.


static func discovery(id: String) -> Node3D:
	var k: MeshKit = MeshKit.new(23)
	match id:
		"DISC_CLIFF_ARCH":
			# A drawing board with every sail in chalk, and a brass telescope.
			for x: float in [-0.7, 0.7]:
				k.beam(Vector3(x, 0, 0.25), Vector3(x, 1.7, 0), 0.08, 0.08, Art.c("wood"))
			k.push(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 1.15, 0)))
			k.box(Vector3.ZERO, Vector3(1.7, 1.0, 0.07), Art.c("slate_dark"))
			for i: int in 24:
				k.box(Vector3(-0.68 + 0.17 * (i % 8) + 0.02 * sin(i), 0.3 - 0.28 * int(i / 8.0), -0.045), Vector3(0.08, 0.14, 0.02), Art.c("fold_cream"))
			k.pop()
			k.cyl(Vector3(1.6, 0, 0), Vector3(1.6, 1.2, 0), 0.07, 0.05, Art.c("wood_dark"), 7)
			k.cyl(Vector3(1.6, 1.25, 0.35), Vector3(1.6, 1.4, -0.5), 0.08, 0.12, Art.c("brass"), 10)
		"DISC_KNOTTED_BATON":
			k.lathe([Vector2(0.0, 0.62), Vector2(0.5, 0.62), Vector2(0.56, 0.5), Vector2(0.5, 0.0)], 12, [Art.c("wood_light"), Art.c("wood"), Art.c("wood_dark")])
			k.cyl(Vector3(-0.55, 0.7, 0.12), Vector3(0.6, 0.92, -0.1), 0.05, 0.025, Art.c("fold_cream"), 8)
			k.ball(Vector3(-0.58, 0.69, 0.13), Vector3.ONE * 0.1, Art.c("fold_plum"), 8, 5)
			for i: int in 5:
				k.ball(Vector3(-0.3 + 0.17 * i, 0.75 + 0.033 * i, 0.07 - 0.03 * i), Vector3(0.05, 0.08, 0.08), Art.c("fold_sky"), 7, 4)
			k.sheet(Vector3(-0.5, 0.7, 0.14), Vector3(-0.42, 0.7, 0.14), Vector3(-0.4, 0.2, 0.55), Vector3(-0.56, 0.2, 0.55), Art.c("fold_rose"))
		"DISC_WHISTLING_SPAR":
			# A hollow spar on two crutches. Ribbons at its holes flutter when it whistles.
			for x: float in [-1.4, 1.2]:
				k.beam(Vector3(x, 0, -0.35), Vector3(x, 1.1 + x * 0.12, 0), 0.1, 0.1, Art.c("wood_dark"))
				k.beam(Vector3(x, 0, 0.35), Vector3(x, 1.1 + x * 0.12, 0), 0.1, 0.1, Art.c("wood_dark"))
			k.cyl(Vector3(-2.4, 0.95, 0), Vector3(2.4, 1.55, 0), 0.24, 0.17, Art.c("fold_paper"), 12)
			k.ring(Vector3(-2.4, 0.95, 0), Vector3.RIGHT, 0.24, 0.05, Art.c("brass"), 12, 5)
			for i: int in 3:
				var p: Vector3 = Vector3(-0.8 + 0.8 * i, 1.32 + 0.1 * i, -0.17)
				k.ball(p, Vector3(0.09, 0.09, 0.05), Art.c("fold_horn_in"), 8, 5)
				if i < 2:
					k.sheet(p + Vector3(-0.05, 0, -0.03), p + Vector3(0.05, 0, -0.03), p + Vector3(0.05, 0.05, -0.75), p + Vector3(-0.05, 0.05, -0.75), Art.c("fold_sky"))
	return k.node()


static func arch(region: Region, top: Vector3) -> void:
	## A sea arch folded out of the cliff. Its flat back is the lookout.
	var kit: MeshKit = region.solids.kit
	var legs: Array[Vector3] = [top + Vector3(-10, 0, 1), top + Vector3(0, 0, 0), top + Vector3(11, 0, -2)]
	for i: int in [0, 2]:
		var ground: float = region.terrain.height_at(legs[i])
		var tall: float = top.y - 1.2 - ground + 2.0
		for f: int in 9:
			var a: float = TAU * f / 9.0
			var b: float = TAU * (f + 1) / 9.0
			for s: int in 4:
				var y0: float = ground - 2.0 + tall * s / 4.0
				var y1: float = ground - 2.0 + tall * (s + 1) / 4.0
				var wide: Array = [4.6, 3.7, 3.1, 3.4, 4.4]
				var mid: float = (a + b) / 2.0
				var c: Vector3 = Vector3(legs[i].x, 0, legs[i].z)
				var col: Color = [Art.c("fold_plum_pale"), Art.c("fold_paper"), Art.c("fold_cream"), Art.c("fold_plum")][s]
				var p: Callable = func(ang: float, r: float, y: float) -> Vector3: return c + Vector3(cos(ang) * r, y, -sin(ang) * r)
				kit.quad(p.call(a, wide[s], y0), p.call(mid, wide[s] * 0.72, y0), p.call(mid, wide[s + 1] * 0.72, y1), p.call(a, wide[s + 1], y1), col)
				kit.quad(p.call(mid, wide[s] * 0.72, y0), p.call(b, wide[s], y0), p.call(b, wide[s + 1], y1), p.call(mid, wide[s + 1] * 0.72, y1), col.darkened(0.14))
		region.solids.pillar(Vector3(legs[i].x, ground - 1.0, legs[i].z), tall - 1.0, 3.0)
	region.solids.block(top - Vector3.UP * 0.7, Vector3(28, 1.4, 8), Art.c("fold_plum"), 0.17, true, Art.c("fold_mint"))
	for i: int in 7:
		var x: float = -9.0 + 3.0 * i
		var drop: float = 1.4 + 0.16 * (x * x) / 9.0
		kit.push(Transform3D(Basis(Vector3.UP, 0.17), top + Vector3.DOWN * 1.4))
		kit.box(Vector3(x, -drop / 2.0, 0), Vector3(3.0, drop, 6.6 - 0.5 * (i % 2)), Art.c("fold_cream") if i % 2 else Art.c("fold_plum_pale"))
		kit.pop()


static func signal_mast(square: bool) -> Node3D:
	## A stepped mast. The flag or the pointing arm is a separate part.
	var k: MeshKit = MeshKit.new(31)
	k.cyl(Vector3.ZERO, Vector3(0, 7.2, 0), 0.17, 0.1, Art.c("wood"), 8)
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.3, 0), 0.7, 0.6, Art.c("fold_paper"), 10)
	k.ball(Vector3(0, 7.3, 0), Vector3.ONE * 0.2, Art.c("brass"), 8, 5)
	for i: int in 4:
		k.ring(Vector3(0, 1.0 + i * 1.5, 0), Vector3.UP, 0.17, 0.05, Art.c("fold_plum"), 10, 4)
	for a: float in [0.6, 2.7, 4.8]:
		k.beam(Vector3(0, 5.6, 0), Vector3(cos(a) * 2.6, 0, sin(a) * 2.6), 0.04, 0.04, Art.c("fold_wool_dark"))
	if square:
		k.cyl(Vector3(0.25, 0.9, 0), Vector3(0.25, 0.9, 0.4), 0.12, 0.12, Art.c("brass"), 8)
	return k.node()


static func square_flag() -> Node3D:
	var k: MeshKit = MeshKit.new(32)
	var n: int = 6
	for i: int in n:
		for j: int in n:
			var col: Color = Art.c("fold_plum") if i in [0, n - 1] or j in [0, n - 1] else Art.c("fold_cream")
			var p: Callable = func(a: int, b: int) -> Vector3: return Vector3(0.12 + 2.0 * a / n, -2.0 * b / n, 0)
			k.sheet(p.call(i, j + 1), p.call(i + 1, j + 1), p.call(i + 1, j), p.call(i, j), Color(col, 1.0 - 0.5 * i / n))
	return k.node(FoldKit.cloth())


static func arm() -> Node3D:
	## A striped pointer with a fan tail, on a turning collar. It points along local -Z.
	var k: MeshKit = MeshKit.new(33)
	k.cyl(Vector3(0, -0.25, 0), Vector3(0, 0.25, 0), 0.28, 0.28, Art.c("brass"), 10)
	for i: int in 6:
		k.box(Vector3(0, 0, -0.5 - i * 0.55), Vector3(0.34, 0.34, 0.55), Art.c("fold_cream") if i % 2 else Art.c("fold_plum"))
	k.sheet(Vector3(-0.6, 0, -3.5), Vector3(0.6, 0, -3.5), Vector3(0.02, 0, -4.5), Vector3(-0.02, 0, -4.5), Art.c("fold_plum"))
	k.push(Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.FORWARD, PI / 2.0), Vector3(0, 0, 0.5)))
	FoldKit.fan(k, 1.5, 1.5, 5, [[0.5, Art.c("fold_sky")], [1.0, Art.c("fold_cream")]], 0.08)
	k.pop()
	return k.node()


static func buoy() -> Node3D:
	var k: MeshKit = MeshKit.new(34)
	for i: int in 4:
		k.cyl(Vector3(0, -0.5 + i * 0.7, 0), Vector3(0, 0.2 + i * 0.7, 0), 0.95 - 0.2 * i, 0.75 - 0.2 * i, Art.c("fold_cream") if i % 2 else Art.c("fold_plum"), 12)
	k.ball(Vector3(0, 2.6, 0), Vector3.ONE * 0.26, Art.c("fold_cream"), 8, 5)
	return k.node()


static func rocks() -> Node3D:
	var k: MeshKit = MeshKit.new(35)
	for i: int in 9:
		var a: float = i * 2.4
		k.push(Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), a), Vector3(cos(a) * i * 1.1, -0.6, sin(a) * i * 0.8)))
		k.box(Vector3.ZERO, Vector3(2.6, 3.2 + sin(i) * 1.6, 2.2), Art.c("slate"), Art.c("slate_dark"), 0.45)
		k.pop()
	return k.node()


static func fishing_boat() -> Node3D:
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(36)
	var rows: Array[PackedVector3Array] = []
	for s: int in 7:
		var t: float = s / 6.0
		var wide: float = 1.35 * sin(PI * clampf(0.12 + t * 0.8, 0.0, 1.0))
		var z: float = lerpf(-3.4, 3.0, t)
		var rise: float = 0.45 * pow(absf(t - 0.6) * 1.8, 2.0)
		rows.append(PackedVector3Array([Vector3(-wide, 0.95 + rise, z), Vector3(-wide * 0.8, 0.1, z), Vector3(0, -0.35 + rise * 0.5, z), Vector3(wide * 0.8, 0.1, z), Vector3(wide, 0.95 + rise, z)]))
	k.grid(rows, [Art.c("fold_sky_deep"), Art.c("fold_cream")], false)
	k.box(Vector3(0, 0.45, 0), Vector3(1.9, 0.08, 4.6), Art.c("wood_light"))
	k.cyl(Vector3(0, 0.3, -0.4), Vector3(0, 5.8, -0.4), 0.09, 0.06, Art.c("wood"), 7)
	k.box(Vector3(0, 0.95, 1.7), Vector3(1.1, 1.1, 1.0), Art.c("fold_plum"), Art.c("fold_cream"))
	n.add_child(k.node())
	var c: MeshKit = MeshKit.new(37)
	c.at(Vector3(0, 5.5, -0.45), PI)
	FoldKit.sail(c, 2.9, 3.9, Art.c("fold_cream"), Art.c("fold_sky"))
	c.pop()
	n.add_child(c.node(FoldKit.cloth()))
	return n


static func hat(k: MeshKit) -> void:
	k.lathe([Vector2(0.0, 0.26), Vector2(0.17, 0.25), Vector2(0.21, 0.06), Vector2(0.5, 0.0), Vector2(0.5, -0.03)], 14, [Art.c("sand"), Art.c("sand"), Art.c("fold_plum"), Art.c("sand")])


static func weather_kite() -> Node3D:
	## A long box kite with instruments, and a straw hat stuck on one corner.
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(38)
	for x: float in [-0.9, 0.9]:
		for y: float in [-0.6, 0.6]:
			k.beam(Vector3(x, y, -1.7), Vector3(x, y, 1.7), 0.06, 0.06, Art.c("wood"))
	for z: float in [-1.2, 1.2]:
		var col: Color = Art.c("fold_sky") if z < 0.0 else Art.c("fold_rose")
		for s: float in [-1.0, 1.0]:
			k.sheet(Vector3(s * 0.9, -0.6, z - 0.5), Vector3(s * 0.9, 0.6, z - 0.5), Vector3(s * 0.9, 0.6, z + 0.5), Vector3(s * 0.9, -0.6, z + 0.5), col)
			k.sheet(Vector3(-0.9, s * 0.6, z - 0.5), Vector3(0.9, s * 0.6, z - 0.5), Vector3(0.9, s * 0.6, z + 0.5), Vector3(-0.9, s * 0.6, z + 0.5), Art.c("fold_cream"))
	k.ring(Vector3(0, 0, -0.2), Vector3.BACK, 0.3, 0.06, Art.c("brass"), 14, 5)
	n.add_child(k.node())
	var h: MeshKit = MeshKit.new(39)
	h.push(Transform3D(Basis(Vector3.BACK, -0.5).scaled(Vector3.ONE * 1.5), Vector3(0.95, 0.75, -1.5)))
	hat(h)
	h.pop()
	var hn: Node3D = h.node()
	hn.name = "Hat"
	n.add_child(hn)
	return n


static func winch() -> Node3D:
	var k: MeshKit = MeshKit.new(40)
	k.box(Vector3(0, 0.12, 0), Vector3(1.6, 0.24, 1.2), Art.c("fold_paper"))
	for x: float in [-0.6, 0.6]:
		k.beam(Vector3(x, 0.2, 0), Vector3(x, 1.2, 0), 0.16, 0.3, Art.c("fold_plum"))
	k.cyl(Vector3(-0.6, 1.0, 0), Vector3(0.6, 1.0, 0), 0.24, 0.24, Art.c("fold_wool"), 12)
	for a: int in 4:
		k.beam(Vector3(0.75, 1.0, 0), Vector3(0.75, 1.0 + 0.55 * sin(a * PI / 2.0), 0.55 * cos(a * PI / 2.0)), 0.06, 0.06, Art.c("brass"))
	return k.node()
