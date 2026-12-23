class_name CoverMap
extends RefCounted
## What grows where on one island: worn paths, open ridges, forest shade and grass. Also plans the trees,
## so the ground can be painted darker under them. Reads the island's block in data/dressing_*.json.

var terrain: Terrain
var spec: Dictionary
## r worn, g openness, b shade, a grass density, one per height sample.
var colours: PackedColorArray = []
## Metres to the nearest route, up to 14.
var route: PackedFloat32Array = []
## Tree spots: {at, size, turn, kind}.
var trees: Array[Dictionary] = []
var _n: int


func _init(t: Terrain) -> void:
	terrain = t
	spec = Dressing.block(t.area)
	_n = t.count
	route.resize(_n * _n)
	route.fill(14.0)
	for f: Dictionary in t.features():
		if f["t"] == "path":
			_wear_path(f["p"], float(f["w"]))
	for p: Dictionary in spec.get("paths", []):
		_wear_path(p["p"], float(p["w"]))
	for c: Array in spec.get("plazas", []):
		_wear_circle(Vector2(c[0], c[1]), float(c[2]))
	_paint()
	for r: Array in spec.get("bare", []):
		_clear_rect(r)
	for h: Array in spec.get("houses", []):
		_stand(Vector2(h[0], h[1]), deg_to_rad(h[2]), Vector2(h[3], h[4]) / 2.0)
	_plan_trees()
	for tree: Dictionary in trees:
		_shade(tree["at"], float(tree["size"]) * float(spec.get("shade_m", 4.0)))


func _cell_of(e: float, n: float) -> Vector2i:
	return Vector2i(clampi(roundi((e - terrain.east(0)) / terrain.cell), 0, _n - 1), clampi(roundi((terrain.north(0) - n) / terrain.cell), 0, _n - 1))


func _wear_path(pts: Array, width: float) -> void:
	for k: int in pts.size() - 1:
		var a: Vector2 = Vector2(pts[k][0], pts[k][1])
		var b: Vector2 = Vector2(pts[k + 1][0], pts[k + 1][1])
		var reach: float = width + 13.0
		var lo: Vector2i = _cell_of(minf(a.x, b.x) - reach, maxf(a.y, b.y) + reach)
		var hi: Vector2i = _cell_of(maxf(a.x, b.x) + reach, minf(a.y, b.y) - reach)
		var d: Vector2 = b - a
		var len2: float = maxf(d.length_squared(), 0.01)
		for j: int in range(lo.y, hi.y + 1):
			var north: float = terrain.north(j)
			for i: int in range(lo.x, hi.x + 1):
				var p: Vector2 = Vector2(terrain.east(i), north)
				var t: float = clampf((p - a).dot(d) / len2, 0.0, 1.0)
				var m: float = p.distance_to(a + d * t) - width * 0.55
				var at: int = j * _n + i
				if m < route[at]:
					route[at] = m


func _wear_circle(c: Vector2, r: float) -> void:
	var lo: Vector2i = _cell_of(c.x - r - 13.0, c.y + r + 13.0)
	var hi: Vector2i = _cell_of(c.x + r + 13.0, c.y - r - 13.0)
	for j: int in range(lo.y, hi.y + 1):
		for i: int in range(lo.x, hi.x + 1):
			var m: float = c.distance_to(Vector2(terrain.east(i), terrain.north(j))) - r
			var at: int = j * _n + i
			if m < route[at]:
				route[at] = m


func _paint() -> void:
	var lush: float = spec.get("grass", 1.0)
	colours.resize(_n * _n)
	var h: PackedFloat32Array = terrain.heights
	var cell: float = terrain.cell
	for j: int in _n:
		var up: int = maxi(j - 2, 0) * _n
		var down: int = mini(j + 2, _n - 1) * _n
		var row: int = j * _n
		for i: int in _n:
			var y: float = h[row + i]
			if y < -1.0:
				colours[row + i] = Color(0, 0.5, 0, 0)
				continue
			var l: float = h[row + maxi(i - 2, 0)]
			var r: float = h[row + mini(i + 2, _n - 1)]
			var u: float = h[up + i]
			var d: float = h[down + i]
			var slope: float = (absf(l - r) + absf(u - d)) / (4.0 * cell)
			var worn: float = clampf(0.9 - route[row + i] * 0.45, 0.0, 1.0)
			var open: float = clampf(0.5 + (y - (l + r + u + d) * 0.25) * 0.28, 0.0, 1.0)
			var grass: float = clampf((y - 0.95) * 1.6, 0.0, 1.0) * clampf(2.4 - slope * 3.0, 0.0, 1.0) * clampf(1.25 - worn * 2.2, 0.0, 1.0) * lush
			colours[row + i] = Color(worn, open, 0.0, grass)


func _clear_rect(r: Array) -> void:
	## Nothing grows through floors. [west, south, east, north]
	var lo: Vector2i = _cell_of(r[0], r[3])
	var hi: Vector2i = _cell_of(r[2], r[1])
	for j: int in range(lo.y, hi.y + 1):
		for i: int in range(lo.x, hi.x + 1):
			colours[j * _n + i].a = 0.0
			route[j * _n + i] = minf(route[j * _n + i], 0.0)


func _stand(c: Vector2, yaw: float, half: Vector2) -> void:
	## Less sky reaches the ground beside a wall. No one treads close to it, so low tufts keep their hold there.
	var reach: float = half.length() + 2.6
	var lo: Vector2i = _cell_of(c.x - reach, c.y + reach)
	var hi: Vector2i = _cell_of(c.x + reach, c.y - reach)
	for j: int in range(lo.y, hi.y + 1):
		for i: int in range(lo.x, hi.x + 1):
			var p: Vector2 = (Vector2(terrain.east(i), terrain.north(j)) - c).rotated(-yaw).abs() - half
			var near: float = 1.0 - clampf(p.max(Vector2.ZERO).length() / 2.6, 0.0, 1.0)
			if near > 0.0:
				var k: int = j * _n + i
				colours[k].g *= 1.0 - 0.75 * near * near
				if colours[k].a > 0.0:
					colours[k].a = maxf(colours[k].a * (1.0 - 0.5 * near), 0.5 * near)
					colours[k].r *= 1.0 - 0.6 * near


func _shade(at: Vector3, r: float) -> void:
	var e: Vector3 = Geo.from_world(at - Data.origin(terrain.area))
	var lo: Vector2i = _cell_of(e.x - r, e.y + r)
	var hi: Vector2i = _cell_of(e.x + r, e.y - r)
	for j: int in range(lo.y, hi.y + 1):
		for i: int in range(lo.x, hi.x + 1):
			var d: float = Vector2(terrain.east(i) - e.x, terrain.north(j) - e.y).length() / r
			if d < 1.0:
				var k: int = j * _n + i
				colours[k].b = minf(1.0, colours[k].b + (1.0 - d * d) * 0.65)


func _plan_trees() -> void:
	var g: Dictionary = spec.get("grove", {})
	if not g.is_empty():
		_grow(g)
	for q: Array in spec.get("trees", []):
		var at: Vector3 = Data.origin(terrain.area) + Geo.to_world(q[0], q[1])
		at.y = terrain.height_at(at)
		trees.append({"at": at, "size": float(q[2]), "turn": float(q[0]) * 1.7, "kind": int(q[3])})


func _grow(g: Dictionary) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(g["seed"])
	var step: float = g["spacing_m"]
	var half: float = terrain.half - 8.0
	var mid: Vector3 = Geo.from_world(terrain.centre - Data.origin(terrain.area))
	var n: int = int(half * 2.0 / step)
	for j: int in n:
		for i: int in n:
			var e: float = mid.x - half + (i + rng.randf()) * step
			var v: float = mid.y - half + (j + rng.randf()) * step
			var roll: float = rng.randf()
			var size: float = rng.randf_range(g["size"][0], g["size"][1])
			var turn: float = rng.randf() * TAU
			var kind: int = rng.randi() % int(g["kinds"])
			var c: Vector2i = _cell_of(e, v)
			var k: int = c.y * _n + c.x
			var y: float = terrain.heights[k]
			if roll > float(g["fill"]) or y < float(g["low"]) or y > float(g["high"]) or route[k] < float(g["clear_m"]) * size:
				continue
			if _kept_clear(e, v):
				continue
			var at: Vector3 = Data.origin(terrain.area) + Geo.to_world(e, v)
			at.y = terrain.height_at(at)
			if terrain.slope_at(at) > 27.0:
				continue
			trees.append({"at": at, "size": size, "turn": turn, "kind": kind})


func _kept_clear(e: float, n: float) -> bool:
	for c: Array in spec.get("clearings", []):
		if Vector2(e - c[0], n - c[1]).length() < float(c[2]):
			return true
	for v: Array in spec.get("vistas", []):
		# A view cone from one point towards another, so a landmark stays in sight.
		var a: Vector2 = Vector2(v[0], v[1])
		var d: Vector2 = Vector2(v[2], v[3]) - a
		var t: float = (Vector2(e, n) - a).dot(d) / d.length_squared()
		if t > 0.0 and t < 1.0 and Vector2(e, n).distance_to(a + d * t) < lerpf(float(v[4]), float(v[5]), t):
			return true
	return false


func route_distance(at: Vector3) -> float:
	var e: Vector3 = Geo.from_world(at - Data.origin(terrain.area))
	var c: Vector2i = _cell_of(e.x, e.y)
	return route[c.y * _n + c.x]


func texture() -> ImageTexture:
	var img: Image = Image.create_from_data(_n, _n, false, Image.FORMAT_RGBAF, colours.to_byte_array())
	img.convert(Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(img)
