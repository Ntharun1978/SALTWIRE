class_name BoatKit
## The six kinds of boat that make up Bellwake, near and far. Bow at -Z, waterline at y = 0, deck at 0.5.
## Vertex alpha names the material, 0.2 is lamp glass.

const PLANK: float = 0.9
const TILE: float = 0.7
const GLASS: float = 0.2


static func mesh(kind: BellwakePlan.Kind) -> MeshKit:
	var k: MeshKit = MeshKit.new(40 + kind)
	var size: Array = BellwakePlan.SIZE[kind]
	var paint: Color = Color(Art.c(["hull_mint", "hull_navy", "hull_rose", "hull_lilac", "hull_navy", "hull_cream"][kind]), PLANK)
	_hull(k, size[0], size[1], paint, 5 if kind == BellwakePlan.Kind.ROW else 7)
	match kind:
		BellwakePlan.Kind.ROW: _row(k)
		BellwakePlan.Kind.CABIN: _cabin(k, size)
		BellwakePlan.Kind.HOUSE: _house(k, size, 1)
		BellwakePlan.Kind.SMACK: _smack(k, size)
		BellwakePlan.Kind.TALL: _house(k, size, 2)
		BellwakePlan.Kind.BARGE: _barge(k, size)
	return k


static func _hull(k: MeshKit, length: float, wide: float, paint: Color, steps: int) -> void:
	var rows: Array[PackedVector3Array] = []
	var deck: Array[PackedVector3Array] = []
	for i: int in steps + 1:
		var t: float = float(i) / steps
		var z: float = lerpf(-length / 2.0, length / 2.0, t)
		var w: float = maxf(wide / 2.0 * pow(maxf(sin(clampf(t * 0.76 + 0.03, 0.0, 1.0) * PI), 0.0), 0.5), 0.06)
		var rail: float = 0.72 + 0.62 * pow(1.0 - t, 3.0) + 0.16 * pow(t, 4.0)
		rows.append(PackedVector3Array([Vector3(-w, rail, z), Vector3(-w * 0.9, 0.08, z), Vector3(-w * 0.4, -0.5, z), Vector3(w * 0.4, -0.5, z), Vector3(w * 0.9, 0.08, z), Vector3(w, rail, z)]))
		deck.append(PackedVector3Array([Vector3(w * 0.96, rail, z), Vector3(w * 0.92, 0.5, z), Vector3(-w * 0.92, 0.5, z), Vector3(-w * 0.96, rail, z)]))
	k.grid(rows, [paint], false, false)
	k.grid(deck, [Color(Art.c("bell_deck"), PLANK)], false, false)
	var cream: Color = Color(Art.c("hull_cream"), PLANK)
	for i: int in steps:
		for s: int in [0, 5]:
			k.beam(rows[i][s], rows[i + 1][s], 0.13, 0.09, cream)
	var stern: PackedVector3Array = rows[steps]
	k.quad(stern[1], stern[4], stern[5], stern[0], paint.darkened(0.1))


static func window(k: MeshKit, at: Vector3, out: Vector3, w: float, h: float) -> void:
	## A lit pane in a pale frame, set on a wall that faces `out`.
	k.push(Transform3D(Basis.looking_at(-out), at))
	k.box(Vector3.ZERO, Vector3(w + 0.16, h + 0.16, 0.05), Color(Art.c("hull_cream"), PLANK))
	k.quad(Vector3(-w / 2, -h / 2, 0.04), Vector3(w / 2, -h / 2, 0.04), Vector3(w / 2, h / 2, 0.04), Vector3(-w / 2, h / 2, 0.04), Color(Art.c("bell_hearth"), GLASS))
	k.box(Vector3(0, -h / 2 - 0.11, 0.07), Vector3(w + 0.3, 0.07, 0.17), Color(Art.c("hull_cream"), PLANK))
	k.box(Vector3(0, 0, 0.045), Vector3(0.05, h, 0.02), Color(Art.c("wood_dark"), PLANK))
	k.pop()


static func _row(k: MeshKit) -> void:
	for z: float in [-0.9, 0.3, 1.4]:
		k.box(Vector3(0, 0.62, z), Vector3(1.5, 0.06, 0.26), Color(Art.c("wood_light"), PLANK))
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.3, 0.72, -1.6), Vector3(s * 0.55, 0.78, 1.9), 0.06, 0.06, Color(Art.c("wood"), PLANK))
	k.box(Vector3(0, 0.62, -1.5), Vector3(0.5, 0.22, 0.4), Art.c("bell_canvas"))


static func _cabin(k: MeshKit, size: Array) -> void:
	var wall: Color = Color(Art.c("hull_cream"), PLANK)
	var z: float = 0.9
	k.box(Vector3(0, 0.5 + size[2] / 2.0, z), Vector3(size[4], size[2], size[3]), wall)
	_barrel(k, Vector3(0, 0.5 + size[2], z), size[4] + 0.4, 0.55, size[3] + 0.6, Color(Art.c("bell_tar"), TILE))
	for s: float in [-1.0, 1.0]:
		for i: int in 2:
			window(k, Vector3(s * size[4] / 2.0, 1.55, z - 0.8 + i * 1.6), Vector3(s, 0, 0), 0.7, 0.55)
	window(k, Vector3(0.45, 1.5, z - size[3] / 2.0), Vector3(0, 0, -1), 0.55, 0.6)
	k.cyl(Vector3(-0.6, 2.4, z + 1.0), Vector3(-0.6, 3.5, z + 1.0), 0.11, 0.09, Art.c("bell_tar"), 6)
	k.cyl(Vector3(0, 0.5, -2.6), Vector3(0, 2.9, -2.6), 0.06, 0.05, Color(Art.c("wood"), PLANK), 5)
	k.box(Vector3(0.6, 0.72, -1.9), Vector3(0.7, 0.45, 0.6), Color(Art.c("wood_light"), PLANK))


static func _house(k: MeshKit, size: Array, floors: int) -> void:
	var wall: Color = Color(Art.c("plaster_b" if floors == 1 else "hull_lilac"), PLANK)
	var trim: Color = Color(Art.c("bell_timber"), PLANK)
	var roof: Color = Color(Art.c("roof_b" if floors == 1 else "bell_tar"), TILE)
	var z: float = 0.7
	var up: float = 0.5
	var wide: float = size[4]
	for f: int in floors:
		var h: float = 2.7
		var long: float = float(size[3]) - f * 1.6
		k.box(Vector3(0, up + h / 2.0, z + f * 0.8), Vector3(wide, h, long), wall if f == 0 else Color(Art.c("hull_cream"), PLANK))
		k.box(Vector3(0, up + h, z + f * 0.8), Vector3(wide + 0.34, 0.16, long + 0.34), trim)
		for x: float in [-1.0, 1.0]:
			for i: int in 3:
				window(k, Vector3(x * wide / 2.0, up + 1.5, z + f * 0.8 + (i - 1) * long * 0.29), Vector3(x, 0, 0), 0.72, 0.95)
		window(k, Vector3(-wide * 0.24, up + 1.5, z + f * 0.8 - long / 2.0), Vector3(0, 0, -1), 0.7, 0.95)
		if f == 0:
			k.box(Vector3(wide * 0.2, up + 1.0, z - long / 2.0 - 0.02), Vector3(0.95, 2.0, 0.1), Color(Art.c("teal"), PLANK))
			window(k, Vector3(wide * 0.24, up + 1.5, z + long / 2.0), Vector3(0, 0, 1), 0.8, 0.95)
		else:
			window(k, Vector3(wide * 0.2, up + 1.45, z + 0.8 - long / 2.0), Vector3(0, 0, -1), 0.8, 1.2)
			for x: float in [-1.0, 1.0]:
				k.beam(Vector3(x * wide * 0.48, up + 0.95, z - size[3] / 2.0 + 0.1), Vector3(x * wide * 0.48, up + 0.95, z - long / 2.0 + 0.8), 0.08, 0.08, trim)
			k.beam(Vector3(-wide * 0.48, up + 0.95, z - size[3] / 2.0 + 0.1), Vector3(wide * 0.48, up + 0.95, z - size[3] / 2.0 + 0.1), 0.08, 0.08, trim)
		up += h
	var top: float = float(size[3]) - (floors - 1) * 1.6
	_gable(k, Vector3(0, up + 0.05, z + (floors - 1) * 0.8), wide + 0.8, 1.75, top + 0.9, roof, wall)
	k.box(Vector3(wide * 0.26, up + 1.3, z + top * 0.25), Vector3(0.5, 1.9, 0.5), Color(Art.c("bell_stone"), 0.8))
	k.box(Vector3(wide * 0.26, up + 2.3, z + top * 0.25), Vector3(0.66, 0.14, 0.66), Color(Art.c("bell_stone"), 0.8))


static func _gable(k: MeshKit, at: Vector3, wide: float, high: float, long: float, roof: Color, wall: Color) -> void:
	## Two slopes with a slight sag at the ridge, like an upturned hull.
	var x: float = wide / 2.0
	var z: float = long / 2.0
	var r0: Vector3 = at + Vector3(0, high, -z)
	var rm: Vector3 = at + Vector3(0, high - 0.16, 0)
	var r1: Vector3 = at + Vector3(0, high, z)
	for s: float in [-1.0, 1.0]:
		var a: Vector3 = at + Vector3(s * x, -0.12, -z)
		var m: Vector3 = at + Vector3(s * x, -0.12, 0)
		var b: Vector3 = at + Vector3(s * x, -0.12, z)
		if s > 0.0:
			k.quad(m, a, r0, rm, roof)
			k.quad(b, m, rm, r1, roof)
		else:
			k.quad(a, m, rm, r0, roof)
			k.quad(m, b, r1, rm, roof)
		# Boards under the tiles, seen as a thick edge along the eaves.
		var drop: Vector3 = Vector3(0, -0.17, 0)
		var edge: Array[Vector3] = [a, m, b]
		for i: int in 2:
			var from: Vector3 = edge[i + 1] if s > 0.0 else edge[i]
			var to: Vector3 = edge[i] if s > 0.0 else edge[i + 1]
			k.quad(from + drop, to + drop, to, from, Color(Art.c("bell_timber"), PLANK))
		k.beam(a, r0, 0.14, 0.18, Color(Art.c("hull_cream"), PLANK))
		k.beam(b, r1, 0.14, 0.18, Color(Art.c("hull_cream"), PLANK))
	var wx: float = x - 0.4
	k.tri(at + Vector3(wx, -0.05, -z + 0.45), at + Vector3(-wx, -0.05, -z + 0.45), at + Vector3(0, high - 0.35, -z + 0.45), wall)
	k.tri(at + Vector3(-wx, -0.05, z - 0.45), at + Vector3(wx, -0.05, z - 0.45), at + Vector3(0, high - 0.35, z - 0.45), wall)
	k.ball(at + Vector3(0, 0.62, -z + 0.4), Vector3(0.26, 0.26, 0.06), Color(Art.c("bell_window"), GLASS), 8, 4, false)


static func _barrel(k: MeshKit, at: Vector3, wide: float, high: float, long: float, col: Color) -> void:
	var rows: Array[PackedVector3Array] = []
	for z: float in [-long / 2.0, long / 2.0]:
		var row: PackedVector3Array = []
		for i: int in 7:
			var a: float = PI * i / 6.0
			row.append(at + Vector3(-cos(a) * wide / 2.0, sin(a) * high, z))
		rows.append(row)
	rows.reverse()
	k.grid(rows, [col], false, false)
	for e: float in [-1.0, 1.0]:
		for i: int in range(1, 6):
			var r: PackedVector3Array = rows[0 if e > 0.0 else 1]
			if e > 0.0:
				k.tri(r[0], r[i + 1], r[i], col.darkened(0.2))
			else:
				k.tri(r[0], r[i], r[i + 1], col.darkened(0.2))


static func _smack(k: MeshKit, size: Array) -> void:
	var wood: Color = Color(Art.c("wood_light"), PLANK)
	k.box(Vector3(0, 0.5 + size[2] / 2.0, 2.0), Vector3(size[4], size[2], size[3]), Color(Art.c("hull_cream"), PLANK))
	k.box(Vector3(0, 0.56 + size[2], 2.0), Vector3(size[4] + 0.3, 0.12, size[3] + 0.3), Color(Art.c("bell_tar"), TILE))
	for s: float in [-1.0, 1.0]:
		window(k, Vector3(s * size[4] / 2.0, 1.2, 1.7), Vector3(s, 0, 0), 0.9, 0.4)
	k.cyl(Vector3(0, 0.4, -1.4), Vector3(0, 9.6, -1.0), 0.14, 0.07, wood, 6)
	k.cyl(Vector3(0, 2.5, -1.3), Vector3(0, 2.9, 4.6), 0.09, 0.06, wood, 5)
	# The furled sail hangs in five soft bundles.
	for i: int in 5:
		k.ball(Vector3(0, 2.92 + i * 0.04, -0.6 + i * 1.05), Vector3(0.2, 0.26, 0.62), Art.c("bell_canvas").darkened(0.05 * (i % 2)), 6, 4, false)
	var rope: Color = Art.c("bell_tar")
	for q: Vector3 in [Vector3(0, 1.3, -5.1), Vector3(-1.5, 0.8, 0.4), Vector3(1.5, 0.8, 0.4), Vector3(0, 0.9, 5.0)]:
		k.beam(Vector3(0, 9.0, -1.0), q, 0.035, 0.035, rope)


static func _barge(k: MeshKit, size: Array) -> void:
	_barrel(k, Vector3(0, 1.2, 1.6), size[4], size[2], size[3], Art.c("bell_canvas"))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (size[4] / 2.0 - 0.06), 0.85, 1.6), Vector3(0.12, 0.7, size[3]), Color(Art.c("wood"), PLANK))
	k.quad(Vector3(0.9, 0.55, -1.98), Vector3(-0.9, 0.55, -1.98), Vector3(-0.7, 2.3, -1.98), Vector3(0.7, 2.3, -1.98), Color(Art.c("bell_window"), GLASS))
	for i: int in 5:
		k.at(Vector3(-1.0 + (i % 3) * 1.0, 0.9 + (0.75 if i > 2 else 0.0), -3.9 + (i % 2) * 0.35), 0.2 * i)
		k.box(Vector3.ZERO, Vector3(0.85, 0.75, 0.8), Color(Art.c("wood_light" if i % 2 else "wood"), PLANK))
		k.pop()


static func launch(k: MeshKit) -> void:
	## The supply launch: open hold aft, wheelhouse forward, a working boat with fresh paint.
	_hull(k, 9.4, 3.3, Color(Art.c("teal"), PLANK), 7)
	k.box(Vector3(0, 1.45, -1.5), Vector3(1.9, 1.9, 1.9), Color(Art.c("hull_cream"), PLANK))
	k.box(Vector3(0, 2.46, -1.5), Vector3(2.3, 0.14, 2.3), Color(Art.c("bell_tar"), TILE))
	for t: Array in [[Vector3(0.96, 1.75, -1.5), Vector3.RIGHT], [Vector3(-0.96, 1.75, -1.5), Vector3.LEFT], [Vector3(0, 1.75, -2.46), Vector3.FORWARD]]:
		window(k, t[0], t[1], 1.1, 0.6)
	k.cyl(Vector3(0.6, 2.4, -0.9), Vector3(0.6, 3.6, -0.9), 0.15, 0.13, Color(Art.c("bell_tar"), 0.5), 7)
	k.cyl(Vector3(0, 2.4, -1.7), Vector3(0, 4.1, -1.7), 0.05, 0.04, Color(Art.c("wood"), PLANK), 5)
	k.ball(Vector3(0, 4.2, -1.7), Vector3(0.17, 0.2, 0.17), Color(Art.c("bell_window"), GLASS), 8, 5)


# The far town: a hull, a house block, a roof and one lit band for each boat

static func far(k: MeshKit, b: Dictionary, place: Transform3D) -> void:
	var size: Array = BellwakePlan.SIZE[b["kind"]]
	var t: Color = b["tint"]
	k.push(place)
	k.box(Vector3(0, 0.35, 0), Vector3(float(size[1]) * 0.86, 0.8, float(size[0]) * 0.9), _by(t, "hull_navy"), _by(t, "bell_deck"))
	if size[2] > 0.0:
		var h: float = 2.7 * (2 if b["kind"] == BellwakePlan.Kind.TALL else 1) if b["kind"] in [BellwakePlan.Kind.HOUSE, BellwakePlan.Kind.TALL] else float(size[2])
		var x: float = float(size[4]) / 2.0
		var z: float = float(size[3]) / 2.0
		k.box(Vector3(0, 0.5 + h / 2.0, 0.8), Vector3(x * 2.0, h, z * 2.0), _by(t, "hull_cream"))
		var peak: float = 0.5 + h + (1.7 if h > 2.5 else 0.5)
		k.box(Vector3(0, (0.5 + h + peak) / 2.0, 0.8), Vector3(x * 2.0 + 0.7, peak - h - 0.5, z * 2.0 + 0.6), _by(t, "bell_tar"), null, 0.35)
		var glass: Color = Color(Art.c("bell_hearth"), GLASS)
		for s: float in [-1.0, 1.0]:
			for f: int in (2 if h > 4.0 else 1):
				var y: float = 1.6 + f * 2.7
				var a: Vector3 = Vector3(s * (x + 0.03), y, 0.8 - z * 0.6)
				var c: Vector3 = Vector3(s * (x + 0.03), y, 0.8 + z * 0.6)
				if s > 0.0:
					k.quad(c, a, a + Vector3.UP * 0.7, c + Vector3.UP * 0.7, glass)
				else:
					k.quad(a, c, c + Vector3.UP * 0.7, a + Vector3.UP * 0.7, glass)
	if b["kind"] == BellwakePlan.Kind.SMACK:
		k.box(Vector3(0, 5.0, -1.2), Vector3(0.16, 9.0, 0.16), _by(t, "wood_light"))
	k.pop()


static func _by(tint: Color, id: String) -> Color:
	var c: Color = Art.c(id) * tint
	return Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0), 1.0)
