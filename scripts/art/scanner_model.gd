class_name ScannerModel
extends FieldBody
## A ray of green-white glass with brass veins. One round lens underneath does the looking.

const HOVER: float = 2.3

var _body: Node3D = Node3D.new()
var _wings: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _lens: Node3D = Node3D.new()
var _glass: ShaderMaterial = Art.own("lampglass")
var _beam: MeshInstance3D
var _beat: float = 0.0
var _high: Spring = Spring.new(HOVER)
var _nose: Spring = Spring.new()
var _bank: Spring = Spring.new()
var _fins: Array[Spring] = [Spring.new(), Spring.new()]
var _ends: Array[Spring] = [Spring.new(), Spring.new()]
var _wag: Array[Spring] = [Spring.new(), Spring.new(), Spring.new(), Spring.new()]
var _goal: Vector2 = Vector2.ZERO
var _loose: float = 1.0
var _quiet: float = 1.0
var _shine: float = 0.55


func _ready() -> void:
	_body.position.y = HOVER
	add_child(_body)
	var glass: Color = Art.c("glow")
	var edge: Color = Art.c("slate")
	var k: MeshKit = MeshKit.new(4)
	k.jitter = 0.1
	var rows: Array[PackedVector3Array] = []
	for s: Array in [[-1.15, 0.05, 0.02], [-0.8, 0.42, 0.16], [-0.2, 0.6, 0.26], [0.45, 0.46, 0.2], [1.0, 0.1, 0.05]]:
		var row: PackedVector3Array = []
		for j: int in 8:
			var a: float = TAU * j / 8.0
			row.append(Vector3(cos(a) * s[1], sin(a) * s[2], s[0]))
		rows.append(row)
	k.grid(rows, [edge, glass, glass, glass.darkened(0.1), edge], true, false)
	for s: float in [-1.0, 1.0]:
		k.tube(PackedVector3Array([Vector3(0.12 * s, 0.1, -1.05), Vector3(0.3 * s, 0.06, -1.4), Vector3(0.2 * s, 0.0, -1.65)]), [0.07, 0.05, 0.02], 5, [Art.c("brass")])
		k.ball(Vector3(0.4 * s, 0.12, -0.72), Vector3.ONE * 0.09, Art.c("ink"), 7, 4)
	k.ring(Vector3(0, 0.27, 0.25), Vector3.UP, 0.17, 0.05, Art.c("brass"), 12, 5)
	k.box(Vector3(0, 0.27, 0.25), Vector3(0.12, 0.12, 0.12), Art.c("brass_dark"))
	_body.add_child(_own(k))
	for s: float in [-1.0, 1.0]:
		var root: Node3D = Node3D.new()
		root.position = Vector3(0.38 * s, 0.04, -0.1)
		_body.add_child(root)
		root.add_child(_own(_panel(s, 0.95, 1.25, 0.9, glass, edge)))
		_wings.append(root)
		var tip: Node3D = Node3D.new()
		tip.position = Vector3(0.95 * s, 0, 0.05)
		root.add_child(tip)
		tip.add_child(_own(_panel(s, 0.95, 0.9, 0.06, glass.darkened(0.05), edge)))
		_tips.append(tip)
	var from: Node3D = _body
	for i: int in 4:
		var n: Node3D = Node3D.new()
		n.position = Vector3(0, 0, 0.95 if i == 0 else 0.5)
		from.add_child(n)
		var t: MeshKit = MeshKit.new(i)
		t.cyl(Vector3.ZERO, Vector3(0, 0, 0.5), 0.09 - i * 0.02, 0.07 - i * 0.02, edge if i % 2 else glass, 6)
		if i == 3:
			t.box(Vector3(0, 0, 0.6), Vector3(0.05, 0.3, 0.26), Art.c("brass"), null, 0.3)
		n.add_child(_own(t))
		_tail.append(n)
		from = n
	_lens.position = Vector3(0, -0.2, -0.35)
	_body.add_child(_lens)
	var l: MeshKit = MeshKit.new()
	l.ball(Vector3.ZERO, Vector3(0.26, 0.2, 0.26), Art.c("lampglow"), 10, 6)
	_lens.add_child(l.node(_glass, false))
	var rim: MeshKit = MeshKit.new()
	rim.ring(Vector3.ZERO, Vector3.UP, 0.28, 0.05, Art.c("brass"), 14, 5)
	_lens.add_child(_own(rim))
	_beam = CaveKit.shaft(Vector3.ZERO, Vector3.DOWN * 5.0, 0.12, 1.6, Art.c("lampglow"), 0.6)
	_beam.top_level = true
	_beam.visible = false
	add_child(_beam)


func _panel(s: float, span: float, root: float, tip: float, col: Color, edge: Color) -> MeshKit:
	## One glass fin between two brass veins.
	var k: MeshKit = MeshKit.new(6)
	for i: int in 3:
		var t0: float = i / 3.0
		var t1: float = (i + 1) / 3.0
		var a: Vector3 = Vector3(s * span * t0, 0, -root * (1.0 - t0) * 0.5 - tip * 0.5 * t0)
		var b: Vector3 = Vector3(s * span * t1, 0, -root * (1.0 - t1) * 0.5 - tip * 0.5 * t1)
		var c: Vector3 = Vector3(b.x, 0.0, -b.z * 0.9 + 0.12 * t1)
		var d: Vector3 = Vector3(a.x, 0.0, -a.z * 0.9 + 0.12 * t0)
		k.sheet(a, b, c, d, col if i % 2 else edge.lerp(col, 0.55))
	k.cyl(Vector3(0, 0, -root * 0.5), Vector3(s * span, 0, -tip * 0.5), 0.05, 0.03, Art.c("brass"), 5)
	k.cyl(Vector3.ZERO, Vector3(s * span, 0, 0), 0.03, 0.02, Art.c("brass_dark"), 4)
	return k


func lens_point() -> Vector3:
	return _lens.global_position


func show_beam(to: Variant) -> void:
	## A soft cone from the lens to a point on the ground, or null to hide it.
	_beam.visible = to is Vector3
	if to is Vector3:
		_beam.global_transform = Transform3D.IDENTITY
		CaveKit.aim(_beam, lens_point(), to)
		_beam.scale = Vector3(1, lens_point().distance_to(to) / 5.0, 1)


func pose(state: String, t: float, tell: float, speed: float, delta: float) -> void:
	_beat += delta * (2.2 + speed * 0.8)
	var high: float = HOVER + 0.14 * sin(_beat * 0.7)
	# The wave starts at the shoulder and runs out into the tip. Down is stronger than up.
	var force: float = 0.8 + minf(speed * 0.16, 0.5)
	var flap: float = 0.30 * force * sin(_beat + 0.35 * cos(_beat)) + 0.04
	var lag: float = 0.44 * force * sin(_beat - 0.95 + 0.35 * cos(_beat - 0.95))
	var hard: bool = state in ["TELL", "ACT"]
	var tip: float = 0.0
	var shine: float = 0.55
	match state:
		"NOTICE":
			tip = -0.25
			shine = 0.9
		"TELL":
			# Rears up and spreads flat while the lens warms.
			var u: float = t / tell
			tip = -0.45 + 0.75 * smoothstep(0.55, 1.0, u)
			flap = 0.5 * (1.0 - u) + 0.05 * sin(t * 30.0) * u
			lag = flap
			high += 0.5 * u
			shine = 0.5 + 1.1 * u * (0.8 + 0.2 * sin(t * 24.0))
		"ACT":
			tip = 0.35
			flap = 0.1
			lag = 0.1
			shine = 1.6
		"EXPOSED":
			# Down on the stones with its fins folded.
			high = 0.34 + 0.05 * sin(t * 14.0) * maxf(0.0, 1.0 - t)
			flap = -0.22
			lag = -0.18
			shine = 0.15
		"RELEASED":
			var f: float = smoothstep(0.0, 1.4, t)
			high = lerpf(0.34, 1.1, f)
			flap = 1.35 * f
			lag = 1.2 * f
			shine = 0.4
	if state == "EXPOSED" and _high.x > high:
		# Nothing holds it up any more. It drops, and glass on stone bounces once.
		_high.v = maxf(_high.v - 16.0 * delta, -9.0)
		_high.x += _high.v * delta
		if _high.x < high:
			_high.x = high
			_high.v *= -0.32
			for i: int in 2:
				_fins[i].v -= 5.0
				_ends[i].v -= 9.0
	else:
		_high.to(high, 8.0 if state != "EXPOSED" else 14.0, delta, 0.8)
	_loose = lerpf(_loose, 0.0 if state == "EXPOSED" else 1.0, 1.0 - exp(-7.0 * delta))
	_quiet = lerpf(_quiet, 0.0 if hard else 1.0, 1.0 - exp(-7.0 * delta))
	var loose: float = _loose
	_body.position.y = _high.x - 0.07 * sin(_beat + 0.35) * loose * _quiet
	# It leans where it slides and lifts its nose to brake, like a kite on the wind.
	_body.rotation.x = _nose.to(-tip + clampf(going.z * 0.06, -0.2, 0.2) * loose * _quiet, 10.0, delta, 0.75)
	_body.rotation.z = _bank.to((clampf(-going.x * 0.13, -0.35, 0.35) + clampf(turning * 0.12, -0.3, 0.3)) * loose, 7.0, delta, 0.7)
	_goal = _goal.lerp(Vector2(flap, lag), 1.0 - exp(-16.0 * delta))
	flap = _goal.x
	lag = _goal.y
	for i: int in 2:
		var s: float = -1.0 if i == 0 else 1.0
		_wings[i].rotation.z = s * _fins[i].to(flap, 24.0, delta, 0.7)
		_tips[i].rotation.z = s * _ends[i].to(lag, 20.0, delta, 0.5)
	for i: int in _tail.size():
		# The tail is towed. A turn reaches its end last.
		_wag[i].to(clampf(-turning * 0.10 - going.x * 0.05, -0.4, 0.4) if i == 0 else _wag[i - 1].x, 9.0, delta, 0.5)
		_tail[i].rotation.x = 0.16 * sin(_beat - 1.2 - i * 0.8) * (0.25 + 0.75 * loose) - _nose.v * 0.02
		_tail[i].rotation.y = 0.12 * sin(_beat * 0.6 - i * 0.7) + _wag[i].x
	_shine = lerpf(_shine, shine, 1.0 - exp(-20.0 * delta))
	_glass.set_shader_parameter("power", _shine)
