class_name DrummerModel
extends Node3D
## A small barrel on two stout legs with a mallet in each fist. Its lid is its hat. Set free, it sits down as a drum.

var _barrel: Node3D = Node3D.new()
var _lid: Node3D = Node3D.new()
var _eyes: Node3D = Node3D.new()
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _walk: float = 0.0


func _ready() -> void:
	add_child(_barrel)
	_barrel.position.y = 0.42
	var wood: Color = Art.c("wood_light")
	var hoop: Color = Art.c("brass")
	var k: MeshKit = MeshKit.new(4)
	k.lathe([Vector2(0.0, 0.0), Vector2(0.40, 0.0), Vector2(0.52, 0.30), Vector2(0.53, 0.52), Vector2(0.46, 0.92), Vector2(0.40, 0.90), Vector2(0.40, 0.72), Vector2(0.0, 0.72)], 12,
		[Art.c("wood_dark"), wood, wood, wood, wood, Art.c("wood_dark"), Art.c("wood_dark"), Art.c("lamp_warm")], false)
	for y: float in [0.12, 0.74]:
		k.ring(Vector3(0, y, 0), Vector3.UP, 0.455 + (0.02 if y > 0.5 else 0.0), 0.03, hoop, 16, 4)
	for i: int in 12:
		var a: float = TAU * (i + 0.5) / 12.0
		var out: Vector3 = Vector3(cos(a), 0, sin(a))
		k.cyl(out * 0.43 + Vector3.UP * 0.05, out * 0.53 + Vector3.UP * 0.42, 0.012, 0.012, Art.c("wood_dark"), 4)
	# The clasp glows inside, under the lid.
	k.ring(Vector3(0, 0.80, 0), Vector3.UP, 0.2, 0.05, hoop, 14, 5)
	_barrel.add_child(_own(k))
	_eyes.position = Vector3(0, 0.60, -0.50)
	var e: MeshKit = MeshKit.new()
	for s: float in [-1.0, 1.0]:
		e.ball(Vector3(s * 0.15, 0, 0), Vector3(0.085, 0.11, 0.05), Art.c("cream"), 8, 5)
		e.ball(Vector3(s * 0.15, -0.01, -0.045), Vector3(0.035, 0.05, 0.02), Art.c("news_ink"), 6, 4)
		e.beam(Vector3(s * 0.07, 0.15, -0.02), Vector3(s * 0.25, 0.19, -0.0), 0.04, 0.035, Art.c("wood_dark"))
	_eyes.add_child(_own(e))
	_barrel.add_child(_eyes)
	_lid.position = Vector3(0, 0.93, 0.42)
	var l: MeshKit = MeshKit.new()
	l.cyl(Vector3(0, 0, -0.42), Vector3(0, 0.07, -0.42), 0.50, 0.48, Art.c("wood"), 12, false)
	l.cyl(Vector3(0, 0.07, -0.42), Vector3(0, 0.085, -0.42), 0.40, 0.40, Art.c("cream"), 12, false)
	l.ring(Vector3(0, 0.13, -0.42), Vector3.RIGHT, 0.07, 0.022, hoop, 10, 4)
	_lid.add_child(_own(l))
	_barrel.add_child(_lid)
	for s: float in [-1.0, 1.0]:
		var arm: Node3D = Node3D.new()
		arm.position = Vector3(s * 0.52, 0.55, -0.02)
		var m: MeshKit = MeshKit.new()
		m.tube(PackedVector3Array([Vector3.ZERO, Vector3(s * 0.18, -0.12, -0.06), Vector3(s * 0.16, -0.10, -0.30)]), [0.07, 0.06, 0.055], 6, [Art.c("wood_dark")])
		m.cyl(Vector3(s * 0.16, -0.10, -0.24), Vector3(s * 0.12, 0.02, -0.92), 0.03, 0.03, Art.c("wood"), 6)
		m.ball(Vector3(s * 0.12, 0.03, -0.98), Vector3(0.15, 0.13, 0.15), Art.c("tile_cool"), 8, 6)
		arm.add_child(_own(m))
		_barrel.add_child(arm)
		_arms.append(arm)
		var leg: Node3D = Node3D.new()
		leg.position = Vector3(s * 0.22, 0.45, 0)
		var g: MeshKit = MeshKit.new()
		g.cyl(Vector3.ZERO, Vector3(0, -0.36, 0), 0.10, 0.08, Art.c("wood_dark"), 7)
		g.box(Vector3(0, -0.40, -0.06), Vector3(0.20, 0.10, 0.32), Art.c("slate_dark"))
		leg.add_child(_own(g))
		add_child(leg)
		_legs.append(leg)


func _own(k: MeshKit) -> MeshInstance3D:
	var n: MeshInstance3D = k.node()
	n.material_override = Art.own("solid")
	return n


func pose(state: String, t: float, tell: float, speed: float, delta: float) -> void:
	_walk += speed * delta * 5.0
	var step: float = sin(_walk)
	var moving: float = minf(speed, 1.0)
	var lift: float = 0.42 + absf(step) * 0.07 * moving
	var roll: float = step * 0.13 * moving
	var arms: Array[float] = [0.35 + 0.3 * step * moving, 0.35 - 0.3 * step * moving]
	var lid: float = 0.0
	var tip: float = 0.0
	match state:
		"IDLE":
			# Keeps time quietly on its own knees.
			var beat: float = fposmod(t * 1.5, 4.0)
			arms = [0.5 + 0.35 * maxf(sin(beat * TAU), 0.0) * float(beat < 2.0), 0.5 + 0.35 * maxf(sin(beat * TAU), 0.0) * float(beat >= 2.0)]
		"NOTICE":
			lift += 0.10 * absf(sin(t * 9.0))
			arms = [1.2, 1.2]
		"TELL":
			# Both mallets climb, then hang there for a breath.
			var f: float = smoothstep(0.0, 0.75, t / tell)
			var up: float = lerpf(0.2, 2.55, f) + 0.08 * sin(t * 30.0) * f
			arms = [up, up]
			lift = 0.42 + 0.12 * f
			tip = -0.14 * f
		"ACT":
			arms = [-0.75, -0.75]
			lift = 0.34
			tip = 0.22
		"EXPOSED":
			lid = -1.9 + 0.1 * sin(t * 11.0)
			arms = [-0.3 + 0.2 * sin(t * 7.0), -0.3 - 0.2 * sin(t * 7.0)]
			roll = 0.14 * sin(t * 5.0)
			lift = 0.38
		"RELEASED":
			var f: float = smoothstep(0.0, 1.1, t)
			lift = lerpf(0.42, 0.0, f)
			lid = -1.9 * (1.0 - f)
			arms = [lerpf(-0.3, -0.62, f), lerpf(-0.3, -0.62, f)]
			for leg: Node3D in _legs:
				leg.scale = Vector3.ONE * maxf(1.0 - f, 0.02)
	var ease_in: float = 1.0 - exp(-(30.0 if state == "ACT" else 15.0) * delta)
	_barrel.position.y = lerpf(_barrel.position.y, lift, ease_in)
	_barrel.rotation = _barrel.rotation.lerp(Vector3(tip, 0, roll), ease_in)
	_lid.rotation.x = lerpf(_lid.rotation.x, lid, ease_in)
	_eyes.scale.y = 0.15 if fposmod(t, 3.1) < 0.12 or state == "RELEASED" else 1.0
	for i: int in 2:
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arms[i], ease_in)
		if state != "RELEASED":
			_legs[i].rotation.x = step * 0.6 * moving * (1.0 if i == 0 else -1.0)
