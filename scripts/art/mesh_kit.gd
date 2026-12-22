class_name MeshKit
extends RefCounted
## Builds one vertex-coloured mesh from simple shapes, so a whole building is one draw call.
## Faces are given counter-clockwise seen from outside. With `bone` set, vertices follow that bone.

var xf: Transform3D = Transform3D.IDENTITY
var bone: int = -1
## Random lightness per face, for a hand-cut look.
var jitter: float = 0.05
## Darkens the lower edge of box sides by this much, as if the ground kept some light back.
var grade: float = 0.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _v: PackedVector3Array = []
var _n: PackedVector3Array = []
var _c: PackedColorArray = []
var _b: PackedInt32Array = []
var _w: PackedFloat32Array = []
var _stack: Array[Transform3D] = []


func _init(seed_value: int = 7) -> void:
	rng.seed = seed_value


func push(t: Transform3D) -> void:
	_stack.append(xf)
	xf = xf * t


func pop() -> void:
	xf = _stack.pop_back()


func at(pos: Vector3, yaw: float = 0.0, scale: float = 1.0) -> void:
	push(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), pos))


func triangles() -> int:
	return int(_v.size() / 3.0)


func _shade(c: Color) -> Color:
	var k: float = 1.0 + rng.randf_range(-jitter, jitter)
	return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1), c.a)


func _vert(p: Vector3, n: Vector3, c: Color) -> void:
	_v.append(xf * p)
	_n.append((xf.basis * n).normalized())
	_c.append(c)
	if bone >= 0:
		_b.append_array([bone, 0, 0, 0])
		_w.append_array([1.0, 0.0, 0.0, 0.0])


func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, shaded: bool = true) -> void:
	var n: Vector3 = (b - a).cross(c - a).normalized()
	var k: Color = _shade(col) if shaded else col
	_vert(a, n, k)
	_vert(c, n, k)
	_vert(b, n, k)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var k: Color = _shade(col)
	tri(a, b, c, k, false)
	tri(a, c, d, k, false)


func fade_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color) -> void:
	## a and b take the low colour, c and d the high one.
	var n: Vector3 = (b - a).cross(c - a).normalized()
	for q: Array in [[a, low], [c, high], [b, low], [a, low], [d, high], [c, high]]:
		_vert(q[0], n, q[1])


func sheet(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	## A quad visible from both sides.
	quad(a, b, c, d, col)
	quad(d, c, b, a, col.darkened(0.08))


func flag(a: Vector3, b: Vector3, tip: Vector3, held: Color, loose: Color) -> void:
	## A pennant for the cloth shader: alpha says how far each corner may move.
	var n: Vector3 = (tip - a).cross(b - a).normalized()
	_vert(a, n, held)
	_vert(b, n, held)
	_vert(tip, n, loose)


func box(centre: Vector3, size: Vector3, col: Color, top: Variant = null, taper: float = 1.0) -> void:
	## `taper` scales the top face. `top` colours it separately.
	var h: Vector3 = size / 2.0
	var p: Array[Vector3] = []
	for y: float in [-1.0, 1.0]:
		var k: float = taper if y > 0.0 else 1.0
		p.append(centre + Vector3(-h.x * k, h.y * y, h.z * k))
		p.append(centre + Vector3(h.x * k, h.y * y, h.z * k))
		p.append(centre + Vector3(h.x * k, h.y * y, -h.z * k))
		p.append(centre + Vector3(-h.x * k, h.y * y, -h.z * k))
	for i: int in 4:
		var j: int = (i + 1) % 4
		if grade > 0.0:
			var k: Color = _shade(col)
			fade_quad(p[i], p[j], p[4 + j], p[4 + i], k.darkened(grade), k)
		else:
			quad(p[i], p[j], p[4 + j], p[4 + i], col)
	quad(p[4], p[5], p[6], p[7], col if top == null else top)
	quad(p[3], p[2], p[1], p[0], col)


func beam(a: Vector3, b: Vector3, width: float, height: float, col: Color) -> void:
	## A box stretched between two points.
	var d: Vector3 = b - a
	var up: Vector3 = Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	push(Transform3D(Basis.looking_at(d.normalized(), up), (a + b) / 2.0))
	box(Vector3.ZERO, Vector3(width, height, d.length()), col)
	pop()


func grid(rows: Array[PackedVector3Array], cols: Array, closed: bool = true, smooth: bool = true) -> void:
	## Skins rows of points. `cols` has one colour, or one per row.
	var nr: int = rows.size()
	var nc: int = rows[0].size()
	var last: int = nc if closed else nc - 1
	var normals: Array[PackedVector3Array] = []
	if smooth:
		for i: int in nr:
			var line: PackedVector3Array = []
			for j: int in nc:
				var ja: int = (j + 1) % nc if closed else mini(j + 1, nc - 1)
				var jb: int = (j - 1 + nc) % nc if closed else maxi(j - 1, 0)
				var du: Vector3 = rows[i][ja] - rows[i][jb]
				var dv: Vector3 = rows[mini(i + 1, nr - 1)][j] - rows[maxi(i - 1, 0)][j]
				if du.length() < 0.0001:
					var k: int = i + 1 if i < nr / 2.0 else i - 1
					du = rows[k][ja] - rows[k][jb]
				line.append(du.cross(dv).normalized())
			normals.append(line)
	for i: int in nr - 1:
		var ca: Color = cols[mini(i, cols.size() - 1)]
		var cb: Color = cols[mini(i + 1, cols.size() - 1)]
		for j: int in last:
			var k: int = (j + 1) % nc
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][k]
			var c: Vector3 = rows[i + 1][k]
			var d: Vector3 = rows[i + 1][j]
			if smooth:
				for t: Array in [[a, normals[i][j], ca], [c, normals[i + 1][k], cb], [b, normals[i][k], ca], [a, normals[i][j], ca], [d, normals[i + 1][j], cb], [c, normals[i + 1][k], cb]]:
					_vert(t[0], t[1], t[2])
			else:
				var s: Color = _shade(ca)
				if a.distance_squared_to(b) > 0.000001:
					tri(a, b, c, s, false)
				if c.distance_squared_to(d) > 0.000001:
					tri(a, c, d, s, false)


func lathe(profile: Array, seg: int, cols: Array, smooth: bool = true, squash: Vector2 = Vector2.ONE) -> void:
	## Spins (radius, height) points around Y.
	var rows: Array[PackedVector3Array] = []
	for q: Vector2 in profile:
		var row: PackedVector3Array = []
		for j: int in seg:
			var a: float = TAU * j / seg
			row.append(Vector3(cos(a) * q.x * squash.x, q.y, -sin(a) * q.x * squash.y))
		rows.append(row)
	grid(rows, cols, true, smooth)


func lathe_at(foot: Vector3, profile: Array, seg: int, col: Color) -> void:
	at(foot)
	lathe(profile, seg, [col])
	pop()


func ball(centre: Vector3, r: Vector3, col: Color, seg: int = 10, rings: int = 6, smooth: bool = true) -> void:
	var rows: Array[PackedVector3Array] = []
	for i: int in rings + 1:
		var v: float = -PI / 2.0 + PI * i / rings
		var row: PackedVector3Array = []
		for j: int in seg:
			var a: float = TAU * j / seg
			row.append(centre + Vector3(cos(a) * cos(v) * r.x, sin(v) * r.y, -sin(a) * cos(v) * r.z))
		rows.append(row)
	grid(rows, [col], true, smooth)


func tube(points: PackedVector3Array, radii: Array, seg: int, cols: Array, smooth: bool = true, caps: bool = true) -> void:
	var rows: Array[PackedVector3Array] = []
	var side: Vector3 = Vector3.ZERO
	for i: int in points.size():
		var t: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = (Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).cross(t).normalized()
		side = (side - t * side.dot(t)).normalized()
		var other: Vector3 = t.cross(side)
		var r: float = radii[mini(i, radii.size() - 1)]
		var row: PackedVector3Array = []
		for j: int in seg:
			var a: float = TAU * j / seg
			row.append(points[i] + (side * cos(a) + other * sin(a)) * r)
		rows.append(row)
	grid(rows, cols, true, smooth)
	if caps:
		for j: int in seg:
			var k: int = (j + 1) % seg
			tri(points[0], rows[0][k], rows[0][j], cols[0], false)
			tri(points[-1], rows[-1][j], rows[-1][k], cols[-1], false)


func cyl(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, seg: int = 8, smooth: bool = true) -> void:
	tube(PackedVector3Array([a, b]), [ra, rb], seg, [col], smooth)


func ring(centre: Vector3, axis: Vector3, radius: float, thick: float, col: Color, seg: int = 20, sides: int = 6) -> void:
	var t: Vector3 = axis.normalized()
	var s: Vector3 = (Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).cross(t).normalized()
	var o: Vector3 = t.cross(s)
	var rows: Array[PackedVector3Array] = []
	for i: int in seg + 1:
		var a: float = TAU * i / seg
		var out: Vector3 = s * cos(a) + o * sin(a)
		var row: PackedVector3Array = []
		for j: int in sides:
			var b: float = TAU * j / sides
			row.append(centre + out * (radius + cos(b) * thick) + t * -sin(b) * thick)
		rows.append(row)
	grid(rows, [col], true, true)


func cone_roof(centre: Vector3, size: Vector3, col: Color, over: float = 0.5) -> void:
	## A hipped roof. `size.y` is its height.
	var h: Vector3 = Vector3(size.x / 2.0 + over, 0, size.z / 2.0 + over)
	var ridge: float = maxf(size.x, size.z) / 2.0 - minf(size.x, size.z) / 2.0
	var along: Vector3 = Vector3(ridge, size.y, 0) if size.x >= size.z else Vector3(0, size.y, ridge)
	var e: Vector3 = centre + along
	var w: Vector3 = centre + Vector3(-along.x, along.y, -along.z)
	var a: Vector3 = centre + Vector3(-h.x, 0, h.z)
	var b: Vector3 = centre + Vector3(h.x, 0, h.z)
	var c: Vector3 = centre + Vector3(h.x, 0, -h.z)
	var d: Vector3 = centre + Vector3(-h.x, 0, -h.z)
	if size.x >= size.z:
		quad(a, b, e, w, col)
		tri(b, c, e, col)
		quad(c, d, w, e, col)
		tri(d, a, w, col)
	else:
		tri(a, b, e, col)
		quad(b, c, w, e, col)
		tri(c, d, w, col)
		quad(d, a, e, w, col)
	quad(d, c, b, a, col.darkened(0.35))


func drop_backs(front: Vector3) -> void:
	## Forgets every face that looks away from `front`. For scenery that is only ever seen from one side.
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var c: PackedColorArray = []
	for i: int in range(0, _v.size(), 3):
		if _n[i].dot(front) > -0.35:
			v.append_array(_v.slice(i, i + 3))
			n.append_array(_n.slice(i, i + 3))
			c.append_array(_c.slice(i, i + 3))
	_v = v
	_n = n
	_c = c


func commit(material: Material = null) -> ArrayMesh:
	var m: ArrayMesh = ArrayMesh.new()
	if _v.is_empty():
		return m
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	if not _b.is_empty():
		a[Mesh.ARRAY_BONES] = _b
		a[Mesh.ARRAY_WEIGHTS] = _w
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, material if material != null else Art.solid())
	return m


func node(material: Material = null, shadows: bool = true) -> MeshInstance3D:
	var i: MeshInstance3D = MeshInstance3D.new()
	i.mesh = commit(material)
	if not shadows:
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i
