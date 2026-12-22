class_name QuayFloor
## The laid stone of the town square and the market: a wind rose for the four seas, borders, and bands that
## tie the post office, the canal and the harbour together. Flat, a finger above the deck, and never in the way.

const LIFT: float = 0.018
const SQUARE: Vector3 = Vector3(9.5, -16.2, 3.0)

var _r: Region
var _k: MeshKit


static func lay(r: Region, k: MeshKit) -> void:
	var f: QuayFloor = QuayFloor.new()
	f._r = r
	f._k = k
	f._border(Rect2(-8.0, -26.2, 35.2, 48.4), 3.0)
	f._border(Rect2(-48.3, -14.1, 23.4, 44.2), 2.0)
	f._rose(SQUARE, 6.4)
	f._benches(8.3)
	var band: Color = Art.mat("path_edge", Art.BLOCK)
	# From the rose to the hall, to the canal, along the terrace and round to the houses.
	f._strip(Vector2(9.5, -9.6), Vector2(9.5, -7.2), 1.5, 3.0, band)
	f._strip(Vector2(-6.6, -16.2), Vector2(2.9, -16.2), 1.5, 3.0, band)
	f._strip(Vector2(16.1, -16.2), Vector2(25.8, -16.2), 1.5, 3.0, band)
	f._strip(Vector2(20.0, -15.4), Vector2(20.0, 20.8), 1.5, 3.0, band)
	# The market: three long bands with a round stone where they meet the walk to the pier.
	f._strip(Vector2(-37.0, -12.7), Vector2(-37.0, 28.7), 1.3, 2.0, band)
	f._strip(Vector2(-46.9, 12.0), Vector2(-26.3, 12.0), 1.3, 2.0, band)
	f._disc(Vector3(-37.0, 12.0, 2.0), [[0.0, 0.9, "path"], [0.9, 1.25, "slate"], [1.25, 2.3, "path"], [2.3, 2.7, "slate"]], 1.3)


func _stone(id: String, kind: float) -> Color:
	## Slate is walked on every day, so it has faded towards the stone around it.
	var c: Color = Art.c(id).lerp(Art.c("path_edge"), 0.34 if id == "slate" else 0.0)
	return Color(c, kind)


func _at(e: float, n: float, up: float, layer: float) -> Vector3:
	return _r.enu(e, n, up + LIFT * layer)


func _strip(a: Vector2, b: Vector2, wide: float, up: float, c: Color, layer: float = 0.7) -> void:
	var s: Vector2 = (b - a).normalized().orthogonal() * wide / 2.0
	_flat(PackedVector3Array([_at(a.x + s.x, a.y + s.y, up, layer), _at(b.x + s.x, b.y + s.y, up, layer), _at(b.x - s.x, b.y - s.y, up, layer), _at(a.x - s.x, a.y - s.y, up, layer)]), c)


func _flat(p: PackedVector3Array, c: Color) -> void:
	## A convex shape on the ground, facing up whichever way round it was given.
	for i: int in range(1, p.size() - 1):
		var up: bool = (p[i] - p[0]).cross(p[i + 1] - p[0]).y > 0.0
		if up:
			_k.tri(p[0], p[i], p[i + 1], c, false)
		else:
			_k.tri(p[0], p[i + 1], p[i], c, false)


func _border(area: Rect2, up: float) -> void:
	for row: Array in [[0.35, 0.55, "slate"], [1.15, 0.9, "path_edge"]]:
		var g: Rect2 = area.grow(-row[0] - row[1] / 2.0)
		var h: float = row[1] / 2.0
		var c: Color = _stone(row[2], Art.BLOCK)
		for n: float in [g.position.y, g.end.y]:
			_strip(Vector2(g.position.x - h, n), Vector2(g.end.x + h, n), row[1], up, c, 1.0)
		for e: float in [g.position.x, g.end.x]:
			_strip(Vector2(e, g.position.y + h), Vector2(e, g.end.y - h), row[1], up, c, 1.0)


func _disc(at: Vector3, rings: Array, layer: float) -> void:
	var seg: int = 40
	for ring: Array in rings:
		var c: Color = _stone(ring[2], Art.PAVING if ring[1] - ring[0] > 0.6 else Art.BLOCK)
		for i: int in seg:
			var a: Vector2 = Vector2.from_angle(TAU * i / seg)
			var b: Vector2 = Vector2.from_angle(TAU * (i + 1) / seg)
			var p: PackedVector3Array = [_at(at.x + a.x * ring[1], at.y + a.y * ring[1], at.z, layer), _at(at.x + b.x * ring[1], at.y + b.y * ring[1], at.z, layer), _at(at.x + b.x * ring[0], at.y + b.y * ring[0], at.z, layer)]
			if ring[0] > 0.0:
				p.append(_at(at.x + a.x * ring[0], at.y + a.y * ring[0], at.z, layer))
			_flat(p, c)


func _rose(at: Vector3, r: float) -> void:
	_disc(at, [[0.0, r * 0.80, "path"], [r * 0.80, r * 0.86, "slate"], [r * 0.86, r * 0.96, "cream"], [r * 0.96, r * 1.03, "slate"]], 1.3)
	# Eight points, each half in light stone and half in dark, as on old sea charts.
	for i: int in 16:
		var long: bool = i % 4 == 0
		if i % 2 == 1:
			continue
		var turn: float = TAU * i / 16.0
		var tip: Vector2 = Vector2.from_angle(turn) * r * (0.76 if long else 0.50)
		for side: float in [-1.0, 1.0]:
			var hip: Vector2 = Vector2.from_angle(turn + side * PI / 8.0) * r * 0.17
			var c: Color = Art.mat(("tile_teal" if long else "plum") if side > 0.0 else "cream", Art.PLASTER)
			var layer: float = 2.4 if long else 1.8
			_flat(PackedVector3Array([_at(at.x, at.y, at.z, layer), _at(at.x + hip.x, at.y + hip.y, at.z, layer), _at(at.x + tip.x, at.y + tip.y, at.z, layer)]), c)
	_disc(at, [[0.0, r * 0.05, "cream"], [r * 0.05, r * 0.075, "slate"]], 3.0)


func _benches(out: float) -> void:
	## Two curved stone seats look at the rose, with a flower tub at each end. The way from the post office stays open.
	for deg: float in [225.0, 315.0]:
		var mid: float = deg_to_rad(deg)
		for i: int in 5:
			var a: float = mid + (i - 2) * 0.115
			var at: Vector3 = _at(SQUARE.x + cos(a) * out, SQUARE.y + sin(a) * out, SQUARE.z, 0.0)
			_k.at(at, a - PI / 2.0)
			_k.box(Vector3(0, 0.44, 0), Vector3(1.02, 0.13, 0.62), _stone("cream", Art.BLOCK))
			if i % 2 == 0:
				_k.box(Vector3(0, 0.19, 0), Vector3(0.42, 0.38, 0.44), _stone("slate", Art.BLOCK))
			_k.pop()
			_r.solids.solid(at + Vector3.UP * 0.25, Vector3(1.0, 0.5, 0.6), Basis(Vector3.UP, a - PI / 2.0), false)
		for side: float in [-1.0, 1.0]:
			var b: float = mid + side * 0.36
			PropKit.flower_tub(_k, _at(SQUARE.x + cos(b) * out, SQUARE.y + sin(b) * out, SQUARE.z, 0.0))
