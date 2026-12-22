class_name Forest
extends Node3D
## The trees and other repeated plants of one island: MultiMeshes per square of ground, three levels of detail.

const SQUARE: float = 84.0
const FULL_M: float = 52.0
const MID_M: float = 135.0

static var _meshes: Dictionary = {}

var _near: Node3D = Node3D.new()
var _far: Node3D = null
## What to show across the sea: species, level and every spot.
var _all: Array[Array] = []


func _init() -> void:
	add_child(_near)


func set_far(on: bool) -> void:
	## One group per kind for the whole island.
	if on and _far == null:
		_far = Node3D.new()
		add_child(_far)
		for a: Array in _all:
			_show(_group(a[0], a[1], a[2], global_position), global_position, 0.0, 0.0, false, _far)
	if _far != null:
		_far.visible = on
	_near.visible = not on


static func mesh(species: String, lod: int) -> ArrayMesh:
	var key: String = "%s_%d" % [species, lod]
	if not _meshes.has(key):
		_meshes[key] = FloraKit.new(hash(species) % 1000).build(Dressing.plant(species), lod)
	return _meshes[key]


static func release() -> void:
	_meshes.clear()


func plant(species: String, spots: Array[Transform3D], lods: int = 3, far: float = 0.0, shadows: bool = true, first: int = 0) -> void:
	## Groups the spots by square and adds one MultiMesh per square and level, from level `first`.
	if far == 0.0 and not spots.is_empty():
		_all.append([species, lods - 1, spots])
	var squares: Dictionary = {}
	for t: Transform3D in spots:
		var key: Vector2i = Vector2i(floori(t.origin.x / SQUARE), floori(t.origin.z / SQUARE))
		if not squares.has(key):
			squares[key] = []
		squares[key].append(t)
	for key: Vector2i in squares:
		var group: Array = squares[key]
		var mid: Vector3 = Vector3.ZERO
		for t: Transform3D in group:
			mid += t.origin / group.size()
		for lod: int in range(first, lods):
			var mm: MultiMesh = _group(species, lod, group, mid)
			_show(mm, mid, [0.0, FULL_M, MID_M][lod], far if lod == lods - 1 else [FULL_M, MID_M][lod], shadows and lods == 1)
			if lod == 1 and shadows:
				# The lighter model casts the shadow of the full one.
				_show(mm, mid, 0.0, FULL_M, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _group(species: String, lod: int, spots: Array, mid: Vector3) -> MultiMesh:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh(species, lod)
	mm.instance_count = spots.size()
	for i: int in spots.size():
		mm.set_instance_transform(i, Transform3D(spots[i].basis, spots[i].origin - mid))
	return mm


func _show(mm: MultiMesh, mid: Vector3, near: float, far: float, shadows: bool, under: Node3D = _near) -> MultiMeshInstance3D:
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.visibility_range_begin = near
	n.visibility_range_end = far
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(n)
	n.global_position = mid
	return n


func plant_grove(trees: Array[Dictionary], species: Array) -> void:
	var by: Dictionary = {}
	for t: Dictionary in trees:
		var s: String = species[int(t["kind"]) % species.size()]
		if not by.has(s):
			by[s] = [] as Array[Transform3D]
		by[s].append(Transform3D(Basis(Vector3.UP, t["turn"]).scaled(Vector3.ONE * float(t["size"])), t["at"]))
	var all: Array[Transform3D] = []
	for s: String in by:
		plant(s, by[s], 2, MID_M)
		all.append_array(by[s])
	# Far away every kind shares one silhouette, which saves a draw call per kind and square.
	plant(species[0], all, 3, 0.0, false, 2)
