class_name HumanRig
extends Skeleton3D
## The shared human skeleton. Every bone rests unrotated, hands and feet are placed by two-bone reach.

enum {
	HIPS, SPINE, CHEST, NECK, HEAD,
	COLLAR_L, ARM_L, FORE_L, HAND_L, KNUCKLE_L, TIP_L,
	COLLAR_R, ARM_R, FORE_R, HAND_R, KNUCKLE_R, TIP_R,
	THIGH_L, SHIN_L, FOOT_L, TOE_L,
	THIGH_R, SHIN_R, FOOT_R, TOE_R,
	EYES, GAZE, BROWS, MOUTH, BUN, LOCKS, SIDE, SPOOL,
	COUNT,
}
const NAMES: Array[String] = ["hips", "spine", "chest", "neck", "head",
	"collar_l", "arm_l", "fore_l", "hand_l", "knuckle_l", "tip_l",
	"collar_r", "arm_r", "fore_r", "hand_r", "knuckle_r", "tip_r",
	"thigh_l", "shin_l", "foot_l", "toe_l", "thigh_r", "shin_r", "foot_r", "toe_r",
	"eyes", "gaze", "brows", "mouth", "bun", "locks", "side", "spool"]
const PARENT: Array[int] = [-1, HIPS, SPINE, CHEST, NECK,
	CHEST, COLLAR_L, ARM_L, FORE_L, HAND_L, KNUCKLE_L,
	CHEST, COLLAR_R, ARM_R, FORE_R, HAND_R, KNUCKLE_R,
	HIPS, THIGH_L, SHIN_L, FOOT_L, HIPS, THIGH_R, SHIN_R, FOOT_R,
	HEAD, EYES, HEAD, HEAD, HEAD, HEAD, HIPS, CHEST]
## The slope of the arms in the rest pose, from straight down.
const ARM_SLOPE: float = 0.66
## Default measures in metres. A look can override any of them.
const DIMS: Dictionary = {"hip_y": 0.85, "hip_x": 0.082, "spine": 0.11, "chest": 0.15, "neck": 0.196, "head": 0.054,
	"shoulder_x": 0.134, "shoulder_y": 0.128, "upper": 0.235, "fore": 0.205, "thigh": 0.375, "shin": 0.385, "toe": 0.115,
	"eye_y": 0.125, "lip_y": 0.0635}

var dims: Dictionary = {}
var rest: PackedVector3Array = []
var spot: PackedVector3Array = []
var turn: Array[Basis] = []
var palm_r: Transform3D = Transform3D.IDENTITY
var palm_l: Transform3D = Transform3D.IDENTITY
var _arm_frame: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
var _leg_frame: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
var _hand_frame: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]


static func make(over: Dictionary = {}) -> HumanRig:
	var r: HumanRig = HumanRig.new()
	r.dims = DIMS.duplicate()
	r.dims.merge(over, true)
	r._place_bones()
	return r


func _place_bones() -> void:
	var d: Dictionary = dims
	rest.resize(COUNT)
	rest[HIPS] = Vector3(0, d["hip_y"], 0)
	rest[SPINE] = rest[HIPS] + Vector3(0, d["spine"], 0)
	rest[CHEST] = rest[SPINE] + Vector3(0, d["chest"], 0)
	rest[NECK] = rest[CHEST] + Vector3(0, d["neck"], 0.012)
	rest[HEAD] = rest[NECK] + Vector3(0, d["head"], -0.008)
	for s: int in 2:
		var k: float = -1.0 if s == 0 else 1.0
		var o: int = COLLAR_L if s == 0 else COLLAR_R
		var f: Vector3 = Vector3(sin(ARM_SLOPE) * k, -cos(ARM_SLOPE), 0)
		rest[o] = rest[CHEST] + Vector3(0.03 * k, float(d["shoulder_y"]) + 0.01, 0.012)
		rest[o + 1] = rest[CHEST] + Vector3(float(d["shoulder_x"]) * k, d["shoulder_y"], 0.012)
		rest[o + 2] = rest[o + 1] + f * float(d["upper"])
		rest[o + 3] = rest[o + 2] + f * float(d["fore"])
		rest[o + 4] = rest[o + 3] + f * 0.082
		rest[o + 5] = rest[o + 4] + f * 0.036
		var g: int = THIGH_L if s == 0 else THIGH_R
		rest[g] = rest[HIPS] + Vector3(float(d["hip_x"]) * k, -0.02, 0)
		rest[g + 1] = rest[g] + Vector3(0, -float(d["thigh"]), 0)
		rest[g + 2] = rest[g + 1] + Vector3(0, -float(d["shin"]), 0)
		rest[g + 3] = Vector3(rest[g].x, 0.022, -float(d["toe"]))
		_arm_frame[s] = _frame(f, f.cross(Vector3(0, 0, 1))).inverse()
		_leg_frame[s] = _frame(Vector3.DOWN, Vector3.DOWN.cross(Vector3(0, 0, -1))).inverse()
		_hand_frame[s] = _frame(f, Vector3(0, 0, -1)).inverse()
	var h: Vector3 = rest[HEAD]
	rest[EYES] = h + Vector3(0, d["eye_y"], 0)
	rest[GAZE] = rest[EYES]
	rest[BROWS] = h + Vector3(0, 0.155, 0)
	rest[MOUTH] = h + Vector3(0, d["lip_y"], -0.085)
	rest[BUN] = h + Vector3(0, 0.245, 0.055)
	rest[LOCKS] = h + Vector3(0, 0.20, 0)
	rest[SIDE] = rest[HIPS] + Vector3(-0.15, 0.08, 0.02)
	rest[SPOOL] = rest[CHEST] + Vector3(0, 0.035, 0.158)
	clear_bones()
	for i: int in COUNT:
		add_bone(NAMES[i])
		if PARENT[i] >= 0:
			set_bone_parent(i, PARENT[i])
		var from: Vector3 = rest[PARENT[i]] if PARENT[i] >= 0 else Vector3.ZERO
		set_bone_rest(i, Transform3D(Basis.IDENTITY, rest[i] - from))
	reset_bone_poses()
	spot = rest.duplicate()
	turn.resize(COUNT)
	turn.fill(Basis.IDENTITY)


static func _frame(d: Vector3, n: Vector3) -> Basis:
	## An orthonormal frame with x along `d` and y as near `n` as possible.
	var y: Vector3 = n - d * n.dot(d)
	y = y.normalized() if y.length_squared() > 1e-8 else d.cross(Vector3(0.31, 0.27, 0.9)).normalized()
	return Basis(d, y, d.cross(y))


func _carry(i: int, extra: Basis = Basis.IDENTITY) -> void:
	var p: int = PARENT[i]
	turn[i] = turn[p] * extra
	spot[i] = spot[p] + turn[p] * (rest[i] - rest[p])


func hold(p: Pose) -> void:
	## Works out every bone for a pose and sends it to the skeleton.
	var v: PackedVector3Array = p.v
	var roll: Basis = Basis.from_euler(v[Pose.ROLL])
	var pivot: Vector3 = Vector3(0, float(dims["hip_y"]) * 0.72, 0)
	var body: Transform3D = Transform3D(roll, pivot + v[Pose.LIFT] - roll * pivot)
	turn[HIPS] = roll * Basis.from_euler(v[Pose.HIP_R])
	spot[HIPS] = body * (rest[HIPS] + v[Pose.HIP_P])
	_carry(SPINE, Basis.from_euler(v[Pose.SPINE]))
	_carry(CHEST, Basis.from_euler(v[Pose.CHEST]))
	_carry(NECK, Basis.from_euler(v[Pose.HEAD] * 0.4))
	_carry(HEAD, Basis.from_euler(v[Pose.HEAD] * 0.6))
	_arm(1, v[Pose.HAND_R], v[Pose.POLE_R], v[Pose.WRIST_R], v[Pose.AIM_R], v[Pose.GRIP].y, v[Pose.CURL].y, v[Pose.CURL].z)
	var left: Vector3 = v[Pose.HAND_L]
	if v[Pose.GRIP].z > 0.01:
		var on_pole: Vector3 = palm_r * Vector3(0, -0.30, 0)
		on_pole = turn[CHEST].inverse() * (on_pole - spot[CHEST])
		left = left.lerp(on_pole, v[Pose.GRIP].z)
	_arm(0, left, v[Pose.POLE_L], v[Pose.WRIST_L], v[Pose.AIM_L].lerp(v[Pose.AIM_R], v[Pose.GRIP].z), v[Pose.GRIP].x, v[Pose.CURL].x, v[Pose.CURL].z)
	_leg(0, body * _ankle(v[Pose.FOOT_L]), v[Pose.KNEE].x * -1.0, roll * Basis.from_euler(v[Pose.TREAD_L], EULER_ORDER_YXZ), v[Pose.TOES].x)
	_leg(1, body * _ankle(v[Pose.FOOT_R]), v[Pose.KNEE].y, roll * Basis.from_euler(v[Pose.TREAD_R], EULER_ORDER_YXZ), v[Pose.TOES].y)
	for i: int in [EYES, GAZE, BROWS, MOUTH, BUN, LOCKS, SIDE, SPOOL]:
		_carry(i)
	set_bone_pose_position(HIPS, spot[HIPS])
	for i: int in EYES:
		var q: Basis = turn[i] if PARENT[i] < 0 else turn[PARENT[i]].transposed() * turn[i]
		set_bone_pose_rotation(i, q.get_rotation_quaternion())


func _ankle(p: Vector3) -> Vector3:
	return p + Vector3(0, rest[FOOT_L].y, 0)


func _reach(a: Vector3, goal: Vector3, pole: Vector3, la: float, lb: float) -> Array[Vector3]:
	## Bends a limb so its end meets the goal. Returns [middle, end, bend normal].
	var to: Vector3 = goal - a
	var d: float = clampf(to.length(), absf(la - lb) + 0.02, (la + lb) * 0.9985)
	var dir: Vector3 = to.normalized() if to.length() > 0.0001 else Vector3.DOWN
	var side: Vector3 = pole - dir * pole.dot(dir)
	side = side.normalized() if side.length() > 0.001 else dir.cross(Vector3.RIGHT).normalized()
	var x: float = (la * la - lb * lb + d * d) / (2.0 * d)
	var h: float = sqrt(maxf(la * la - x * x, 0.0))
	return [a + dir * x + side * h, a + dir * d, dir.cross(side)]


func _arm(s: int, hand: Vector3, pole: Vector3, wrist: Vector3, aim: Vector3, grip: float, curl: float, shrug: float) -> void:
	var o: int = COLLAR_L if s == 0 else COLLAR_R
	var k: float = -1.0 if s == 0 else 1.0
	var chest: Basis = turn[CHEST]
	# The collarbone follows a high or far hand.
	var from: Vector3 = hand - (rest[o + 1] - rest[CHEST])
	var up: float = clampf((from.y + 0.10) * 0.9, -0.05, 0.42) + shrug
	var fore: float = clampf(-from.z * 0.7, -0.25, 0.35) + clampf(-from.x * k * 0.35, 0.0, 0.2)
	_carry(o, Basis.from_euler(Vector3(0, fore * k, up * k)))
	turn[o + 1] = turn[o]
	spot[o + 1] = spot[o] + turn[o] * (rest[o + 1] - rest[o])
	var goal: Vector3 = spot[CHEST] + chest * hand
	var bent: Array[Vector3] = _reach(spot[o + 1], goal, chest * pole, dims["upper"], dims["fore"])
	var da: Vector3 = (bent[0] - spot[o + 1]).normalized()
	var db: Vector3 = (bent[1] - bent[0]).normalized()
	turn[o + 1] = _frame(da, bent[2]) * _arm_frame[s]
	spot[o + 2] = bent[0]
	turn[o + 2] = _frame(db, bent[2]) * _arm_frame[s]
	spot[o + 3] = bent[1]
	var loose: Basis = turn[o + 2] * Basis.from_euler(wrist)
	if grip > 0.01:
		var w: Vector3 = (chest * aim).normalized()
		var f: Vector3 = db - w * db.dot(w)
		f += (chest * Vector3(0, -0.35, -0.1) - w * (chest * Vector3(0, -0.35, -0.1)).dot(w)) * (1.0 - clampf(f.length() * 1.6, 0.0, 1.0))
		var firm: Basis = _frame(f.normalized(), w) * _hand_frame[s]
		# Turn the forearm half way to the hand, so the wrist never wrings.
		var half: Basis = firm * turn[o + 2].inverse()
		var twist: float = _twist(half, db)
		turn[o + 2] = Basis(db, twist * 0.5 * grip) * turn[o + 2]
		loose = Basis(loose.get_rotation_quaternion().slerp(firm.get_rotation_quaternion(), grip))
	turn[o + 3] = loose
	var fd: Vector3 = Vector3(sin(ARM_SLOPE) * k, -cos(ARM_SLOPE), 0)
	var palm: Vector3 = Vector3(-cos(ARM_SLOPE) * k, -sin(ARM_SLOPE), 0)
	var axis: Vector3 = fd.cross(palm)
	_carry(o + 4, Basis(axis, curl * 1.45))
	_carry(o + 5, Basis(axis, curl * 1.65))
	var at: Vector3 = spot[o + 3] + loose * (fd * 0.078 + palm * 0.030)
	var t: Vector3 = loose * Vector3(0, 0, -1)
	var held: Transform3D = Transform3D(Basis(loose * fd, t, (loose * fd).cross(t)), at)
	if s == 0:
		palm_l = held
	else:
		palm_r = held


static func _twist(b: Basis, axis: Vector3) -> float:
	var q: Quaternion = b.get_rotation_quaternion()
	return wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)


func _leg(s: int, ankle: Vector3, splay: float, foot: Basis, toe: float) -> void:
	var g: int = THIGH_L if s == 0 else THIGH_R
	_carry(g)
	var pole: Vector3 = turn[HIPS] * Vector3(0, 0.3, -1) + foot * Vector3(0, 0, -0.35) + turn[HIPS] * Vector3(splay, 0, 0)
	var bent: Array[Vector3] = _reach(spot[g], ankle, pole, dims["thigh"], dims["shin"])
	turn[g] = _frame((bent[0] - spot[g]).normalized(), bent[2]) * _leg_frame[s]
	spot[g + 1] = bent[0]
	turn[g + 1] = _frame((bent[1] - bent[0]).normalized(), bent[2]) * _leg_frame[s]
	spot[g + 2] = bent[1]
	turn[g + 2] = foot
	_carry(g + 3, Basis(Vector3.RIGHT, toe))


func bone_at(i: int) -> Transform3D:
	return Transform3D(turn[i], spot[i])


func look(blink: float, gaze: Vector2, brow: float, mouth: float) -> void:
	## `blink` 0 open to 1 shut, `brow` -1 stern to 1 raised, `mouth` 0 shut to 1 open.
	set_bone_pose_scale(EYES, Vector3(1, lerpf(1.0, 0.10, blink), 1))
	set_bone_pose_position(GAZE, Vector3(gaze.x, gaze.y, 0) * 0.004)
	set_bone_pose_position(BROWS, rest[BROWS] - rest[HEAD] + Vector3(0, brow * 0.006, 0))
	set_bone_pose_scale(MOUTH, Vector3(1.0 - mouth * 0.18, 1.0 + mouth * 2.4, 1))


func dress(kit: SkinKit, material: Material) -> MeshInstance3D:
	## Attaches a skinned mesh.
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = kit.mesh(material)
	add_child(m)
	m.skin = create_skin_from_rest_transforms()
	m.skeleton = NodePath("..")
	m.extra_cull_margin = 1.0
	return m
