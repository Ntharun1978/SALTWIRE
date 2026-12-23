class_name FoldLandmark
extends Node3D
## What The Fold looks like from the open sea: pleated cliffs, giant paper fans, masts and a hundred hanging sails.
## It belongs to the ground, so it stays when the rest of the island sleeps.

## East, north, radius, spread in degrees, turn in degrees, lean. They stand on the hills like open shells.
const FANS: Array = [
	[-62, -112, 50, 176, 20, 0.10], [-26, -138, 34, 168, -8, 0.16], [-98, -104, 31, 160, 46, 0.14],
	[46, 84, 46, 172, 60, 0.12], [80, 66, 32, 165, 26, 0.18], [14, 96, 28, 160, 88, 0.15],
	[158, 36, 38, 172, 30, 0.12], [148, -140, 40, 170, 38, 0.10], [52, -158, 30, 165, 12, 0.14],
]
## Plateaus with pleated walls: east, north, radius, height.
const CLIFFS: Array = [
	[-108, 98, 8, 14], [-38, 6, 34, 16], [-84, 24, 13, 16], [20, -28, 17, 26], [64, -48, 14, 32],
	[108, -88, 39, 40], [54, -90, 7, 28], [-14, 52, 15, 24], [-152, 22, 14, 19],
]
## Masts: east, north, height above the ground.
const MASTS: Array = [
	[-62, -112, 58], [-20, -92, 46], [44, 78, 56], [-14, 52, 44], [152, 40, 60], [150, -10, 62],
	[138, -122, 40], [64, -132, 48], [-120, -60, 44], [-150, 20, 34], [96, 10, 48], [8, 20, 40],
]
## Which masts share a line, and how many sails hang on it.
const LINES: Array = [[0, 1, 9], [1, 7, 11], [7, 6, 10], [6, 5, 12], [5, 4, 8], [4, 2, 12], [2, 3, 9], [3, 11, 7], [0, 8, 10], [8, 9, 9], [10, 5, 7], [2, 10, 8]]

var region: Region
var _k: MeshKit = MeshKit.new(77)
var _lines: PackedVector3Array = []
var _faces: PackedVector3Array = []
var _ways: Array[PackedVector3Array] = []


static func make(of: Region) -> FoldLandmark:
	var l: FoldLandmark = FoldLandmark.new()
	l.region = of
	return l


func _ready() -> void:
	for w: Dictionary in Dressing.block("fold")["paths"]:
		var line: PackedVector3Array = []
		for p: Array in w["p"]:
			line.append(region.enu(p[0], p[1], 0))
		_ways.append(line)
	for pair: Array in [["BRIDGE_N", "BRIDGE_S"], ["SHORT_TOP", "SHORT_LOW"]]:
		_ways.append(PackedVector3Array([region.pt(pair[0]), region.pt(pair[1])]))
	for f: Array in FANS:
		_fan(f)
	for c: Array in CLIFFS:
		_cliff(c)
	var skin: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	skin.backface_collision = true
	skin.set_faces(_faces)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = skin
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(shape)
	add_child(body)
	for m: Array in MASTS:
		_mast(m)
	var walls: MeshInstance3D = _k.node()
	# The ground under them casts the big shadows already.
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(walls)
	_sails()
	_kites()


func _fan(f: Array) -> void:
	var at: Vector3 = region.on_ground(f[0], f[1], -1.5)
	# Colours run in rings, so each fan reads as one painted sheet.
	var warm: bool = int(f[2]) % 4 == 0
	var bands: Array = [[0.2, FoldKit.canvas("fold_plum_deep")], [0.46, FoldKit.canvas("fold_cream") if warm else FoldKit.canvas("fold_sky")], [0.60, FoldKit.canvas("fold_plum")], [0.80, FoldKit.canvas("fold_cream")], [1.0, FoldKit.canvas("fold_sky_deep") if warm else FoldKit.canvas("fold_plum_deep")]]
	_k.push(Transform3D(Basis(Vector3.UP, deg_to_rad(f[4])) * Basis(Vector3.RIGHT, -float(f[5])), at))
	FoldKit.fan(_k, f[2], deg_to_rad(f[3]), 17, bands, 0.035)
	_k.ball(Vector3.ZERO, Vector3.ONE * float(f[2]) * 0.09, Art.c("fold_plum_deep"), 10, 6)
	_k.pop()
	var turn: Basis = Basis(Vector3.UP, deg_to_rad(f[4]))
	region.solids.solid(at + Vector3.UP * float(f[2]) * 0.3, Vector3(float(f[2]) * 1.7, float(f[2]) * 0.7, 1.6), turn, false)


func _cliff(c: Array) -> void:
	## Accordion folds around a plateau: broad, deep and uneven, like a paper fan stood on edge. They are solid.
	## Folds are left out where a path, a ladder or another plateau joins.
	var r: float = c[2]
	var top: float = c[3]
	var n: int = maxi(roundi(TAU * r / 3.4) / 2 * 2, 14)
	for i: int in n:
		var a: float = TAU * i / n
		var b: float = TAU * (i + 1) / n
		var out_first: bool = i % 2 == 0
		var ga: float = _ground(c, a, r + 5.0)
		var gb: float = _ground(c, b, r + 5.0)
		if maxf(maxf(ga, gb), _ground(c, (a + b) / 2.0, r + 3.0)) > top - 2.4 or _near_ladder(_at(c, (a + b) / 2.0, r + 2.0, 0)) or _on_way(_at(c, (a + b) / 2.0, r + 2.5, 0)):
			continue
		var low: float = minf(ga, gb) - 1.5
		var deep: float = 3.6 + 0.9 * sin(i * 1.7)
		var ra: float = r + (deep if out_first else 0.8)
		var rb: float = r + (0.8 if out_first else deep)
		var tall: float = top - low
		var marks: Array = [0.0, 0.22, 0.55, 0.62, maxf(1.0 - 0.8 / tall, 0.7), 1.0]
		for m: int in 5:
			# Folds lean back a little as they climb.
			var s0: float = 1.0 - 0.35 * marks[m]
			var s1: float = 1.0 - 0.35 * marks[m + 1]
			_solid(_at(c, a, r + (ra - r) * s0, low + tall * marks[m]), _at(c, b, r + (rb - r) * s0, low + tall * marks[m]), _at(c, b, r + (rb - r) * s1, low + tall * marks[m + 1]), _at(c, a, r + (ra - r) * s1, low + tall * marks[m + 1]))
		var crest: float = a if out_first else b
		var valley: float = b if out_first else a
		var foot: Vector3 = _at(c, crest, r + deep, low)
		var head: Vector3 = _at(c, crest, r + deep * 0.65, top)
		FoldKit.curtain(_k, foot, _at(c, valley, r + 0.8, low), _at(c, valley, r + 0.52, top), head, marks, out_first, _at(c, crest, r, top) - head)
		if out_first:
			FoldKit.stay(_k, foot, head, _at(c, a, r - 0.4, top))
		_solid(_at(c, a, r - 0.8, top + 0.04), _at(c, a, r + (ra - r) * 0.65, top), _at(c, b, r + (rb - r) * 0.65, top), _at(c, b, r - 0.8, top + 0.04), Art.mat("fold_paper", Art.CLOTH))


func _solid(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Variant = null) -> void:
	## What a body meets. With a colour it is drawn as well.
	if col is Color:
		_k.quad(a, b, c, d, col)
	_faces.append_array([a, b, c, a, c, d])


func _near_ladder(at: Vector3) -> bool:
	for id: String in ["LADDER_B", "LADDER_H", "STAIR_LOW"]:
		if Geo.flat_distance(at, Terrain.site(id, "fold")) < 3.6:
			return true
	return false


func _on_way(at: Vector3) -> bool:
	## True where someone walks through: every path, the footbridge and the shortcut ribbon.
	var p: Vector2 = Vector2(at.x, at.z)
	for w: PackedVector3Array in _ways:
		for i: int in w.size() - 1:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, Vector2(w[i].x, w[i].z), Vector2(w[i + 1].x, w[i + 1].z))
			if near.distance_to(p) < 4.6:
				return true
	return false


func _at(c: Array, a: float, r: float, y: float) -> Vector3:
	return region.enu(c[0] + cos(a) * r, c[1] + sin(a) * r, y)


func _ground(c: Array, a: float, r: float) -> float:
	return region.terrain.height_at(_at(c, a, r, 0))


func mast_top(i: int) -> Vector3:
	return region.on_ground(MASTS[i][0], MASTS[i][1], MASTS[i][2])


func _mast(m: Array) -> void:
	var foot: Vector3 = region.on_ground(m[0], m[1], -1.0)
	var top: Vector3 = foot + Vector3.UP * (float(m[2]) + 1.0)
	_k.cyl(foot, top, 0.85, 0.32, Art.c("wood"), 8)
	for t: float in [0.35, 0.65, 0.97]:
		_k.ring(foot.lerp(top, t), Vector3.UP, 0.9 - 0.5 * t, 0.12, Art.c("brass"), 10, 4)
	_k.cyl(top - Vector3(4.5, 1.2, 0), top - Vector3(-4.5, 1.2, 0), 0.2, 0.2, Art.c("wood_dark"), 6)
	_k.ball(top + Vector3.UP * 0.5, Vector3.ONE * 0.8, Art.c("fold_plum"), 8, 5)
	region.solids.pillar(foot, 12.0, 0.8)


func _sails() -> void:
	var k: MeshKit = MeshKit.new(12)
	FoldKit.sail(k, 5.6, 7.6, Color.WHITE, Color(0.55, 0.45, 0.66), 0.14)
	# A painted mouth: three rings, because every sail is a speaker.
	for r: float in [0.55, 1.05, 1.55]:
		_ring(k, Vector3(0, -3.4, 1.02), r, 0.2, Color(0.42, 0.34, 0.52, 0.8))
		if r > 0.6:
			_ring(k, Vector3(0, -3.4, 0.88), -r, 0.2, Color(0.42, 0.34, 0.52, 0.8))
	var spots: Array[Transform3D] = []
	for l: Array in LINES:
		var a: Vector3 = mast_top(l[0]) - Vector3.UP * 1.2
		var b: Vector3 = mast_top(l[1]) - Vector3.UP * 1.2
		var line: PackedVector3Array = LinkStrip.arc(a, b, 0.07, 14)
		for i: int in line.size() - 1:
			_lines.append_array([line[i], line[i + 1]])
		var along: Vector3 = Geo.flat(b - a).normalized()
		for i: int in int(l[2]):
			var t: float = (i + 1.0) / (int(l[2]) + 1.0)
			var p: Vector3 = a.lerp(b, t) - Vector3.UP * a.distance_to(b) * 0.07 * 4.0 * t * (1.0 - t)
			var turn: Basis = Basis.looking_at(along.cross(Vector3.UP)) if i % 7 else Basis.looking_at(Vector3.UP.cross(along))
			spots.append(Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.86 + 0.12 * (i % 4))), p))
	var tints: Array[Color] = [Art.c("fold_cream"), Art.c("fold_cream"), Art.c("fold_sky"), Art.c("fold_plum_pale"), Art.c("fold_cream"), Art.c("fold_sky_pale"), Art.c("fold_rose")]
	add_child(crowd(k.commit(_wind(0.9)), spots, tints))



static func _ring(k: MeshKit, at: Vector3, r: float, w: float, col: Color) -> void:
	## A flat painted ring. A negative radius faces the other way.
	var side: float = signf(r)
	var n: int = 10
	for i: int in n:
		var a: float = TAU * i / n * side
		var b: float = TAU * (i + 1) / n * side
		var p: Vector3 = Vector3(cos(a), sin(a), 0)
		var q: Vector3 = Vector3(cos(b), sin(b), 0)
		k.quad(at + p * absf(r), at + p * (absf(r) + w), at + q * (absf(r) + w), at + q * absf(r), col)


static func _wind(strength: float) -> ShaderMaterial:
	var m: ShaderMaterial = Art.own("fold_cloth")
	m.set_shader_parameter("wind", strength)
	return m


static func crowd(mesh: Mesh, spots: Array[Transform3D], tints: Array[Color], shadows: bool = false) -> MultiMeshInstance3D:
	var m: MultiMesh = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = spots.size()
	for i: int in spots.size():
		m.set_instance_transform(i, spots[i])
		m.set_instance_color(i, tints[i % tints.size()])
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _kites() -> void:
	## Bright fishing kites high over the island, each on its own string.
	var tints: Array[Color] = [Art.c("fold_sky"), Art.c("fold_cream"), Art.c("fold_rose"), Art.c("fold_plum"), Art.c("fold_mint"), Art.c("apricot")]
	for shape: int in 3:
		var k: MeshKit = MeshKit.new(shape)
		FoldKit.kite(k, 4.6, Color(1, 1, 1, 0.55), Color(0.62, 0.55, 0.68, 0.55), shape)
		for i: int in 5:
			k.sheet(Vector3(-0.6, -5.0 - i * 1.5, 0), Vector3(0.6, -5.0 - i * 1.5, 0), Vector3(0, -6.1 - i * 1.5, 0.2), Vector3(0, -6.1 - i * 1.5, -0.2), Color(0.95, 0.92, 0.9, 0.3))
		var spots: Array[Transform3D] = []
		for i: int in 20:
			var a: float = (i * 3 + shape) * 2.39996
			var r: float = 34.0 + 150.0 * sqrt((i + 0.5) / 20.0)
			var foot: Vector3 = region.on_ground(cos(a) * r, sin(a) * r)
			var p: Vector3 = Vector3(foot.x + 14.0, maxf(foot.y, 0.0) + 42.0 + 11.0 * ((i * 7 + shape) % 5), foot.z - 6.0)
			spots.append(Transform3D(Basis.from_euler(Vector3(-0.5, 2.3 + 0.3 * sin(i * 2.0), 0.2 * sin(i * 5.0))), p))
			_lines.append_array([foot, p])
		add_child(crowd(k.commit(_wind(1.6)), spots, tints))
	var strings: MeshKit = MeshKit.new()
	for i: int in range(0, _lines.size(), 2):
		strings.cyl(_lines[i], _lines[i + 1], 0.045, 0.045, Art.c("fold_wool_dark"), 3, false)
	add_child(strings.node(null, false))
