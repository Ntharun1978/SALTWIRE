class_name PropKit
## Harbour clutter: stalls, crates, barrels, nets, lamps, boats. Solid parts go to `k`, canvas to `cloth`.


static func crate(k: MeshKit, at: Vector3, s: float, yaw: float) -> void:
	k.at(at, yaw)
	var wood: Color = Art.c("wood_light")
	k.box(Vector3(0, s / 2.0, 0), Vector3(s * 0.94, s * 0.96, s * 0.94), Color(wood.darkened(0.18), Art.PLANK))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(x, 0, z) * s * 0.46 + Vector3(0, s / 2.0, 0), Vector3(s * 0.12, s, s * 0.12), wood)
	for y: float in [0.07, 0.93]:
		k.box(Vector3(0, s * y, 0), Vector3(s * 1.03, s * 0.11, s * 1.03), wood, wood.darkened(0.1))
	k.pop()


static func barrel(k: MeshKit, at: Vector3, h: float) -> void:
	k.at(at, k.rng.randf() * TAU)
	var r: float = h * 0.36
	var wood: Color = Art.mat("wood", Art.PLANK)
	var hoop: Color = Art.c("steel").darkened(0.35)
	k.lathe([Vector2(0, 0), Vector2(r * 0.8, 0), Vector2(r, h * 0.35), Vector2(r, h * 0.65), Vector2(r * 0.8, h), Vector2(r * 0.7, h * 0.96), Vector2(0, h * 0.96)], 9, [wood, wood, wood, wood, wood.darkened(0.1), Art.c("wood_light"), Art.c("wood_light")], false)
	for y: float in [0.2, 0.8]:
		k.ring(Vector3(0, h * y, 0), Vector3.UP, r * 0.94, h * 0.028, hoop, 9, 4)
	k.pop()


static func sack(k: MeshKit, at: Vector3, r: float, col: Color) -> void:
	k.ball(at + Vector3(0, r * 0.62, 0), Vector3(r, r * 0.8, r * 0.85), col, 7, 5)
	k.cyl(at + Vector3(0, r * 1.25, 0), at + Vector3(0.05, r * 1.6, 0), r * 0.22, r * 0.34, col.darkened(0.1), 6)


static func rope_coil(k: MeshKit, at: Vector3, r: float) -> void:
	for i: int in 4:
		k.ring(at + Vector3(0, 0.05 + i * 0.085, 0), Vector3.UP, r * (1.0 - i * 0.05), 0.052, Art.c("rope").darkened(0.08 * (i % 2)), 12, 5)


static func bollard(k: MeshKit, at: Vector3) -> void:
	var iron: Color = Art.c("trim")
	k.at(at)
	k.lathe([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.16, 0.12), Vector2(0.14, 0.42), Vector2(0.25, 0.52), Vector2(0.2, 0.64), Vector2(0, 0.68)], 8, [iron])
	k.pop()


static func lamp_post(k: MeshKit, at: Vector3, yaw: float, tall: float = 3.6) -> void:
	k.at(at, yaw)
	var iron: Color = Art.c("trim")
	k.lathe([Vector2(0, 0), Vector2(0.26, 0), Vector2(0.24, 0.22), Vector2(0.11, 0.42), Vector2(0.075, tall), Vector2(0, tall)], 8, [iron])
	k.beam(Vector3(0, tall - 0.12, 0), Vector3(0, tall + 0.05, 0.62), 0.07, 0.07, iron)
	k.beam(Vector3(0, tall - 0.6, 0), Vector3(0, tall - 0.04, 0.42), 0.05, 0.05, iron)
	lantern(k, Vector3(0, tall - 0.1, 0.62), 0.2)
	k.pop()


static func lantern(k: MeshKit, hook: Vector3, r: float) -> void:
	## Hangs below `hook`.
	var iron: Color = Art.c("trim")
	k.box(hook - Vector3(0, r * 0.7, 0), Vector3(0.03, r * 1.4, 0.03), iron)
	k.push(Transform3D(Basis.IDENTITY, hook))
	k.lathe([Vector2(0, -r * 3.9), Vector2(r * 0.7, -r * 3.8), Vector2(r * 0.95, -r * 1.9), Vector2(r * 0.9, -r * 1.8)], 6, [Art.mat("lamp_glow", Art.GLOW)], false)
	k.lathe([Vector2(r * 1.25, -r * 1.8), Vector2(r * 0.4, -r * 1.2), Vector2(0, -r * 1.1)], 6, [iron], false)
	k.lathe([Vector2(0, -r * 4.15), Vector2(r * 0.85, -r * 4.05), Vector2(r * 0.8, -r * 3.75), Vector2(0, -r * 3.7)], 6, [iron], false)
	k.pop()


static func awning(cloth: MeshKit, at: Vector3, w: float, deep: float, col: Color, col_b: Color) -> void:
	## Striped canvas sloping down towards +Z from `at`, with a scalloped edge.
	var n: int = maxi(4, roundi(w / 0.42))
	var run: float = w / n
	for i: int in n:
		var x: float = -w / 2.0 + i * run
		var c: Color = Color(col if i % 2 == 0 else col_b, 0.06)
		var a: Vector3 = at + Vector3(x, 0, 0)
		var b: Vector3 = at + Vector3(x + run, 0, 0)
		var m: Vector3 = Vector3(0, -deep * 0.24, deep * 0.55)
		var e: Vector3 = Vector3(0, -deep * 0.38, deep)
		cloth.quad(a + m, b + m, b, a, c)
		cloth.quad(a + e, b + e, b + m, a + m, c)
		var loose: Color = Color(c, 0.35)
		var tip: Vector3 = Vector3(run / 2.0, -0.34, 0.02)
		cloth.quad(a + e + Vector3(0, -0.16, 0), b + e + Vector3(0, -0.16, 0), b + e, a + e, c.darkened(0.06))
		cloth.tri(a + e + Vector3(0, -0.16, 0), a + e + tip, b + e + Vector3(0, -0.16, 0), loose.darkened(0.06))


static func stall(k: MeshKit, fine: MeshKit, cloth: MeshKit, at: Vector3, yaw: float, w: float, col: Color, goods: int) -> void:
	## A market stall that serves towards +Z.
	k.at(at, yaw)
	fine.at(at, yaw)
	cloth.at(at, yaw)
	var wood: Color = Art.c("wood")
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(x * w / 2.0, 1.3, -0.95), Vector3(0.12, 2.75, 0.12), wood)
		k.box(Vector3(x * w / 2.0, 1.12, 0.85), Vector3(0.12, 2.3, 0.12), wood)
		k.beam(Vector3(x * w / 2.0, 2.62, -0.95), Vector3(x * w / 2.0, 2.15, 0.85), 0.1, 0.1, wood)
	k.box(Vector3(0, 0.44, 0.35), Vector3(w - 0.2, 0.88, 0.9), Color(wood, Art.PLANK))
	k.box(Vector3(0, 0.92, 0.4), Vector3(w, 0.09, 1.15), Art.c("wood_light"))
	k.box(Vector3(0, 1.1, -0.95), Vector3(w, 2.2, 0.07), Color(wood.darkened(0.1), Art.PLANK))
	awning(cloth, Vector3(0, 2.78, -1.15), w + 0.5, 2.7, col, Art.c("cream"))
	var n: int = int(w / 0.8)
	for i: int in n:
		var x: float = (i + 0.5) / n * (w - 0.3) - (w - 0.3) / 2.0
		match (i + goods) % 4:
			0:
				fish_tray(fine, Vector3(x, 0.97, 0.5))
			1:
				fruit(fine, Vector3(x, 0.97, 0.5), Art.c("blossom"))
			2:
				fruit(fine, Vector3(x, 0.97, 0.5), Art.c("jade"))
			3:
				fish_tray(fine, Vector3(x, 0.97, 0.5))
	for i: int in 3:
		lantern(fine, Vector3((i - 1) * w * 0.32, 2.2, 0.6), 0.09)
	cloth.pop()
	fine.pop()
	k.pop()


static func fish_tray(k: MeshKit, at: Vector3) -> void:
	k.push(Transform3D(Basis(Vector3.RIGHT, 0.28), at + Vector3(0, 0.12, 0)))
	k.box(Vector3.ZERO, Vector3(0.7, 0.1, 0.62), Art.c("wood_light"), Art.c("pearl"))
	for i: int in 4:
		var x: float = -0.24 + i * 0.16
		var c: Color = Art.mat("steel" if i % 2 == 0 else "canvas_blue", Art.BRASS)
		k.push(Transform3D(Basis(Vector3.UP, 0.25), Vector3(x, 0.09, 0)))
		k.tube(PackedVector3Array([Vector3(0, 0, -0.24), Vector3(0, 0.02, -0.1), Vector3(0, 0.02, 0.06), Vector3(0, 0, 0.2)]), [0.02, 0.06, 0.055, 0.012], 5, [c], true, false)
		k.tri(Vector3(-0.07, 0.01, 0.29), Vector3(0, 0.02, 0.17), Vector3(0.07, 0.01, 0.29), c)
		k.pop()
	k.pop()


static func fruit(k: MeshKit, at: Vector3, col: Color) -> void:
	k.at(at)
	k.lathe([Vector2(0.0, 0.0), Vector2(0.22, 0.0), Vector2(0.32, 0.16), Vector2(0.28, 0.16), Vector2(0.0, 0.12)], 8, [Art.c("rope").darkened(0.15)])
	k.pop()
	for i: int in 7:
		var a: float = i * 2.4
		var r: float = 0.17 * sqrt(i / 6.0)
		k.ball(at + Vector3(cos(a) * r, 0.22 - r * 0.35, sin(a) * r), Vector3.ONE * 0.088, col.darkened(0.1 * (i % 2)), 5, 4)


static func bunting(k: MeshKit, cloth: MeshKit, a: Vector3, b: Vector3, sag: float, cols: Array) -> void:
	var n: int = maxi(5, int(a.distance_to(b) / 0.75))
	var last: Vector3 = a
	var side: Vector3 = Geo.flat(b - a).normalized()
	for i: int in n:
		var t: float = float(i + 1) / n
		var p: Vector3 = a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		k.beam(last, p, 0.03, 0.03, Art.c("rope"))
		var m: Vector3 = (last + p) / 2.0
		var c: Color = Color(Art.c(cols[i % cols.size()]), 0.9)
		var top: Color = Color(c, 0.0)
		cloth.flag(m - side * 0.24, m + side * 0.24, m - Vector3.UP * 0.5, top, c)
		last = p


static func rowboat(k: MeshKit, at: Vector3, yaw: float, col: Color, long: float = 4.2) -> void:
	## Lies on the water. The waterline is y = 0.
	k.at(at, yaw)
	hull(k, long, long * 0.19, 0.62, 0.16, col, Art.c("cream"))
	for z: float in [-0.2, 0.16]:
		k.box(Vector3(0, 0.40, z * long), Vector3(long * 0.34, 0.06, 0.3), Art.c("wood_light"))
	k.cyl(Vector3(-0.5, 0.52, -0.9), Vector3(0.35, 0.60, 1.3), 0.035, 0.035, Art.c("wood_light"), 5)
	rope_coil(k, Vector3(0, 0.2, long * 0.32), 0.2)
	k.pop()


static func hull(k: MeshKit, long: float, half: float, side: float, sink: float, paint: Color, trim: Color) -> void:
	## An open clinker hull: three strakes a side, bow towards -Z, floor boards and a gunwale.
	var steps: int = 9
	var rows: Array[PackedVector3Array] = []
	var gun: Array[PackedVector3Array] = [[], []]
	var floor_pts: Array[PackedVector3Array] = [[], []]
	for i: int in steps + 1:
		var t: float = float(i) / steps
		var w: float = half * pow(sin(PI * clampf(t * 0.80 + 0.02, 0.0, 1.0)), 0.62) * (1.0 if t > 0.05 else 0.35)
		var z: float = (t - 0.5) * long
		var lift: float = pow(absf(t - 0.58) * 1.7, 2.4) * side * 0.75
		var row: PackedVector3Array = []
		for q: Array in [[1.0, 1.0], [0.97, 0.66], [0.90, 0.64], [0.84, 0.32], [0.74, 0.30], [0.35, 0.02]]:
			row.append(Vector3(w * q[0], -sink + lift + (side + sink) * q[1] * 1.0, z))
		row.append(Vector3(0, -sink - 0.05 + lift * 0.9, z))
		for q: Array in [[0.35, 0.02], [0.74, 0.30], [0.84, 0.32], [0.90, 0.64], [0.97, 0.66], [1.0, 1.0]]:
			row.append(Vector3(-w * q[0], -sink + lift + (side + sink) * q[1] * 1.0, z))
		rows.append(row)
		gun[0].append(row[0])
		gun[1].append(row[-1])
		floor_pts[0].append(Vector3(w * 0.90, 0.16 + lift * 0.4, z))
		floor_pts[1].append(Vector3(-w * 0.90, 0.16 + lift * 0.4, z))
	for i: int in steps:
		for j: int in rows[0].size() - 1:
			var c: Color = [trim, trim, paint, paint, paint.darkened(0.15), paint.darkened(0.3)][mini(j, 11 - j)]
			k.quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], c)
			k.quad(rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], rows[i][j], Art.c("wood_light").darkened(0.12))
		k.quad(floor_pts[1][i], floor_pts[0][i], floor_pts[0][i + 1], floor_pts[1][i + 1], Art.c("wood_light").darkened(0.05 * (i % 2)))
	for s: int in 2:
		k.tube(gun[s], [0.055], 5, [Art.c("wood_dark")], true, true)
	k.box(Vector3(0, (rows[steps][0].y + 0.02) / 2.0, long / 2.0), Vector3(rows[steps][0].x * 2.0, rows[steps][0].y + sink * 0.6, 0.08), Art.c("wood"))


static func net_rack(k: MeshKit, at: Vector3, yaw: float, w: float) -> void:
	k.at(at, yaw)
	var wood: Color = Art.c("wood")
	for x: float in [-1.0, 1.0]:
		k.beam(Vector3(x * w / 2.0, 0, -0.5), Vector3(x * w / 2.0, 2.1, 0), 0.09, 0.09, wood)
		k.beam(Vector3(x * w / 2.0, 0, 0.5), Vector3(x * w / 2.0, 2.1, 0), 0.09, 0.09, wood)
	k.cyl(Vector3(-w / 2.0 - 0.2, 2.1, 0), Vector3(w / 2.0 + 0.2, 2.1, 0), 0.05, 0.05, wood, 6)
	var rope: Color = Art.c("tile_teal")
	for i: int in 9:
		var x: float = lerpf(-w / 2.0, w / 2.0, i / 8.0)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(x, 2.1, 0.03), Vector3(x + s * w * 0.22, 0.75 + 0.2 * sin(i * 1.3), 0.12), 0.018, 0.018, rope)
		if i % 2 == 0:
			k.ball(Vector3(x, 1.98, 0.08), Vector3(0.09, 0.09, 0.09), Art.c("cream"), 6, 4)
	k.pop()


static func heap(k: MeshKit, at: Vector3) -> void:
	## Goods waiting on a quay.
	crate(k, at, 0.85, k.rng.randf() * 0.6)
	crate(k, at + Vector3(0.1, 0.85, 0.05), 0.6, 0.9 + k.rng.randf())
	barrel(k, at + Vector3(0.95, 0, 0.25), 1.05)
	if k.rng.randf() < 0.6:
		crate(k, at + Vector3(-0.25, 0, 0.95), 0.6, k.rng.randf())
	else:
		sack(k, at + Vector3(0.2, 0, 0.95), 0.38, Art.c("rope"))
		rope_coil(k, at + Vector3(-0.7, 0, 0.6), 0.32)


static func pile(k: MeshKit, foot: Vector3, top: Vector3) -> void:
	## A mooring post. Tall ones carry a turn of rope.
	k.cyl(foot, top, 0.2, 0.17, Art.mat("wood_dark", Art.BARK), 7)
	k.cyl(top, top + Vector3.UP * 0.06, 0.21, 0.19, Art.c("cream"), 7)
	if top.y > 1.5:
		k.ring(top - Vector3.UP * 0.4, Vector3.UP, 0.2, 0.045, Art.c("rope"), 9, 5)


static func flower_tub(k: MeshKit, at: Vector3) -> void:
	k.lathe_at(at, [Vector2(0, 0), Vector2(0.42, 0), Vector2(0.56, 0.5), Vector2(0.6, 0.56), Vector2(0.5, 0.56), Vector2(0, 0.5)], 8, Art.c("roof"))
	posy(k, at + Vector3.UP * 0.5, Vector3(0.46, 0.42, 0.46), 22)


static func posy(k: MeshKit, at: Vector3, size: Vector3, leaves: int) -> void:
	## A bunch of pointed leaves that lean outward, with small blooms among them.
	for i: int in leaves:
		var a: float = i * 2.4
		var r: float = sqrt((i + 0.5) / leaves)
		var out: Vector3 = Vector3(cos(a) * size.x, 0, sin(a) * size.z)
		var side: Vector3 = out.cross(Vector3.UP).normalized() * size.y * 0.17
		var foot: Vector3 = at + out * r * 0.45
		var tip: Vector3 = at + out * r * 1.25 + Vector3.UP * size.y * (1.0 - r * 0.55)
		var mid: Vector3 = (foot + tip) * 0.5 + Vector3.UP * size.y * 0.16
		var tone: Color = Art.c("canopy").lerp(Art.c("canopy_sun"), 0.25 + 0.5 * fposmod(i * 0.37, 1.0))
		k.quad(foot, mid + side, tip, mid - side, tone)
		k.quad(foot, mid - side, tip, mid + side, tone.darkened(0.2))
		if i % 3 == 0:
			k.ball(tip + Vector3.UP * 0.02, Vector3(1.0, 0.7, 1.0) * size.y * 0.15, Art.c("blossom" if i % 2 == 0 else "blossom_pale"), 5, 2, true)


static func mast(k: MeshKit, cloth: MeshKit, at: Vector3, yaw: float, pennant: Color) -> void:
	## A mast with a furled sail for a moored boat.
	k.at(at, yaw)
	cloth.at(at, yaw)
	k.cyl(Vector3(0, 0.1, -0.5), Vector3(0, 5.6, -0.4), 0.075, 0.045, Art.c("wood_light"), 6)
	k.cyl(Vector3(0, 1.5, -0.45), Vector3(0, 1.7, 2.3), 0.045, 0.035, Art.c("wood_light"), 5)
	k.tube(PackedVector3Array([Vector3(0, 1.62, -0.3), Vector3(0, 1.80, 0.6), Vector3(0, 1.82, 1.5), Vector3(0, 1.80, 2.2)]), [0.07, 0.15, 0.13, 0.05], 6, [Art.c("cream")])
	for s: float in [-0.8, 0.8]:
		k.beam(Vector3(0, 5.2, -0.4), Vector3(s, 0.6, 0.3), 0.02, 0.02, Art.c("rope"))
	k.beam(Vector3(0, 5.3, -0.4), Vector3(0, 0.8, -2.5), 0.02, 0.02, Art.c("rope"))
	cloth.flag(Vector3(0, 5.6, -0.4), Vector3(0, 5.15, -0.4), Vector3(0, 5.3, 0.7), Color(pennant, 0.0), Color(pennant, 1.0))
	cloth.pop()
	k.pop()


static func rope_rail(k: MeshKit, a: Vector3, b: Vector3, width: float) -> void:
	## Posts and two sagging ropes on both sides of a walkway.
	var dir: Vector3 = (b - a).normalized()
	var side: Vector3 = Geo.flat(Vector3(-dir.z, 0, dir.x)).normalized() * width / 2.0
	var n: int = maxi(1, roundi(a.distance_to(b) / 3.2))
	for s: float in [-1.0, 1.0]:
		var last: Vector3 = a + side * s
		for i: int in n + 1:
			var p: Vector3 = a.lerp(b, float(i) / n) + side * s
			k.box(p + Vector3.UP * 0.48, Vector3(0.09, 1.0, 0.09), Art.c("wood_dark"))
			if i > 0:
				for y: float in [0.5, 0.95]:
					var mid: Vector3 = (last + p) / 2.0 + Vector3.UP * (y - 0.13)
					k.beam(last + Vector3.UP * y, mid, 0.035, 0.035, Art.c("rope"))
					k.beam(mid, p + Vector3.UP * y, 0.035, 0.035, Art.c("rope"))
			last = p


static func gate(k: MeshKit) -> void:
	## A heavy plank gate, 8 m wide along Z, banded with metal and carved with a drum.
	k.box(Vector3(0, 2.0, 0), Vector3(0.34, 5.0, 8.0), Art.mat("wood", Art.PLANK))
	for y: float in [0.2, 2.0, 3.9]:
		k.box(Vector3(0, y, 0), Vector3(0.5, 0.34, 8.0), Art.c("wood_dark"))
		for z: float in [-3.4, -1.7, 1.7, 3.4]:
			k.box(Vector3(0, y, z), Vector3(0.6, 0.18, 0.18), Art.mat("brass", Art.BRASS))
	for s: float in [-1.0, 1.0]:
		k.push(Transform3D(Basis(Vector3.UP, s * PI / 2.0), Vector3(s * 0.32, 2.0, 0)))
		k.ring(Vector3.ZERO, Vector3.BACK, 1.25, 0.12, Art.mat("brass", Art.BRASS), 20, 5)
		k.ball(Vector3.ZERO, Vector3(1.18, 1.18, 0.05), Art.c("wood_light"), 16, 4)
		Etch.draw(k, "drum", 0.8, Art.c("trim"))
		k.pop()
