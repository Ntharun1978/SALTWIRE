class_name TuckModel
extends Node3D
## An origami swift folded from ivory paper, with a brass date stamp for a foot. One skinned mesh with crisp folds.

enum {BODY, HEAD, JAW, WING_L, TIP_L, WING_R, TIP_R, TAIL_L, TAIL_R, FOOT, COUNT}

var rig: Skeleton3D = Skeleton3D.new()
var rest: PackedVector3Array = [Vector3.ZERO, Vector3(0, 0.022, -0.105), Vector3(0, 0.020, -0.150), Vector3(-0.022, 0.026, -0.040), Vector3(-0.170, 0.034, -0.030), Vector3(0.022, 0.026, -0.040), Vector3(0.170, 0.034, -0.030), Vector3(-0.008, 0.008, 0.100), Vector3(0.008, 0.008, 0.100), Vector3(0, -0.030, 0.020)]
## Small things on top of a pose. The blade of the wing comes after the arm, by this angle.
var wrist: float = 0.0
## 1 draws the wings in, as on the way up.
var flex: float = 0.0
## Tail up or down, for balance.
var steer: float = 0.0
## Rolls the head level while the body banks.
var level: float = 0.0
var breath: float = 0.0
var _kit: SkinKit = SkinKit.new()


func _ready() -> void:
	add_child(rig)
	var parents: Array = [-1, BODY, HEAD, BODY, WING_L, BODY, WING_R, BODY, BODY, BODY]
	for i: int in COUNT:
		rig.add_bone(["body", "head", "jaw", "wing_l", "tip_l", "wing_r", "tip_r", "tail_l", "tail_r", "foot"][i])
		if parents[i] >= 0:
			rig.set_bone_parent(i, parents[i])
		rig.set_bone_rest(i, Transform3D(Basis.IDENTITY, rest[i] - (rest[parents[i]] if parents[i] >= 0 else Vector3.ZERO)))
	rig.reset_bone_poses()
	_fold()
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = _kit.mesh(Art.shader("figure"))
	rig.add_child(m)
	m.skin = rig.create_skin_from_rest_transforms()
	m.skeleton = NodePath("..")
	m.extra_cull_margin = 0.4
	set_meta("triangles", _kit.triangles())


func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	_kit.face(_kit.vert(a, col), _kit.vert(b, col), _kit.vert(c, col))


func _leaf(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	## Paper seen from both sides, the underside a little warmer.
	_tri(a, b, c, col)
	var down: Vector3 = (b - a).cross(c - a).normalized() * -0.0015
	_tri(a + down, c + down, b + down, col.darkened(0.12))


func _fold() -> void:
	var white: Color = Art.c("paper")
	var ivory: Color = Art.c("cream")
	var shade: Color = Art.c("linen")
	_kit.glow = 0.04
	_kit.bone = BODY
	# A kite-shaped body: a ridge above, a keel below.
	var nose: Vector3 = Vector3(0, 0.020, -0.112)
	var back: Vector3 = Vector3(0, 0.044, -0.030)
	var rump: Vector3 = Vector3(0, 0.014, 0.112)
	var keel: Vector3 = Vector3(0, -0.032, -0.020)
	for s: float in [-1.0, 1.0]:
		var side: Vector3 = Vector3(0.036 * s, 0.008, -0.030)
		var hip: Vector3 = Vector3(0.020 * s, 0.006, 0.060)
		for t: Array in [[nose, side, back, white], [back, side, hip, ivory], [back, hip, rump, white], [nose, keel, side, shade], [side, keel, hip, ivory], [hip, keel, rump, shade]]:
			if s > 0.0:
				_tri(t[0], t[1], t[2], t[3])
			else:
				_tri(t[0], t[2], t[1], t[3])
	# Head, beak and the folded crease that makes an eye.
	_kit.bone = HEAD
	var crown: Vector3 = Vector3(0, 0.052, -0.122)
	var nape: Vector3 = Vector3(0, 0.040, -0.086)
	var chin: Vector3 = Vector3(0, 0.006, -0.110)
	var beak: Vector3 = Vector3(0, 0.022, -0.196)
	for s: float in [-1.0, 1.0]:
		var cheek: Vector3 = Vector3(0.024 * s, 0.026, -0.112)
		var faces: Array = [[nape, cheek, crown, white], [crown, cheek, beak, ivory], [nape, chin, cheek, shade]]
		for t: Array in faces:
			if s > 0.0:
				_tri(t[0], t[1], t[2], t[3])
			else:
				_tri(t[0], t[2], t[1], t[3])
		var eye: Vector3 = Vector3(0.0185 * s, 0.034, -0.128)
		_kit.gloss = 0.5
		_kit.ball(eye, Vector3(0.0045, 0.0065, 0.0065), Art.c("ink"), 6, 4)
		_kit.gloss = 0.0
	_kit.bone = JAW
	for s: float in [-1.0, 1.0]:
		var corner: Vector3 = Vector3(0.016 * s, 0.020, -0.120)
		var tip: Vector3 = Vector3(0, 0.017, -0.184)
		if s > 0.0:
			_tri(corner, chin, tip, Art.c("brass"))
		else:
			_tri(corner, tip, chin, Art.c("brass"))
	# Long swept wings: an arm panel and a blade, each with one crease.
	for s: float in [-1.0, 1.0]:
		_kit.bone = WING_L if s < 0.0 else WING_R
		var root_a: Vector3 = Vector3(0.016 * s, 0.032, -0.074)
		var root_b: Vector3 = Vector3(0.018 * s, 0.020, 0.040)
		var mid: Vector3 = Vector3(0.095 * s, 0.050, -0.050)
		var knee_a: Vector3 = Vector3(0.172 * s, 0.040, -0.078)
		var knee_b: Vector3 = Vector3(0.166 * s, 0.028, 0.012)
		var end: Vector3 = Vector3(0.385 * s, 0.020, 0.070)
		var rib: Vector3 = Vector3(0.250 * s, 0.040, -0.028)
		_both(s, root_a, knee_a, mid, white)
		_both(s, root_a, mid, root_b, ivory)
		_both(s, mid, knee_b, root_b, shade)
		_both(s, mid, knee_a, knee_b, white)
		_kit.bone = TIP_L if s < 0.0 else TIP_R
		_both(s, knee_a, end, rib, white)
		_both(s, knee_a, rib, knee_b, ivory)
		_both(s, rib, end, knee_b, shade)
		# The forked tail.
		_kit.bone = TAIL_L if s < 0.0 else TAIL_R
		var t0: Vector3 = Vector3(0, 0.016, 0.080)
		var t1: Vector3 = Vector3(0.026 * s, 0.012, 0.110)
		var t2: Vector3 = Vector3(0.062 * s, 0.006, 0.255)
		_both(s, t0, t1, t2, white)
		_both(s, t0, t2, Vector3(0.004 * s, 0.006, 0.118), ivory)
	# The date stamp: a brass stalk, a drum of dates and a flat face.
	_kit.bone = FOOT
	_kit.glow = 0.0
	_kit.gloss = 0.85
	var brass: Color = Art.c("brass").lightened(0.1)
	_kit.lathe(Vector3(0, -0.078, 0.020), Basis.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.019, 0.0), Vector2(0.021, 0.004), Vector2(0.021, 0.012), Vector2(0.012, 0.018), Vector2(0.005, 0.024), Vector2(0.005, 0.054)]), 10, [Art.c("ink"), Art.c("ink"), brass, brass, brass, brass.darkened(0.2), brass])
	_kit.lathe(Vector3(-0.010, -0.046, 0.020), Basis(Vector3.BACK, -PI / 2.0), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.011, 0.0), Vector2(0.011, 0.020), Vector2(0.0, 0.020)]), 8, [brass, brass, Art.c("pearl")])
	_kit.gloss = 0.0


func _both(s: float, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	if s > 0.0:
		_leaf(a, c, b, col)
	else:
		_leaf(a, b, c, col)


func pose(flap: float, spread: float, folded: float, beak: Vector2, jaw: float, fork: float, stamp: float = 0.0) -> void:
	## `flap` is the wing angle, `spread` 1 for open wings, `folded` 1 for a flat packet, `beak` yaw and pitch.
	var shut: float = 1.0 - spread
	for s: float in [-1.0, 1.0]:
		var up: float = flap * (1.0 - folded)
		var arm: Vector3 = Vector3(0.10 * flap, s * (1.18 * shut - 0.10 * spread + 0.30 * flex * spread), s * (up + 0.12 * shut))
		var tip: Vector3 = Vector3(0, s * (0.42 * shut + 0.05 + 0.55 * flex * spread), s * (up * 0.75 - 0.08 + wrist))
		if folded > 0.0:
			arm = arm.lerp(Vector3(0, s * 1.42, s * 0.03), folded)
			tip = tip.lerp(Vector3(0, s * 0.20, 0), folded)
		rig.set_bone_pose_rotation(WING_L if s < 0.0 else WING_R, Quaternion.from_euler(Vector3(arm.x, -arm.y, arm.z)))
		rig.set_bone_pose_rotation(TIP_L if s < 0.0 else TIP_R, Quaternion.from_euler(Vector3(tip.x, -tip.y, tip.z)))
		rig.set_bone_pose_rotation(TAIL_L if s < 0.0 else TAIL_R, Quaternion.from_euler(Vector3(steer * (1.0 - folded), s * (fork - 0.12) * (1.0 - folded), 0)))
	rig.set_bone_pose_rotation(HEAD, Quaternion.from_euler(Vector3(beak.y * (1.0 - folded) - 0.35 * folded, beak.x * (1.0 - folded), level * (1.0 - folded))))
	rig.set_bone_pose_rotation(JAW, Quaternion.from_euler(Vector3(-0.55 * jaw, 0, 0)))
	rig.set_bone_pose_scale(BODY, Vector3(1.0 + breath * 0.5, lerpf(1.0 + breath, 0.22, folded), 1.0))
	rig.set_bone_pose_rotation(FOOT, Quaternion.from_euler(Vector3(1.35 * clampf(spread + folded - stamp, 0.0, 1.0), 0, 0)))
