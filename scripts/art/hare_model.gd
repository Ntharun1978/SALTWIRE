class_name HareModel
extends FieldBody
## A blue ceramic hare with bellows for lungs and gold in its cracks. The image of it uses the same parts, without a shadow.

const THIGH: float = 0.92
const SHIN: float = 0.95
const ARM: float = 0.74

var is_image: bool = false
var torso: Node3D = Node3D.new()
var clasp: Node3D
var _head: Node3D
var _ears: Array[Node3D] = []
var _lungs: Array[Node3D] = []
var _tail: Node3D
## Thighs, shins, feet, and the two halves of the forelegs.
var _bones: Array[MultiMesh] = []
var _mat: ShaderMaterial = Art.own("glaze")
var _p: Spring.Many = Spring.Many.new({"crouch": 0.0, "tip": 0.0, "head": 0.0, "ears": 0.0, "stretch": 0.0, "stand": 0.0, "lungs": 0.5, "beat": 0.0, "stamp": 0.0, "fores": 0.0, "hinds": 0.0, "arms": 0.0, "kick": 0.0})
var _ear_lag: Array[Spring] = [Spring.new(), Spring.new()]
var _puff: Spring = Spring.new()
var _sway: Spring.Place = Spring.Place.new()
var _time: float = 0.0


static func make(image: bool) -> HareModel:
	var m: HareModel = HareModel.new()
	m.is_image = image
	return m


func _part(k: MeshKit, parent: Node3D) -> void:
	parent.add_child(k.node(_mat, not is_image))


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n: Node3D = Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


func _ready() -> void:
	_mat.set_shader_parameter("ghost", 1.0 if is_image else 0.0)
	add_child(torso)
	var blue: Color = Art.c("glass_blue")
	var deep: Color = Art.c("glass_deep")
	var pale: Color = Art.c("glass_pale")
	var gold: Color = Art.c("gold_seam")
	_body(blue, pale, gold)
	for s: float in [-1.0, 1.0]:
		_lung(s, deep, gold)
	_head = _joint(torso, Vector3(0, 0.72, -1.02))
	var h: MeshKit = MeshKit.new(4)
	h.ball(Vector3(0, 0.12, -0.08), Vector3(0.31, 0.32, 0.42), blue.lightened(0.05), 12, 8)
	h.ball(Vector3(0, 0.0, -0.40), Vector3(0.19, 0.18, 0.24), pale, 10, 6)
	h.ball(Vector3(0, 0.07, -0.62), Vector3(0.07, 0.05, 0.05), deep, 6, 4)
	for s: float in [-1.0, 1.0]:
		h.ball(Vector3(s * 0.25, 0.18, -0.25), Vector3(0.06, 0.09, 0.09), Art.c("news_ink"), 8, 6)
		h.ball(Vector3(s * 0.30, 0.21, -0.29), Vector3(0.018, 0.024, 0.024), Art.c("pearl"), 5, 4)
		h.ring(Vector3(s * 0.27, 0.18, -0.25), Vector3(s, 0.1, -0.4), 0.10, 0.018, gold, 12, 4)
		h.cyl(Vector3(s * 0.12, -0.02, -0.55), Vector3(s * 0.52, 0.06, -0.62), 0.008, 0.004, pale, 4)
	_crack(h, Vector3(0, 0.12, -0.08), Vector3(0.315, 0.325, 0.425), [Vector3(0.05, 0.9, -0.8), Vector3(0.3, 0.9, -0.2), Vector3(0.15, 1, 0.2)], gold)
	_part(h, _head)
	for s: float in [-1.0, 1.0]:
		_ear(s, blue, deep, pale, gold)
	_tail = _joint(torso, Vector3(0, 0.18, 1.26))
	var t: MeshKit = MeshKit.new()
	t.ball(Vector3.ZERO, Vector3(0.22, 0.24, 0.20), pale, 9, 6)
	_part(t, _tail)
	_grow_legs(blue, deep, pale, gold)


func _body(blue: Color, pale: Color, gold: Color) -> void:
	var k: MeshKit = MeshKit.new(3)
	var hips: Vector3 = Vector3(0, 0.02, 0.42)
	var round_hips: Vector3 = Vector3(0.67, 0.71, 0.87)
	k.ball(hips, Vector3(0.66, 0.70, 0.86), blue, 14, 9)
	k.ball(Vector3(0, 0.06, -0.50), Vector3(0.47, 0.52, 0.62), blue.lightened(0.06), 12, 8)
	k.ball(Vector3(0, -0.16, -0.62), Vector3(0.34, 0.36, 0.44), pale, 10, 6)
	k.cyl(Vector3(0, 0.22, -0.72), Vector3(0, 0.66, -1.0), 0.36, 0.25, blue.lightened(0.04), 11)
	k.ring(Vector3(0, 0.40, -0.84), Vector3(0, 0.85, -0.5), 0.34, 0.05, Art.c("brass"), 16, 5)
	_crack(k, hips, round_hips, [Vector3(0.1, 1, -0.5), Vector3(0.35, 0.9, -0.1), Vector3(0.2, 0.95, 0.3), Vector3(0.6, 0.6, 0.5), Vector3(0.5, 0.3, 0.9)], gold)
	_crack(k, hips, round_hips, [Vector3(-0.2, 1, 0.1), Vector3(-0.6, 0.7, 0.2), Vector3(-0.55, 0.5, 0.6), Vector3(-0.8, 0.1, 0.6)], gold)
	_crack(k, hips, round_hips, [Vector3(0.2, 0.95, 0.3), Vector3(-0.2, 0.9, 0.55), Vector3(-0.1, 0.5, 1.0)], gold)
	_part(k, torso)
	clasp = _joint(torso, Vector3(0, 0.10, -1.08))
	var c: MeshKit = MeshKit.new()
	c.ring(Vector3.ZERO, Vector3(0, 0.2, -1), 0.17, 0.05, Art.c("brass"), 14, 5)
	c.ball(Vector3.ZERO, Vector3.ONE * 0.09, Art.mat("lamp_warm", Art.GLOW), 8, 6)
	_part(c, clasp)


func _lung(s: float, deep: Color, gold: Color) -> void:
	## Bellows: leather pleats between two boards.
	var l: Node3D = _joint(torso, Vector3(s * 0.40, 0.12, -0.12))
	var b: MeshKit = MeshKit.new()
	var pleats: Array = []
	var tones: Array = []
	for i: int in 9:
		pleats.append(Vector2(0.36 if i % 2 else 0.27, i * 0.055))
		tones.append(Art.c("leather_light") if i % 2 else Art.c("leather"))
	b.push(Transform3D(Basis(Vector3.BACK, -s * PI / 2.0), Vector3.ZERO))
	b.lathe(pleats, 10, tones, false)
	b.cyl(Vector3(0, 0.44, 0), Vector3(0, 0.50, 0), 0.37, 0.34, deep, 10, false)
	b.ring(Vector3(0, 0.51, 0), Vector3.UP, 0.2, 0.03, gold, 12, 4)
	b.pop()
	_part(b, l)
	_lungs.append(l)


func _ear(s: float, blue: Color, deep: Color, pale: Color, gold: Color) -> void:
	var ear: Node3D = _joint(_head, Vector3(s * 0.13, 0.36, 0.06))
	var e: MeshKit = MeshKit.new()
	var rows: Array[PackedVector3Array] = []
	for i: int in 7:
		var v: float = i / 6.0
		var w: float = 0.075 + 0.14 * sin(v * PI * 0.92)
		var y: float = v * 1.35
		rows.append(PackedVector3Array([Vector3(-w, y, 0.0), Vector3(0, y, 0.10 * sin(v * PI) + 0.03), Vector3(w, y, 0.0), Vector3(0, y, 0.02)]))
	e.grid(rows, [deep, blue, blue, blue, blue, blue.lightened(0.1), pale])
	if s > 0.0:
		e.tube(PackedVector3Array([Vector3(-0.17, 0.92, -0.02), Vector3(-0.03, 0.86, 0.0), Vector3(0.05, 0.98, 0.0), Vector3(0.17, 0.93, -0.02)]), [0.018], 4, [gold])
	_part(e, ear)
	_ears.append(ear)


func _grow_legs(blue: Color, deep: Color, pale: Color, gold: Color) -> void:
	## Hind legs first. Their long feet lie flat, the forelegs are thin props.
	legs = Legs.new()
	legs.upper = THIGH
	legs.lower = SHIN
	legs.reach = 1.2
	legs.duty = 0.4
	legs.slow_s = 0.6
	legs.quick_s = 0.3
	legs.lift = 0.22
	legs.slack = 0.2
	legs.shuffle_s = 0.18
	legs.shuffle_most = 2
	for s: float in [-1.0, 1.0]:
		legs.add(Vector3(s * 0.46, -0.05, 0.62), Vector3(s * 0.56, 0.02, 0.62), Vector3(s * 0.25, 0.4, -1.0), 0.0 if s < 0.0 else 0.04)
	for s: float in [-1.0, 1.0]:
		legs.add(Vector3(s * 0.30, -0.06, -0.78), Vector3(s * 0.28, 0.02, -0.95), Vector3(0, 0, 1), 0.45 if s < 0.0 else 0.56, ARM, ARM)
	var k: MeshKit = MeshKit.new()
	k.lathe([Vector2(0.05, -0.18), Vector2(0.34, 0.05), Vector2(0.38, 0.32), Vector2(0.24, 0.70), Vector2(0.15, THIGH)], 10, [blue, blue, blue, blue, deep], true, Vector2(0.72, 1.0))
	k.ring(Vector3(0, THIGH, 0), Vector3.RIGHT, 0.12, 0.035, gold, 10, 4)
	var g: MeshKit = MeshKit.new()
	g.cyl(Vector3.ZERO, Vector3(0, SHIN, 0), 0.15, 0.095, blue, 8)
	var f: MeshKit = MeshKit.new()
	f.box(Vector3(0, 0.07, -0.24), Vector3(0.26, 0.16, 0.84), pale, null, 0.8)
	var a: MeshKit = MeshKit.new()
	a.cyl(Vector3.ZERO, Vector3(0, ARM, 0), 0.14, 0.105, blue.lightened(0.05), 8)
	var w: MeshKit = MeshKit.new()
	w.cyl(Vector3.ZERO, Vector3(0, ARM, 0), 0.105, 0.075, blue.lightened(0.05), 8)
	w.box(Vector3(0, ARM - 0.06, 0), Vector3(0.18, 0.14, 0.2), pale)
	for kit: MeshKit in [k, g, f, a, w]:
		_bones.append(_many(kit, 2, 4.0, _mat))
	if is_image:
		for n: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", false, false):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _crack(k: MeshKit, centre: Vector3, r: Vector3, way: Array, col: Color) -> void:
	## A mended seam that follows the round of the body.
	var line: PackedVector3Array = PackedVector3Array()
	for i: int in way.size() - 1:
		for j: int in 3:
			var d: Vector3 = (way[i] as Vector3).normalized().slerp((way[i + 1] as Vector3).normalized(), j / 3.0)
			line.append(centre + (d + Vector3(0.05 * sin(i * 3.0 + j * 2.1), 0, 0.05 * cos(i * 2.0 + j))).normalized() * r)
	k.tube(line, [0.02], 4, [col])


func flash(v: float) -> void:
	_mat.set_shader_parameter("flash", v)


func frost(v: float) -> void:
	_mat.set_shader_parameter("frost", v)


func drive(want: Dictionary, delta: float, rate: float, open: bool) -> void:
	## Every number in `want` is a pose from 0 to 1 or an angle. Legs find the ground by themselves.
	_time += delta
	_p.to(want, rate * 2.0, delta)
	var q: Dictionary = _p.x
	var breath: float = clampf(q["lungs"], 0.0, 1.4)
	var stand: float = q["stand"]
	var lean: Vector3 = _sway.to(Vector3(legs.load_at.x * 0.12, 0.0, 0.0), 14.0, delta)
	torso.position = Vector3(lean.x, 1.12 - 0.46 * float(q["crouch"]) + 0.40 * stand + 0.03 * sin(_time * 2.0), 0.10 * float(q["crouch"]) + 0.12 * stand)
	torso.rotation = Vector3(float(q["tip"]) + 0.85 * stand, 0, clampf(turning * 0.02, -0.12, 0.12) - lean.x * 0.4)
	# Stretched long in the push, gathered short and round in the middle of a leap.
	var long: float = q["stretch"]
	torso.scale = Vector3(1.0 - 0.12 * long, 1.0 - 0.12 * long, 1.0 + 0.22 * long)
	_head.rotation = Vector3(float(q["head"]) - float(q["tip"]) * 0.7 - 0.72 * stand - _p.speed("crouch") * 0.03, 0.05 * sin(_time * 1.3) - lean.x * 0.5, 0)
	for i: int in 2:
		var s: float = -1.0 if i == 0 else 1.0
		# The ears are the lightest thing on it: they stream back, whip forward on a landing and tremble out.
		var drag: float = clampf(-push.y * 0.004 + push.z * 0.01 - _p.speed("tip") * 0.08 + _p.speed("crouch") * 0.05, -0.7, 0.7)
		_ear_lag[i].to(float(q["ears"]) + drag, 15.0 + i * 1.7, delta, 0.26)
		_ears[i].rotation = Vector3(0.25 + _ear_lag[i].x + 0.05 * sin(_time * 2.7 + i * 1.9), 0, -s * (0.16 + 0.05 * _ear_lag[i].v * 0.1))
		_lungs[i].scale = Vector3(0.45 + 0.85 * breath, 1.0 + 0.1 * breath, 1.0 + 0.1 * breath)
	_tail.scale = Vector3.ONE * (1.0 + 0.12 * sin(_time * 9.0) * float(q["crouch"]))
	_tail.rotation.x = _puff.to(clampf(going.y * 0.05, -0.6, 0.6), 18.0, delta, 0.35)
	clasp.scale = Vector3.ONE * (1.35 + 0.15 * sin(_time * 9.0) if open else 1.0)
	_lay_legs(delta)


func _lay_legs(delta: float) -> void:
	var body: Transform3D = torso.transform
	var q: Dictionary = _p.x
	var back: float = q["kick"]
	var ahead: float = q["arms"]
	for i: int in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var stamp: float = float(q["stamp"]) * maxf(sin(_time * 17.0 + i * PI), 0.0)
		legs.extra[i] = Vector3(0, stamp * 0.5, 0)
		legs.aloft[i] = clampf(q["hinds"], 0.0, 1.0)
		# Kicked out behind, or drawn up under the belly.
		legs.hang[i] = body * Vector3(s * 0.40, -0.72, 0.42).lerp(Vector3(s * 0.36, -0.75, 1.85), maxf(back, 0.0)).lerp(Vector3(s * 0.52, -0.92, -0.35), maxf(-back, 0.0))
		var hand: Vector3 = body * Vector3(s * 0.24, -0.62, -0.55).lerp(Vector3(s * 0.24, -0.72 + 0.1 * s, -1.75 + 0.12 * s), maxf(ahead, 0.0)).lerp(Vector3(s * 0.26, -0.55, -0.05), maxf(-ahead, 0.0))
		var beat: float = float(q["beat"]) * sin(_time * 21.0 + i * PI)
		var stand: float = clampf(q["stand"], 0.0, 1.0)
		var free: float = clampf(q["fores"], 0.0, 1.0)
		legs.hang[i + 2] = hand.lerp(body * Vector3(s * 0.34, -0.55 + 0.25 * beat, -1.35), stand / maxf(stand + free, 0.001))
		legs.aloft[i + 2] = maxf(free, stand)
	_step_legs(body, delta)
	for i: int in 2:
		var tilt: float = -1.2 * legs.aloft[i] * maxf(back, 0.0) + 0.5 * legs.aloft[i] * maxf(-back, 0.0) + legs.extra[i].y
		_bones[0].set_instance_transform(i, Legs.bone(legs.hip[i], legs.knee[i], THIGH))
		_bones[1].set_instance_transform(i, Legs.bone(legs.knee[i], legs.foot[i], SHIN))
		_bones[2].set_instance_transform(i, _flat_foot(i, tilt))
		_bones[3].set_instance_transform(i, Legs.bone(legs.hip[i + 2], legs.knee[i + 2], ARM))
		_bones[4].set_instance_transform(i, Legs.bone(legs.knee[i + 2], legs.foot[i + 2] + Vector3.UP * 0.05, ARM))
