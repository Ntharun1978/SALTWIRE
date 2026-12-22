class_name GlassRibbon
## Curved glass: the great ribbon out of the furnace and the river down to the flats.


static func smooth_path(points: Array, step: float) -> Array:
	## Points are Vector4(x, y, z, half width). Returns the same, evenly spaced along a soft curve.
	var curve: Curve3D = Curve3D.new()
	var widths: Curve = Curve.new()
	for i: int in points.size():
		var a: Vector4 = points[maxi(i - 1, 0)]
		var b: Vector4 = points[mini(i + 1, points.size() - 1)]
		var t: Vector3 = (_v(b) - _v(a)) / 6.0
		curve.add_point(_v(points[i]), -t, t)
	var full: float = curve.get_baked_length()
	widths.max_value = 100.0
	for i: int in points.size():
		widths.add_point(Vector2(curve.get_closest_offset(_v(points[i])) / full, points[i].w))
	var out: Array = []
	var n: int = maxi(int(full / step), 2)
	for i: int in n + 1:
		var u: float = float(i) / n
		var p: Vector3 = curve.sample_baked(u * full, true)
		out.append(Vector4(p.x, p.y, p.z, widths.sample(u)))
	return out


static func _v(p: Vector4) -> Vector3:
	return Vector3(p.x, p.y, p.z)


static func band(path: Array, thick: float, turn: float, sides: int = 10) -> ArrayMesh:
	## A flattened tube. `turn` is how far the flat side rolls along the whole length, in radians.
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var idx: PackedInt32Array = []
	var n: int = path.size()
	var run: float = 0.0
	var side: Vector3 = Vector3.ZERO
	for i: int in n:
		var here: Vector3 = _v(path[i])
		var dir: Vector3 = (_v(path[mini(i + 1, n - 1)]) - _v(path[maxi(i - 1, 0)])).normalized()
		if side == Vector3.ZERO:
			side = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		side = (side - dir * side.dot(dir)).normalized()
		if i > 0:
			run += here.distance_to(_v(path[i - 1]))
		var wide: Vector3 = side.rotated(dir, turn * i / (n - 1))
		var deep: Vector3 = wide.cross(dir)
		for j: int in sides + 1:
			var a: float = TAU * j / sides
			v.append(here + wide * cos(a) * path[i].w + deep * sin(a) * minf(thick, path[i].w * 0.6))
			uv.append(Vector2(0.5 + 0.5 * cos(a), run))
	var ring: int = sides + 1
	for i: int in n - 1:
		for j: int in sides:
			var a: int = i * ring + j
			idx.append_array([a, a + ring, a + 1, a + 1, a + ring, a + ring + 1])
	return _mesh(v, uv, idx)


static func sheet(path: Array, terrain: Terrain, lift: float) -> ArrayMesh:
	## A flat strip that lies on the ground.
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var idx: PackedInt32Array = []
	var run: float = 0.0
	const ACROSS: int = 5
	for i: int in path.size():
		var here: Vector3 = _v(path[i])
		var dir: Vector3 = Geo.flat(_v(path[mini(i + 1, path.size() - 1)]) - _v(path[maxi(i - 1, 0)])).normalized()
		var side: Vector3 = dir.cross(Vector3.UP)
		if i > 0:
			run += here.distance_to(_v(path[i - 1]))
		for j: int in ACROSS:
			var s: float = j / float(ACROSS - 1) * 2.0 - 1.0
			var p: Vector3 = here + side * s * path[i].w
			p.y = terrain.height_at(p) + lift - 0.25 * pow(absf(s), 6.0)
			v.append(p)
			uv.append(Vector2(s * 0.5 + 0.5, run))
	for i: int in path.size() - 1:
		for j: int in ACROSS - 1:
			var a: int = i * ACROSS + j
			idx.append_array([a, a + 1, a + ACROSS, a + 1, a + ACROSS + 1, a + ACROSS])
	return _mesh(v, uv, idx)


static func _mesh(v: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var t: SurfaceTool = SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in v.size():
		t.set_uv(uv[i])
		t.add_vertex(v[i])
	for i: int in idx:
		t.add_index(i)
	t.generate_normals()
	return t.commit()


static func card(path: Array, stack: Vector3, centre: Vector3, side: Vector3, size: Vector2) -> ImageTexture:
	## The landmark drawn flat, for the mirror on the salt. Red is glass, green is the furnace.
	var w: int = 192
	var h: int = 160
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	var put: Callable = func(at: Vector3, r: float, col: Color) -> void:
		var x: int = int((((at - centre).dot(side)) / size.x + 0.5) * w)
		var y: int = int((1.0 - at.y / size.y) * h)
		var rx: int = maxi(roundi(r / size.x * w), 1)
		img.fill_rect(Rect2i(x - rx, y - rx, rx * 2, rx * 2).intersection(Rect2i(0, 0, w, h)), col)
	for i: int in 40:
		var up: float = i / 39.0
		put.call(stack + Vector3.UP * (up * 34.0 - 18.0), lerpf(15.0, 4.0, smoothstep(0.25, 0.85, up)), Color(0, 1, 0))
	# The shelves below the furnace.
	for i: int in 60:
		var side_m: float = i * 2.0 - 40.0
		put.call(stack - side * side_m + Vector3.DOWN * (stack.y - (17.0 if side_m < 20.0 else 6.0)), 6.0, Color(0, 0.8, 0))
	for p: Vector4 in path:
		put.call(_v(p), p.w * 0.8, Color(1, 0, 0))
	img.resize(w / 2, h / 2, Image.INTERPOLATE_BILINEAR)
	img.resize(w, h, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(img)
