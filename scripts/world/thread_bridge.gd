class_name ThreadBridge
extends Node3D
## A walkable ribbon between two rings. One temporary bridge exists at a time. Permanent ones never retract.

var from_id: String = ""
var to_id: String = ""
var bridge_id: String = ""
var permanent: bool = false
var formed: bool = false
var points: PackedVector3Array = []
## People and Iri currently on it.
var travellers: Array[Node3D] = []
var _strip: LinkStrip
var _body: StaticBody3D
var _age: float = 0.0
var _leaving: bool = false


func setup(a: ThreadRing, b: ThreadRing, instant: bool = false) -> void:
	from_id = a.ring_id
	to_id = b.ring_id
	bridge_id = a.bridge_id
	points = LinkStrip.arc(a.global_position + Vector3.UP * 0.06, b.global_position + Vector3.UP * 0.06, Data.file("feel_r1")["thread"]["sag"])
	_strip = LinkStrip.new(Data.tune("thread", "width_m"))
	add_child(_strip)
	_strip.lay(points)
	_strip.set_reveal(1.0 if instant else 0.0)
	if instant:
		_form()


func _physics_process(delta: float) -> void:
	_age += delta
	var form_s: float = Data.tune("thread", "form_s")
	if _leaving:
		var k: float = 1.0 - _age / float(Data.file("feel_r1")["thread"]["retract_s"])
		_strip.set_reveal(k)
		if k <= 0.0:
			queue_free()
	elif not formed:
		_strip.set_reveal(_age / form_s)
		if _age >= form_s:
			_form()


func _form() -> void:
	formed = true
	_strip.set_reveal(1.0)
	_body = StaticBody3D.new()
	_body.collision_layer = 1 << 10
	_body.collision_mask = 0
	add_child(_body)
	_body.global_transform = Transform3D.IDENTITY
	for i: int in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var s: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(Data.tune("thread", "width_m"), 0.2, a.distance_to(b) + 0.08)
		s.shape = box
		_body.add_child(s)
		s.global_transform = Transform3D(Basis.looking_at(b - a), (a + b) / 2.0 - Vector3.UP * 0.1)


func retract() -> void:
	_leaving = true
	formed = false
	_age = 0.0
	if _body != null:
		_body.queue_free()
		_body = null


func make_permanent() -> void:
	permanent = true


func holds(at: Vector3) -> bool:
	## Whether a point is on or just above the ribbon.
	if not formed:
		return false
	var a: Vector3 = points[0]
	var b: Vector3 = points[-1]
	var dir: Vector3 = Geo.flat(b - a)
	var t: float = Geo.flat(at - a).dot(dir) / dir.length_squared()
	if t < 0.02 or t > 0.98:
		return false
	var on: Vector3 = points[roundi(t * (points.size() - 1))]
	return Geo.flat_distance(on, at) < 1.4 and at.y > on.y - 0.6 and at.y < on.y + 2.6


func is_occupied(player: Node3D) -> bool:
	travellers = travellers.filter(func(n: Node3D) -> bool: return is_instance_valid(n) and holds(n.global_position))
	return not travellers.is_empty() or holds(player.global_position)
