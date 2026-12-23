class_name SignalLink
extends Node3D
## A temporary link from a charged source to a receiver. The next pulse takes it, then it dissolves.

signal delivered(source_id: String, receiver_id: String)

var source: ThreadRing
var receiver: ThreadRing
var _strip: LinkStrip
var _pulse: MeshInstance3D
var _travel: float = -1.0
var _age: float = 0.0


func setup(a: ThreadRing, b: ThreadRing) -> void:
	source = a
	receiver = b
	_strip = LinkStrip.new(0.26)
	add_child(_strip)
	_pulse = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = 0.3
	s.height = 0.6
	s.radial_segments = 10
	s.rings = 5
	_pulse.mesh = s
	_pulse.material_override = _strip.material_override
	_pulse.top_level = true
	_pulse.visible = false
	add_child(_pulse)
	_lay()


func _lay() -> void:
	if is_instance_valid(source) and is_instance_valid(receiver):
		_strip.lay(LinkStrip.arc(source.anchor(), receiver.anchor(), 0.04, 14), false)


func send() -> void:
	## A pulse has left the source. It can use this link once.
	if _travel < 0.0:
		_travel = 0.0
		_pulse.visible = true


func is_carrying() -> bool:
	return _travel >= 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(source) or not is_instance_valid(receiver):
		queue_free()
		return
	_strip.set_reveal(_age / float(Data.tune("thread", "form_s")))
	_lay()
	if _travel < 0.0:
		return
	var length: float = source.anchor().distance_to(receiver.anchor())
	_travel += float(Data.file("feel_r1")["thread"]["pulse_speed"]) * delta
	_pulse.global_position = source.anchor().lerp(receiver.anchor(), clampf(_travel / maxf(length, 0.1), 0.0, 1.0))
	if _travel >= length:
		_travel = -1.0
		var ids: Array = [source.ring_id, receiver.ring_id]
		queue_free()
		delivered.emit(ids[0], ids[1])
		Events.pulse_returned.emit(ids[1])
