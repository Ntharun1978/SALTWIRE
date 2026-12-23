class_name TownKit
## Houses, roofs, windows and towers for the harbour town. Everything goes into the given MeshKit, front to +Z.


static func gable_roof(k: MeshKit, centre: Vector3, w: float, d: float, rise: float, over: float, tile: Color) -> void:
	## Ridge along X. The eaves flare a little, the ridge has sunk between the end walls, and the tiles lie on thick boards.
	var was: int = k.rng.state
	var trim: Color = Art.mat("wood_dark", Art.PLANK)
	var hw: float = w / 2.0 + over * 0.6
	var pts: Array[Vector2] = [Vector2(0, rise), Vector2(d * 0.27, rise * 0.42), Vector2(d / 2.0 + over, -rise * 0.10)]
	var sag: float = minf(w * 0.018, 0.15) * k.rng.randf_range(0.7, 1.3)
	var spot: Callable = func(x: float, p: Vector2, s: float) -> Vector3:
		return centre + Vector3(x * hw * s, p.y - sag * (1.0 - x * x) * (1.0 if p.x < 0.1 else 0.6), p.x * s)
	for s: float in [1.0, -1.0]:
		var drop: Vector3 = Vector3(0, -0.20, 0)
		for i: int in 2:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			for x: float in [-1.0, 0.0]:
				k.quad(spot.call(x, b, s), spot.call(x + 1.0, b, s), spot.call(x + 1.0, a, s), spot.call(x, a, s), tile)
			k.quad(spot.call(-1.0, a, s) + drop, spot.call(1.0, a, s) + drop, spot.call(1.0, b, s) + drop, spot.call(-1.0, b, s) + drop, tile)
			for e: float in [-1.0, 1.0]:
				k.beam(centre + Vector3(hw * e, a.y - 0.08, a.x * s), centre + Vector3(hw * e, b.y - 0.08, b.x * s), 0.13, 0.30, trim)
		var out: Vector2 = pts[2]
		k.quad(spot.call(-1.0, out, s) + drop, spot.call(0.0, out, s) + drop, spot.call(0.0, out, s), spot.call(-1.0, out, s), trim)
		k.quad(spot.call(0.0, out, s) + drop, spot.call(1.0, out, s) + drop, spot.call(1.0, out, s), spot.call(0.0, out, s), trim)
		gutter(k, centre + Vector3((0.1 - hw) * s, out.y - 0.10, (out.x + 0.07) * s), centre + Vector3((hw - 0.1) * s, out.y - 0.10 - sag * 0.4, (out.x + 0.07) * s))
	for x: float in [-1.0, 0.0]:
		k.cyl(spot.call(x * 1.02, pts[0], 1.0) + Vector3.UP * 0.03, spot.call((x + 1.0) * 1.02, pts[0], 1.0) + Vector3.UP * 0.03, 0.17, 0.17, tile.darkened(0.12), 6)
	# What is built after a roof keeps its tones, lit windows and balconies, however many pieces the roof has.
	k.rng.state = was
	for i: int in 68:
		k.rng.randf()


static func gutter(k: MeshKit, from: Vector3, to: Vector3) -> void:
	## Half a zinc pipe under an eave, open to the sky. Seen from the outside, `from` is on the left.
	var way: Vector3 = (to - from).normalized()
	var out: Vector3 = way.cross(Vector3.UP).normalized()
	var rows: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for q: Vector2 in [Vector2(-0.4, -0.10), Vector2(0.6, -0.08), Vector2(1.0, 0.06), Vector2(0.7, 0.06)]:
		var p: Vector3 = out * q.x * 0.10 + Vector3.UP * q.y
		rows[0].append(from + p)
		rows[1].append(to + p)
	for i: int in 3:
		k.quad(rows[0][i], rows[1][i], rows[1][i + 1], rows[0][i + 1], Art.c("stone_dark"))
	k.quad(rows[0][3], rows[0][0], rows[0][1], rows[0][2], Art.c("stone_dark"))
	k.quad(rows[1][0], rows[1][3], rows[1][2], rows[1][1], Art.c("stone_dark"))


static func gable_wall(k: MeshKit, centre: Vector3, w: float, d: float, rise: float, wall: Color) -> void:
	for s: float in [1.0, -1.0]:
		var x: float = s * w / 2.0
		var a: Vector3 = centre + Vector3(x, 0, d / 2.0 * s)
		var b: Vector3 = centre + Vector3(x, 0, -d / 2.0 * s)
		var m1: Vector3 = centre + Vector3(x, rise * 0.42, d * 0.27 * s)
		var m2: Vector3 = centre + Vector3(x, rise * 0.42, -d * 0.27 * s)
		k.quad(a, b, m2, m1, wall)
		k.tri(m1, m2, centre + Vector3(x, rise, 0), wall)


static func hip_roof(k: MeshKit, centre: Vector3, w: float, d: float, rise: float, over: float, tile: Color, keep: float = 0.0) -> void:
	## Four curved slopes. `keep` leaves a flat top of that share, for a lantern storey above.
	var trim: Color = Art.c("trim")
	var ridge: Vector2 = Vector2(maxf((w - d) / 2.0, 0.0) + w * keep * 0.5, maxf((d - w) / 2.0, 0.0) + d * keep * 0.5)
	var rings: Array[PackedVector3Array] = []
	for q: Array in [[1.0, -rise * 0.10, over], [0.56, rise * 0.34, 0.0], [0.0, rise, 0.0]]:
		var hx: float = lerpf(ridge.x, w / 2.0, q[0]) + q[2]
		var hz: float = lerpf(ridge.y, d / 2.0, q[0]) + q[2]
		rings.append(PackedVector3Array([centre + Vector3(-hx, q[1], hz), centre + Vector3(hx, q[1], hz), centre + Vector3(hx, q[1], -hz), centre + Vector3(-hx, q[1], -hz)]))
	for i: int in 2:
		for j: int in 4:
			var n: int = (j + 1) % 4
			k.quad(rings[i][j], rings[i][n], rings[i + 1][n], rings[i + 1][j], tile)
			k.beam(rings[i][j] + Vector3.UP * 0.04, rings[i + 1][j] + Vector3.UP * 0.04, 0.26, 0.18, tile.darkened(0.14))
	for j: int in 4:
		k.beam(rings[0][j] - Vector3.UP * 0.1, rings[0][(j + 1) % 4] - Vector3.UP * 0.1, 0.16, 0.24, trim)
	k.quad(rings[0][3] - Vector3.UP * 0.2, rings[0][2] - Vector3.UP * 0.2, rings[0][1] - Vector3.UP * 0.2, rings[0][0] - Vector3.UP * 0.2, Art.mat("wood_dark", Art.PLANK))
	if keep == 0.0:
		k.cyl(rings[2][0] + Vector3.UP * 0.05, rings[2][2] + Vector3.UP * 0.05 + Vector3(0.01, 0, 0), 0.17, 0.17, tile.darkened(0.12), 6)


static func window(k: MeshKit, at: Vector3, w: float, h: float, shutter: Color, lit: bool, box: bool) -> void:
	## On a wall facing +Z.
	var frame: Color = Art.c("cream")
	k.box(at + Vector3(0, 0, 0.02), Vector3(w + 0.22, h + 0.22, 0.10), frame)
	k.box(at + Vector3(0, 0, 0.06), Vector3(w, h, 0.06), Art.mat("lamp_glow", Art.GLOW) if lit else Art.c("trim"))
	k.box(at + Vector3(0, 0, 0.10), Vector3(0.06, h, 0.05), frame)
	k.box(at + Vector3(0, h * 0.12, 0.10), Vector3(w, 0.06, 0.05), frame)
	k.box(at + Vector3(0, -h / 2.0 - 0.14, 0.12), Vector3(w + 0.4, 0.10, 0.28), frame.darkened(0.08))
	for s: float in [-1.0, 1.0]:
		k.push(Transform3D(Basis(Vector3.UP, -s * 0.32), at + Vector3(s * (w / 2.0 + 0.10), 0, 0.08)))
		k.box(Vector3(s * 0.25, 0, 0), Vector3(0.48, h + 0.1, 0.06), Color(shutter, Art.PLANK))
		k.pop()
	if box:
		k.box(at + Vector3(0, -h / 2.0 - 0.02, 0.30), Vector3(w + 0.1, 0.22, 0.26), Art.mat("wood", Art.PLANK))
		PropKit.posy(k, at + Vector3(0, -h / 2.0 + 0.06, 0.31), Vector3(w * 0.5, 0.26, 0.15), 11)


static func door(k: MeshKit, at: Vector3, col: Color) -> void:
	## `at` is the foot of the door on a wall facing +Z.
	k.box(at + Vector3(0, 1.18, 0.03), Vector3(1.5, 2.36, 0.16), Art.c("cream"))
	k.box(at + Vector3(0, 1.08, 0.09), Vector3(1.14, 2.12, 0.10), Color(col, Art.PLANK))
	k.box(at + Vector3(0, 1.78, 0.13), Vector3(0.7, 0.46, 0.06), Art.mat("lamp_glow", Art.GLOW))
	k.ball(at + Vector3(0.4, 1.05, 0.18), Vector3.ONE * 0.06, Art.mat("brass", Art.BRASS), 5, 3)
	k.box(at + Vector3(0, 0.06, 0.45), Vector3(1.8, 0.16, 0.9), Art.c("stone"))


static func house(k: MeshKit, fine: MeshKit, w: float, d: float, floors: int, wall: Color, tile: Color, accent: Color, hip: bool = false) -> void:
	## Stone foot, plastered walls, timber corners and floor lines, tiled roof, chimney. Windows and trim go to
	## `fine`, which casts no shadow and must stand at the same place as `k`.
	var h: float = 2.9 * floors
	var plaster: Color = Color(wall, Art.PLASTER)
	var beam: Color = Art.c("wood_dark")
	k.box(Vector3(0, -1.3, 0), Vector3(w + 0.3, 3.4, d + 0.3), Art.mat("stone_dark", Art.BLOCK), Art.c("stone"))
	var keep: float = k.grade
	k.grade = 0.10
	k.box(Vector3(0, h / 2.0, 0), Vector3(w, h, d), plaster)
	k.grade = keep
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			fine.box(Vector3(x * w / 2.0, h / 2.0, z * d / 2.0), Vector3(0.26, h, 0.26), beam)
	for f: int in floors + 1:
		fine.box(Vector3(0, maxf(f * 2.9 - 0.08, 0.45), 0), Vector3(w + 0.16, 0.18, d + 0.16), beam)
	var n: int = maxi(2, int(w / 2.3))
	for f: int in floors:
		for side: int in 4:
			var across: float = w if side % 2 == 0 else d
			var deep: float = d if side % 2 == 0 else w
			var count: int = n if side % 2 == 0 else maxi(1, int(d / 2.8))
			fine.push(Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO))
			for i: int in count:
				var x: float = (i + 0.5) / count * (across - 0.6) - (across - 0.6) / 2.0
				if side == 0 and f == 0 and i == int(count / 2.0):
					door(fine, Vector3(x, 0.3, deep / 2.0), accent)
				elif side != 2 or k.rng.randf() < 0.5:
					window(fine, Vector3(x, f * 2.9 + 1.62, deep / 2.0), 0.86, 1.16, accent, k.rng.randf() < 0.35, f > 0 and side == 0)
			fine.pop()
	var rise: float = minf(w, d) * 0.42
	if hip:
		hip_roof(k, Vector3(0, h, 0), w, d, rise, 0.75, tile)
	else:
		gable_wall(k, Vector3(0, h, 0), w, d, rise, plaster)
		gable_roof(k, Vector3(0, h, 0), w, d, rise, 0.75, tile)
		# Rain runs down a pipe at one corner, tied to the timber.
		var pipe: Vector3 = Vector3(w / 2.0 + 0.10, 0, d / 2.0 + 0.24)
		fine.tube(PackedVector3Array([Vector3(pipe.x, h - rise * 0.10 - 0.16, d / 2.0 + 0.78), Vector3(pipe.x, h - 0.75, pipe.z), Vector3(pipe.x, 0.35, pipe.z), Vector3(pipe.x + 0.05, 0.12, pipe.z + 0.22)]), [0.055, 0.055, 0.055, 0.06], 5, [Art.c("stone_dark")], true, false)
	var stack: Vector3 = Vector3(w * 0.28, h + rise * 0.8, -d * 0.16)
	k.box(stack, Vector3(0.72, rise * 1.1, 0.72), Art.mat("stone_warm", Art.BLOCK))
	k.box(stack + Vector3(0, rise * 0.56, 0), Vector3(0.94, 0.16, 0.94), Art.c("stone"))
	for s: float in [-0.16, 0.16]:
		fine.cyl(stack + Vector3(s, rise * 0.6, 0), stack + Vector3(s, rise * 0.6 + 0.42, 0), 0.11, 0.09, Art.c("roof"), 6)


static func balcony(k: MeshKit, at: Vector3, w: float) -> void:
	## On a wall facing +Z.
	var wood: Color = Art.c("wood_dark")
	k.box(at + Vector3(0, 0, 0.6), Vector3(w, 0.14, 1.2), Art.c("wood"))
	for s: float in [-1.0, 1.0]:
		k.beam(at + Vector3(s * w * 0.4, -0.9, 0.05), at + Vector3(s * w * 0.4, -0.08, 1.0), 0.12, 0.12, wood)
	k.box(at + Vector3(0, 0.95, 1.14), Vector3(w, 0.09, 0.09), wood)
	for s: float in [-1.0, 1.0]:
		k.box(at + Vector3(s * w / 2.0, 0.95, 0.6), Vector3(0.09, 0.09, 1.16), wood)
	for i: int in int(w / 0.3) + 1:
		k.box(at + Vector3(-w / 2.0 + i * 0.3, 0.5, 1.14), Vector3(0.05, 0.9, 0.05), wood)


static func bell_tower(k: MeshKit) -> void:
	## A tapering stone tower with an open belfry and a slim tiled spire, 27 m to the tip.
	var stone: Color = Art.mat("stone", Art.BLOCK)
	k.box(Vector3(0, 0.2, 0), Vector3(7.4, 3.4, 7.4), Art.mat("stone_dark", Art.BLOCK), Art.mat("stone", Art.PAVING))
	k.box(Vector3(0, 7.6, 0), Vector3(5.0, 11.6, 5.0), stone, null, 0.84)
	for y: float in [4.6, 9.2]:
		k.box(Vector3(0, y, 0), Vector3(5.1 - y * 0.055, 0.28, 5.1 - y * 0.055), Art.c("stone").lightened(0.12))
	k.box(Vector3(0, 13.5, 0), Vector3(5.2, 0.5, 5.2), Art.c("stone").lightened(0.1))
	for side: int in 4:
		k.push(Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO))
		window(k, Vector3(0, 6.8, 2.33), 0.8, 1.5, Art.c("tile_teal"), side == 0, false)
		window(k, Vector3(0, 11.0, 2.12), 0.7, 1.2, Art.c("tile_teal"), side == 3, false)
		k.box(Vector3(2.1, 15.9, 2.1), Vector3(0.62, 4.4, 0.62), stone)
		# Belfry arch.
		for i: int in 6:
			var a: float = PI * i / 6.0
			var b: float = PI * (i + 1) / 6.0
			k.beam(Vector3(cos(a) * 1.7, 16.2 + sin(a) * 1.5, 2.1), Vector3(cos(b) * 1.7, 16.2 + sin(b) * 1.5, 2.1), 0.5, 0.42, stone)
		k.box(Vector3(0, 14.15, 2.1), Vector3(3.6, 0.12, 0.12), Art.c("wood_dark"))
		k.pop()
	k.box(Vector3(0, 18.2, 0), Vector3(5.2, 0.5, 5.2), Art.c("stone").lightened(0.1))
	k.lathe([Vector2(0.0, 15.2), Vector2(1.02, 15.25), Vector2(0.88, 15.6), Vector2(0.66, 16.4), Vector2(0.52, 16.9), Vector2(0.0, 17.2)], 12, [Art.mat("brass", Art.BRASS)])
	k.box(Vector3(0, 17.4, 0), Vector3(4.0, 0.22, 0.26), Art.c("wood_dark"))
	hip_roof(k, Vector3(0, 18.6, 0), 4.8, 4.8, 6.4, 0.7, Art.mat("tile_teal", Art.TILE))
	k.cyl(Vector3(0, 24.8, 0), Vector3(0, 27.0, 0), 0.07, 0.03, Art.mat("brass", Art.BRASS), 5)
	k.ball(Vector3(0, 25.6, 0), Vector3.ONE * 0.24, Art.mat("brass", Art.BRASS), 7, 4)
	# A swallow-shaped vane.
	k.sheet(Vector3(0, 26.4, 0), Vector3(1.1, 26.75, 0), Vector3(0.3, 26.8, 0), Vector3(-0.2, 27.0, 0), Art.mat("brass", Art.BRASS))
	k.sheet(Vector3(0, 26.4, 0), Vector3(-0.2, 27.0, 0), Vector3(-0.5, 26.8, 0), Vector3(-0.9, 26.55, 0), Art.mat("brass", Art.BRASS))
