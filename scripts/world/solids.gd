class_name Solids
extends Node3D
## Static collision and matching meshes for one region. Blocks marked as rims can be mantled.
## The mesh is dressed from the colour: stone gets cut courses, flagstones and a coping, timber gets boards.

const STONE: Array[String] = ["stone", "stone_dark", "stone_warm"]
const TIMBER: Array[String] = ["wood", "wood_light", "wood_dark"]
const BOARD_M: float = 0.34
const CAMERA_ONLY: int = 1 << 11

var kit: MeshKit = MeshKit.new()
## Edging that is too flat to need a shadow.
var skin: MeshKit = MeshKit.new(3)
var _rim: StaticBody3D
var _plain: StaticBody3D
var _screen: StaticBody3D


func _init() -> void:
	kit.grade = 0.16
	_rim = _body()
	_rim.add_to_group("rim")
	_plain = _body()


func _body() -> StaticBody3D:
	var b: StaticBody3D = StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	add_child(b)
	return b


static func _is(col: Color, ids: Array[String]) -> bool:
	return ids.any(func(id: String) -> bool: return col.is_equal_approx(Art.c(id)))


func block(centre: Vector3, size: Vector3, col: Color, yaw: float = 0.0, rim: bool = true, top: Variant = null) -> void:
	solid(centre, size, Basis(Vector3.UP, yaw), rim)
	kit.at(centre, yaw)
	skin.at(centre, yaw)
	if _is(col, STONE):
		_stone_block(size, col, top if top is Color else col)
	elif _is(col, TIMBER):
		_deck(size, col, top if top is Color else col)
	elif col.is_equal_approx(Art.c("bark")):
		_branch_floor(size, top if top is Color else col)
	elif col.is_equal_approx(Art.c("plaster")):
		kit.box(Vector3.ZERO, size, Color(col, Art.PLASTER))
	else:
		kit.box(Vector3.ZERO, size, col, top)
	skin.pop()
	kit.pop()


func _stone_block(size: Vector3, col: Color, top: Color) -> void:
	kit.box(Vector3.ZERO, size, Color(col, Art.BLOCK), Color(top, Art.PAVING))
	if minf(size.x, size.z) < 4.0:
		return
	# A proud coping of long pale stones around the edge.
	var h: Vector3 = size / 2.0
	var edge: Color = Art.c("stone").lightened(0.10)
	for s: float in [-1.0, 1.0]:
		for side: Array in [[size.x, Vector3(0, h.y - 0.13, s * (h.z - 0.17)), false], [size.z, Vector3(s * (h.x - 0.17), h.y - 0.13, 0), true]]:
			var n: int = maxi(1, roundi(float(side[0]) / 1.9))
			var run: float = float(side[0]) / n
			for i: int in n:
				var along: float = -float(side[0]) / 2.0 + run * (i + 0.5)
				var at: Vector3 = side[1] + (Vector3(0, 0, along) if side[2] else Vector3(along, 0, 0))
				skin.box(at, Vector3(0.58, 0.30, run - 0.05) if side[2] else Vector3(run - 0.05, 0.30, 0.58), edge)


func _deck(size: Vector3, col: Color, top: Color) -> void:
	## Boards on beams.
	var h: Vector3 = size / 2.0
	var across: bool = size.x >= size.z
	var long: float = size.x if across else size.z
	var wide: float = size.z if across else size.x
	_boards(long, wide, h.y, top, across)
	var thick: float = minf(size.y - 0.09, 0.34)
	for s: float in [-0.92, 0.0, 0.92]:
		var at: Vector3 = Vector3(0, h.y - 0.09 - thick / 2.0, s * h.z) if across else Vector3(s * h.x, h.y - 0.09 - thick / 2.0, 0)
		kit.box(at, Vector3(long, thick, 0.26) if across else Vector3(0.26, thick, long), col.darkened(0.15))


func _boards(long: float, wide: float, y: float, col: Color, across: bool) -> void:
	var n: int = maxi(1, roundi(long / BOARD_M))
	var run: float = long / n
	for i: int in n:
		var at: float = -long / 2.0 + run * (i + 0.5)
		var w: float = wide + kit.rng.randf_range(-0.02, 0.12)
		var tone: Color = col.lightened(0.10) if i % 5 == 2 else (col.darkened(0.12) if i % 7 == 4 else col)
		kit.box(Vector3(at, y - 0.045, 0) if across else Vector3(0, y - 0.045, at), Vector3(run - 0.035, 0.09, w) if across else Vector3(w, 0.09, run - 0.035), tone)


func _branch_floor(size: Vector3, top: Color) -> void:
	## A landing woven from living wood.
	for i: int in 9:
		var x: float = lerpf(-0.44, 0.44, i / 8.0) * size.x
		var r: float = size.x * 0.066
		var reach: float = sqrt(maxf(0.0, 0.34 - pow(x / size.x, 2.0))) * size.z * 1.05
		kit.push(Transform3D(Basis(Vector3.RIGHT, 0.0).scaled(Vector3(1, 0.5, 1)), Vector3(x, size.y / 2.0 - r * 0.5, 0)))
		kit.tube(PackedVector3Array([Vector3(0, -0.5, -reach - 0.6), Vector3(0, 0, -reach * 0.5), Vector3(0, 0, reach * 0.5), Vector3(0, -0.5, reach + 0.6)]), [r * 0.5, r, r, r * 0.4], 6, [Color(top, Art.BARK)])
		kit.pop()


func solid(centre: Vector3, size: Vector3, turn: Basis = Basis.IDENTITY, rim: bool = true) -> void:
	var s: CollisionShape3D = CollisionShape3D.new()
	var b: BoxShape3D = BoxShape3D.new()
	b.size = size
	s.shape = b
	s.transform = Transform3D(turn, centre)
	(_rim if rim else _plain).add_child(s)


func screen(centre: Vector3, radius: float) -> void:
	## Stops the camera and nothing else, for things that stand over Iri's head and would hide her.
	if _screen == null:
		_screen = _body()
		_screen.collision_layer = CAMERA_ONLY
	var s: CollisionShape3D = CollisionShape3D.new()
	var b: SphereShape3D = SphereShape3D.new()
	b.radius = radius
	s.shape = b
	s.position = centre
	_screen.add_child(s)


func pillar(foot: Vector3, height: float, radius: float) -> void:
	var s: CollisionShape3D = CollisionShape3D.new()
	var c: CylinderShape3D = CylinderShape3D.new()
	c.radius = radius
	c.height = height
	s.shape = c
	s.position = foot + Vector3.UP * height / 2.0
	_plain.add_child(s)


func plank(a: Vector3, b: Vector3, width: float, col: Color, thick: float = 0.24) -> void:
	## A walkable board or ramp whose top runs from a to b.
	var d: Vector3 = b - a
	var turn: Basis = Basis.looking_at(d.normalized())
	var mid: Vector3 = (a + b) / 2.0 - turn.y * thick / 2.0
	kit.push(Transform3D(turn, mid))
	if _is(col, TIMBER):
		_boards(d.length() + 0.1, width, thick / 2.0, col, false)
		for s: float in [-1.0, 1.0]:
			kit.box(Vector3(s * (width / 2.0 - 0.14), thick / 2.0 - 0.09 - 0.11, 0), Vector3(0.16, 0.22, d.length()), col.darkened(0.25))
	elif _is(col, STONE):
		kit.box(Vector3.ZERO, Vector3(width, thick, d.length()), Color(col, Art.BLOCK), Color(col, Art.PAVING))
		for s: float in [-1.0, 1.0]:
			kit.box(Vector3(s * (width / 2.0 - 0.1), 0.01, 0), Vector3(0.34, thick, d.length()), col.lightened(0.1))
	elif col.is_equal_approx(Art.c("bark_light")):
		for i: int in 5:
			var x: float = lerpf(-0.4, 0.4, i / 4.0) * width
			kit.push(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 0.55, 1)), Vector3(x, thick / 2.0 - width * 0.07, 0)))
			kit.cyl(Vector3(0, 0, -d.length() / 2.0 - 0.8), Vector3(0, 0, d.length() / 2.0 + 0.8), width * 0.13, width * 0.12, Color(col, Art.BARK), 7)
			kit.pop()
	else:
		kit.box(Vector3.ZERO, Vector3(width, thick, d.length()), col)
	kit.pop()
	solid(mid, Vector3(width, thick, d.length() + 0.1), turn, false)


func finish() -> void:
	add_child(kit.node())
	add_child(skin.node(null, false))
