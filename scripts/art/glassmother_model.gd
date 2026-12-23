class_name GlassmotherModel
extends FieldBody
## A glassblower's furnace on six glass fingers. A long bellows neck, a bowl on her head and a breakfast room in the bowl.
## Fingers and neck are bent by reaching, and every finger that is left behind takes a step by itself.

const UPPER: float = 2.7
const LOWER: float = 3.7
const HOME: float = 4.3
const SEGMENTS: int = 9

var body: Node3D = Node3D.new()
## Where the end of the neck wants to be, in this node's space.
var reach: Vector3 = Vector3(0, 4.6, -3.0)
var head: Node3D = Node3D.new()
var held: Dictionary = {}
var _doors: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _bones: Array[MultiMeshInstance3D] = []
var _neck: MultiMeshInstance3D
var _feet: Array[Vector3] = []
var _from: Array[Vector3] = []
var _step: Array[float] = []
var _shell: ShaderMaterial = Art.own("glaze")
var _core: ShaderMaterial = Art.own("glaze")
var _light: OmniLight3D = OmniLight3D.new()
var _pose: Spring.Many = Spring.Many.new({"height": 2.9, "tilt": 0.0, "swell": 0.0, "door": 0.0, "glow": 0.3, "rock": 0.0, "wide": 0.0, "lids": 0.0}, {"height": 2.9, "glow": 0.3})
var _p: Dictionary = _pose.x
var _goal: Array[Vector3] = []
var _pace: Array[float] = []
## How far a finger that is held was from its hold when it was taken.
var _gap: Array[Vector3] = []
var _weight: Spring.Place = Spring.Place.new()
var _sag: Spring = Spring.new()
var _tip: Spring.Place = Spring.Place.new(Vector3(0, 4.6, -3.0))
var _slack: Spring.Place = Spring.Place.new()
var _gaze: Array[Spring.Place] = [Spring.Place.new(), Spring.Place.new()]
var _time: float = 0.0


func _ready() -> void:
	add_child(body)
	body.position.y = 2.9
	_furnace()
	_bowl()
	_door()
	_head()
	_limbs()


func _part(k: MeshKit, parent: Node3D, mat: ShaderMaterial = null) -> MeshInstance3D:
	var n: MeshInstance3D = k.node(mat if mat != null else _shell)
	parent.add_child(n)
	return n


func _furnace() -> void:
	var k: MeshKit = MeshKit.new(11)
	var dark: Color = Art.c("glass_deep")
	var blue: Color = Art.c("glass_blue")
	k.lathe([Vector2(0.5, -1.45), Vector2(1.25, -1.30), Vector2(1.85, -0.75), Vector2(2.10, 0.0), Vector2(2.02, 0.70), Vector2(1.65, 1.25), Vector2(1.45, 1.42), Vector2(1.70, 1.62), Vector2(1.60, 1.74), Vector2(1.0, 1.70)], 20,
		[Art.c("basalt"), Art.c("basalt"), dark, dark, dark, blue, dark, blue, dark, dark])
	for q: Array in [[-1.05, 1.62], [0.02, 2.13], [1.28, 1.66]]:
		k.ring(Vector3(0, q[0], 0), Vector3.UP, q[1], 0.09, Art.c("brass"), 22, 6)
	for i: int in 12:
		var a: float = TAU * i / 12.0
		k.ball(Vector3(cos(a) * 2.13, 0.02, sin(a) * 2.13), Vector3.ONE * 0.09, Art.c("gold_seam"), 6, 4)
	# Mended seams across the glaze.
	for side: float in [-1.0, 1.0]:
		var line: PackedVector3Array = PackedVector3Array()
		for i: int in 7:
			var a: float = side * (1.3 + 0.13 * i) + 0.1 * sin(i * 2.4)
			var y: float = -0.6 + i * 0.27
			line.append(Vector3(sin(a), 0, cos(a)) * (2.10 - 0.18 * absf(y) * absf(y)) + Vector3.UP * y)
		k.tube(line, [0.028], 4, [Art.c("gold_seam")])
	# Stub chimneys at the back that puff when she thinks.
	for x: float in [-0.7, 0.0, 0.7]:
		k.cyl(Vector3(x, 0.7, 1.5), Vector3(x * 1.2, 2.3 + 0.3 * absf(x), 2.0), 0.20, 0.15, Art.c("basalt_light"), 8)
	_part(k, body)


func _bowl() -> void:
	## Rumi's kitchen, small enough to hold.
	var k: MeshKit = MeshKit.new(12)
	var pale: Color = Art.c("glass_pale")
	k.lathe([Vector2(0.65, 1.66), Vector2(1.30, 1.95), Vector2(1.68, 2.45), Vector2(1.74, 2.62), Vector2(1.64, 2.60), Vector2(1.52, 2.30), Vector2(0.4, 2.22), Vector2(0.0, 2.22)], 22, [Art.c("glass_blue"), Art.c("glass_light"), pale, Art.c("gold_seam"), pale, Art.c("cream"), Art.c("cream"), Art.c("cream")])
	k.cyl(Vector3(0.1, 2.22, 0.1), Vector3(0.1, 2.62, 0.1), 0.06, 0.06, Art.c("wood"), 6)
	k.cyl(Vector3(0.1, 2.62, 0.1), Vector3(0.1, 2.68, 0.1), 0.52, 0.52, Art.c("wood_light"), 14)
	for x: float in [-0.55, 0.75]:
		k.box(Vector3(x, 2.42, 0.1), Vector3(0.30, 0.06, 0.30), Art.c("glass_blue"))
		k.box(Vector3(x + (-0.14 if x < 0 else 0.14), 2.66, 0.1), Vector3(0.05, 0.5, 0.30), Art.c("glass_blue"))
	for at: Vector3 in [Vector3(-0.1, 2.70, 0.0), Vector3(0.32, 2.70, 0.2)]:
		k.lathe_at(at, [Vector2(0.05, 0), Vector2(0.11, 0.06), Vector2(0.09, 0.05)], 8, pale)
	# A lamp over the table, a cupboard and a window frame with a bit of morning in it.
	k.tube(PackedVector3Array([Vector3(-0.9, 2.3, 0.9), Vector3(-0.8, 3.5, 0.8), Vector3(0.0, 3.75, 0.15), Vector3(0.1, 3.45, 0.1)]), [0.035], 5, [Art.c("brass")])
	k.ball(Vector3(0.1, 3.38, 0.1), Vector3(0.17, 0.13, 0.17), Art.mat("lamp_warm", Art.GLOW), 9, 6)
	k.box(Vector3(0.55, 2.72, 1.0), Vector3(0.75, 1.0, 0.26), Art.c("tile_teal"))
	k.box(Vector3(0.55, 3.24, 1.0), Vector3(0.85, 0.06, 0.34), Art.c("cream"))
	_part(k, body)


func _door() -> void:
	var rim: MeshKit = MeshKit.new()
	rim.ring(Vector3(0, -0.35, -1.92), Vector3(0, -0.18, -1), 0.92, 0.15, Art.c("brass"), 22, 6)
	for i: int in 9:
		var a: float = TAU * i / 9.0
		rim.box(Vector3(cos(a) * 1.12, -0.35 + sin(a) * 1.12, -1.80), Vector3(0.18, 0.18, 0.3), Art.c("brass_dark"))
	_part(rim, body)
	var core: MeshKit = MeshKit.new()
	core.ball(Vector3(0, -0.33, -1.70), Vector3(0.86, 0.86, 0.22), Art.c("molten"), 16, 8)
	core.ball(Vector3(0, -0.33, -1.88), Vector3(0.34, 0.34, 0.16), Art.mat("molten_core", Art.GLOW), 12, 6)
	core.ring(Vector3(0, -0.33, -2.02), Vector3(0, -0.18, -1), 0.40, 0.06, Art.c("brass"), 14, 5)
	_part(core, body, _core)
	_core.set_shader_parameter("heat", 1.0)
	for s: float in [-1.0, 1.0]:
		var hinge: Node3D = Node3D.new()
		hinge.position = Vector3(s * 0.90, -0.35, -1.96)
		body.add_child(hinge)
		var leaf: MeshKit = MeshKit.new()
		for i: int in 7:
			# Iron slats, cut to half a circle.
			var y: float = -0.78 + i * 0.26
			var wide: float = sqrt(maxf(0.93 * 0.93 - y * y, 0.02))
			leaf.box(Vector3(-s * (0.90 - wide / 2.0), y, -0.10 - 0.10 * (1.0 - absf(y))), Vector3(wide, 0.24, 0.10), Art.c("basalt") if i % 2 else Art.c("basalt_light"))
		leaf.box(Vector3(-s * 0.60, 0, -0.27), Vector3(0.12, 1.3, 0.06), Art.c("brass_dark"))
		leaf.ring(Vector3(-s * 0.76, -0.1, -0.30), Vector3(0, 0, -1), 0.13, 0.035, Art.c("brass"), 10, 4)
		_part(leaf, hinge)
		_doors.append(hinge)
	# Two round draught holes above the door. They look very much like eyes.
	for s: float in [-1.0, 1.0]:
		var e: Node3D = Node3D.new()
		e.position = Vector3(s * 0.62, 0.86, -1.72)
		body.add_child(e)
		var k: MeshKit = MeshKit.new()
		k.ring(Vector3.ZERO, Vector3(s * 0.25, 0.25, -1), 0.27, 0.07, Art.c("brass"), 16, 5)
		k.ball(Vector3(0, 0, 0.03), Vector3(0.25, 0.25, 0.10), Art.mat("lamp_warm", Art.GLOW), 12, 6)
		_part(k, e)
		var lid: Node3D = Node3D.new()
		e.add_child(lid)
		var l: MeshKit = MeshKit.new()
		l.ball(Vector3(0, 0.0, -0.02), Vector3(0.29, 0.29, 0.13), Art.c("glass_deep"), 12, 6)
		_part(l, lid)
		var dot: Node3D = Node3D.new()
		e.add_child(dot)
		var d: MeshKit = MeshKit.new()
		d.ball(Vector3(0, 0, -0.08), Vector3(0.10, 0.13, 0.05), Art.c("news_ink"), 9, 5)
		_part(d, dot)
		_eyes.append_array([lid, dot])
	_light.light_color = Art.c("molten")
	_light.omni_range = 8.0
	_light.position = Vector3(0, -0.4, -2.9)
	body.add_child(_light)


func _head() -> void:
	## The mouth of the blowpipe: a brass trumpet with a hot throat.
	add_child(head)
	var k: MeshKit = MeshKit.new()
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	k.lathe([Vector2(0.30, -0.35), Vector2(0.38, 0.0), Vector2(0.34, 0.35), Vector2(0.44, 0.75), Vector2(0.74, 1.10), Vector2(0.78, 1.18), Vector2(0.62, 1.12), Vector2(0.30, 0.7)], 16, [Art.c("brass_dark"), Art.c("brass"), Art.c("brass_dark"), Art.c("brass"), Art.c("brass"), Art.c("gold_seam"), Art.c("molten_rim"), Art.mat("molten", Art.GLOW)])
	k.pop()
	_part(k, head)


func _limbs() -> void:
	var blue: Color = Art.c("glass_blue")
	var deep: Color = Art.c("glass_deep")
	var up: MeshKit = MeshKit.new()
	up.lathe([Vector2(0.30, -0.1), Vector2(0.40, 0.25), Vector2(0.30, 0.9), Vector2(0.24, 0.96), Vector2(0.36, 1.05)], 10, [deep, blue, blue, Art.c("brass"), Art.c("brass_dark")])
	var low: MeshKit = MeshKit.new()
	low.lathe([Vector2(0.38, -0.06), Vector2(0.42, 0.06), Vector2(0.27, 0.22), Vector2(0.30, 0.5), Vector2(0.20, 0.80), Vector2(0.24, 0.90), Vector2(0.13, 0.98), Vector2(0.05, 1.0)], 10, [Art.c("brass"), Art.c("brass_dark"), blue, blue, deep, blue, Art.c("glass_light"), Art.c("glass_pale")])
	var rib: MeshKit = MeshKit.new()
	rib.lathe([Vector2(0.86, -0.05), Vector2(1.14, 0.14), Vector2(1.14, 0.30), Vector2(0.84, 0.5), Vector2(1.14, 0.70), Vector2(1.14, 0.86), Vector2(0.86, 1.05)], 12, [Art.c("leather"), Art.c("leather_light"), Art.c("leather_light"), Art.c("leather"), Art.c("leather_light"), Art.c("brass_dark"), Art.c("leather")])
	for q: Array in [[up, 6], [low, 6], [rib, SEGMENTS]]:
		var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.mesh = (q[0] as MeshKit).commit(_shell)
		n.multimesh.instance_count = q[1]
		n.custom_aabb = AABB(Vector3(-9, -1, -9), Vector3(18, 10, 18))
		add_child(n)
		_bones.append(n)
	_neck = _bones[2]
	for i: int in 6:
		_feet.append(Vector3.INF)
		_from.append(Vector3.ZERO)
		_step.append(-1.0)
		_goal.append(Vector3.ZERO)
		_gap.append(Vector3.INF)
		_pace.append(3.0)


func home(i: int) -> Vector3:
	## Three fingers on each side, none in front of the door.
	var a: float = [0.62, 1.55, 2.55, -0.62, -1.55, -2.55][i]
	return global_transform * (Vector3(-sin(a), 0, -cos(a)) * (HOME + _p["wide"]))


func thud() -> void:
	## A finger came down with everything behind it.
	_sag.v -= 4.5
	_slack.v += Vector3.DOWN * 3.0


func flash(v: float) -> void:
	_shell.set_shader_parameter("flash", v)


func foot_points() -> PackedVector3Array:
	return PackedVector3Array(_feet) if _feet[0] != Vector3.INF else PackedVector3Array()


func drive(want: Dictionary, look_at: Vector3, delta: float, rate: float) -> int:
	## Moves every pose number with its own weight and returns how many fingers touched down in this step.
	_time += delta
	_pose.to(want, rate * 2.0, delta)
	var breath: float = sin(_time * 1.7)
	var over: Vector3 = _weight.to(_stand_over(), 6.0, delta, 0.8)
	var rock: float = _p["rock"] * 0.16 * sin(_time * 2.6)
	# A ton of brick on glass: it leans over the fingers that carry it, and gives at every touch-down.
	body.position = Vector3(over.x - rock * 1.2, float(_p["height"]) + 0.06 * breath + over.y + _sag.to(0.0, 11.0, delta, 0.45), over.z)
	body.rotation = Vector3(-_p["tilt"] + clampf(push.z * 0.012, -0.10, 0.10) + over.z * 0.10, 0, rock - clampf(push.x * 0.012, -0.10, 0.10) - over.x * 0.10)
	var fat: float = 1.0 + 0.10 * _p["swell"] + 0.012 * breath - _sag.x * 0.10
	body.scale = Vector3(fat, 1.0 + 0.04 * _p["swell"] + _sag.x * 0.12, fat)
	_core.set_shader_parameter("heat", _p["glow"] + 0.12 * sin(_time * 7.0))
	_shell.set_shader_parameter("heat", 0.22 * _p["swell"])
	_light.light_energy = 2.2 * _p["door"] + 1.0 * _p["swell"] + 0.25
	for i: int in 2:
		var s: float = -1.0 if i == 0 else 1.0
		_doors[i].rotation.y = -s * 2.0 * _p["door"]
		# Eyes jump from one thing to the next. They do not glide.
		var gaze: Vector3 = (_eyes[i * 2].get_parent() as Node3D).to_local(look_at).normalized()
		_eyes[i * 2 + 1].position = _gaze[i].to(Vector3(clampf(gaze.x, -0.6, 0.6) * 0.20, clampf(gaze.y, -0.5, 0.5) * 0.16, 0), 26.0, delta)
		var beat: float = fmod(_time, 4.3)
		var lid: float = clampf(maxf(_p["lids"], sin(PI * clampf(beat / 0.16, 0.0, 1.0))), 0.0, 1.0)
		_eyes[i * 2].position.y = 0.30 * (1.0 - lid) + 0.03
		_eyes[i * 2].scale.y = lerpf(0.25, 1.0, lid)
	_bend_neck(delta, rate)
	return _walk(delta)


func _stand_over() -> Vector3:
	## The middle of the fingers that stand, a little of the way.
	if _feet[0] == Vector3.INF:
		return Vector3.ZERO
	var back: Transform3D = global_transform.affine_inverse()
	var mid: Vector3 = Vector3.ZERO
	var load: float = 0.0
	for i: int in 6:
		var bears: float = 0.35 if _step[i] >= 0.0 or held.has(i) else 1.0
		mid += Geo.flat(back * _feet[i]) * bears
		load += bears
	return (mid / load * 0.35).limit_length(0.5)


func _bend_neck(delta: float, rate: float) -> void:
	var foot: Vector3 = body.transform * Vector3(0, 1.05, -1.62)
	var was: Vector3 = _tip.v
	head.position = _tip.to(reach + body.position * Vector3(0.6, 0, 0.6), rate * 2.0, delta, 0.8)
	# The leather in the middle is slack. It comes after both ends and swings on.
	var pull: Vector3 = _slack.to(((was - _tip.v) / maxf(delta, 0.001) * 0.012).limit_length(0.7) - push * 0.02 + Vector3.UP * _sag.x * 1.2, 8.0, delta, 0.35)
	var out: Vector3 = Geo.flat(head.position - foot).normalized()
	var dir: Vector3 = (Geo.flat(head.position) * 0.6 + Vector3.DOWN * 0.9 * clampf(head.position.y - 1.6, -0.2, 1.0) + out - (_tip.v * 0.05).limit_length(0.5)).normalized()
	var lift: Vector3 = foot + Vector3.UP * 1.5 + out * 0.6 + pull
	var tuck: Vector3 = head.position - dir * 1.7 + pull * 0.6
	head.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.BACK).scaled(Vector3.ONE * (1.0 + 0.25 * _p["swell"]))
	var last: Vector3 = foot
	for i: int in SEGMENTS:
		var t: float = (i + 1.0) / SEGMENTS
		var p: Vector3 = foot.bezier_interpolate(lift, tuck, head.position, t)
		# Breath travels up the bellows as a bulge.
		var fat: float = lerpf(0.44, 0.30, t) * (1.0 + 0.35 * _p["swell"] * sin(t * PI) + 0.05 * sin(_time * 1.7 - t * 4.0))
		_neck.multimesh.set_instance_transform(i, _bone(last, p, fat))
		last = p


func _bone(a: Vector3, b: Vector3, thick: float) -> Transform3D:
	var y: Vector3 = b - a
	var up: Vector3 = y.normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(side * thick, y, side.cross(up) * thick), a)


func _walk(delta: float) -> int:
	var taps: int = 0
	var back: Transform3D = global_transform.affine_inverse()
	for i: int in 6:
		var want: Vector3 = home(i)
		if _feet[i] == Vector3.INF:
			_feet[i] = want
		if held.has(i):
			# A finger that is wanted elsewhere is torn loose from where it stands.
			if _gap[i] == Vector3.INF:
				_gap[i] = _feet[i] - held[i]
			_gap[i] *= exp(-9.0 * delta)
			_feet[i] = held[i] + _gap[i]
			_step[i] = -1.0
		else:
			_gap[i] = Vector3.INF
			if _step[i] < 0.0 and _feet[i].distance_to(want) > 1.1 and _step[(i + 3) % 6] < 0.0 and _step[(i + 1) % 6] < 0.0:
				_step[i] = 0.0
				_from[i] = _feet[i]
				_pace[i] = 1.0 / clampf(0.24 + _feet[i].distance_to(want) * 0.05, 0.28, 0.5)
		if _step[i] >= 0.0:
			_step[i] += delta * _pace[i]
			var t: float = minf(_step[i], 1.0)
			if t < 0.7:
				_goal[i] = want + global_basis * going * 0.12
			_feet[i] = _from[i].lerp(_goal[i], smoothstep(0.06, 0.88, t)) + Vector3.UP * 1.2 * sin(PI * pow(t, 0.8))
			if t >= 1.0:
				_step[i] = -1.0
				_sag.v -= 0.9
				taps += 1
		var a: float = [0.62, 1.55, 2.55, -0.62, -1.55, -2.55][i]
		var root: Vector3 = body.transform * Vector3(-sin(a) * 1.75, -0.5, -cos(a) * 1.75)
		var foot: Vector3 = back * _feet[i]
		var knee: Vector3 = Limb.knee(root, foot, Vector3(-sin(a), 2.4, -cos(a)), UPPER, LOWER)
		_bones[0].multimesh.set_instance_transform(i, _bone(root, knee, 1.0))
		_bones[1].multimesh.set_instance_transform(i, _bone(knee, foot, 1.0))
	return taps
