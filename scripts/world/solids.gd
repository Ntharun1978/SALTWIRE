class_name Solids
extends Node3D
## Static collision and matching meshes for one region. Blocks marked as rims can be mantled.

var kit: MeshKit = MeshKit.new()
var _rim: StaticBody3D
var _plain: StaticBody3D


func _init() -> void:
	_rim = _body()
	_rim.add_to_group("rim")
	_plain = _body()


func _body() -> StaticBody3D:
	var b: StaticBody3D = StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	add_child(b)
	return b


func block(centre: Vector3, size: Vector3, col: Color, yaw: float = 0.0, rim: bool = true, top: Variant = null) -> void:
	kit.at(centre, yaw)
	kit.box(Vector3.ZERO, size, col, top)
	kit.pop()
	solid(centre, size, Basis(Vector3.UP, yaw), rim)


func solid(centre: Vector3, size: Vector3, turn: Basis = Basis.IDENTITY, rim: bool = true) -> void:
	var s: CollisionShape3D = CollisionShape3D.new()
	var b: BoxShape3D = BoxShape3D.new()
	b.size = size
	s.shape = b
	s.transform = Transform3D(turn, centre)
	(_rim if rim else _plain).add_child(s)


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
	kit.box(Vector3.ZERO, Vector3(width, thick, d.length()), col)
	kit.pop()
	solid(mid, Vector3(width, thick, d.length() + 0.1), turn, false)


func finish() -> void:
	add_child(kit.node())
