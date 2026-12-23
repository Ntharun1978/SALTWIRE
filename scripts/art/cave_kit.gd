class_name CaveKit
## Rooms under the reef: faceted vaults with holes for daylight, basalt columns, light shafts and tide pools.
## Room shapes use the same circle, rect and path entries as the terrain, in metres east and north.

const CELL: float = 2.0


static func depth(shape: Dictionary, e: float, n: float) -> float:
	## Distance outside the room's edge. Negative inside.
	var p: Vector2 = Vector2(e, n)
	match shape["t"]:
		"circle": return p.distance_to(Vector2(shape["c"][0], shape["c"][1])) - float(shape["r"])
		"rect":
			var mid: Vector2 = Vector2(shape["r"][0] + shape["r"][2], shape["r"][1] + shape["r"][3]) / 2.0
			var half: Vector2 = Vector2(shape["r"][2] - shape["r"][0], shape["r"][3] - shape["r"][1]) / 2.0
			var q: Vector2 = (p - mid).abs() - half
			return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0)
	var best: float = INF
	for i: int in shape["p"].size() - 1:
		var a: Vector2 = Vector2(shape["p"][i][0], shape["p"][i][1])
		var b: Vector2 = Vector2(shape["p"][i + 1][0], shape["p"][i + 1][1])
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best - float(shape["w"])


static func bounds(shape: Dictionary, pad: float) -> Rect2:
	var r: Rect2
	match shape["t"]:
		"circle": r = Rect2(shape["c"][0] - shape["r"], shape["c"][1] - shape["r"], shape["r"] * 2.0, shape["r"] * 2.0)
		"rect": r = Rect2(shape["r"][0], shape["r"][1], shape["r"][2] - shape["r"][0], shape["r"][3] - shape["r"][1])
		_:
			r = Rect2(shape["p"][0][0], shape["p"][0][1], 0, 0)
			for q: Array in shape["p"]:
				r = r.expand(Vector2(q[0], q[1]))
			r = r.grow(shape["w"])
	return r.grow(pad)


static func vault(k: MeshKit, shape: Dictionary, spring: float, crown: float, top: float, span: float, holes: Array = [], pad: float = 2.6) -> void:
	## A rock ceiling. It springs from the walls at `spring`, reaches `crown` at `span` metres from them,
	## and has a flat upper side at `top`. Holes are [east, north, radius].
	var rock: Color = Art.mat("reef_light", Art.ROCK)
	var dark: Color = Art.mat("reef", Art.ROCK)
	var box: Rect2 = bounds(shape, pad)
	var i0: int = floori(box.position.x / CELL)
	var i1: int = ceili(box.end.x / CELL)
	var j0: int = floori(box.position.y / CELL)
	var j1: int = ceili(box.end.y / CELL)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 41
	noise.frequency = 0.11
	var under: Callable = func(i: int, j: int) -> Vector3:
		var e: float = i * CELL
		var n: float = j * CELL
		var inside: float = clampf(-depth(shape, e, n) / span, 0.0, 1.0)
		var y: float = lerpf(spring, crown, sqrt(inside * (2.0 - inside)))
		y += noise.get_noise_2d(e, n) * 1.5 - absf(noise.get_noise_2d(e * 3.0, n * 3.0)) * 1.1
		return Geo.to_world(e + noise.get_noise_2d(n, e) * 0.9, n + noise.get_noise_2d(e, n + 90.0) * 0.9, minf(y, top - 0.6))
	var over: Callable = func(i: int, j: int) -> Vector3:
		return Geo.to_world(i * CELL, j * CELL, top + noise.get_noise_2d(i * 5.0, j * 5.0) * 1.6)
	var open: Callable = func(i: int, j: int) -> bool:
		## True where there is rock.
		var c: Vector2 = Vector2(i + 0.5, j + 0.5) * CELL
		if depth(shape, c.x, c.y) > pad:
			return false
		return not holes.any(func(h: Array) -> bool: return c.distance_to(Vector2(h[0], h[1])) < float(h[2]))
	for i: int in range(i0, i1):
		for j: int in range(j0, j1):
			if not open.call(i, j):
				continue
			var a: Vector3 = under.call(i, j)
			var b: Vector3 = under.call(i + 1, j)
			var c: Vector3 = under.call(i + 1, j + 1)
			var d: Vector3 = under.call(i, j + 1)
			var tint: Color = rock.lerp(dark, 0.55 + 0.4 * noise.get_noise_2d(i * 9.0, j * 9.0))
			k.tri(a, d, c, tint)
			k.tri(a, c, b, tint)
			k.quad(over.call(i, j), over.call(i + 1, j), over.call(i + 1, j + 1), over.call(i, j + 1), rock)
			for side: Array in [[i + 1, j, i + 1, j, i + 1, j + 1], [i - 1, j, i, j + 1, i, j], [i, j + 1, i + 1, j + 1, i, j + 1], [i, j - 1, i, j, i + 1, j]]:
				if not open.call(side[0], side[1]):
					k.quad(under.call(side[2], side[3]), under.call(side[4], side[5]), over.call(side[4], side[5]), over.call(side[2], side[3]), rock)


static func rim_points(shape: Dictionary, spacing: float, out: float, gaps: Array = []) -> Array[Vector2]:
	## Points along the wall, `out` metres outside the edge, away from the doors in `gaps`.
	var got: Array[Vector2] = []
	var line: PackedVector2Array = []
	match shape["t"]:
		"circle":
			var r: float = float(shape["r"]) + out
			for i: int in 72:
				line.append(Vector2(shape["c"][0] + cos(TAU * i / 72.0) * r, shape["c"][1] + sin(TAU * i / 72.0) * r))
		"rect":
			var a: Array = shape["r"]
			line = PackedVector2Array([Vector2(a[0] - out, a[1] - out), Vector2(a[2] + out, a[1] - out), Vector2(a[2] + out, a[3] + out), Vector2(a[0] - out, a[3] + out)])
	line.append(line[0])
	var carry: float = 0.0
	for i: int in line.size() - 1:
		var long: float = line[i].distance_to(line[i + 1])
		while carry < long:
			var p: Vector2 = line[i].lerp(line[i + 1], carry / long)
			if not gaps.any(func(g: Array) -> bool: return p.distance_to(Vector2(g[0], g[1])) < float(g[2])):
				got.append(p)
			carry += spacing
		carry -= long
	return got


static func _basalt() -> ShaderMaterial:
	var m: ShaderMaterial = Art.own("boulder")
	m.set_shader_parameter("column", 1.0)
	return m


static func columns(points: Array[Vector2], foot: Callable, height: Vector2, wide: Vector2, seed_value: int) -> MultiMeshInstance3D:
	## Six-sided basalt, one draw call for the whole wall. `foot` gives the ground height at a point.
	var k: MeshKit = MeshKit.new(3)
	k.jitter = 0.1
	# An uneven hexagon with a broken, slanting top. Every copy is turned, so no two neighbours match.
	var low: PackedVector3Array = []
	var high: PackedVector3Array = []
	var lip: PackedVector3Array = []
	for j: int in 6:
		var a: float = TAU * (j + k.rng.randf_range(-0.16, 0.16)) / 6.0
		var out: Vector3 = Vector3(cos(a), 0, -sin(a)) * k.rng.randf_range(0.90, 1.06)
		var y: float = 0.95 + 0.028 * sin(a + 0.6) + k.rng.randf_range(-0.014, 0.014)
		low.append(out * 1.05)
		high.append(out * 0.97 + Vector3.UP * (y - 0.03))
		lip.append(out * 0.76 + Vector3.UP * y)
	k.grid([low, high, lip] as Array[PackedVector3Array], [Color(0.9, 0.9, 0.9), Color(1, 1, 1)], true, false)
	for j: int in range(1, 5):
		k.tri(lip[0], lip[j], lip[j + 1], Color.WHITE, false)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = k.commit(_basalt())
	mm.instance_count = points.size()
	for i: int in points.size():
		var r: float = rng.randf_range(wide.x, wide.y)
		var h: float = rng.randf_range(height.x, height.y)
		var p: Vector2 = points[i]
		var turn: Basis = Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05))
		mm.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(r, h, r)), Geo.to_world(p.x, p.y, foot.call(p.x, p.y) - 0.6)))
		mm.set_instance_color(i, Art.c("reef").lerp(Art.c("reef_light") if rng.randf() > 0.35 else Art.c("reef_dark"), rng.randf() * 0.8).lightened(0.08))
	var out: MultiMeshInstance3D = MultiMeshInstance3D.new()
	out.multimesh = mm
	return out


static func shaft(from: Vector3, to: Vector3, r0: float, r1: float, tint: Color, power: float = 0.35) -> MeshInstance3D:
	## A soft cone of light between two points.
	var m: MeshInstance3D = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = from.distance_to(to)
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 20
	c.rings = 1
	m.mesh = c
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: ShaderMaterial = Art.own("beam")
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("power", power)
	m.material_override = mat
	aim(m, from, to)
	return m


static func limit(root: Node, metres: float) -> void:
	## Small things in rooms are not drawn from far away, and the smallest cast no shadow.
	## Anything longer than 30 m is left alone. Zero metres means always drawn.
	for n: Node in [root] + root.find_children("*", "GeometryInstance3D", true, false):
		if not n is GeometryInstance3D:
			continue
		var size: float = n.get_aabb().size.length()
		if size < 30.0:
			n.visibility_range_end = metres * (0.6 if size < 7.0 else 1.0)
		if size < 2.2:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func aim(m: Node3D, from: Vector3, to: Vector3) -> void:
	## Lays a shaft made by shaft() between two points of its parent's space.
	var up: Vector3 = (from - to).normalized()
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	m.transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) / 2.0)


static func pool(r: float, tint: Color, clear: float = 0.35) -> MeshInstance3D:
	## A still, mirrored water surface.
	var m: MeshInstance3D = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.02
	c.radial_segments = 28
	c.rings = 1
	c.cap_bottom = false
	m.mesh = c
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: ShaderMaterial = Art.own("tide_pool")
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("body", clear)
	m.material_override = mat
	return m
