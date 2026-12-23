class_name Terrain
extends Node3D
## One island's ground, built from data/terrain_r1.json: heights, collision and two levels of mesh detail.

const CHUNK: int = 40

var area: String
var cell: float
var count: int
var half: float
var centre: Vector3
var heights: PackedFloat32Array = []
var cover: CoverMap
var _spec: Dictionary
var _tiles: Node3D = Node3D.new()
var _whole: MeshInstance3D = null
var _noise: FastNoiseLite = FastNoiseLite.new()


func setup(id: String) -> void:
	area = id
	_spec = Data.file("terrain_r1")[id]
	cell = _spec["cell"]
	half = _spec["half"]
	count = int(half * 2.0 / cell) + 1
	centre = Data.origin(id) + Geo.to_world(_spec["centre"][0], _spec["centre"][1])
	_noise.seed = int(_spec["seed"])
	_noise.frequency = 0.018
	_fill_base()
	for f: Dictionary in _spec["features"]:
		_apply(f)
	cover = CoverMap.new(self)
	_add_collision()
	_add_mesh()


static func site(id: String, of_area: String = "rainroot") -> Vector3:
	## A named extra point of an island in world space.
	var s: Array = Data.file("terrain_r1")[of_area]["sites"][id]
	return Data.origin(of_area) + Geo.to_world(s[0], s[1], s[2])


func east(i: int) -> float:
	return float(_spec["centre"][0]) - half + i * cell


func north(j: int) -> float:
	# Row 0 is the northern edge, which is -Z in Godot.
	return float(_spec["centre"][1]) + half - j * cell


func _fill_base() -> void:
	heights.resize(count * count)
	var b: Dictionary = _spec["base"]
	for j: int in count:
		var n: float = north(j)
		for i: int in count:
			var e: float = east(i)
			var de: float = e - b["c"][0]
			var dn: float = n - b["c"][1]
			var r: float = sqrt(de * de + dn * dn)
			var edge: float = float(b["r"]) + _noise.get_noise_2d(de / maxf(r, 1.0) * 60.0, dn / maxf(r, 1.0) * 60.0) * float(b["wobble"]) * 2.0
			var inland: float = edge - r
			var h: float
			if inland < 0.0:
				h = maxf(inland * 0.11, -7.0 + _noise.get_noise_2d(e, n))
			else:
				h = float(b["inland"]) * smoothstep(0.0, 34.0, inland) + _noise.get_noise_2d(e * 1.6, n * 1.6) * float(b["rough"]) * smoothstep(4.0, 30.0, inland)
			heights[j * count + i] = h


func _apply(f: Dictionary) -> void:
	var pad: float = float(f["b"])
	var lo: Vector2
	var hi: Vector2
	match f["t"]:
		"circle":
			lo = Vector2(f["c"][0], f["c"][1]) - Vector2.ONE * (float(f["r"]) + pad)
			hi = Vector2(f["c"][0], f["c"][1]) + Vector2.ONE * (float(f["r"]) + pad)
		"rect":
			lo = Vector2(f["r"][0], f["r"][1]) - Vector2.ONE * pad
			hi = Vector2(f["r"][2], f["r"][3]) + Vector2.ONE * pad
		"path":
			lo = Vector2(INF, INF)
			hi = -lo
			for q: Array in f["p"]:
				lo = lo.min(Vector2(q[0], q[1]))
				hi = hi.max(Vector2(q[0], q[1]))
			lo -= Vector2.ONE * (float(f["w"]) + pad)
			hi += Vector2.ONE * (float(f["w"]) + pad)
	var i0: int = clampi(floori((lo.x - east(0)) / cell), 0, count - 1)
	var i1: int = clampi(ceili((hi.x - east(0)) / cell), 0, count - 1)
	var j0: int = clampi(floori((north(0) - hi.y) / cell), 0, count - 1)
	var j1: int = clampi(ceili((north(0) - lo.y) / cell), 0, count - 1)
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			var p: Vector2 = Vector2(east(i), north(j))
			var d: float
			var h: float = f.get("h", 0.0)
			match f["t"]:
				"circle":
					d = p.distance_to(Vector2(f["c"][0], f["c"][1])) - float(f["r"])
				"rect":
					var q: Vector2 = p.clamp(Vector2(f["r"][0], f["r"][1]), Vector2(f["r"][2], f["r"][3]))
					d = p.distance_to(q)
				"path":
					var got: Vector2 = _path_at(f["p"], p)
					d = got.x - float(f["w"])
					h = got.y
			if d >= pad:
				continue
			var k: int = j * count + i
			heights[k] = lerpf(h, heights[k], smoothstep(0.0, 1.0, maxf(d, 0.0) / pad))


func _path_at(pts: Array, p: Vector2) -> Vector2:
	## Distance to the path, and its height there.
	var best: Vector2 = Vector2(INF, 0)
	for k: int in pts.size() - 1:
		var a: Vector2 = Vector2(pts[k][0], pts[k][1])
		var b: Vector2 = Vector2(pts[k + 1][0], pts[k + 1][1])
		var t: float = clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var d: float = p.distance_to(a.lerp(b, t))
		if d < best.x:
			best = Vector2(d, lerpf(pts[k][2], pts[k + 1][2], t))
	return best


func features() -> Array:
	return _spec["features"]


func covers(at: Vector3) -> bool:
	return absf(at.x - centre.x) < half - cell and absf(at.z - centre.z) < half - cell


func height_at(at: Vector3) -> float:
	## Ground height in world space, or deep water outside the island.
	if not covers(at):
		return -8.0
	var x: float = (at.x - centre.x + half) / cell
	var z: float = (at.z - centre.z + half) / cell
	var i: int = floori(x)
	var j: int = floori(z)
	var fx: float = x - i
	var fz: float = z - j
	var k: int = j * count + i
	return lerpf(lerpf(heights[k], heights[k + 1], fx), lerpf(heights[k + count], heights[k + count + 1], fx), fz)


func slope_at(at: Vector3) -> float:
	var dx: float = height_at(at + Vector3(1, 0, 0)) - height_at(at - Vector3(1, 0, 0))
	var dz: float = height_at(at + Vector3(0, 0, 1)) - height_at(at - Vector3(0, 0, 1))
	return rad_to_deg(atan(sqrt(dx * dx + dz * dz) / 2.0))


func outline() -> PackedVector3Array:
	## The coastline, for the chart.
	var out: PackedVector3Array = []
	var c: Array = _spec["base"]["c"]
	var mid: Vector3 = Data.origin(area) + Geo.to_world(c[0], c[1])
	for i: int in 64:
		var dir: Vector3 = Vector3(cos(TAU * i / 64.0), 0, sin(TAU * i / 64.0))
		var r: float = half * 1.4
		while r > 8.0 and height_at(mid + dir * r) < 0.0:
			r -= 3.0
		out.append(mid + dir * r)
	return out


func _add_collision() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var map: HeightMapShape3D = HeightMapShape3D.new()
	map.map_width = count
	map.map_depth = count
	var scaled: PackedFloat32Array = heights.duplicate()
	for k: int in scaled.size():
		scaled[k] /= cell
	map.map_data = scaled
	shape.shape = map
	shape.scale = Vector3.ONE * cell
	body.add_child(shape)
	add_child(body)
	body.global_position = centre


func paint(with: ShaderMaterial) -> void:
	## An island with ground of its own kind. Called before the far mesh exists, which takes the same material.
	for n: Node in _tiles.get_children():
		(n as MeshInstance3D).material_override = with


func set_far(on: bool) -> void:
	## Across the sea the whole island is one coarse mesh and each kind of tree one group. That saves about 50 draw calls an island.
	if on and _whole == null and _tiles.get_child_count() > 0:
		_whole = MeshInstance3D.new()
		_whole.mesh = _chunk(0, 0, 4, count - 1)
		_whole.material_override = _tiles.get_child(0).material_override
		_whole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_whole)
		_whole.global_position = centre
	if _whole != null:
		_whole.visible = on
	_tiles.visible = not on
	for n: Node in get_children():
		if n is Forest:
			n.set_far(on)


func _add_mesh() -> void:
	add_child(_tiles)
	var mat: ShaderMaterial = Art.own("ground")
	Dressing.tint(mat, Dressing.block(area))
	for cj: int in range(0, count - 1, CHUNK):
		for ci: int in range(0, count - 1, CHUNK):
			var top: float = -99.0
			for j: int in range(cj, mini(cj + CHUNK, count - 1) + 1, 2):
				for i: int in range(ci, mini(ci + CHUNK, count - 1) + 1, 2):
					top = maxf(top, heights[j * count + i])
			if top < -4.5:
				continue
			for lod: Array in [[1, 0.0, 105.0], [2, 105.0, 230.0], [4, 230.0, 0.0]]:
				var m: MeshInstance3D = MeshInstance3D.new()
				m.mesh = _chunk(ci, cj, lod[0], CHUNK)
				m.material_override = mat
				m.visibility_range_begin = lod[1]
				m.visibility_range_end = lod[2]
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if lod[0] > 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				_tiles.add_child(m)
				m.global_position = centre + Vector3((ci + CHUNK / 2.0) * cell - half, 0, (cj + CHUNK / 2.0) * cell - half)


func _chunk(ci: int, cj: int, step: int, span: int) -> ArrayMesh:
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var c: PackedColorArray = []
	var idx: PackedInt32Array = []
	var w: int = int(mini(span, count - 1 - ci) / float(step)) + 1
	var d: int = int(mini(span, count - 1 - cj) / float(step)) + 1
	for j: int in d:
		for i: int in w:
			var gi: int = ci + i * step
			var gj: int = cj + j * step
			v.append(Vector3((i * step - span / 2.0) * cell, heights[gj * count + gi] - 0.12 * (step - 1), (j * step - span / 2.0) * cell))
			var l: float = heights[gj * count + maxi(gi - 1, 0)]
			var r: float = heights[gj * count + mini(gi + 1, count - 1)]
			var u: float = heights[maxi(gj - 1, 0) * count + gi]
			var o: float = heights[mini(gj + 1, count - 1) * count + gi]
			c.append(cover.colours[gj * count + gi])
			n.append(Vector3(l - r, 2.0 * cell, u - o).normalized())
	for j: int in d - 1:
		for i: int in w - 1:
			var a: int = j * w + i
			# Deep sea floor is never seen.
			if maxf(maxf(v[a].y, v[a + 1].y), maxf(v[a + w].y, v[a + w + 1].y)) < -4.5:
				continue
			idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func height_texture() -> ImageTexture:
	## Ground height in metres, for plants that place themselves.
	var img: Image = Image.create_from_data(count, count, false, Image.FORMAT_RF, heights.to_byte_array())
	img.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(img)


func shore_bytes(low: float, high: float) -> PackedByteArray:
	## Height packed into 8 bits between two levels, one byte per sample, north row first.
	var out: PackedByteArray = []
	out.resize(count * count)
	var k: float = 255.0 / (high - low)
	for i: int in heights.size():
		out[i] = clampi(int((heights[i] - low) * k + 0.5), 0, 255)
	return out
