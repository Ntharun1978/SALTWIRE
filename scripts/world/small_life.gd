class_name SmallLife
extends Node3D
## The small things that make a place seem lived in: smoke over the chimneys, spray where swell meets rock, gulls far off.
## Two draw calls for an island. All movement is worked out in the vertex shaders. The low quality setting leaves it out.

const SMOKE: int = 5
const SPRAY: int = 3
const MOST_SPRAY: int = 26
const APART_M: float = 13.0
const GULLS: int = 11

var _home: Terrain
var _spots: Array[Array] = []


static func make(dress: Dressing) -> SmallLife:
	var n: SmallLife = SmallLife.new()
	n._home = dress.region.terrain
	n._chimneys(dress)
	n._breakers()
	n._puffs()
	n._gulls()
	return n


func _ready() -> void:
	Events.settings_changed.connect(func(_key: String) -> void: _obey())
	_obey()


func _obey() -> void:
	visible = Settings.get_value("rich_detail")


func _chimneys(dress: Dressing) -> void:
	## Two hearths in three are lit. The numbers follow TownKit.house.
	var i: int = 0
	for h: Array in dress.spec.get("houses", []):
		i += 1
		if i % 3 == 0:
			continue
		var at: Vector3 = dress.footing(h[0], h[1], maxf(h[3], h[4]) * 0.5)
		var rise: float = minf(h[3], h[4]) * 0.42
		var top: Vector3 = Vector3(float(h[3]) * 0.28, 2.9 * float(h[5]) + rise * 1.4 + 0.45, -float(h[4]) * 0.16)
		for j: int in SMOKE:
			_spots.append([at + Basis(Vector3.UP, deg_to_rad(h[2])) * top, 0.0, float(j) / SMOKE, fposmod(i * 0.37, 1.0)])


func _breakers() -> void:
	## Steep rock at the water's edge with open sea in front of it.
	var t: Terrain = _home
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 91
	var found: Array[Vector3] = []
	var out: int = int(20.0 / t.cell)
	for i: int in 6000:
		if found.size() >= MOST_SPRAY:
			break
		var x: int = rng.randi_range(out, t.count - out - 1)
		var y: int = rng.randi_range(out, t.count - out - 1)
		var k: int = y * t.count + x
		var h: float = t.heights[k]
		if h < -0.7 or h > 0.5:
			continue
		var fall: Vector2 = Vector2(t.heights[k - 1] - t.heights[k + 1], t.heights[k - t.count] - t.heights[k + t.count]) / (2.0 * t.cell)
		if fall.length() < 0.55:
			continue
		var way: Vector2 = fall.normalized() * out
		if t.heights[(y + roundi(way.y)) * t.count + x + roundi(way.x)] > -3.0:
			continue
		var at: Vector3 = Vector3(t.centre.x - t.half + x * t.cell, 0.05, t.centre.z - t.half + y * t.cell)
		if found.any(func(p: Vector3) -> bool: return p.distance_to(at) < APART_M):
			continue
		found.append(at)
		for j: int in SPRAY:
			_spots.append([at + Vector3(way.x, 0, way.y).normalized() * 0.6, 1.0, float(j) / SPRAY, rng.randf()])


func _puffs() -> void:
	if _spots.is_empty():
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(2, 2)
	mm.mesh = q
	mm.instance_count = _spots.size()
	for i: int in _spots.size():
		var s: Array = _spots[i]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, s[0]))
		mm.set_instance_custom_data(i, Color(s[1], s[2], s[3], 0.0))
	add_child(_node(mm, "puffs", 210.0))


func _gulls() -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _gull()
	mm.instance_count = GULLS
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(_home.area)
	for i: int in GULLS:
		var a: float = rng.randf() * TAU
		var far: float = _home.half * rng.randf_range(0.45, 0.95)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, _home.centre + Vector3(cos(a) * far, rng.randf_range(17.0, 44.0), sin(a) * far)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	add_child(_node(mm, "gull", 420.0))


func _node(mm: MultiMesh, shader: String, reach: float) -> MultiMeshInstance3D:
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Art.shader(shader)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = reach + _home.half
	n.extra_cull_margin = 30.0
	return n


func _gull() -> ArrayMesh:
	## A slim body and two bent wings, nose to -Z. UV.x is how far out on the wing a corner is.
	var v: PackedVector3Array = [Vector3(0, 0, -0.32), Vector3(0.07, 0, 0.02), Vector3(-0.07, 0, 0.02), Vector3(0.05, 0, 0.34), Vector3(-0.05, 0, 0.34)]
	var uv: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var idx: PackedInt32Array = [0, 1, 2, 2, 1, 3, 2, 3, 4]
	for s: float in [1.0, -1.0]:
		var b: int = v.size()
		v.append_array([Vector3(0.04 * s, 0, -0.10), Vector3(0.04 * s, 0, 0.12), Vector3(0.36 * s, 0, -0.17), Vector3(0.36 * s, 0, 0.05), Vector3(0.80 * s, 0, 0.10)])
		uv.append_array([Vector2(0.0, 0), Vector2(0.0, 0), Vector2(0.45, 0), Vector2(0.45, 0), Vector2(1.0, 0)])
		idx.append_array([b, b + 2, b + 1, b + 1, b + 2, b + 3, b + 2, b + 4, b + 3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
