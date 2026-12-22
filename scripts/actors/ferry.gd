class_name Ferry
extends Node3D
## Lio's ferry. It circles the pier until the names are put back, then moors at the right house.

var world: Node
var home: bool = false
var _t: float = 0.0
var _model: Node3D
var _going: bool = false


func _ready() -> void:
	_model = FerryModel.new()
	add_child(_model)


func _house() -> Vector3:
	return Geo.flat(Terrain.site("FERRY_HOUSE")) + Vector3(5, 0, 4)


func go_home() -> void:
	_going = true
	global_position = _house() + Vector3(28, 0, 20)
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(self, "global_position", _house(), 6.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	rotation.y = Geo.yaw_to(global_position, _house())
	t.tween_callback(func() -> void:
		_going = false
		home = true)


func _physics_process(delta: float) -> void:
	_t += delta
	_model.position.y = sin(_t * 1.1) * 0.06
	_model.rotation.z = sin(_t * 0.8) * 0.02
	if _going:
		return
	if home:
		global_position = _house()
		return
	var c: Vector3 = Geo.flat(Data.point("rainroot", "DOCK")) + Vector3(34, 0, 4)
	var a: float = _t * 0.16
	global_position = c + Vector3(cos(a), 0, sin(a)) * 13.0
	rotation.y = -a + PI
