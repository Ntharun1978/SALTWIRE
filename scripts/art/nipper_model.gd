class_name NipperModel
extends Node3D
## Slate-blue crab, stapler claw in front, brass clasp on the back. Opens into a real stapler when released.

var _shell: Node3D = Node3D.new()
var _claw: Node3D = Node3D.new()
var _jaw: Node3D = Node3D.new()
var _legs: Array[Node3D] = []
var _walk: float = 0.0


func _ready() -> void:
	add_child(_shell)
	var k: MeshKit = MeshKit.new()
	k.ball(Vector3(0, 0.46, 0.05), Vector3(0.52, 0.30, 0.46), Art.c("slate"), 10, 5, false)
	k.box(Vector3(0, 0.36, 0.0), Vector3(0.86, 0.12, 0.72), Art.c("slate_dark"))
	for x: float in [-0.16, 0.16]:
		k.cyl(Vector3(x, 0.62, -0.34), Vector3(x * 1.2, 0.86, -0.42), 0.03, 0.03, Art.c("slate_dark"), 5)
		k.ball(Vector3(x * 1.2, 0.9, -0.42), Vector3.ONE * 0.075, Art.c("pearl"), 6, 4)
	k.ring(Vector3(0, 0.62, 0.42), Vector3(0, 0.4, 1), 0.13, 0.04, Art.c("brass"), 12, 5)
	k.box(Vector3(0, 0.62, 0.42), Vector3(0.1, 0.1, 0.1), Art.c("brass"))
	_shell.add_child(_own(k))
	for i: int in 6:
		var side: float = -1.0 if i < 3 else 1.0
		var hip: Node3D = Node3D.new()
		hip.position = Vector3(side * 0.4, 0.38, -0.25 + (i % 3) * 0.28)
		var m: MeshKit = MeshKit.new()
		m.cyl(Vector3.ZERO, Vector3(side * 0.32, 0.12, 0), 0.05, 0.045, Art.c("slate"), 5)
		m.cyl(Vector3(side * 0.32, 0.12, 0), Vector3(side * 0.46, -0.38, 0), 0.045, 0.015, Art.c("steel"), 5)
		hip.add_child(_own(m))
		_shell.add_child(hip)
		_legs.append(hip)
	_claw.position = Vector3(0, 0.42, -0.42)
	_shell.add_child(_claw)
	var low: MeshKit = MeshKit.new()
	low.box(Vector3(0, 0, -0.36), Vector3(0.24, 0.08, 0.72), Art.c("steel"))
	low.box(Vector3(0, 0.05, -0.68), Vector3(0.2, 0.06, 0.1), Art.c("slate_dark"))
	_claw.add_child(_own(low))
	var up: MeshKit = MeshKit.new()
	up.box(Vector3(0, 0.08, -0.36), Vector3(0.26, 0.14, 0.76), Art.c("slate"), null, 0.8)
	_jaw.add_child(_own(up))
	_claw.add_child(_jaw)


func _own(k: MeshKit) -> MeshInstance3D:
	var n: MeshInstance3D = k.node()
	n.material_override = Art.own("solid")
	return n


func pose(state: String, t: float, tell: float, speed: float, delta: float) -> void:
	_walk += speed * delta * 7.0
	for i: int in 6:
		_legs[i].rotation.x = sin(_walk + i * 2.1) * minf(speed * 0.2, 0.45)
		_legs[i].rotation.z = 0.0
	var want: Vector3 = Vector3(0, 0, 0)
	var jaw: float = 0.12
	var tip: float = 0.0
	match state:
		"NOTICE":
			want.y = 0.12 * sin(minf(t * 6.0, PI))
			jaw = 0.5
		"TELL":
			# Three clicks, crouching further back on each one.
			var part: float = t / tell * 3.0
			jaw = 0.75 * absf(cos(part * PI))
			want = Vector3(0, -0.10 * (t / tell), 0.28 * (t / tell))
			tip = -0.18 * (t / tell)
		"ACT":
			jaw = 0.9
			tip = 0.2
		"EXPOSED":
			jaw = 0.0
			tip = 0.42
			want.y = 0.05 + 0.02 * sin(t * 18.0)
		"RELEASED":
			# Folds flat into a desk stapler.
			var f: float = smoothstep(0.0, 1.2, t)
			for i: int in 6:
				_legs[i].rotation.z = (1.9 if i < 3 else -1.9) * f
			want.y = -0.26 * f
			jaw = lerpf(0.6, 0.06, f)
	_shell.position = _shell.position.lerp(want, 1.0 - exp(-16.0 * delta))
	_shell.rotation.x = lerpf(_shell.rotation.x, tip, 1.0 - exp(-14.0 * delta))
	_jaw.rotation.x = lerpf(_jaw.rotation.x, jaw, 1.0 - exp(-26.0 * delta))
