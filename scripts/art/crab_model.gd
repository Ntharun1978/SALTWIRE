class_name CrabModel
extends Node3D
## The Inward Light: a shy hermit crab as big as a house, with a lighthouse for a shell. Its feet stay where they
## are put until the body has moved on, and its claws reach for points in the world.

const THIGH: float = 2.7
const SHIN: float = 3.3
const ARM: float = 4.6
const EYE_UP: float = 9.4
## Rest places of the six feet, front to back, for the right side.
const FEET: Array[Vector3] = [Vector3(4.0, 0, -2.6), Vector3(4.7, 0, -0.3), Vector3(3.9, 0, 2.1)]

var body: Node3D = Node3D.new()
var head: Node3D = Node3D.new()
var key: Node3D = Node3D.new()
## The height of the floor under a point.
var ground: Callable
## Where the eye looks, as a yaw in the world.
var eye_yaw: float = 0.0
## 0 is a wide round eye, 1 a slit.
var narrow: float = 0.15
var power: float = 0.8
var warm: float = 0.0
## 1 presses the shell to the floor.
var crouch: float = 0.0
## 1 hides the face under the shell.
var duck: float = 0.0
var spin: float = 0.0
var tilt: float = 0.0
## World points for the left and right claw, or null to guard the tower.
var reach: Array = [null, null]
var grip: Array[float] = [0.3, 0.3]
var _face: Node3D = Node3D.new()
var _stalks: Array[Node3D] = []
var _legs: Array[Dictionary] = []
var _arms: Array[Dictionary] = []
var _lids: Array[Node3D] = []
var _eye: ShaderMaterial = Art.own("lampglass")
var _eye_warm: MeshInstance3D
var _mats: Array[ShaderMaterial] = []
var _clasp: MeshInstance3D
var _time: float = 0.0
var _sit: float = 0.0


func _own(k: MeshKit, parent: Node3D, shadow: bool = true) -> MeshInstance3D:
	if _mats.is_empty():
		_mats.append(Art.own("solid"))
	var n: MeshInstance3D = k.node(_mats[0], shadow)
	parent.add_child(n)
	return n


func _ready() -> void:
	top_level = true
	add_child(body)
	_build_shell()
	_build_face()
	_build_head()
	_build_key()
	for i: int in 6:
		_build_leg(i)
	for i: int in 2:
		_build_arm(i)


func _build_shell() -> void:
	## A coiled skirt of old shell at the foot, a striped tower above it.
	var k: MeshKit = MeshKit.new(9)
	k.grade = 0.12
	var shell: Color = Art.c("crabshell")
	k.lathe([Vector2(2.0, 0.9), Vector2(2.75, 1.25), Vector2(2.95, 1.8), Vector2(2.7, 2.35), Vector2(2.35, 2.5), Vector2(2.4, 2.9), Vector2(2.1, 3.3), Vector2(1.85, 3.4)], 14, [shell.darkened(0.25), shell, shell.lightened(0.1), shell.darkened(0.12), Art.c("nacre"), shell, shell.lightened(0.05)], false)
	var pale: Color = Art.mat("tower", Art.PLASTER)
	var dark: Color = Color(Art.c("reef_dark").lightened(0.06), Art.PLASTER)
	for i: int in 4:
		var y: float = 3.4 + i * 1.15
		k.lathe([Vector2(1.78 - i * 0.13, y), Vector2(1.66 - i * 0.13, y + 1.15)], 14, [pale if i % 2 == 0 else dark], false)
	k.lathe([Vector2(1.2, 7.9), Vector2(1.75, 8.15), Vector2(1.75, 8.32), Vector2(0.9, 8.32)], 14, [Art.mat("brass_dark", Art.BRASS), Art.mat("brass", Art.BRASS)], false)
	for i: int in 9:
		var a: float = TAU * i / 9.0
		k.cyl(Vector3(cos(a) * 1.64, 8.3, sin(a) * 1.64), Vector3(cos(a) * 1.64, 8.85, sin(a) * 1.64), 0.035, 0.035, Art.c("brass_dark"), 4)
	k.ring(Vector3(0, 8.85, 0), Vector3.UP, 1.64, 0.045, Art.mat("brass", Art.BRASS), 18, 4)
	# Portholes, a door nobody uses, and barnacles.
	for q: Array in [[0.6, 4.4, 1.68], [2.6, 5.6, 1.55], [4.4, 6.7, 1.42], [5.5, 4.9, 1.62]]:
		var d: Vector3 = Vector3(cos(q[0]), 0, sin(q[0]))
		k.ring(d * q[2] + Vector3.UP * q[1], d, 0.24, 0.07, Art.mat("brass", Art.BRASS), 12, 5)
		k.ball(d * (q[2] - 0.06) + Vector3.UP * q[1], Vector3.ONE * 0.2, Art.mat("lamp_glow", Art.GLOW), 8, 4)
	for i: int in 22:
		var a: float = i * 2.4
		var up: float = 1.2 + 1.5 * fposmod(i * 0.37, 1.0)
		var p: Vector3 = Vector3(cos(a) * 2.75, up, sin(a) * 2.75)
		k.cyl(p, p + Vector3(cos(a), 0.4, sin(a)) * 0.3, 0.2 + 0.08 * (i % 3), 0.1, Art.c("nacre").darkened(0.12), 6)
	for i: int in 7:
		var a: float = 0.6 + i * 0.72
		var p: Vector3 = Vector3(cos(a) * 2.5, 2.5, sin(a) * 2.5)
		k.tube(PackedVector3Array([p, p + Vector3(cos(a) * 0.5, -0.5, sin(a) * 0.5), p + Vector3(cos(a) * 0.55, -1.3 - 0.2 * (i % 3), sin(a) * 0.55)]), [0.1, 0.07, 0.02], 5, [Art.c("weed")])
	_own(k, body)


func _build_face() -> void:
	body.add_child(_face)
	var limb: Color = Art.c("crablimb")
	var k: MeshKit = MeshKit.new(4)
	k.ball(Vector3(0, 1.75, -1.9), Vector3(2.1, 0.95, 1.6), limb, 12, 7, false)
	k.ball(Vector3(0, 1.35, -2.5), Vector3(1.4, 0.6, 1.0), limb.lightened(0.18), 10, 5, false)
	for s: float in [-1.0, 1.0]:
		for i: int in 3:
			var x: float = (0.25 + i * 0.28) * s
			k.tube(PackedVector3Array([Vector3(x, 1.25, -3.3), Vector3(x * 1.1, 0.9, -3.65), Vector3(x * 0.8, 0.6, -3.5)]), [0.12, 0.09, 0.03], 5, [limb.lightened(0.1)])
		k.tube(PackedVector3Array([Vector3(0.55 * s, 2.2, -3.0), Vector3(1.5 * s, 3.1, -4.2), Vector3(2.9 * s, 2.9, -5.6), Vector3(3.7 * s, 2.1, -6.6)]), [0.08, 0.06, 0.04, 0.015], 5, [Art.c("coral")])
	_own(k, _face)
	for s: float in [-1.0, 1.0]:
		var stalk: Node3D = Node3D.new()
		stalk.position = Vector3(0.62 * s, 2.35, -2.75)
		_face.add_child(stalk)
		var m: MeshKit = MeshKit.new(5)
		m.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.12 * s, 0.5, -0.12), Vector3(0.18 * s, 1.0, -0.3)]), [0.17, 0.13, 0.15], 7, [limb.lightened(0.08)])
		m.ball(Vector3(0.18 * s, 1.2, -0.36), Vector3.ONE * 0.32, Art.c("pearl"), 10, 7)
		m.ball(Vector3(0.17 * s, 1.22, -0.58), Vector3(0.15, 0.17, 0.12), Art.c("ink"), 8, 5)
		_own(m, stalk)
		_stalks.append(stalk)


func _build_head() -> void:
	head.position.y = EYE_UP
	body.add_child(head)
	var k: MeshKit = MeshKit.new(6)
	k.lathe([Vector2(1.0, -1.1), Vector2(1.25, -0.95), Vector2(1.2, -0.75)], 12, [Art.mat("brass_dark", Art.BRASS)], false)
	k.lathe([Vector2(1.2, 0.95), Vector2(1.55, 1.0), Vector2(1.3, 1.35), Vector2(0.55, 1.95), Vector2(0.16, 2.1), Vector2(0.14, 2.6), Vector2(0.0, 2.7)], 12, [Art.c("plum"), Art.c("plum").lightened(0.08), Art.c("plum"), Art.mat("brass", Art.BRASS)], false)
	for i: int in 6:
		var a: float = TAU * (i + 0.5) / 6.0
		if absf(wrapf(a + PI / 2.0, -PI, PI)) > 0.6:
			k.cyl(Vector3(cos(a) * 1.12, -0.8, sin(a) * 1.12), Vector3(cos(a) * 1.12, 1.0, sin(a) * 1.12), 0.07, 0.07, Art.mat("brass", Art.BRASS), 5)
	# The back of the lantern is a brass mirror.
	k.push(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.08, 0.55)))
	k.lathe([Vector2(0.95, -0.2), Vector2(0.7, 0.3), Vector2(0.0, 0.5)], 12, [Art.mat("brass", Art.BRASS)], false)
	k.pop()
	_own(k, head)
	var e: MeshKit = MeshKit.new()
	e.jitter = 0.16
	e.ball(Vector3(0, 0.08, -0.1), Vector3.ONE * 0.84, Art.c("coldbeam"), 9, 6, false)
	head.add_child(e.node(_eye, false))
	var w: MeshKit = MeshKit.new()
	w.ball(Vector3(0, 0.08, -0.1), Vector3.ONE * 0.87, Art.mat("lamp_glow", Art.GLOW), 9, 6, false)
	_eye_warm = w.node(null, false)
	_eye_warm.visible = false
	head.add_child(_eye_warm)
	for s: float in [-1.0, 1.0]:
		var lid: Node3D = Node3D.new()
		lid.position = Vector3(0, 0.08, -0.1)
		head.add_child(lid)
		var m: MeshKit = MeshKit.new(3)
		var rows: Array[PackedVector3Array] = []
		for i: int in 6:
			var up: float = PI / 2.0 * i / 5.0
			var row: PackedVector3Array = []
			for j: int in 9:
				var a: float = PI * (0.03 + 0.94 * j / 8.0)
				row.append(Vector3(cos(a) * cos(up), s * sin(up), -sin(a) * cos(up)) * 0.98)
			if s < 0.0:
				row.reverse()
			rows.append(row)
		m.grid(rows, [Art.mat("brass", Art.BRASS), Art.mat("brass_dark", Art.BRASS)], false, false)
		m.tube(rows[0], [0.05], 5, [Art.mat("brass_dark", Art.BRASS)])
		_own(m, lid)
		_lids.append(lid)


func _build_key() -> void:
	## The winding key in its back.
	key.position = Vector3(0, 2.0, 2.75)
	body.add_child(key)
	var k: MeshKit = MeshKit.new(8)
	k.cyl(Vector3.ZERO, Vector3(0, 0, 0.75), 0.16, 0.16, Art.mat("brass_dark", Art.BRASS), 8)
	k.ring(Vector3(0, 0, 0.08), Vector3.BACK, 0.42, 0.12, Art.mat("brass", Art.BRASS), 16, 6)
	for s: float in [-1.0, 1.0]:
		k.ring(Vector3(0.52 * s, 0, 0.85), Vector3.BACK, 0.36, 0.12, Art.mat("brass", Art.BRASS), 16, 6)
	k.ball(Vector3(0, 0, 0.85), Vector3.ONE * 0.2, Art.mat("brass_dark", Art.BRASS), 8, 5)
	_own(k, key)
	var c: MeshKit = MeshKit.new()
	c.ring(Vector3(0, 0, 0.5), Vector3.BACK, 1.1, 0.075, Art.c("lampglow"), 24, 5)
	_clasp = c.node(Art.own("lampglass"), false)
	_clasp.visible = false
	key.add_child(_clasp)


func _segment(length: float, r0: float, r1: float, col: Color, spikes: int) -> Node3D:
	## One hard-shelled joint along -Z.
	var n: Node3D = Node3D.new()
	n.top_level = true
	add_child(n)
	var k: MeshKit = MeshKit.new(int(length * 10.0))
	k.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.05, -length * 0.3), Vector3(0, 0.03, -length * 0.75), Vector3(0, 0, -length)]), [r0 * 0.7, r0, (r0 + r1) / 2.0, r1], 7, [col, col.lightened(0.08), col.darkened(0.1)], false)
	for i: int in spikes:
		var z: float = -length * (0.25 + 0.6 * i / float(spikes))
		k.cyl(Vector3(0, r1 * 0.6, z), Vector3(0, r0 + 0.32, z - 0.12), 0.1, 0.015, Art.c("nacre"), 5)
	_own(k, n)
	return n


func _build_leg(i: int) -> void:
	var s: float = -1.0 if i < 3 else 1.0
	var limb: Color = Art.c("crablimb")
	var rest: Vector3 = FEET[i % 3] * Vector3(s, 1, 1)
	_legs.append({"rest": rest, "hip": Vector3(1.7 * s, 1.5, -1.3 + (i % 3) * 1.1), "thigh": _segment(THIGH, 0.42, 0.3, limb, 3), "shin": _segment(SHIN, 0.32, 0.07, limb.darkened(0.12), 2), "foot": Vector3.INF, "from": Vector3.ZERO, "t": 1.0})


func _build_arm(i: int) -> void:
	var s: float = -1.0 if i == 0 else 1.0
	var limb: Color = Art.c("crablimb").lightened(0.06)
	var hand: Node3D = Node3D.new()
	hand.top_level = true
	add_child(hand)
	var big: float = 1.25 if i == 1 else 1.0
	var k: MeshKit = MeshKit.new(20 + i)
	k.ball(Vector3(0, 0, -0.6) * big, Vector3(0.85, 0.7, 1.05) * big, Art.c("crabshell"), 10, 6, false)
	k.tube(PackedVector3Array([Vector3(0, -0.2, -1.2) * big, Vector3(0, -0.45, -2.0) * big, Vector3(0, -0.12, -2.8) * big]), [0.42 * big, 0.3 * big, 0.06], 7, [limb.lightened(0.16)], false)
	for q: int in 4:
		k.cyl(Vector3(0, 0.45, -0.1 - q * 0.35) * big, Vector3(0, 0.95, -0.2 - q * 0.36) * big, 0.13, 0.02, Art.c("nacre"), 5)
	_own(k, hand)
	var jaw: Node3D = Node3D.new()
	jaw.position = Vector3(0, 0.2, -1.1) * big
	hand.add_child(jaw)
	var m: MeshKit = MeshKit.new(30 + i)
	m.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.4, -0.9) * big, Vector3(0, 0.0, -1.75) * big]), [0.34 * big, 0.26 * big, 0.05], 7, [Art.c("crabshell").lightened(0.1)], false)
	_own(m, jaw)
	_arms.append({"side": s, "upper": _segment(ARM, 0.42, 0.34, limb, 2), "fore": _segment(ARM, 0.44, 0.36, limb, 2), "hand": hand, "jaw": jaw, "at": Vector3.INF})


# Movement

func stand(at: Vector3, yaw: float) -> void:
	## Puts the whole animal down at once.
	global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	for l: Dictionary in _legs:
		l["foot"] = _floor(to_global(l["rest"]))
		l["t"] = 1.0
	for a: Dictionary in _arms:
		a["at"] = Vector3.INF


func _floor(p: Vector3) -> Vector3:
	return Vector3(p.x, ground.call(p) if ground.is_valid() else p.y, p.z)


func pose(delta: float) -> void:
	_time += delta
	var bob: float = 0.07 * sin(_time * 1.3)
	_sit = lerpf(_sit, crouch, 1.0 - exp(-7.0 * delta))
	body.position.y = bob - 0.85 * _sit
	body.rotation.x = lerpf(body.rotation.x, -0.05 + 0.12 * _sit, 1.0 - exp(-5.0 * delta))
	body.rotation.z = lerpf(body.rotation.z, tilt, 1.0 - exp(-7.0 * delta))
	var hide: float = 1.0 - exp(-9.0 * delta)
	_face.position = _face.position.lerp(Vector3(0, -0.25, 1.15) * duck, hide)
	_face.scale = _face.scale.lerp(Vector3.ONE * (1.0 - 0.18 * duck), hide)
	for i: int in 2:
		_stalks[i].rotation.x = 0.9 * duck + 0.08 * sin(_time * 1.7 + i * 1.3)
		_stalks[i].rotation.z = 0.12 * sin(_time * 0.9 + i * 2.0)
	head.rotation.y = eye_yaw - global_rotation.y
	for i: int in 2:
		var s: float = 1.0 if i == 1 else -1.0
		_lids[i].rotation.x = s * lerpf(0.95, 0.06, narrow)
	_eye.set_shader_parameter("power", power)
	_eye_warm.visible = warm > 0.5
	key.rotation.z += spin * delta
	_step_legs(delta)
	_move_arms(delta)


func _step_legs(delta: float) -> void:
	for i: int in 6:
		var l: Dictionary = _legs[i]
		var want: Vector3 = _floor(to_global(l["rest"]))
		if l["foot"] == Vector3.INF:
			l["foot"] = want
		# Neighbours never lift together.
		var free: bool = _legs[(i + 3) % 6]["t"] >= 1.0 and (i % 3 == 0 or _legs[i - 1]["t"] >= 1.0) and (i % 3 == 2 or _legs[i + 1]["t"] >= 1.0)
		if l["t"] >= 1.0 and free and Vector3(l["foot"]).distance_to(want) > 0.8:
			l["from"] = l["foot"]
			l["t"] = 0.0
		var at: Vector3 = l["foot"]
		if l["t"] < 1.0:
			l["t"] = minf(l["t"] + delta / 0.17, 1.0)
			at = Vector3(l["from"]).lerp(want, l["t"]) + Vector3.UP * 0.9 * sin(PI * l["t"])
			l["foot"] = want if l["t"] >= 1.0 else l["foot"]
		_two_bone(body.to_global(l["hip"]), at, THIGH, SHIN, l["thigh"], l["shin"])


func _two_bone(a: Vector3, b: Vector3, l1: float, l2: float, first: Node3D, second: Node3D) -> void:
	## Bends upwards, so the knees stand higher than the back.
	var d: float = clampf(a.distance_to(b), absf(l1 - l2) + 0.05, l1 + l2 - 0.02)
	var dir: Vector3 = (b - a).normalized()
	var along: float = (d * d + l1 * l1 - l2 * l2) / (2.0 * d)
	var up: Vector3 = (Vector3.UP - dir * dir.y).normalized() if absf(dir.y) < 0.98 else Geo.flat(a - global_position).normalized()
	var knee: Vector3 = a + dir * along + up * sqrt(maxf(l1 * l1 - along * along, 0.0))
	_point(first, a, knee)
	_point(second, knee, a + dir * d)


func _point(n: Node3D, a: Vector3, b: Vector3) -> void:
	var dir: Vector3 = (b - a).normalized()
	n.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.97 else global_basis.x), a)


func _move_arms(delta: float) -> void:
	for i: int in 2:
		var a: Dictionary = _arms[i]
		var s: float = a["side"]
		var want: Vector3 = body.to_global(Vector3(1.75 * s, 0.75 + 0.8 * duck, -4.4 + 1.9 * duck) + Vector3(0, 0.12 * sin(_time * 1.1 + i), 0))
		if reach[i] is Vector3:
			want = reach[i]
		if a["at"] == Vector3.INF:
			a["at"] = want
		a["at"] = Vector3(a["at"]).lerp(want, 1.0 - exp(-(22.0 if reach[i] is Vector3 else 6.0) * delta))
		var from: Vector3 = body.to_global(Vector3(1.55 * s, 1.75, -1.9))
		_two_bone(from, a["at"], ARM, ARM, a["upper"], a["fore"])
		var out: Vector3 = Geo.flat(Vector3(a["at"]) - from).normalized()
		var hand: Node3D = a["hand"]
		if out.length() > 0.1:
			hand.global_transform = Transform3D(Basis.looking_at((out + Vector3(0, -0.25, 0)).normalized(), Vector3.UP), a["at"])
		var jaw: Node3D = a["jaw"]
		jaw.rotation.x = lerpf(jaw.rotation.x, grip[i], 1.0 - exp(-14.0 * delta))


func eye_point() -> Vector3:
	return head.global_position + Vector3.UP * 0.08


func show_clasp(on: bool) -> void:
	_clasp.visible = on
	if on:
		_clasp.scale = Vector3.ONE * (1.0 + 0.07 * sin(_time * 8.0))


func flash(v: float) -> void:
	_mats[0].set_shader_parameter("flash", v)
