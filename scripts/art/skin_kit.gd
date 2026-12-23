class_name SkinKit
extends RefCounted
## Puts one skinned mesh together out of sculpted parts (PeopleParts) and simple shapes made here: lofts, tubes and patches.
## A whole character stays one draw call. Rows are wound so that (along the row) x (to the next row) points outwards.

## What a surface is made of. The numbers are layers of assets/people/grain.png and are known to figure.gdshader.
enum {SKIN, CLOTH, WOOL, TWILL, LEATHER, METAL, HAIR, WOOD, EYE, GLOW, PLAIN}
## Distances in metres at which one texture tile repeats on simple shapes.
const TILE: float = 0.09
## The place of the shared texture that holds a flat normal.
const FLAT: Vector2 = Vector2(0.998, 0.998)
## The size of error the cheaper versions of a part may show, in metres. Godot switches when that is less than a pixel.
const LOD_ERROR: Array[float] = [0.0085, 0.024]

var xf: Transform3D = Transform3D.IDENTITY
var gloss: float = 0.0
var glow: float = 0.0
## The material of new vertices, or -1 to choose metal or plain by gloss.
var kind: int = -1
## The bone every new vertex follows, unless `weigh` is set.
var bone: int = 0
## Below 1 the cheaper versions take over at that share of the usual distance.
var lod_share: float = 1.0
## In how many of the two cheaper versions new faces show. Small things are left out of them.
var reach: int = 2
## func(p: Vector3) -> PackedFloat32Array of [bone, weight, bone, weight, ...].
var weigh: Callable = Callable()
var _v: PackedVector3Array = []
var _n: PackedVector3Array = []
var _t: PackedFloat32Array = []
var _c: PackedColorArray = []
var _uv: PackedVector2Array = []
var _uv2: PackedVector2Array = []
var _info: PackedByteArray = []
var _b: PackedInt32Array = []
var _w: PackedFloat32Array = []
var _i: PackedInt32Array = []
var _far: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
## Ranges of vertices whose normals are still sums: [first, one past the last].
var _raw: Array[Vector2i] = []
## Where the triangles of each sculpted piece begin, how many corners they have and where its cheaper version begins.
var _spans: Dictionary[String, Vector3i] = {}


func triangles() -> int:
	return int(_i.size() / 3.0)


func vert(p: Vector3, c: Color, uv2: Vector2 = Vector2.ZERO) -> int:
	var at: Vector3 = xf * p
	var id: int = _v.size()
	if _raw.is_empty() or _raw[-1].y != id:
		_raw.append(Vector2i(id, id + 1))
	else:
		_raw[-1].y = id + 1
	_v.append(at)
	_n.append(Vector3.ZERO)
	_t.append_array([1.0, 0.0, 0.0, 1.0])
	_c.append(Color(c, 1.0))
	_uv.append(FLAT)
	_uv2.append(uv2)
	var made_of: int = kind if kind >= 0 else (GLOW if glow > 0.5 else (METAL if gloss > 0.6 else PLAIN))
	_info.append_array([made_of * 17, int(gloss * 255.0), int(glow * 255.0), 128])
	if weigh.is_valid():
		var w: PackedFloat32Array = weigh.call(at)
		var total: float = 0.0
		for k: int in 4:
			var has: bool = k * 2 + 1 < w.size()
			_b.append(int(w[k * 2]) if has else 0)
			_w.append(w[k * 2 + 1] if has else 0.0)
			total += w[k * 2 + 1] if has else 0.0
		for k: int in 4:
			_w[_w.size() - 1 - k] /= total
	else:
		_b.append_array([bone, 0, 0, 0])
		_w.append_array([1.0, 0.0, 0.0, 0.0])
	return id


func part(id: String, colours: Dictionary, faces: Dictionary = {}, place: Transform3D = Transform3D.IDENTITY, stuff: Dictionary = {}, bend: bool = false) -> void:
	## Adds a sculpted piece. `colours` gives each of its colour slots a paint, `faces` says how much of each change of shape to use
	## and `stuff` may make a slot of another material. With `bend` the light follows the changed shape too, as faces need.
	var q: Dictionary = PeopleParts.get_part(id)
	var from: int = _v.size()
	# Packed arrays are shared, so everything that changes is copied first.
	var p: PackedVector3Array = (q["p"] as PackedVector3Array).duplicate()
	var changes: Dictionary = q["morphs"]
	for key: String in faces:
		var much: float = faces[key]
		if not changes.has(key) or absf(much) < 0.01:
			continue
		var d: PackedVector3Array = changes[key]
		if d.size() == p.size():
			for i: int in p.size():
				p[i] += d[i] * much
	var n: PackedVector3Array = q["n"]
	if bend and not faces.is_empty():
		n = _bend(q, p)
	var moved: Transform3D = xf * place
	if moved != Transform3D.IDENTITY:
		p = moved * p
		n = Transform3D(moved.basis.orthonormalized(), Vector3.ZERO) * n
	_v.append_array(p)
	_n.append_array(n)
	_t.append_array(q["t"])
	_uv.append_array(q["uv"])
	_uv2.append_array(q["uv2"])
	_info.append_array(q["info"])
	_b.append_array(q["b"])
	_w.append_array(q["w"])
	_paint(q, colours)
	if not stuff.is_empty():
		_change(q, stuff, from)
	for k: int in 3:
		var list: PackedInt32Array = (q["i%d" % k] as PackedInt32Array).duplicate()
		if from > 0:
			for i: int in list.size():
				list[i] += from
		if k == 0:
			_spans[id] = Vector3i(_i.size(), list.size(), _far[0].size())
			_i.append_array(list)
		else:
			_far[k - 1].append_array(list)


func spare(id: String, most: int) -> void:
	## Shows the cheaper version of a piece from close by as well, if the person has more than `most` triangles.
	if triangles() <= most or not _spans.has(id):
		return
	var s: Vector3i = _spans[id]
	var size: int = PeopleParts.get_part(id)["i1"].size()
	_i = _i.slice(0, s.x) + _far[0].slice(s.z, s.z + size) + _i.slice(s.x + s.y)
	for other: String in _spans:
		if _spans[other].x > s.x:
			_spans[other].x -= s.y - size
	_spans.erase(id)


static func _facing(p: PackedVector3Array, list: PackedInt32Array, twin: PackedInt32Array) -> PackedVector3Array:
	var out: PackedVector3Array = []
	out.resize(p.size())
	for i: int in range(0, list.size(), 3):
		var a: int = list[i]
		var b: int = list[i + 1]
		var c: int = list[i + 2]
		var f: Vector3 = (p[c] - p[a]).cross(p[b] - p[a])
		out[twin[a]] += f
		out[twin[b]] += f
		out[twin[c]] += f
	return out


static func _bend(q: Dictionary, p: PackedVector3Array) -> PackedVector3Array:
	## Turns the sculpted normals by as much as the flat faces around each point turned. Points that share a place count as one.
	if not q.has("twin"):
		var first: Dictionary[Vector3i, int] = {}
		var same: PackedInt32Array = []
		var at: PackedVector3Array = q["p"]
		for i: int in at.size():
			same.append(first.get_or_add(Vector3i((at[i] * 20000.0).round()), i))
		q["twin"] = same
		q["facing"] = _facing(at, q["i0"], same)
	var twin: PackedInt32Array = q["twin"]
	var was: PackedVector3Array = q["facing"]
	var now: PackedVector3Array = _facing(p, q["i0"], twin)
	var n: PackedVector3Array = (q["n"] as PackedVector3Array).duplicate()
	for i: int in n.size():
		n[i] = (n[i] + now[twin[i]].normalized() - was[twin[i]].normalized()).normalized()
	return n


func _paint(q: Dictionary, colours: Dictionary) -> void:
	var tone: PackedColorArray = (q["c"] as PackedColorArray).duplicate()
	var slot: PackedByteArray = q["slot"]
	var paints: PackedColorArray = []
	for name: String in q["slots"]:
		paints.append(colours.get(name, Color.MAGENTA))
	for i: int in tone.size():
		tone[i] *= paints[slot[i]]
	_c.append_array(tone)


func _change(q: Dictionary, stuff: Dictionary, from: int) -> void:
	var slot: PackedByteArray = q["slot"]
	var names: PackedStringArray = q["slots"]
	for name: String in stuff:
		var k: int = names.find(name)
		if k < 0:
			continue
		var made_of: int = int(stuff[name]) * 17
		for i: int in slot.size():
			if slot[i] == k:
				_info[(from + i) * 4] = made_of


func shift_skin(from: int, by: Vector2) -> void:
	## Moves a head to another sheet of the shared texture: the old and the young one lie side by side in its upper half.
	for i: int in range(from, _uv.size()):
		if _uv[i].y < 0.5:
			_uv[i] += by


func points() -> int:
	return _v.size()


func face(a: int, b: int, c: int) -> void:
	## Counter-clockwise from outside. Normals are summed and shared.
	var n: Vector3 = (_v[b] - _v[a]).cross(_v[c] - _v[a])
	if n.length_squared() < 1e-14:
		return
	_n[a] += n
	_n[b] += n
	_n[c] += n
	_i.append_array([a, c, b])
	for k: int in reach:
		_far[k].append_array([a, c, b])


func loft(rows: Array, cols: Array, closed: bool = true, cap_a: bool = false, cap_b: bool = false) -> void:
	## Skins rows of points. A row with one point is a tip. `cols` holds a Color or a PackedColorArray per row.
	var ids: Array[PackedInt32Array] = []
	var down: float = 0.0
	for i: int in rows.size():
		var row: PackedVector3Array = rows[i]
		var col: Variant = cols[mini(i, cols.size() - 1)]
		var line: PackedInt32Array = []
		var over: float = 0.0
		if i > 0:
			down += (row[0].distance_to(rows[i - 1][0])) / TILE
		for j: int in row.size():
			if j > 0:
				over += row[j].distance_to(row[j - 1]) / TILE
			line.append(vert(row[j], col if col is Color else col[j], Vector2(over, down)))
		ids.append(line)
	for i: int in rows.size() - 1:
		var a: PackedInt32Array = ids[i]
		var b: PackedInt32Array = ids[i + 1]
		var n: int = maxi(a.size(), b.size())
		for j: int in (n if closed else n - 1):
			var k: int = (j + 1) % n
			if a.size() == 1:
				face(a[0], b[k], b[j])
			elif b.size() == 1:
				face(a[j], a[k], b[0])
			else:
				face(a[j], a[k], b[k])
				face(a[j], b[k], b[j])
	if cap_a:
		_cap(rows[0], cols[0], false)
	if cap_b:
		_cap(rows[-1], cols[-1], true)


func _cap(row: PackedVector3Array, col: Variant, up: bool) -> void:
	var c: Color = col if col is Color else col[0]
	var mid: Vector3 = Vector3.ZERO
	for p: Vector3 in row:
		mid += p / row.size()
	var m: int = vert(mid, c)
	var ids: PackedInt32Array = []
	for p: Vector3 in row:
		ids.append(vert(p, c))
	for j: int in row.size():
		var k: int = (j + 1) % row.size()
		if up:
			face(m, ids[j], ids[k])
		else:
			face(m, ids[k], ids[j])


static func oval(centre: Vector3, x: Vector3, z: Vector3, seg: int, power: float = 1.0) -> PackedVector3Array:
	## A closed row around `centre`. `power` below 1 squares the corners.
	var row: PackedVector3Array = []
	for j: int in seg:
		var a: float = TAU * j / seg
		var c: float = signf(cos(a)) * pow(absf(cos(a)), power)
		var s: float = signf(sin(a)) * pow(absf(sin(a)), power)
		row.append(centre + x * c + z * s)
	return row


func tube(points: PackedVector3Array, radii: Array, seg: int, cols: Array, tip_a: bool = true, tip_b: bool = true, flat: float = 1.0, hint: Vector3 = Vector3.ZERO) -> void:
	## A round or flattened tube. `hint` points along its wide side. Ends close with rounded tips.
	var rows: Array = []
	var shades: Array = []
	var last: int = points.size() - 1
	var side: Vector3 = hint
	for i: int in points.size():
		var t: Vector3 = (points[mini(i + 1, last)] - points[maxi(i - 1, 0)]).normalized()
		if side.cross(t).length() < 0.01:
			side = Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT
		side = (side - t * side.dot(t)).normalized()
		var r: float = radii[mini(i, radii.size() - 1)]
		var c: Variant = cols[mini(i, cols.size() - 1)]
		if i == 0 and tip_a:
			rows.append(PackedVector3Array([points[i] - t * r * 0.45 * flat]))
			shades.append(c)
		rows.append(oval(points[i], side * r, t.cross(side) * r * flat, seg))
		shades.append(c)
		if i == last and tip_b:
			rows.append(PackedVector3Array([points[i] + t * r * 0.45 * flat]))
			shades.append(c)
	loft(rows, shades)


func ball(centre: Vector3, r: Vector3, col: Color, seg: int = 10, rings: int = 6, turn: Basis = Basis.IDENTITY) -> void:
	var rows: Array = []
	for i: int in rings + 1:
		var v: float = -PI / 2.0 + PI * i / rings
		var up: Vector3 = turn * Vector3(0, sin(v) * r.y, 0)
		if i == 0 or i == rings:
			rows.append(PackedVector3Array([centre + up]))
		else:
			rows.append(oval(centre + up, turn * Vector3(cos(v) * r.x, 0, 0), turn * Vector3(0, 0, -cos(v) * r.z), seg))
	loft(rows, [col])


func lathe(centre: Vector3, turn: Basis, profile: PackedVector2Array, seg: int, cols: Array) -> void:
	## Spins (radius, height) points around the local Y axis.
	var rows: Array = []
	for q: Vector2 in profile:
		if q.x < 0.0001:
			rows.append(PackedVector3Array([centre + turn * Vector3(0, q.y, 0)]))
		else:
			rows.append(oval(centre + turn * Vector3(0, q.y, 0), turn * Vector3(q.x, 0, 0), turn * Vector3(0, 0, -q.x), seg))
	loft(rows, cols)


func slab(centre: Vector3, turn: Basis, size: Vector3, col: Color, bevel: float = 0.2) -> void:
	## A box with soft edges. `bevel` is a share of the smallest side.
	var b: float = minf(size.x, minf(size.y, size.z)) * bevel
	var h: Vector3 = size / 2.0
	var rows: Array = []
	for q: Vector2 in [Vector2(-h.y, b), Vector2(-h.y + b, 0), Vector2(h.y - b, 0), Vector2(h.y, b)]:
		var x: float = h.x - q.y
		var z: float = h.z - q.y
		var row: PackedVector3Array = []
		var corners: Array = [Vector2(x, -z), Vector2(-x, -z), Vector2(-x, z), Vector2(x, z)]
		if size.length() > 0.12:
			corners = [Vector2(x, -z + b), Vector2(x - b, -z), Vector2(-x + b, -z), Vector2(-x, -z + b), Vector2(-x, z - b), Vector2(-x + b, z), Vector2(x - b, z), Vector2(x, z - b)]
		for s: Vector2 in corners:
			row.append(centre + turn * Vector3(s.x, q.x, s.y))
		rows.append(row)
	loft(rows, [col], true, true, true)


func band(points: PackedVector3Array, outs: PackedVector3Array, width: float, thick: float, col: Color, closed: bool = false) -> void:
	## A strap lying on a surface. `outs` are the surface normals at each point.
	var rows: Array = []
	var n: int = points.size()
	for i: int in n:
		var a: Vector3 = points[(i - 1 + n) % n] if closed else points[maxi(i - 1, 0)]
		var b: Vector3 = points[(i + 1) % n] if closed else points[mini(i + 1, n - 1)]
		var side: Vector3 = (b - a).normalized().cross(outs[i]).normalized() * width / 2.0
		var up: Vector3 = outs[i].normalized() * thick
		rows.append(PackedVector3Array([points[i] - side - up * 0.4, points[i] - side * 0.86 + up, points[i] + side * 0.86 + up, points[i] + side - up * 0.4]))
	if closed:
		rows.append(rows[0])
	loft(rows, [col], false)


func fan(points: PackedVector3Array, col: Color, rim: Variant = null) -> void:
	## A small flat shape, such as part of an eye. Points run counter-clockwise seen from outside.
	var mid: Vector3 = Vector3.ZERO
	for p: Vector3 in points:
		mid += p / points.size()
	var m: int = vert(mid, col)
	var ids: PackedInt32Array = []
	for p: Vector3 in points:
		ids.append(vert(p, col if rim == null else rim))
	for j: int in points.size():
		face(m, ids[j], ids[(j + 1) % points.size()])


func mesh(material: Material) -> ArrayMesh:
	PeopleParts.dress(material)
	for span: Vector2i in _raw:
		for i: int in range(span.x, span.y):
			var n: Vector3 = _n[i].normalized()
			_n[i] = n
			var side: Vector3 = Vector3(n.z, 0.0, -n.x) if absf(n.y) < 0.95 else Vector3.RIGHT
			side = (side - n * side.dot(n)).normalized()
			_t[i * 4] = side.x
			_t[i * 4 + 1] = side.y
			_t[i * 4 + 2] = side.z
			# A little sky light from above, baked so that undersides sit back.
			_c[i].a = lerpf(0.72, 1.0, n.y * 0.5 + 0.5)
	_raw.clear()
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TANGENT] = _t
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_CUSTOM0] = _info
	a[Mesh.ARRAY_BONES] = _b
	a[Mesh.ARRAY_WEIGHTS] = _w
	a[Mesh.ARRAY_INDEX] = _i
	var lods: Dictionary = {}
	for k: int in 2:
		if _far[k].size() < _i.size() * 0.8:
			lods[LOD_ERROR[k] * lod_share] = _far[k]
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, material)
	return m


func cyl_peg(at: Vector3, r: float, length: float, col: Color) -> void:
	## A small round peg pointing backwards.
	lathe(at, Basis(Vector3.RIGHT, PI / 2.0), PackedVector2Array([Vector2(r * 0.8, 0), Vector2(r * 0.8, length * 0.7), Vector2(r, length * 0.8), Vector2(r * 0.7, length), Vector2(0, length)]), 7, [col])
