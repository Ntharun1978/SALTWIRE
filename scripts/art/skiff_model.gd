class_name SkiffModel
extends Node3D
## Iri's skiff: a clinker hull with a lateen sail that fills, flaps and furls. Bow towards -Z, tiller aft.

const BOOM_DOWN: float = 0.16

var _yard: Node3D
var _sail: MeshInstance3D
var _mat: ShaderMaterial
var _tiller: Node3D
var _gift: MeshInstance3D
var _wake: MeshInstance3D
var _open: float = 0.0
var _belly: float = 0.0


func _ready() -> void:
	var k: MeshKit = MeshKit.new(17)
	k.grade = 0.1
	PropKit.hull(k, 4.3, 0.86, 0.62, 0.30, Art.c("tile_teal"), Art.c("cream"))
	# Floor boards sit above the water at every swell.
	for i: int in 5:
		k.box(Vector3((i - 2) * 0.24, 0.32, 0.35), Vector3(0.22, 0.06, 2.5 - absf(i - 2) * 0.35), Art.c("wood_light").darkened(0.05 * (i % 2)))
	k.box(Vector3(0, 0.50, 1.55), Vector3(1.05, 0.07, 0.42), Art.c("wood"))
	k.box(Vector3(0, 0.52, -0.62), Vector3(1.42, 0.08, 0.34), Art.c("wood"))
	k.box(Vector3(0, 0.36, -1.42), Vector3(0.70, 0.07, 0.6), Art.c("wood"))
	# Stem post with a carved curl, mast step, cleats, rope and the mail chest.
	k.tube(PackedVector3Array([Vector3(0, -0.2, -2.05), Vector3(0, 0.55, -2.24), Vector3(0, 1.02, -2.30), Vector3(0, 1.16, -2.20), Vector3(0, 1.08, -2.12)]), [0.09, 0.08, 0.07, 0.055, 0.035], 6, [Art.c("wood_dark")])
	k.cyl(Vector3(0, 0.2, -0.62), Vector3(0, 3.35, -0.50), 0.070, 0.045, Art.c("wood_light"), 7)
	k.ring(Vector3(0, 0.58, -0.61), Vector3.UP, 0.10, 0.035, Art.mat("brass", Art.BRASS), 10, 5)
	PropKit.rope_coil(k, Vector3(0.28, 0.40, -1.35), 0.19)
	k.box(Vector3(-0.30, 0.52, -0.12), Vector3(0.40, 0.30, 0.52), Art.mat("wood", Art.PLANK))
	k.box(Vector3(-0.30, 0.69, -0.12), Vector3(0.44, 0.07, 0.56), Art.c("tile_teal"))
	k.box(Vector3(-0.30, 0.62, 0.15), Vector3(0.10, 0.12, 0.03), Art.mat("brass", Art.BRASS))
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0, 3.0, -0.51), Vector3(s * 0.72, 0.62, 0.15), 0.022, 0.022, Art.c("rope"))
		k.ball(Vector3(s * 0.88, 0.30, 0.55), Vector3(0.09, 0.19, 0.14), Art.c("rope"), 7, 5)
	k.beam(Vector3(0, 3.2, -0.5), Vector3(0, 0.95, -2.24), 0.022, 0.022, Art.c("rope"))
	k.box(Vector3(0, 0.05, 2.20), Vector3(0.06, 0.9, 0.34), Art.c("wood_dark"))
	PropKit.lantern(k, Vector3(0, 1.0, -2.33), 0.065)
	add_child(k.node())
	_boards()

	_tiller = Node3D.new()
	_tiller.position = Vector3(0, 0.66, 2.12)
	var t: MeshKit = MeshKit.new()
	t.cyl(Vector3(0, 0, 0.1), Vector3(0, 0.14, -0.85), 0.035, 0.028, Art.c("wood_light"), 6)
	t.ball(Vector3(0, 0.14, -0.87), Vector3.ONE * 0.045, Art.mat("brass", Art.BRASS), 6, 4)
	_tiller.add_child(t.node())
	add_child(_tiller)

	_yard = Node3D.new()
	_yard.position = Vector3(0, 2.95, -0.50)
	add_child(_yard)
	var y: MeshKit = MeshKit.new()
	y.cyl(Vector3(0, -1.55, -1.15), Vector3(0, 1.75, 1.05), 0.045, 0.028, Art.c("wood_light"), 6)
	_yard.add_child(y.node())
	_mat = Art.own("sail")
	_sail = MeshInstance3D.new()
	_sail.mesh = _sail_mesh()
	_sail.material_override = _mat
	_yard.add_child(_sail)
	set_sail(0.0, 0.0)


func _boards() -> void:
	## Jaya's thanks: a name board on each quarter with two small waves.
	var k: MeshKit = MeshKit.new(3)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.90, 0.46, 0.95), Vector3(0.05, 0.20, 0.86), Art.c("cream"))
		for row: int in 2:
			for i: int in 5:
				k.box(Vector3(s * 0.93, 0.42 + row * 0.08 + 0.018 * (i % 2), 0.67 + i * 0.14), Vector3(0.02, 0.028, 0.13), Art.c("tile_teal"))
	_gift = k.node()
	add_child(_gift)
	_show_gift("")
	Events.quest_completed.connect(_show_gift)


func _show_gift(_id: String) -> void:
	_gift.visible = QuestBook.has_grant("hull_decal")


func _sail_mesh() -> ArrayMesh:
	## A triangle between the yard and the sheet. UV.x runs along the yard, UV.y down to the free corner.
	var low: Vector3 = Vector3(0, -1.50, -1.11)
	var high: Vector3 = Vector3(0, 1.70, 1.02)
	var clew: Vector3 = Vector3(0, -2.05, 1.75)
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var idx: PackedInt32Array = []
	var n: int = 12
	for j: int in n + 1:
		for i: int in n + 1:
			var a: float = float(i) / n
			var d: float = float(j) / n
			v.append(low.lerp(high, a).lerp(clew, d))
			uv.append(Vector2(a, d))
	for j: int in n:
		for i: int in n:
			var q: int = j * (n + 1) + i
			idx.append_array([q, q + 1, q + n + 1, q + 1, q + n + 2, q + n + 1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func set_sail(open: float, speed: float) -> void:
	## `open` 0 is furled to the yard, 1 is full. Speed fills the belly and quiets the flapping.
	if _mat == null:
		return
	_open = lerpf(_open, open, 0.10) if is_inside_tree() else open
	_belly = lerpf(_belly, clampf(speed / 15.0, 0.0, 1.0), 0.06)
	_mat.set_shader_parameter("open", _open)
	_mat.set_shader_parameter("belly", _belly)
	_yard.rotation = Vector3(0, -0.30 * _open * (0.4 + _belly), 0.06 * _belly)
	_yard.position.y = 2.95 - BOOM_DOWN * (1.0 - _open)
	_tiller.rotation.y = 0.05 * sin(Time.get_ticks_msec() * 0.0013) * (0.4 + _belly)
