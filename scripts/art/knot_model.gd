class_name KnotModel
extends FieldBody
## A rope coil under a patterned grate. It rises like a spring and settles into a neat coil when released.

var _coil: Node3D = Node3D.new()
var _loop: Node3D = Node3D.new()
var _rise: Spring = Spring.new(0.25)
var _spin: Spring = Spring.new(0.4)
var _nod: Spring = Spring.new()
var _sway: Spring = Spring.new()
var _t: float = 0.0


func _ready() -> void:
	var g: MeshKit = MeshKit.new()
	g.ring(Vector3(0, 0.06, 0), Vector3.UP, 1.05, 0.07, Art.c("steel"), 18, 5)
	for i: int in 5:
		var x: float = -0.7 + i * 0.35
		var half: float = sqrt(maxf(1.05 - x * x, 0.1))
		g.box(Vector3(x, 0.05, 0), Vector3(0.07, 0.05, half * 2.0), Art.c("rock_dark"))
	g.box(Vector3(0, 0.055, 0), Vector3(2.0, 0.05, 0.08), Art.c("rock_dark"))
	add_child(_own(g))
	add_child(_coil)
	var k: MeshKit = MeshKit.new()
	var pts: PackedVector3Array = []
	for i: int in 45:
		var a: float = i * 0.42
		pts.append(Vector3(cos(a) * (0.62 - i * 0.004), 0.1 + i * 0.02, sin(a) * (0.62 - i * 0.004)))
	k.tube(pts, [0.10], 6, [Art.c("bark_light")])
	_coil.add_child(_own(k))
	var l: MeshKit = MeshKit.new()
	l.ring(Vector3(0, 0.3, 0), Vector3.FORWARD, 0.3, 0.08, Art.c("bark_light"), 14, 6)
	l.ring(Vector3(0, 0.3, 0.05), Vector3.FORWARD, 0.13, 0.05, Art.c("brass"), 10, 5)
	_loop.add_child(_own(l))
	_coil.add_child(_loop)
	_loop.position.y = 1.0


func pose(state: String, t: float, tell: float, delta: float) -> void:
	var rise: float = 0.25
	var spin: float = 0.4
	match state:
		"NOTICE", "APPROACH": rise = 0.6
		"TELL":
			rise = lerpf(0.6, 1.9, t / tell)
			spin = 7.0
		"ACT":
			rise = 0.45
			spin = 10.0
		"EXPOSED":
			rise = 1.1 + 0.05 * sin(t * 14.0) * exp(-t)
			spin = 0.0
		"RECOVER": rise = 0.5
		"RELEASED":
			rise = lerpf(1.1, 0.3, smoothstep(0.0, 1.2, t))
			spin = 0.0
	_t += delta
	# A real spring: it goes past its height and rings out, and what it gains in height it loses in width.
	var was: float = _rise.v
	var high: float = maxf(_rise.to(rise + 0.02 * sin(_t * 1.6), 24.0, delta, 0.28), 0.14)
	var wide: float = clampf(pow(high, -0.22), 0.82, 1.25)
	_coil.scale = Vector3(wide, high, wide)
	_coil.rotation.y += _spin.to(spin, 9.0, delta) * delta
	# The loop on top is heavy brass. It nods after the coil and leans out of the turn.
	_nod.to(clampf((was - _rise.v) * 0.12, -0.5, 0.5), 15.0, delta, 0.25)
	_sway.to(clampf(_spin.x * 0.05, 0.0, 0.5) + 0.06 * sin(_t * 1.1), 9.0, delta, 0.3)
	_loop.rotation = Vector3(_nod.x, 0, _sway.x)
	_loop.scale = Vector3(1.0 / wide, 1.0 / high, 1.0 / wide)
