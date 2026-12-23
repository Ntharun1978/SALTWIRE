class_name DockSign
extends Node3D
## The board on Rainroot's dock. It names another place each time the player looks away, until the names are put back.

const WRONG: Array[String] = ["dock_sign_1", "dock_sign_2", "dock_sign_3", "dock_sign_4", "dock_sign_5"]
const NEAR_M: float = 45.0

var settled: bool = false
var shown: int = 0
var _label: Label3D
var _seen: bool = false


func _ready() -> void:
	var k: MeshKit = MeshKit.new(17)
	for x: float in [-1.15, 1.15]:
		k.cyl(Vector3(x, -0.6, 0), Vector3(x, 2.55, 0), 0.10, 0.08, Art.c("wood_dark"), 8)
		k.ball(Vector3(x, 2.62, 0), Vector3.ONE * 0.13, Art.c("roof"), 7, 5)
	k.box(Vector3(0, 1.95, 0), Vector3(2.5, 0.78, 0.09), Art.c("wood_dark"))
	k.box(Vector3(0, 1.95, 0.05), Vector3(2.32, 0.62, 0.06), Art.c("pearl"))
	k.push(Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0, 2.52, 0)))
	k.box(Vector3.ZERO, Vector3(2.8, 0.09, 0.42), Art.c("roof"))
	k.pop()
	add_child(k.node())
	_label = Label3D.new()
	_label.font = Ui.font(true)
	_label.font_size = 96
	_label.pixel_size = 0.0044
	_label.modulate = Art.c("wood_dark").darkened(0.6)
	_label.outline_size = 0
	_label.double_sided = false
	_label.position = Vector3(0, 1.95, 0.09)
	add_child(_label)
	_write()


func settle(on: bool) -> void:
	settled = on
	if _label != null:
		_write()


func _write() -> void:
	_label.text = Data.text("dock_sign" if settled else WRONG[shown])


func text() -> String:
	return _label.text


func _in_view() -> bool:
	var cam: Camera3D = get_viewport().get_camera_3d()
	return cam != null and (cam.is_position_in_frustum(global_position + Vector3.UP * 1.95) or cam.is_position_in_frustum(to_global(Vector3(-1.4, 1.95, 0))) or cam.is_position_in_frustum(to_global(Vector3(1.4, 1.95, 0))))


func _physics_process(_delta: float) -> void:
	if settled or App.world == null or App.world.player == null or Geo.flat_distance(App.world.player.global_position, global_position) > NEAR_M:
		return
	var now: bool = _in_view()
	if _seen and not now:
		shown = (shown + 1) % WRONG.size()
		_write()
	_seen = now
