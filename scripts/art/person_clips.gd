class_name PersonClips
extends RefCounted
## Loops for townspeople. `seed_time` keeps a crowd from moving in step.

const HL: int = Pose.HAND_L
const HR: int = Pose.HAND_R


static func fill(p: Pose, id: String, t: float, look: Dictionary, gait: IriGait, speed: float) -> void:
	match id:
		"walk":
			gait.fill(p, minf(speed, 5.0))
		"sit": _sit(p, t, look)
		"wave": _wave(p, t)
		"work": _work(p, t, look)
		_:
			IriPoses.stand(p, t, 0.0)
			if id == "talk":
				_talk(p, t)
	_carry(p, look.get("prop", ""), id, t)
	var v: PackedVector3Array = p.v
	match look.get("stance", ""):
		"stooped":
			v[Pose.HIP_R].x -= 0.10
			v[Pose.SPINE].x -= 0.18
			v[Pose.CHEST].x -= 0.12
			v[Pose.HEAD].x += 0.34
			v[Pose.HIP_P].y -= 0.02
		"stern":
			v[Pose.CHEST].x += 0.05
			v[Pose.HEAD].x += 0.03
			if id == "idle" and look.get("prop", "") == "":
				v[HR] = Vector3(0.05, -0.10, -0.24)
				v[HL] = Vector3(-0.05, -0.08, -0.25)
		"sleepy":
			v[Pose.HEAD] += Vector3(-0.28 + 0.08 * sin(t * 0.9), 0, 0.14)
			v[Pose.SPINE].z += 0.05 * sin(t * 0.7)
	p.v = v


static func _talk(p: Pose, t: float) -> void:
	var v: PackedVector3Array = p.v
	var a: float = smoothstep(-0.2, 0.5, sin(t * 1.3))
	var b: float = smoothstep(0.3, 0.8, sin(t * 0.9 + 2.0))
	v[HR] = v[HR].lerp(Vector3(0.20 + 0.05 * sin(t * 3.7), 0.00 + 0.05 * sin(t * 4.9), -0.30), a)
	v[Pose.POLE_R] = v[Pose.POLE_R].lerp(Vector3(0.7, -0.9, 0.5), a)
	v[Pose.WRIST_R] = Vector3(0.3, 0.6 + 0.3 * sin(t * 3.7), 0) * a
	v[HL] = v[HL].lerp(Vector3(-0.21, -0.05 + 0.04 * sin(t * 4.1), -0.27), b)
	v[Pose.POLE_L] = v[Pose.POLE_L].lerp(Vector3(-0.7, -0.9, 0.5), b)
	v[Pose.CURL] = Vector3(lerpf(0.35, 0.12, b), lerpf(0.35, 0.10, a), 0.03 * a)
	v[Pose.HEAD] += Vector3(0.06 * sin(t * 3.1), 0.08 * sin(t * 1.4), 0.05 * sin(t * 2.0))
	v[Pose.CHEST].y += 0.08 * sin(t * 1.1)
	p.v = v


static func _wave(p: Pose, t: float) -> void:
	IriPoses.stand(p, t, 0.0)
	var v: PackedVector3Array = p.v
	var w: float = sin(t * 8.5)
	v[HR] = Vector3(0.27 + 0.055 * w, 0.40, -0.09)
	v[Pose.POLE_R] = Vector3(0.9, -0.8, 0.2)
	v[Pose.WRIST_R] = Vector3(0, 0, 0.25 * w)
	v[Pose.CURL].y = 0.04
	v[Pose.CHEST].z += 0.05
	v[Pose.HEAD].z += 0.05 * w * 0.4 - 0.04
	p.v = v


static func _sit(p: Pose, t: float, look: Dictionary = {}) -> void:
	## On a bench or bollard about 0.45 m high.
	var v: PackedVector3Array = p.v
	var breath: float = sin(t * 1.8)
	v[Pose.HIP_P] = Vector3(0, -0.36, 0.06)
	v[Pose.HIP_R] = Vector3(0.06, 0, 0)
	v[Pose.SPINE] = Vector3(-0.10 + 0.01 * breath, 0, 0.03 * sin(t * 0.4))
	v[Pose.CHEST] = Vector3(-0.05 + 0.015 * breath, 0.05 * sin(t * 0.5), 0)
	v[Pose.HEAD] = Vector3(0.08, 0.20 * sin(t * 0.31), 0)
	v[Pose.FOOT_L] = Vector3(-0.12, 0, -0.38)
	v[Pose.FOOT_R] = Vector3(0.13, 0, -0.33)
	v[Pose.KNEE] = Vector3(0.18, 0.22, 0)
	# The hands rest on the thighs, higher on a coat, and further from a chest that leans over them.
	var coat: bool = look.get("top", "") in ["coat", "dress"]
	var lift: float = 0.06 if coat else 0.0
	var out: float = 0.145 if coat else 0.185
	if look.get("stance", "") == "stooped":
		lift += 0.13
	v[HL] = Vector3(-out, -0.165 + lift, -0.25)
	v[HR] = Vector3(out, -0.165 + lift, -0.235)
	v[Pose.POLE_L] = Vector3(-0.9, 0, 0.6)
	v[Pose.POLE_R] = Vector3(0.9, 0, 0.6)
	v[Pose.CURL] = Vector3(0.22, 0.22, 0)
	p.v = v


static func _work(p: Pose, t: float, look: Dictionary) -> void:
	## Bent over a bench: a steady lift and tap with the right hand while the left holds.
	IriPoses.stand(p, t, 0.0)
	var v: PackedVector3Array = p.v
	var c: float = fposmod(t * 0.9, 1.0)
	var up: float = smoothstep(0.0, 0.55, c) * (1.0 - smoothstep(0.62, 0.74, c))
	v[Pose.HIP_P] = Vector3(0, -0.03, 0.05)
	v[Pose.HIP_R] = Vector3(-0.16, 0, 0)
	v[Pose.SPINE] = Vector3(-0.16 + 0.06 * up, 0, 0)
	v[Pose.CHEST] = Vector3(-0.12 + 0.08 * up, -0.10 * up, 0)
	v[Pose.HEAD] = Vector3(-0.22, 0.05 * sin(t * 0.6), 0)
	v[HR] = Vector3(0.10, -0.12, -0.33).lerp(Vector3(0.20, 0.14, -0.22), up)
	v[Pose.POLE_R] = Vector3(0.9, -0.5, 0.5)
	v[HL] = Vector3(-0.09, -0.15, -0.34)
	v[Pose.POLE_L] = Vector3(-0.9, -0.3, 0.5)
	v[Pose.FOOT_L] = Vector3(-0.12, 0, -0.10)
	v[Pose.FOOT_R] = Vector3(0.13, 0, 0.08)
	v[Pose.CURL] = Vector3(0.5, 0.9, 0)
	if look.get("prop", "") in ["mallet", "punch", "baton"]:
		v[Pose.GRIP].y = 1.0
		v[Pose.AIM_R] = Vector3(-0.1, 0.35, -0.9).lerp(Vector3(0, 0.95, 0.1), up)
	p.v = v


static func _carry(p: Pose, prop: String, id: String, t: float) -> void:
	## Hands that hold something keep holding it.
	var v: PackedVector3Array = p.v
	if id == "work" and prop != "tray":
		return
	match prop:
		"ledger":
			v[HL] = Vector3(-0.13, -0.10, -0.23)
			v[Pose.POLE_L] = Vector3(-0.8, -0.6, 0.6)
			v[Pose.GRIP].x = 1.0
			v[Pose.AIM_L] = Vector3(0.15, 0.95, -0.15)
			v[Pose.CURL].x = 0.35
		"fish":
			v[HL] = Vector3(-0.24, -0.10, -0.26)
			v[Pose.GRIP].x = 1.0
			v[Pose.AIM_L] = Vector3(-0.1, 1.0, -0.1)
			v[Pose.CURL].x = 0.9
		"tray":
			v[HL] = Vector3(-0.17, 0.02, -0.30)
			v[Pose.POLE_L] = Vector3(-0.8, -0.9, 0.3)
			v[Pose.GRIP].x = 1.0
			v[Pose.AIM_L] = Vector3(-0.2, 0.0, -1.0)
			v[Pose.CURL].x = 0.05
		"lantern":
			v[HL] = Vector3(-0.27, -0.17 + 0.006 * sin(t * 1.9), -0.19)
			v[Pose.GRIP].x = 1.0
			v[Pose.AIM_L] = Vector3(0.0, 0.0, -1.0)
			v[Pose.CURL].x = 0.95
		"can":
			v[Pose.GRIP].y = 1.0
			v[Pose.AIM_R] = Vector3(0.0, 0.0, -1.0)
			v[Pose.CURL].y = 0.95
		"mallet", "baton", "punch", "flag":
			if id != "wave" and id != "talk":
				v[HR] = Vector3(0.23, -0.22, -0.12) if prop != "flag" else Vector3(0.24, -0.02, -0.24)
			v[Pose.GRIP].y = 1.0
			v[Pose.AIM_R] = Vector3(0.05, 0.35, -0.9) if prop != "flag" else Vector3(0.1, 1.0, 0.0)
			v[Pose.CURL].y = 0.95
	p.v = v
