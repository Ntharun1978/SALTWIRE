class_name Pose
extends RefCounted
## One body pose: where the hips, hands and feet are and how the spine turns. Angles are radians.
## Hands and elbow hints are measured from the chest and move with it. Feet are measured from the ground under the body.

enum {
	HIP_P, HIP_R, SPINE, CHEST, HEAD,
	HAND_L, HAND_R, POLE_L, POLE_R, WRIST_L, WRIST_R,
	AIM_L, AIM_R,
	FOOT_L, FOOT_R, TREAD_L, TREAD_R,
	## x and y splay the left and right knee outwards.
	KNEE,
	## x and y bend the left and right toes up.
	TOES,
	## x and y curl the left and right fingers, z shrugs.
	CURL,
	## x and y are how firmly each hand holds AIM, z how firmly the left hand joins the right on a long weapon.
	GRIP,
	## Turns the whole body about its middle, for rolls.
	ROLL, LIFT,
	COUNT,
}

var v: PackedVector3Array = []


func _init() -> void:
	v.resize(COUNT)
	stand()


func stand() -> void:
	v.fill(Vector3.ZERO)
	v[HIP_P] = Vector3(0, -0.004, 0)
	v[HAND_L] = Vector3(-0.212, -0.29, -0.03)
	v[HAND_R] = Vector3(0.212, -0.29, -0.03)
	v[POLE_L] = Vector3(-0.55, -0.1, 1)
	v[POLE_R] = Vector3(0.55, -0.1, 1)
	v[AIM_L] = Vector3(0, 0, -1)
	v[AIM_R] = Vector3(0, 0, -1)
	v[FOOT_L] = Vector3(-0.1, 0, 0.0)
	v[FOOT_R] = Vector3(0.1, 0, 0.0)
	v[TREAD_L] = Vector3(0, 0.12, 0)
	v[TREAD_R] = Vector3(0, -0.12, 0)
	v[CURL] = Vector3(0.35, 0.35, 0)


func copy(from: Pose) -> void:
	v = from.v.duplicate()


func mix(to: Pose, t: float) -> void:
	for i: int in COUNT:
		v[i] = v[i].lerp(to.v[i], t)


func mirror() -> void:
	## Swaps left and right.
	for q: Vector2i in [Vector2i(HAND_L, HAND_R), Vector2i(POLE_L, POLE_R), Vector2i(AIM_L, AIM_R), Vector2i(FOOT_L, FOOT_R)]:
		var a: Vector3 = v[q.x]
		v[q.x] = v[q.y] * Vector3(-1, 1, 1)
		v[q.y] = a * Vector3(-1, 1, 1)
	for q: Vector2i in [Vector2i(WRIST_L, WRIST_R), Vector2i(TREAD_L, TREAD_R)]:
		var a: Vector3 = v[q.x]
		v[q.x] = v[q.y] * Vector3(1, -1, -1)
		v[q.y] = a * Vector3(1, -1, -1)
	for i: int in [HIP_R, SPINE, CHEST, HEAD, ROLL]:
		v[i] *= Vector3(1, -1, -1)
	for i: int in [HIP_P, LIFT]:
		v[i].x = -v[i].x
	for i: int in [KNEE, TOES, CURL, GRIP]:
		v[i] = Vector3(v[i].y, v[i].x, v[i].z)
