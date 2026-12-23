class_name IriLoose
extends RefCounted
## What moves without being told to: hair, satchel and reel on damped springs, and the small life of the face.

var springs: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _anchor_vel: Vector3 = Vector3.ZERO
var _anchor: Vector3 = Vector3.ZERO
var _blink: float = 2.0
var _brow: float = 0.0
var spin_speed: float = 0.0
var _spin: float = 0.0


func follow(world: Transform3D, rig: HumanRig, speed: float, delta: float) -> void:
	## Hair, satchel and reel follow the body a little late, on damped springs.
	var at: Vector3 = world * rig.spot[HumanRig.HEAD]
	var vel: Vector3 = (at - _anchor) / maxf(delta, 0.001)
	if at.distance_to(_anchor) > 1.0:
		vel = Vector3.ZERO
		_anchor_vel = Vector3.ZERO
	_anchor = at
	var push: Vector3 = (vel - _anchor_vel).limit_length(6.0)
	_anchor_vel = vel
	push = world.basis.transposed() * push
	var pull: Vector3 = world.basis.transposed() * vel.limit_length(9.0)
	for q: Array in [[0, 95.0, 9.0, 1.0], [2, 130.0, 8.0, 0.8], [4, 60.0, 6.0, 1.2]]:
		var i: int = q[0]
		var rest: Vector3 = Vector3(pull.z, 0, -pull.x) * (0.016 if i < 4 else 0.012)
		springs[i + 1] += Vector3(push.z + push.y * 0.35, push.x * 0.2, -push.x) * q[3]
		springs[i + 1] += ((rest - springs[i]) * q[1] - springs[i + 1] * q[2]) * delta
		springs[i] = (springs[i] + springs[i + 1] * delta).limit_length(0.55)
	rig.set_bone_pose_rotation(HumanRig.BUN, Quaternion.from_euler(springs[0]))
	rig.set_bone_pose_rotation(HumanRig.LOCKS, Quaternion.from_euler(springs[2] * 0.6))
	var hip: Vector3 = rig.turn[HumanRig.HIPS].get_euler()
	rig.set_bone_pose_rotation(HumanRig.SIDE, Quaternion.from_euler(springs[4] - Vector3(hip.x * 0.6, 0, minf(hip.z, 0.0))))
	spin_speed = move_toward(spin_speed, 0.0, 60.0 * delta)
	_spin = fposmod(_spin + (spin_speed + speed * 0.10) * delta, TAU)
	rig.set_bone_pose_rotation(HumanRig.SPOOL, Quaternion(Vector3.BACK, _spin))


func face(rig: HumanRig, mode: String, speed: float, turn: float, swing: float, state_time: float, time: float, delta: float) -> void:
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.6)
	var shut: float = 1.0 - absf(_blink + 0.065) / 0.065 if _blink < 0.0 else 0.0
	var brow: float = 0.0
	var mouth: float = 0.0
	if mode.begins_with("strike") or mode == "guard":
		brow = -0.8
		mouth = 0.5 if swing > 0.8 and mode != "guard" else 0.0
	elif mode == "hurt":
		brow = -1.0
		mouth = 0.8
		shut = 0.75
	elif mode == "down":
		shut = smoothstep(0.3, 0.9, state_time)
	elif mode == "drink":
		shut = 0.8
	elif mode == "talk":
		brow = 0.5 * maxf(sin(time * 0.9), 0.0)
	elif mode in ["glide", "lift", "skiff"]:
		brow = 0.7
		mouth = 0.4
	elif speed > 5.0:
		mouth = 0.30
	_brow = lerpf(_brow, brow, 1.0 - exp(-14.0 * delta))
	var gaze: Vector2 = Vector2(clampf(-turn * 0.2, -0.8, 0.8) + 0.25 * sin(time * 0.37) * signf(sin(time * 1.3)), 0.0)
	rig.look(shut, gaze, _brow, mouth)
