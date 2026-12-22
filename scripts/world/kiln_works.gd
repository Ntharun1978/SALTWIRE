class_name KilnWorks
extends RefCounted
## The buildings of Kiln Sound with their collision: pier, workshop, salt barges, stepping stones, gallery, bowl rooms, chamber.

const BARGES: Array[Array] = [[Vector2(-8, -73), 1.62], [Vector2(8, -71.5), 1.35], [Vector2(20.5, -61.5), 0.7], [Vector2(28.6, -45), 0.22], [Vector2(24.5, -28), -0.75]]
const BARGE_LENGTH: float = 13.0
const BARGE_LIFT: float = 4.5
## Glass spilled across the barge path: middle, turn and length along the path.
const POOLS: Array[Array] = [[Vector2(0, -72.6), 1.5, 3.2], [Vector2(14.6, -66.4), 1.0, 3.6], [Vector2(25.4, -53), 0.46, 4.6], [Vector2(27.6, -36.4), -0.25, 4.4]]
const GALLERY: Array[Vector2] = [Vector2(-104, -167.6), Vector2(-84, -166), Vector2(-62, -162), Vector2(-38, -132), Vector2(-36, -101)]
## East and north limits of the workshop floor.
const SHOP: Rect2 = Rect2(-44, -51, 16, 13)
const SHOP_FLOOR: float = 9.06

var region: RegionKiln
var s: Solids
## Stepping stones, bottom to top, and the lowest one Iri can stand on.
var stones: Array[Vector3] = []


func _init(of: RegionKiln) -> void:
	region = of
	s = of.solids


func e(east: float, north: float, up: float) -> Vector3:
	return region.enu(east, north, up)


func build() -> void:
	_pier()
	_workshop()
	_barges()
	_stones()
	_gallery()
	_yard()
	_bowl_room()
	_nursery()
	_chamber()
	_rim_steps()


func _pier() -> void:
	var wood: Color = Art.c("wood_light")
	s.plank(e(-135, -164.5, 1.98), e(-140, -170, 1.02), 4.0, wood)
	s.plank(e(-139.6, -169.5, 1.0), e(-148.4, -180.0, 1.0), 4.0, wood, 0.5)
	for q: Vector2 in [Vector2(-142.4, -170.4), Vector2(-139.6, -172.8), Vector2(-149.6, -178.8), Vector2(-146.8, -181.2)]:
		var at: Vector3 = e(q.x, q.y, -2.5)
		s.pillar(at, 4.6, 0.26)
		s.kit.cyl(at, at + Vector3.UP * 4.6, 0.26, 0.22, Art.c("wood_dark"), 7)
		s.kit.ball(at + Vector3.UP * 4.65, Vector3(0.3, 0.14, 0.3), Art.c("cobalt"), 8, 4)


# Workshop

func _wall(a: Vector2, b: Vector2, base: float, height: float, col: Color, thick: float = 0.4) -> void:
	var from: Vector3 = e(a.x, a.y, base)
	var to: Vector3 = e(b.x, b.y, base)
	var d: Vector3 = to - from
	s.block((from + to) / 2.0 + Vector3.UP * height / 2.0, Vector3(thick, height, d.length()), col, atan2(d.x, d.z), false)


func _workshop() -> void:
	var f: float = SHOP_FLOOR
	var brick: Color = Art.mat("brick", Art.BLOCK)
	var plaster: Color = Art.mat("plaster", Art.PLASTER)
	var mid: Vector3 = e(-36, -44.5, 0)
	s.block(mid + Vector3.UP * (f - 3.6), Vector3(16.6, 7.2, 13.6), Art.c("basalt_light"), 0.0, false, Art.c("wood_light").darkened(0.1))
	# The window side: a sill, a lintel and two piers around a wide pane.
	for w: Array in [[-44.0, -36.8, 0.0, 4.2], [-32.2, -28.0, 0.0, 4.2], [-36.8, -32.2, 0.0, 0.85], [-36.8, -32.2, 3.2, 1.0]]:
		_wall(Vector2(w[0], -38), Vector2(w[1], -38), f + w[2], w[3], plaster if w[2] < 0.1 and w[3] > 2.0 else brick)
	_wall(Vector2(-44, -51), Vector2(-44, -38), f, 4.2, brick)
	for w: Array in [[-51.0, -44.0, 0.0, 4.2], [-40.6, -38.0, 0.0, 4.2], [-44.0, -40.6, 3.0, 1.2]]:
		_wall(Vector2(-28, w[0]), Vector2(-28, w[1]), f + w[2], w[3], plaster if w[2] < 0.1 else brick)
	for w: Array in [[-44.0, -31.1, 0.0, 4.2], [-28.9, -28.0, 0.0, 4.2], [-31.1, -28.9, 2.7, 1.5]]:
		_wall(Vector2(w[0], -51), Vector2(w[1], -51), f + w[2], w[3], brick)
	# Two roof slopes along the length, with a glass strip left open between them.
	for side: float in [-1.0, 1.0]:
		var low: Vector3 = e(-36, -44.5 - side * 7.6, f + 3.9)
		var high: Vector3 = e(-36, -44.5 - side * 0.7, f + 7.0)
		s.plank(low, high, 18.0, Art.mat("slate_dark", Art.TILE), 0.3)
	for x: float in [-43.8, -28.2]:
		for side: float in [-1.0, 1.0]:
			var a: Vector3 = e(x, -44.5 - side * 6.5, f + 4.2)
			var b: Vector3 = e(x, -44.5, f + 6.9)
			var c: Vector3 = e(x, -44.5, f + 4.2)
			s.kit.sheet(a, c, b, b, plaster)
	# The way down to the back yard.
	s.plank(e(-30, -51.2, f), e(-30.6, -61.2, 4.02), 2.6, Art.c("wood"), 0.3)
	# The old furnace against the west wall.
	s.block(e(-42.6, -45.5, f + 0.8), Vector3(2.0, 1.6, 3.0), Art.mat("brick_dark", Art.BLOCK), 0.0, false)
	s.solid(e(-36, -45, f + 0.4), Vector3(2.4, 0.8, 1.4), Basis.IDENTITY, false)


# The two walking routes

func _barges() -> void:
	for i: int in BARGES.size():
		var q: Vector2 = BARGES[i][0]
		var yaw: float = BARGES[i][1]
		var foot: Vector3 = region.on_ground(q.x, q.y)
		s.kit.push(Transform3D(Basis(Vector3.UP, yaw), foot + Vector3.UP * BARGE_LIFT))
		KilnParts.barge(s.kit, BARGE_LENGTH, 5.6)
		s.kit.pop()
		var turn: Basis = Basis(Vector3.UP, yaw)
		s.solid(foot + Vector3.UP * (BARGE_LIFT + 0.9), Vector3(5.2, 1.7, BARGE_LENGTH), turn, false)
		for x: float in [-3.1, 3.1]:
			for z: float in [-4.2, 4.2]:
				var at: Vector3 = foot + turn * Vector3(x, 0, z)
				at.y = region.terrain.height_at(at) - 0.4
				var top: float = foot.y + BARGE_LIFT + 0.9
				s.pillar(at, top - at.y, 0.24)
				s.kit.cyl(at, Vector3(at.x, top, at.z), 0.26, 0.2, Art.c("wood_dark"), 6)
		for z: float in [-4.2, 4.2]:
			var a: Vector3 = foot + turn * Vector3(-3.3, BARGE_LIFT - 0.02, z)
			var b: Vector3 = foot + turn * Vector3(3.3, BARGE_LIFT - 0.02, z)
			s.kit.beam(a, b, 0.34, 0.3, Art.c("wood"))


func _stones() -> void:
	## Basalt columns that stand clear of the molten river.
	var path: Array[Vector2] = [Vector2(-80.5, -50), Vector2(-83.5, -47), Vector2(-83.5, -36), Vector2(-79.6, -20), Vector2(-75.4, -6), Vector2(-71.6, 0.5)]
	var curve: Curve2D = Curve2D.new()
	for q: Vector2 in path:
		curve.add_point(q)
	var n: int = 17
	for i: int in n:
		var q: Vector2 = curve.sample_baked(curve.get_baked_length() * i / (n - 1))
		if i > 1 and i < n - 2:
			q.x += 0.9 if i % 2 else -0.9
		var ground: Vector3 = region.on_ground(q.x, q.y)
		var top: float = ground.y + 0.75
		var r: float = 1.32 if i % 3 else 1.55
		KilnParts.hex(s.kit, ground - Vector3.UP * 1.5, top - ground.y + 1.5, r, Art.c("basalt"), i * 0.7, Art.c("tile_dark"))
		s.pillar(ground - Vector3.UP * 1.5, top - ground.y + 1.5, r * 0.94)
		stones.append(Vector3(ground.x, top, ground.z))


func _gallery() -> void:
	## A roofed cart way round the flats. Its gate is a lever away.
	var curve: Curve2D = Curve2D.new()
	for q: Vector2 in GALLERY:
		curve.add_point(q)
	var full: float = curve.get_baked_length()
	var n: int = int(full / 5.5)
	var last: Vector3 = Vector3.ZERO
	var from: Vector2 = Vector2.ZERO
	for i: int in n + 1:
		var q: Vector2 = curve.sample_baked(full * i / n)
		var ahead: Vector2 = (curve.sample_baked(minf(full * i / n + 1.0, full)) - curve.sample_baked(maxf(full * i / n - 1.0, 0.0))).normalized()
		var side: Vector2 = ahead.orthogonal()
		var foot: Vector3 = region.on_ground(q.x, q.y)
		for d: float in [-2.5, 2.5]:
			var at: Vector3 = region.on_ground(q.x + side.x * d, q.y + side.y * d, -0.4)
			s.pillar(at, 4.4, 0.24)
			s.kit.box(at + Vector3.UP * 2.2, Vector3(0.46, 4.4, 0.46), Art.c("basalt_light"), null, 0.8)
		var top: Vector3 = foot + Vector3.UP * 3.9
		if i > 0:
			for d: float in [-2.7, 2.7]:
				var a: Vector2 = from + side * d
				var b: Vector2 = q + side * d
				_wall(a, b, foot.y - 0.8, 2.9, Art.mat("brick_dark", Art.BLOCK), 0.3)
		from = q
		if i > 0 and i % 7 != 4:
			s.plank(last, top, 6.2, Art.mat("roof_b", Art.TILE) if i % 2 else Art.mat("roof_b", Art.TILE).darkened(0.1), 0.2)
		last = top


# Upper works

func _yard() -> void:
	## Where the hares play: a raked circle of sand, a cold tiled wall and low basalt round the edge.
	var c: Vector3 = region.pt("MB_ARENA")
	for i: int in 26:
		var a: float = TAU * i / 26.0
		var deg: float = rad_to_deg(a)
		if absf(angle_difference(a, deg_to_rad(212))) < 0.3 or absf(angle_difference(a, deg_to_rad(52))) < 0.26 or absf(angle_difference(a, PI / 2.0)) < 0.34:
			continue
		var h: float = 0.8 + 0.9 * absf(sin(deg * 0.31))
		var at: Vector3 = c + Vector3(cos(a), 0, -sin(a)) * 15.6
		KilnParts.hex(s.kit, at - Vector3.UP * 1.0, h + 1.0, 1.5 + 0.35 * sin(deg), Art.c("basalt").lerp(Art.c("basalt_light"), 0.3 * (i % 3)), a)
		# Basalt never stands alone: shorter columns lean on the outside of each tall one.
		for j: int in 3:
			var b: float = a + (j - 1) * 0.085
			var foot: Vector3 = c + Vector3(cos(b), 0, -sin(b)) * (17.3 + 0.5 * absf(sin(deg + j * 2.1)))
			foot.y = region.terrain.height_at(foot) - 0.8
			var tall: float = 1.05 + h * (0.35 + 0.4 * absf(sin(deg * 0.7 + j * 1.9)))
			s.pillar(foot, tall, 0.68)
			KilnParts.hex(s.kit, foot, tall, 0.72, Art.c("basalt").lerp(Art.c("basalt_light"), 0.45 * absf(cos(deg + j))), a + 0.4 * j, Art.c("moss" if (i + j) % 4 == 0 else "basalt_light"))
		s.pillar(at - Vector3.UP * 1.0, h + 1.0, 1.4)
	_yard_kerb(c)
	var wall: Vector3 = region.pt("COLD_WALL") + Vector3(0, 0, -0.9)
	s.block(wall + Vector3.UP * 2.6, Vector3(9.4, 5.2, 0.9), Art.c("tile_dark"), 0.0, false)
	_cold_tiles(wall)


func _yard_kerb(c: Vector3) -> void:
	## Two rows of brick on edge keep the sand in.
	var seg: int = 56
	for row: Array in [[13.7, 14.25, "brick"], [14.25, 14.55, "brick_dark"]]:
		for i: int in seg:
			var p: PackedVector3Array = []
			for q: Array in [[row[0], i], [row[1], i], [row[1], i + 1], [row[0], i + 1]]:
				var a: float = TAU * q[1] / seg
				var at: Vector3 = c + Vector3(cos(a), 0, -sin(a)) * q[0]
				at.y = maxf(region.terrain.height_at(at), c.y) + 0.04
				p.append(at)
			s.kit.quad(p[0], p[1], p[2], p[3], Art.mat(row[2], Art.BLOCK))


func _cold_tiles(wall: Vector3) -> void:
	## A glazed panel between brick piers, under a little roof. The kiln's best blues, laid in crossed diamonds.
	var k: MeshKit = s.kit
	var brick: Color = Art.mat("brick_dark", Art.BLOCK)
	for x: float in [-4.95, 4.95]:
		k.box(wall + Vector3(x, 2.75, 0), Vector3(0.9, 5.7, 1.3), brick)
		k.box(wall + Vector3(x, 5.75, 0), Vector3(1.2, 0.3, 1.6), Art.c("basalt_light"))
	k.box(wall + Vector3(0, 0.2, 0), Vector3(9.0, 0.5, 1.15), Art.mat("basalt_light", Art.BLOCK))
	k.push(Transform3D(Basis.IDENTITY, wall + Vector3.UP * 5.3))
	TownKit.gable_roof(k, Vector3.ZERO, 10.6, 1.5, 0.75, 0.25, Art.mat("slate_dark", Art.TILE))
	k.pop()
	var across: int = 18
	var up: int = 9
	var size: float = 9.0 / across
	for face: float in [-1.0, 1.0]:
		for i: int in across:
			for j: int in up:
				var edge: bool = j == 0 or j == up - 1
				var star: bool = (i % 6 + j) % 6 == 3 or (i % 6 - j + 12) % 6 == 3
				var c: Color = Art.c("cobalt") if edge else Art.c("glass_blue") if star else Art.c("tile_dark").lerp(Art.c("slate"), 0.18 * float((i * 7 + j * 5) % 4))
				var at: Vector3 = wall + Vector3((i - across / 2.0 + 0.5) * size, 0.72 + j * size, face * 0.462)
				var h: Vector3 = Vector3(size * 0.46 * face, 0, 0)
				var v: Vector3 = Vector3(0, size * 0.46, 0)
				k.quad(at - h - v, at + h - v, at + h + v, at - h + v, c)


func _bowl_room() -> void:
	## An open hall. The far wall holds the empty window.
	var c: Vector3 = region.pt("BOWLS")
	var dark: Color = Art.c("wood_dark")
	for x: float in [-6.2, 6.2]:
		for z: float in [-7.6, 0.0, 7.6]:
			s.pillar(c + Vector3(x, -0.3, z), 5.4, 0.3)
			s.kit.box(c + Vector3(x, 2.4, z), Vector3(0.5, 5.4, 0.5), dark)
	for side: float in [-1.0, 1.0]:
		s.plank(c + Vector3(side * 7.6, 4.7, 0), c + Vector3(side * 0.5, 7.4, 0), 18.0, Art.mat("slate_dark", Art.TILE), 0.3)
	var w: Vector3 = region.pt("EMPTY_WINDOW") + Vector3(0, 0, -0.7)
	for part: Array in [[Vector3(-3.3, 2.0, 0), Vector3(1.8, 4.0, 0.5)], [Vector3(3.3, 2.0, 0), Vector3(1.8, 4.0, 0.5)], [Vector3(0, 0.45, 0), Vector3(4.9, 0.9, 0.5)], [Vector3(0, 3.75, 0), Vector3(4.9, 0.5, 0.5)]]:
		s.block(w + part[0], part[1], Art.mat("plaster", Art.PLASTER), 0.0, false)


func _nursery() -> void:
	## A round-shouldered little house, open to the west, with a clean ceiling.
	var c: Vector3 = region.pt("NURSERY")
	var wall: Color = Art.mat("plaster_b", Art.PLASTER)
	s.block(c + Vector3(3.6, 1.9, 0), Vector3(0.4, 3.8, 7.6), wall, 0.0, false)
	for z: float in [-3.8, 3.8]:
		s.block(c + Vector3(0, 1.9, z), Vector3(7.6, 3.8, 0.4), wall, 0.0, false)
	for z: float in [-2.9, 2.9]:
		s.block(c + Vector3(-3.6, 1.9, z), Vector3(0.4, 3.8, 1.8), wall, 0.0, false)
	s.block(c + Vector3(-3.6, 3.4, 0), Vector3(0.4, 0.8, 4.0), wall, 0.0, false)
	s.block(c + Vector3(0, 3.95, 0), Vector3(8.4, 0.3, 8.4), Art.c("paper"), 0.0, false, Art.c("slate"))


func _chamber() -> void:
	## Twelve brick piers round a turntable. The north-east wall is whole, so the furnace light can play on it.
	var c: Vector3 = region.pt("GB_ARENA")
	for i: int in 14:
		var a: float = TAU * i / 14.0
		if absf(angle_difference(a, deg_to_rad(196))) < 0.3 or absf(angle_difference(a, deg_to_rad(157))) < 0.3:
			continue
		var at: Vector3 = c + Vector3(cos(a), 0, -sin(a)) * 18.2
		s.pillar(at - Vector3.UP * 0.5, 9.0, 1.1)
		for j: int in 6:
			s.kit.push(Transform3D(Basis(Vector3.UP, a), at + Vector3.UP * (0.7 + j * 1.45)))
			s.kit.box(Vector3.ZERO, Vector3(2.1 - 0.12 * j, 1.4, 2.3 - 0.1 * j), Art.mat("brick", Art.BLOCK) if j % 2 else Art.mat("brick_dark", Art.BLOCK))
			s.kit.pop()
	for i: int in 9:
		var a: float = deg_to_rad(-28.0 + i * 14.0)
		var at: Vector3 = c + Vector3(cos(a), 0, -sin(a)) * 19.6
		s.block(at + Vector3.UP * 4.4, Vector3(0.9, 9.6, 5.0), Art.mat("brick_dark", Art.BLOCK).lightened(0.04 * (i % 2)), a, false)
	for i: int in 26:
		var a: float = TAU * i / 26.0
		if absf(angle_difference(a, deg_to_rad(196))) < 0.26 or absf(angle_difference(a, deg_to_rad(157))) < 0.26:
			continue
		s.block(c + Vector3(cos(a), 0, -sin(a)) * 18.4 + Vector3.UP * 0.5, Vector3(0.7, 1.2, 4.6), Art.mat("brick", Art.BLOCK), a, false)
	# Flanks for the three gates.
	for g: Array in [["CART_GATE", -0.85, 5.0], ["WEIR", 1.35, 6.0], ["UPPER_GATE", 1.0, 5.0]]:
		var at: Vector3 = region.site(g[0])
		var along: Vector3 = Basis(Vector3.UP, g[1]) * Vector3.BACK
		for d: float in [-1.0, 1.0]:
			s.block(at + along * d * g[2] + Vector3.UP * 1.6, Vector3(1.6, 6.4, 2.6), Art.c("basalt_light"), g[1], false)


func _rim_steps() -> void:
	## Three ledges to the kiln rim. Each is one Heatstep above the last.
	for id: String in ["HEAT_2", "HEAT_3"]:
		var top: Vector3 = region.pt(id)
		KilnParts.hex(s.kit, top - Vector3.UP * 9.0, 9.0, 2.5, Art.c("basalt"), 0.3, Art.c("tile_dark"))
		s.pillar(top - Vector3.UP * 9.0, 9.0, 2.35)
