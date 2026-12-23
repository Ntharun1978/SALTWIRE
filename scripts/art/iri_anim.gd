class_name IriAnim
extends RefCounted
## Chooses a pose each frame and blends between modes without losing momentum.
## Looping and state poses are in IriPoses, attacks in IriMoves and steps in IriGait.

var model: Node3D
var rig: HumanRig
var gait: IriGait = IriGait.new()
var plant: FootPlant = FootPlant.new()
var goal: Pose = Pose.new()
var shown: Pose = Pose.new()
## What the skeleton gets: `shown` with the feet held to the ground.
var final: Pose = Pose.new()
var mode: String = ""
var time: float = 0.0
var mode_time: float = 0.0
## Seconds since each cue.
var since: Dictionary = {}
var weapon: String = "shuttle"
var _gap: Pose = Pose.new()
var _blend: float = 0.0
var _blend_s: float = 0.2
var _was_yaw: float = 0.0
var _was_vel: Vector3 = Vector3.ZERO
var _turn: float = 0.0
var _lean: Vector2 = Vector2.ZERO
var _speed: float = 0.0
var _fall: float = 0.0
var _swing_u: float = 0.0
var _swing_id: int = 0
var _swing: Array = ["shuttle", "chain", 0]
var _fight: float = 0.0
var _climb: float = 0.0
var _was_y: float = 0.0
var _spin: float = 0.0
var _spin_speed: float = 0.0
var _springs: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _anchor: Vector3 = Vector3.ZERO
var _anchor_vel: Vector3 = Vector3.ZERO
var _blink: float = 2.0
var _brow: float = 0.0
## How far the cape is spread as a sail.
var glide: float = 0.0
var _mark: bool = false
## Landing pushes this spring down, in metres and metres a second.
var _sink: float = 0.0
var _sink_speed: float = 0.0
## The leg in front during a jump, 0 left or 1 right.
var _lead: int = 1
var _near: float = 0.0
var _since_step: float = 0.0
var _along: float = 0.0
var _rising: float = 0.0
var _was_at: Vector3 = Vector3.ZERO
var _moved: Vector3 = Vector3.ZERO
## Out of breath after running, 0 to 1.
var _effort: float = 0.0
## A foot came down in this frame.
var footfall: bool = false
## A scene can put her hands somewhere: called with the pose and the time after the usual pose is set.
var over: Callable


func _init(m: Node3D, r: HumanRig) -> void:
	model = m
	rig = r


func cue(id: String) -> void:
	since[id] = 0.0
	if id.begins_with("strike"):
		_swing_id += 1
	if id == "land":
		since["land_speed"] = absf(_fall)
		_sink_speed = minf(absf(_fall), 13.0) * (0.34 if _speed > 2.4 else 0.52)
		_fall = 0.0
	if id == "jump":
		_take_off()
	if id == "cast":
		_spin_speed = 46.0


func ago(id: String) -> float:
	return since.get(id, 99.0)


func tick(p: Node, delta: float) -> void:
	time += delta
	mode_time += delta
	for k: String in since:
		if k != "land_speed":
			since[k] += delta
	_measure(p, delta)
	var next: String = _choose(p)
	if next != mode:
		_enter(next)
	_fill(p, delta)
	_layer(p)
	_blend = maxf(_blend - delta / _blend_s, 0.0)
	var w: float = _blend * _blend * (3.0 - 2.0 * _blend)
	shown.copy(goal)
	if w > 0.0:
		for i: int in Pose.COUNT:
			shown.v[i] += _gap.v[i] * w
		if _kind(p) != FootPlant.FREE:
			# Feet that should stand reach the ground first, the rest of the body follows.
			for i: int in [Pose.FOOT_L, Pose.FOOT_R]:
				shown.v[i].y = goal.v[i].y + _gap.v[i].y * maxf(1.0 - (1.0 - w) * 3.0, 0.0)
	_feet(p, delta)
	rig.hold(final)
	_loose_parts(delta)
	_face(p, delta)


func _take_off() -> void:
	## Running, the standing leg pushes and the free one drives up. From a stand both push.
	if _speed > 2.0:
		_lead = 1 if plant.held[0] else 0
	else:
		_lead = 1 - _lead


func _kind(p: Node) -> int:
	if over.is_valid() or not p.is_on_floor():
		return FootPlant.FREE
	if mode == "move":
		return FootPlant.STEPS
	if mode in ["stand", "guard", "talk", "drink", "cast", "hurt"] or mode.begins_with("strike"):
		return FootPlant.STAND
	return FootPlant.FREE


func _feet(p: Node, delta: float) -> void:
	final.copy(shown)
	var at: Transform3D = model.global_transform
	if _moved.length() > 0.7:
		plant.forget()
	elif _speed < 0.1 and p.is_on_floor():
		plant.carry(_moved)
	if mode == "air" and ago("jump") < 0.20:
		IriJump.leave(final, ago("jump"), smoothstep(1.6, 3.6, _speed))
		plant.push(final, at, ago("jump"), delta)
		return
	var body: Player = p as Player
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state if body != null else null
	plant.settle(final, at, _kind(p), gait, delta, mode != "stand" and mode != "talk", space, body.get_rid() if body != null else RID())
	_since_step += delta
	if plant.tired >= 0 and mode == "move" and _since_step > 0.14:
		# Changing speed or direction quickly takes an extra step.
		_since_step = 0.0
		gait.start(plant.tired, _speed)
		_blend_s = 0.13
		_mark = true
	footfall = plant.tapped or (mode == "move" and gait.step != 0)


func _measure(p: Node, delta: float) -> void:
	_moved = model.global_position - _was_at
	_was_at = model.global_position
	# The knees are a damped spring. What is left of a fall presses them down.
	_sink_speed += (-170.0 * _sink - 21.0 * _sink_speed) * delta
	_sink = clampf(_sink + _sink_speed * delta, -0.03, 0.40)
	var vel: Vector3 = p.velocity
	_speed = Vector2(vel.x, vel.z).length()
	if vel.y < -0.6:
		_fall = vel.y
	var yaw: float = model.global_rotation.y
	_along = -vel.rotated(Vector3.UP, -yaw).z
	var rate: float = angle_difference(_was_yaw, yaw) / maxf(delta, 0.001)
	_was_yaw = yaw
	_turn = lerpf(_turn, clampf(rate, -9.0, 9.0), 1.0 - exp(-10.0 * delta))
	var push: Vector3 = (vel - _was_vel) / maxf(delta, 0.001)
	_was_vel = vel
	var ahead: Vector3 = push.rotated(Vector3.UP, -yaw)
	var pull: Vector2 = Vector2(clampf(-ahead.z / 24.0, -1.0, 1.0), clampf(ahead.x / 24.0, -1.0, 1.0)) if p.is_on_floor() else Vector2.ZERO
	_lean = _lean.lerp(pull, 1.0 - exp(-10.0 * delta))
	_effort = move_toward(_effort, 1.0 if _speed > 6.5 else (0.6 if _speed > 4.0 else 0.0), delta / (7.0 if _speed > 4.0 else 5.0))
	_near = 0.0
	var body: Player = p as Player
	if vel.y < -1.0 and body != null and body.state == Player.State.AIR:
		var from: Vector3 = body.global_position + Vector3.UP * 0.2
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * (vel.y * 0.17 - 0.2), body.collision_mask, [body.get_rid()])
		var hit: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			_near = 1.0 - clampf((from.y - 0.2 - hit["position"].y) / (-vel.y * 0.17), 0.0, 1.0)
	var world: Node = p.world
	var combat: bool = world != null and world.has_method("in_combat") and world.in_combat()
	_fight = 1.2 if combat else maxf(_fight - delta, 0.0)
	weapon = p.combat.weapon()


func _choose(p: Node) -> String:
	match int(p.state):
		Player.State.GROUND:
			if _speed > (0.35 if mode != "move" else 0.22):
				return "move"
			return "guard" if _fight > 0.0 or ago("strike") < 1.6 else "stand"
		Player.State.AIR: return "lift" if ago("lift") < 0.75 else "air"
		Player.State.MANTLE: return "mantle"
		Player.State.SWIM: return "swim"
		Player.State.CLIMB: return "climb"
		Player.State.DODGE: return "dodge"
		Player.State.STRIKE: return "strike%d" % _swing_id
		Player.State.HURT: return "hurt"
		Player.State.DRINK: return "drink"
		Player.State.THREAD: return "cast"
		Player.State.SKIFF: return "skiff"
		Player.State.TALK: return "talk"
		Player.State.DOWN: return "down"
		Player.State.GLIDE: return "glide"
	return "stand"


func _enter(next: String) -> void:
	var from: String = mode
	mode = next
	mode_time = 0.0
	_blend_s = 0.22
	if next.begins_with("strike"):
		_blend_s = 0.14
	elif next == "dodge" or next == "hurt" or next == "lift":
		_blend_s = 0.09
	elif from.begins_with("strike"):
		_blend_s = 0.30
	elif from == "dodge" or next == "air":
		_blend_s = 0.14
	elif next in ["stand", "talk", "skiff", "down"]:
		_blend_s = 0.32
	if from == "":
		_blend_s = 0.001
	elif next == "move":
		_blend_s = 0.18
	if from in ["air", "lift"] and next in ["stand", "guard"]:
		_blend_s = 0.20
	if from == "dodge":
		_sink = 0.10
		_sink_speed = 0.9
	if next == "move":
		if from in ["air", "lift", "glide", "dodge", "mantle"]:
			gait.start(_lead, _speed, true)
		else:
			# The foot that is behind takes the first step.
			var into: Transform3D = model.global_transform.affine_inverse()
			gait.start(0 if (into * plant.at_world[0]).z > (into * plant.at_world[1]).z else 1, _speed)
	_mark = true


func _fill(p: Node, delta: float) -> void:
	goal.stand()
	if mode.begins_with("strike"):
		_strike(p)
	else:
		match mode:
			"stand": IriPoses.stand(goal, time, p.idle_time if "idle_time" in p else 0.0, _effort)
			"guard": _guard()
			"move": _move(delta)
			"air": _air(p)
			"lift": IriPoses.lift(goal, ago("lift"))
			"mantle": IriPoses.mantle(goal, p.mover.mantle_part, p.mover.mantle_left)
			"swim": IriPoses.swim(goal, time, _speed)
			"climb": _do_climb()
			"dodge": _dodge(p)
			"hurt": IriPoses.hurt(goal, p.state_time)
			"drink": IriPoses.drink(goal, p.state_time)
			"cast": IriPoses.cast(goal, p.state_time)
			"skiff": IriPoses.sail(goal, time, _turn, _speed)
			"talk": IriPoses.talk(goal, time)
			"down": IriPoses.down(goal, p.state_time)
			"glide": IriPoses.glide(goal, time, _turn, p.velocity)
	if over.is_valid():
		over.call(goal, time)
	glide = move_toward(glide, 1.0 if mode == "glide" else 0.0, delta / (0.18 if mode == "glide" else 0.25))
	if _mark:
		# Remember how far the new mode is from what was on screen, then let that fade.
		_mark = false
		for i: int in Pose.COUNT:
			_gap.v[i] = shown.v[i] - goal.v[i]
		for c: int in 3:
			_gap.v[Pose.ROLL][c] = wrapf(_gap.v[Pose.ROLL][c], -PI, PI)
		_blend = 1.0


func _guard() -> void:
	goal.copy(IriMoves.guard(weapon))
	var b: float = sin(time * 3.4)
	goal.v[Pose.HIP_P].y += b * 0.006
	goal.v[Pose.CHEST].x += b * 0.018
	goal.v[Pose.HAND_L].y += b * 0.006
	goal.v[Pose.HAND_R].y += b * 0.008


func _air(p: Node) -> void:
	# On the frame she touches down the physics has already stopped her.
	if not p.is_on_floor():
		_rising = p.velocity.y
	IriJump.air(goal, _rising, time, _speed, _lead, _near)


func _move(delta: float) -> void:
	gait.advance(maxf(_along, _speed * 0.4), delta)
	gait.fill(goal, _speed)
	if gait.step != 0 and _speed > 3.0:
		_springs[1].y -= 0.9
	# She leans into a turn from the ground up, as a cyclist does, and into getting going or stopping.
	var bank: float = clampf(_turn * _speed * 0.018, -0.26, 0.26)
	goal.v[Pose.HIP_P].x -= sin(bank) * 0.42
	goal.v[Pose.HIP_R].z += bank * 0.75
	goal.v[Pose.HEAD].z -= bank * 0.45
	goal.v[Pose.SPINE].y += clampf(_turn * 0.03, -0.2, 0.2)
	goal.v[Pose.HEAD].y += clampf(_turn * 0.06, -0.4, 0.4)
	goal.v[Pose.HIP_R].x -= _lean.x * 0.17
	goal.v[Pose.SPINE].x -= _lean.x * 0.08
	goal.v[Pose.HEAD].x += _lean.x * 0.12
	goal.v[Pose.HIP_P] += Vector3(0, -0.035 * absf(_lean.x), -0.075 * _lean.x)
	if is_armed():
		_carry_weapon(minf(_speed / 5.0, 1.0))


func is_armed() -> bool:
	return weapon == "spool" or _fight > 0.0 or ago("strike") < 2.2


func _carry_weapon(run: float) -> void:
	var v: PackedVector3Array = goal.v
	match weapon:
		"spool":
			# Rested on the right shoulder, one hand low on the pole.
			v[Pose.HAND_R] = Vector3(0.150, 0.015, -0.225) + Vector3(0, v[Pose.HAND_R].z * 0.06, 0)
			v[Pose.POLE_R] = Vector3(0.45, -1.0, 0.1)
			v[Pose.AIM_R] = Vector3(0.10, 0.42, 1.0)
			v[Pose.GRIP] = Vector3(0, 1, 0)
			v[Pose.CURL].y = 1.0
			v[Pose.HIP_R].z += 0.03
			v[Pose.SPINE].z += 0.04
		"needles":
			v[Pose.GRIP] = Vector3(1, 1, 0)
			v[Pose.CURL] = Vector3(1, 1, 0)
			v[Pose.HAND_L].x -= 0.03
			v[Pose.HAND_R].x += 0.03
			v[Pose.AIM_L] = Vector3(-0.35, lerpf(-0.5, -0.12, run), lerpf(-0.6, 1.0, run))
			v[Pose.AIM_R] = Vector3(0.35, lerpf(-0.5, -0.12, run), lerpf(-0.6, 1.0, run))
		_:
			v[Pose.GRIP].y = 1.0
			v[Pose.CURL].y = 1.0
			v[Pose.HAND_R].x += 0.02
			v[Pose.AIM_R] = Vector3(0.30, lerpf(0.10, 0.45, run), -0.9)
	goal.v = v


func _strike(p: Node) -> void:
	var move: Dictionary = p.combat.swing
	var kind: String = p.combat.swing_kind
	if mode_time <= 0.0001:
		_swing = [weapon, kind, int(p.combat.chain)]
	var length: float = float(move.get("at_s", 0.45))
	if kind == "drop":
		# Time stands still until she lands.
		if ago("drop_hit") > 90.0 and p.is_on_floor() and mode_time > 0.03:
			since["drop_hit"] = 0.0
		_swing_u = minf(mode_time / 0.25, 0.9) if ago("drop_hit") > 1.0 else 1.0 + ago("drop_hit") * 3.0
	else:
		_swing_u = (mode_time + 1.0 / 60.0) / length
		since.erase("drop_hit")
	since["strike"] = 0.0
	IriMoves.at(_swing[0], _swing[1], _swing[2], _swing_u, goal)


func slicing() -> bool:
	if not mode.begins_with("strike"):
		return ago("strike") < 0.06
	return (_swing_u > 0.70 and _swing_u < 1.3) or (_swing_u < 0.28 and _swing[1] == "chain" and _swing[2] > 0) or _swing[1] == "drop"


func _do_climb() -> void:
	var y: float = model.global_position.y
	_climb += clampf(y - _was_y, -0.2, 0.2) if mode_time > 0.05 else 0.0
	IriPoses.climb(goal, _climb, time)


func _dodge(p: Node) -> void:
	var dir: Vector3 = p.velocity.rotated(Vector3.UP, -model.global_rotation.y)
	IriPoses.dodge(goal, clampf(p.state_time / 0.38, 0.0, 1.0), dir.z > 0.5)


func _layer(p: Node) -> void:
	## Additions on top of the mode: weapon carrying, landing and a throw in passing.
	var y: float = model.global_position.y
	_was_y = y
	if mode == "stand" and is_armed():
		_carry_weapon(0.0)
	elif mode == "air" or mode == "lift":
		if is_armed():
			_carry_weapon(0.7)
	if absf(_sink) > 0.002 and mode in ["stand", "guard", "move", "talk"]:
		IriJump.give(goal, _sink, _speed)
	if ago("cast") < 0.5 and not mode in ["cast", "skiff", "swim", "climb"]:
		IriPoses.cast(goal, ago("cast"))
	if ago("swap") < 0.32 and mode in ["stand", "guard", "move"]:
		var k: float = sin(PI * ago("swap") / 0.32)
		goal.v[Pose.HAND_R] = goal.v[Pose.HAND_R].lerp(Vector3(0.27, -0.22, 0.10), k)
		goal.v[Pose.CHEST].y -= 0.22 * k


func _loose_parts(delta: float) -> void:
	## Hair, satchel and reel follow the body a little late, on damped springs.
	var world: Transform3D = model.global_transform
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
		_springs[i + 1] += Vector3(push.z + push.y * 0.35, push.x * 0.2, -push.x) * q[3]
		_springs[i + 1] += ((rest - _springs[i]) * q[1] - _springs[i + 1] * q[2]) * delta
		_springs[i] = (_springs[i] + _springs[i + 1] * delta).limit_length(0.55)
	rig.set_bone_pose_rotation(HumanRig.BUN, Quaternion.from_euler(_springs[0]))
	rig.set_bone_pose_rotation(HumanRig.LOCKS, Quaternion.from_euler(_springs[2] * 0.6))
	var hip: Vector3 = rig.turn[HumanRig.HIPS].get_euler()
	rig.set_bone_pose_rotation(HumanRig.SIDE, Quaternion.from_euler(_springs[4] - Vector3(hip.x * 0.6, 0, minf(hip.z, 0.0))))
	_spin_speed = move_toward(_spin_speed, 0.0, 60.0 * delta)
	_spin = fposmod(_spin + (_spin_speed + _speed * 0.10) * delta, TAU)
	rig.set_bone_pose_rotation(HumanRig.SPOOL, Quaternion(Vector3.BACK, _spin))


func _face(p: Node, delta: float) -> void:
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.6)
	var shut: float = 1.0 - absf(_blink + 0.065) / 0.065 if _blink < 0.0 else 0.0
	var brow: float = 0.0
	var mouth: float = 0.0
	if mode.begins_with("strike") or mode == "guard":
		brow = -0.8
		mouth = 0.5 if _swing_u > 0.8 and mode != "guard" else 0.0
	elif mode == "hurt":
		brow = -1.0
		mouth = 0.8
		shut = 0.75
	elif mode == "down":
		shut = smoothstep(0.3, 0.9, p.state_time)
	elif mode == "drink":
		shut = 0.8
	elif mode == "talk":
		brow = 0.5 * maxf(sin(time * 0.9), 0.0)
	elif mode in ["glide", "lift", "skiff"]:
		brow = 0.7
		mouth = 0.4
	elif _speed > 5.0:
		mouth = 0.30
	_brow = lerpf(_brow, brow, 1.0 - exp(-14.0 * delta))
	var gaze: Vector2 = Vector2(clampf(-_turn * 0.2, -0.8, 0.8) + 0.25 * sin(time * 0.37) * signf(sin(time * 1.3)), 0.0)
	rig.look(shut, gaze, _brow, mouth)
