class_name BellTowerModel
## The landmark: four battered legs in the sea, an open belfry with a bell the size of a house, and a spire like
## stacked hulls. Behind it stands the trestle that carries the sorting hall. All coordinates are metres from the
## foot of the tower, y = 0 at the waterline.

const STONE: float = 0.8
const PLANK: float = 0.9
const TILE: float = 0.7
const BRASS: float = 0.5
const GLASS: float = 0.2


static func tower() -> MeshKit:
	var k: MeshKit = MeshKit.new(62)
	var stone: Color = Color(Art.c("bell_stone"), STONE)
	var timber: Color = Color(Art.c("bell_timber"), PLANK)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_leg(k, sx, sz, stone)
	# Arches tie the legs together at a third and at the top of the open bay.
	for turn: int in 4:
		k.push(Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3.ZERO))
		_arch(k, 12.0, 8.4, 11.6, stone)
		_arch(k, 11.4, 37.0, 42.6, stone.lightened(0.05))
		k.box(Vector3(0, 43.6, 11.2), Vector3(27.5, 2.0, 5.4), stone.lightened(0.10))
		k.box(Vector3(0, 44.9, 11.4), Vector3(29.0, 0.6, 6.4), timber)
		# Tall lit windows of the upper chamber.
		for i: int in 5:
			var x: float = -8.0 + i * 4.0
			k.box(Vector3(x, 50.0, 10.05), Vector3(2.5, 7.6, 0.3), timber)
			k.quad(Vector3(x - 0.9, 46.7, 10.25), Vector3(x + 0.9, 46.7, 10.25), Vector3(x + 0.9, 52.4, 10.25), Vector3(x - 0.9, 52.4, 10.25), Color(Art.c("bell_lantern"), GLASS))
			k.tri(Vector3(x - 0.9, 52.4, 10.25), Vector3(x + 0.9, 52.4, 10.25), Vector3(x, 53.6, 10.25), Color(Art.c("bell_lantern"), GLASS))
			k.box(Vector3(x, 50.0, 10.32), Vector3(0.12, 7.0, 0.08), timber)
			k.box(Vector3(x, 49.4, 10.32), Vector3(1.9, 0.12, 0.08), timber)
		k.box(Vector3(0, 57.2, 10.2), Vector3(23.0, 1.0, 3.4), timber)
		_corner_turret(k, Vector3(11.4, 45.0, 11.4))
		# A small boat hangs in davits on each side, in case the sea comes higher.
		k.push(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 47.6, 14.0)))
		k.box(Vector3.ZERO, Vector3(1.3, 0.7, 4.6), Color(Art.c("hull_rose"), PLANK), null, 1.25)
		k.pop()
		for x: float in [-1.8, 1.8]:
			k.beam(Vector3(x, 45.2, 12.4), Vector3(x, 49.8, 14.0), 0.18, 0.18, timber)
		k.pop()
	k.box(Vector3(0, 51.0, 0), Vector3(20.0, 12.0, 20.0), stone.lightened(0.04))
	# The headstock and wheel that carry the bell.
	k.box(Vector3(0, 40.4, 0), Vector3(24.0, 1.5, 1.7), timber)
	k.box(Vector3(0, 40.4, 0), Vector3(3.0, 1.9, 2.2), Color(Art.c("bell_bronze_dark"), BRASS))
	k.ring(Vector3(-8.6, 39.4, 0), Vector3.RIGHT, 2.9, 0.16, timber, 20, 5)
	for i: int in 6:
		var a: float = TAU * i / 6.0
		k.beam(Vector3(-8.6, 39.4, 0), Vector3(-8.6, 39.4 + sin(a) * 2.9, cos(a) * 2.9), 0.14, 0.14, timber)
	_spire(k)
	return k


static func _leg(k: MeshKit, sx: float, sz: float, stone: Color) -> void:
	## Six stacked courses that lean inwards, with a boat's fender of timber at the waterline.
	var up: float = -5.0
	for i: int in 9:
		var h: float = [6.4, 4.6, 5.2, 5.4, 5.4, 5.6, 5.6, 5.6, 5.4][i]
		var t: float = (up + 5.0) / 49.0
		var c: float = lerpf(12.0, 11.5, t)
		var w: float = lerpf(5.6, 4.3, t)
		k.box(Vector3(sx * c, up + h / 2.0, sz * c), Vector3(w, h - 0.25, w), stone.darkened(0.10 * (i % 2) + (0.3 if i == 0 else 0.0)), null, 0.965)
		k.box(Vector3(sx * c, up + h - 0.1, sz * c), Vector3(w + 0.35, 0.45, w + 0.35), stone.lightened(0.08))
		up += h
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(sx * 12.0 + d * 2.95, 0.6, sz * 12.0), Vector3(0.3, 3.4, 4.6), Color(Art.c("bell_tar"), PLANK))
	for q: float in [6.0, 19.5, 31.0]:
		k.box(Vector3(sx * 12.0, q, sz * 12.0 + sz * 2.75), Vector3(0.5, 0.95, 0.08), Color(Art.c("bell_window"), GLASS))


static func _arch(k: MeshKit, face: float, spring: float, top: float, stone: Color) -> void:
	var half: float = 9.7
	var n: int = 10
	for i: int in n:
		var a0: float = PI * i / n
		var a1: float = PI * (i + 1) / n
		var p: Array[Vector3] = []
		for z: float in [face + 1.6, face - 1.6]:
			p.append(Vector3(cos(a0) * half, spring + sin(a0) * (top - spring - 1.3), z))
			p.append(Vector3(cos(a1) * half, spring + sin(a1) * (top - spring - 1.3), z))
			p.append(Vector3(cos(a1) * half, top, z))
			p.append(Vector3(cos(a0) * half, top, z))
		var c: Color = stone.lightened(0.05 * (i % 2))
		k.quad(p[3], p[2], p[1], p[0], c)
		k.quad(p[4], p[5], p[6], p[7], c)
		k.quad(p[0], p[1], p[5], p[4], stone.darkened(0.2))
	k.box(Vector3(0, top + 0.2, face), Vector3(half * 2.0 + 0.6, 0.45, 3.7), stone.lightened(0.1))


static func _corner_turret(k: MeshKit, at: Vector3) -> void:
	k.at(at)
	k.lathe([Vector2(1.7, 0), Vector2(1.7, 5.4), Vector2(2.2, 5.7), Vector2(2.2, 6.2), Vector2(1.2, 8.8), Vector2(0.5, 11.6), Vector2(0.0, 14.5)], 8, [Color(Art.c("bell_stone"), STONE), Color(Art.c("bell_stone"), STONE), Color(Art.c("bell_timber"), PLANK), Color(Art.c("roof_b"), TILE)], false)
	for i: int in 4:
		k.push(Transform3D(Basis(Vector3.UP, PI / 2.0 * i + PI / 8.0), Vector3.ZERO))
		k.box(Vector3(0, 3.1, 1.6), Vector3(0.7, 2.1, 0.12), Color(Art.c("bell_window"), GLASS))
		k.pop()
	k.pop()


static func _spire(k: MeshKit) -> void:
	## Four overlapping skirts, each flared at the foot like a hull turned over.
	var roof: Color = Color(Art.c("roof_b"), TILE)
	var up: float = 57.6
	var half: float = 14.4
	for i: int in 4:
		var next: float = half * 0.62
		var h: float = 11.5 - i * 0.9
		var rows: Array[PackedVector3Array] = []
		for q: Vector2 in [Vector2(half, -0.7), Vector2(half * 0.93, 0.5), Vector2(lerpf(half, next, 0.62), h * 0.36), Vector2(next * 0.92, h * 0.72), Vector2(next * 0.78, h + 0.6)]:
			var r: float = q.x
			rows.append(PackedVector3Array([Vector3(r, up + q.y, r), Vector3(r, up + q.y, -r), Vector3(-r, up + q.y, -r), Vector3(-r, up + q.y, r)]))
		k.grid(rows, [roof.darkened(0.06 * i), roof, roof.lightened(0.05), roof.lightened(0.1)], true, false)
		k.quad(rows[0][3], rows[0][2], rows[0][1], rows[0][0], roof.darkened(0.4))
		for c: int in 4:
			for s: int in 4:
				k.beam(rows[s][c], rows[s + 1][c], 0.32, 0.26, Color(Art.c("hull_cream"), PLANK))
		# A dormer with a lamp on every side of the two lower skirts.
		if i < 3:
			for turn: int in 4:
				k.push(Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3(0, up + h * 0.42, lerpf(half, next, 0.62) + 0.1)))
				k.box(Vector3(0, 0, -0.4), Vector3(1.9 - i * 0.3, 2.2 - i * 0.3, 1.6), Color(Art.c("bell_timber"), PLANK))
				k.box(Vector3(0, -0.05, 0.42), Vector3(1.1 - i * 0.2, 1.4 - i * 0.2, 0.06), Color(Art.c("bell_window"), GLASS))
				k.pop()
		up += h
		half = next
	k.cyl(Vector3(0, up - 1.0, 0), Vector3(0, up + 7.0, 0), 0.34, 0.12, Color(Art.c("bell_bronze"), BRASS), 7)
	k.ball(Vector3(0, up + 1.8, 0), Vector3(1.15, 1.3, 1.15), Color(Art.c("bell_lantern"), GLASS), 10, 6)
	# The weathervane is a paper boat.
	k.at(Vector3(0, up + 6.4, 0), 0.7)
	k.sheet(Vector3(-2.2, 0.9, 0), Vector3(-1.2, -0.4, 0), Vector3(1.2, -0.4, 0), Vector3(2.2, 0.9, 0), Art.c("porcelain"))
	k.sheet(Vector3(-0.9, 0.4, 0.04), Vector3(0.9, 0.4, 0.04), Vector3(0, 2.3, 0.04), Vector3(0, 2.3, 0.04), Art.c("porcelain"))
	k.pop()


static func bell(r: float) -> MeshKit:
	## Hangs from y = 0. The mouth is at y = -13 for a radius of 6.5.
	var k: MeshKit = MeshKit.new(7)
	var c: Color = Color(Art.c("bell_bronze"), BRASS)
	var d: Color = Color(Art.c("bell_bronze_dark"), BRASS)
	var out: Array = [[1.0, -2.0], [0.96, -1.86], [0.80, -1.62], [0.66, -1.28], [0.57, -0.85], [0.53, -0.36], [0.47, -0.16], [0.30, -0.04], [0.0, 0.0]]
	var rows: Array = []
	for q: Array in out:
		rows.append(Vector2(q[0] * r, q[1] * r))
	k.lathe(rows, 28, [d, c, d, c, c, c, d, c, c], true)
	var inner: Array = []
	for i: int in range(out.size() - 2, -1, -1):
		inner.append(Vector2(out[i][0] * r * 0.93, out[i][1] * r - (0.0 if i == 0 else 0.1)))
	k.lathe(inner, 28, [d.lightened(0.12)], true)
	for y: float in [-0.44, -1.36, -1.72]:
		var w: float = 0.545 if y > -0.5 else (0.69 if y > -1.4 else 0.86)
		k.ring(Vector3(0, y * r, 0), Vector3.UP, w * r, 0.13, c.lightened(0.12), 28, 5)
	# Three notes run around the waist, cut as fish, bell and bird.
	for i: int in 9:
		var a: float = TAU * i / 9.0
		k.push(Transform3D(Basis(Vector3.UP, a), Vector3(0, -0.98 * r, 0)))
		k.push(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0, 0.60 * r)))
		Etch.draw(k, ["fish", "bell", "bird"][i % 3], 0.62, c.lightened(0.25))
		k.pop()
		k.pop()
	k.cyl(Vector3(0, -0.3 * r, 0), Vector3(0, -1.72 * r, 0), 0.16, 0.24, d, 7)
	k.ball(Vector3(0, -1.76 * r, 0), Vector3(0.95, 1.05, 0.95), d, 10, 7)
	k.box(Vector3(0, 0.4, 0), Vector3(1.6, 1.4, 1.0), d)
	return k


static func trestle(up: float) -> MeshKit:
	## Eight splayed legs, ring beams and crossed braces under the hall. Nothing rises above `up`.
	var k: MeshKit = MeshKit.new(5)
	var timber: Color = Color(Art.c("bell_timber"), PLANK)
	var iron: Color = Color(Art.c("bell_tar"), BRASS)
	var levels: Array = [[-5.0, 21.0], [12.0, 18.8], [27.0, 17.0], [up - 1.0, 15.6]]
	for i: int in 8:
		var a: float = TAU * (i + 0.5) / 8.0
		var b: float = TAU * (i + 1.5) / 8.0
		var d: Vector3 = Vector3(cos(a), 0, sin(a))
		var e: Vector3 = Vector3(cos(b), 0, sin(b))
		for l: int in 3:
			var p0: Vector3 = d * float(levels[l][1]) + Vector3.UP * float(levels[l][0])
			var p1: Vector3 = d * float(levels[l + 1][1]) + Vector3.UP * float(levels[l + 1][0])
			var q0: Vector3 = e * float(levels[l][1]) + Vector3.UP * float(levels[l][0])
			var q1: Vector3 = e * float(levels[l + 1][1]) + Vector3.UP * float(levels[l + 1][0])
			k.beam(p0, p1, 1.5 - l * 0.2, 1.5 - l * 0.2, timber.darkened(0.08 * (i % 2)))
			k.beam(p1, q1, 0.9, 1.1, timber.lightened(0.05))
			if (i + l) % 2 == 0:
				k.beam(p0.lerp(p1, 0.06), q1.lerp(q0, 0.06), 0.34, 0.34, iron)
				k.beam(q0.lerp(q1, 0.06), p1.lerp(p0, 0.06), 0.34, 0.34, iron)
	# The drum of outstanding copies bulges below the floor, one lit slot for every year.
	k.lathe([Vector2(0.6, up - 15.0), Vector2(6.0, up - 13.6), Vector2(11.6, up - 9.0), Vector2(13.6, up - 4.4), Vector2(14.6, up - 0.4)], 16, [Color(Art.c("bell_bronze_dark"), BRASS), Color(Art.c("bell_bronze"), BRASS)], false)
	for i: int in 16:
		k.push(Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 16.0), Vector3(0, up - 6.4, 12.62)))
		k.push(Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3.ZERO))
		k.box(Vector3.ZERO, Vector3(2.6, 0.42, 0.3), Color(Art.c("bell_window"), GLASS))
		k.pop()
		k.pop()
	return k
