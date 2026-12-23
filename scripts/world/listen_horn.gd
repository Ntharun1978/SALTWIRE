class_name ListenHorn
extends Node3D
## A great ear trumpet on a turntable. Six stops. Ribbons and bars at its foot show how noisy each direction is.

const STOPS: int = 6

var quiet_yaw: float = 0.0
var stop: int = 0
var _horn: Node3D
var _bars: Array[Node3D] = []
var _ribbons: Array[Node3D] = []
var _yaw: float = 0.0
var _t: float = 0.0


static func make(toward: Vector3, from: Vector3, at_stop: int) -> ListenHorn:
	var h: ListenHorn = ListenHorn.new()
	h.position = from
	h.quiet_yaw = Geo.yaw_to(from, toward)
	h.stop = at_stop
	return h


func _ready() -> void:
	var k: MeshKit = MeshKit.new(31)
	k.lathe([Vector2(0.0, 0.5), Vector2(1.5, 0.5), Vector2(1.6, 0.3), Vector2(1.9, 0.25), Vector2(1.9, 0.0)], 18, [Art.c("fold_cream"), Art.c("fold_cream"), Art.c("fold_plum"), Art.c("fold_paper"), Art.c("fold_paper")], false)
	for i: int in STOPS:
		var a: float = quiet_yaw + TAU * i / STOPS
		k.push(Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
		k.box(Vector3(0, 0.28, -1.75), Vector3(0.12, 0.1, 0.3), Art.c("brass"))
		k.pop()
	add_child(k.node())
	_horn = Node3D.new()
	_horn.position.y = 0.5
	add_child(_horn)
	var h: MeshKit = MeshKit.new(32)
	h.cyl(Vector3.ZERO, Vector3(0, 1.5, 0), 0.3, 0.22, Art.c("fold_plum_deep"), 10)
	h.push(Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 1.75, 1.5)))
	FoldKit.horn(h, 4.4, 1.7, Art.c("fold_sky"), Art.c("fold_horn_in"), 0.0, 18)
	for z: float in [-0.6, -1.7, -2.8]:
		h.ring(Vector3(0, 0, z), Vector3.FORWARD, 0.38 + absf(z) * 0.14, 0.06, Art.c("brass"), 16, 5)
	h.pop()
	h.beam(Vector3(0, 1.5, 0), Vector3(0, 1.55, 1.7), 0.2, 0.2, Art.c("wood"))
	h.cyl(Vector3(-0.8, 1.0, 1.0), Vector3(0.8, 1.0, 1.0), 0.05, 0.05, Art.c("brass"), 6)
	_horn.add_child(h.node())
	for i: int in 5:
		var n: Node3D = Node3D.new()
		n.position = Vector3((i - 2) * 0.62, 3.6 - 0.24 * absf(i - 2.0), -2.75)
		var r: MeshKit = MeshKit.new(i)
		r.sheet(Vector3(-0.07, 0, 0), Vector3(0.07, 0, 0), Vector3(0.05, -0.95, 0), Vector3(-0.05, -0.95, 0), Art.c("fold_cream") if i % 2 else Art.c("fold_rose"))
		n.add_child(r.node())
		_horn.add_child(n)
		_ribbons.append(n)
	for i: int in 3:
		var b: MeshKit = MeshKit.new(40 + i)
		b.box(Vector3(0, 0.5, 0), Vector3(0.34, 1.0, 0.34), Art.c("fold_cream"), Art.c("fold_plum"))
		var n: MeshInstance3D = b.node()
		n.position = Vector3((i - 1) * 0.5, 0.5, 1.2)
		_horn.add_child(n)
		_bars.append(n)
	_yaw = yaw_at(stop)
	_horn.rotation.y = _yaw


func yaw_at(s: int) -> float:
	return quiet_yaw + TAU * s / STOPS


func turn() -> void:
	stop = (stop + 1) % STOPS


func is_right() -> bool:
	return stop == 0


func noise() -> float:
	## 0 towards the still sail, 1 straight away from it.
	return absf(angle_difference(_yaw, quiet_yaw)) / PI


func _process(delta: float) -> void:
	_t += delta
	_yaw = lerp_angle(_yaw, yaw_at(stop), 1.0 - exp(-4.0 * delta))
	_horn.rotation.y = _yaw
	var loud: float = clampf(noise() * 1.3, 0.0, 1.0)
	for i: int in 3:
		_bars[i].scale.y = lerpf(_bars[i].scale.y, 0.08 + loud * (0.7 + 0.3 * sin(_t * (9.0 + 3.0 * i) + i)), 1.0 - exp(-12.0 * delta))
	for i: int in 5:
		_ribbons[i].rotation = Vector3(0.9 * loud * sin(_t * 15.0 + i * 1.3), 0, 0.5 * loud * sin(_t * 11.0 + i))
