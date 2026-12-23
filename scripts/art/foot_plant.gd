class_name FootPlant
extends RefCounted
## Keeps feet where they were set down. A standing foot is held to its spot in the world while the body moves and
## turns over it, follows slopes and stairs, and takes a real step when the body has gone too far from it.

enum {FREE, STAND, STEPS, PUSH}

const LEG: float = 0.757
const ANKLE: float = 0.070

## Is each foot held right now, and where. Used by tests and to start a walk with the foot that is behind.
var held: Array[bool] = [false, false]
var at_world: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Set for one frame when a foot lands from a step on the spot.
var tapped: bool = false
## The standing foot that is too far from the body and must be lifted, or -1.
var tired: int = -1
var _yaw: Array[float] = [0.0, 0.0]
var _off: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _off_yaw: Array[float] = [0.0, 0.0]
var _step: Array[float] = [-1.0, -1.0]
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _from_yaw: Array[float] = [0.0, 0.0]
var _rise: Array[float] = [0.0, 0.0]
var _tilt: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _lift: Array[float] = [0.0, 0.0]
var _toe: float = 0.0
var _drop: float = 0.0
var _cut: float = 0.0
var _frame: int = 0


func forget() -> void:
	## After a jump through space nothing is held any more.
	for s: int in 2:
		held[s] = false
		_off[s] = Vector3.ZERO
		_off_yaw[s] = 0.0
		_step[s] = -1.0


func carry(by: Vector3) -> void:
	## The ground itself has moved, as on a lift.
	for s: int in 2:
		at_world[s] += by


func settle(p: Pose, at: Transform3D, kind: int, gait: IriGait, delta: float, quick: bool = false, space: PhysicsDirectSpaceState3D = null, skip: RID = RID()) -> void:
	_frame += 1
	tapped = false
	tired = -1
	var into: Basis = at.basis.inverse()
	var facing: float = at.basis.get_euler().y
	for s: int in 2:
		var foot: Vector3 = p.v[Pose.FOOT_L + s]
		var tread: Vector3 = p.v[Pose.TREAD_L + s]
		var down: bool = false
		var roll: Vector3 = Vector3.ZERO
		match kind:
			STEPS:
				down = gait.stands[s]
				roll = gait.roll[s]
			STAND:
				down = foot.y < 0.015
				if down:
					# A raised heel stands on the ball of the foot.
					roll = IriGait.pivot(tread.x)
			PUSH: down = held[s]
		var flat: Vector3 = foot if kind != STEPS else foot - roll
		var spot: Vector3 = at * Vector3(flat.x, 0.0, flat.z) if down else at * flat
		var turn: float = facing + tread.y
		if down:
			if _step[s] >= 0.0 and kind == STAND:
				_walk_on(s, delta, quick)
			else:
				_step[s] = -1.0
				_lift[s] = 0.0
				if not held[s]:
					held[s] = true
					at_world[s] = spot + Vector3(_off[s].x, 0, _off[s].z)
					_yaw[s] = turn + _off_yaw[s]
				_off[s] = at_world[s] - spot
				if kind != PUSH:
					_off[s].y = 0.0
				_off_yaw[s] = angle_difference(turn, _yaw[s])
				if _off[s].length() > 1.2:
					forget()
				_let_go(s, spot, turn, kind, quick)
		else:
			held[s] = false
			_step[s] = -1.0
			var ease_out: float = exp(-(11.0 if kind == STEPS else 8.0) * delta)
			_off[s] *= ease_out
			_off_yaw[s] *= ease_out
			_lift[s] *= ease_out
			tread.x += _lift[s]
		_ground(s, spot + _off[s], at, into, kind, delta, space, skip)
		var put: Vector3 = flat + into * _off[s] + roll
		if _step[s] >= 0.0:
			var arc: float = sin(PI * _step[s])
			put.y += arc * clampf(0.035 + 0.16 * _from[s].length(), 0.035, 0.11)
			tread.x -= 0.45 * sin(PI * minf(_step[s] * 1.4, 1.0))
		put.y += _rise[s]
		tread += Vector3(_tilt[s].x, _off_yaw[s], _tilt[s].y)
		p.v[Pose.FOOT_L + s] = put
		p.v[Pose.TREAD_L + s] = tread
	if kind == FREE:
		_toe *= exp(-14.0 * delta)
		p.v[Pose.TOES] = p.v[Pose.TOES].max(Vector3(_toe, _toe, 0))
	_hips(p, kind, delta)


func _let_go(s: int, spot: Vector3, turn: float, kind: int, quick: bool) -> void:
	var far: float = Vector2(_off[s].x, _off[s].z).length()
	if kind == STEPS:
		# In a sharp turn the foot gives a little rather than tying a knot in the leg.
		if far > 0.20:
			tired = s
		if far > 0.34:
			_off[s] = _off[s].limit_length(0.34)
			at_world[s] = spot + _off[s]
		if absf(_off_yaw[s]) > 0.8:
			# The foot pivots on its ball, which stays where it is.
			var over: float = _off_yaw[s] - clampf(_off_yaw[s], -0.8, 0.8)
			var ball: Vector3 = Vector3(0, 0, -0.115).rotated(Vector3.UP, _yaw[s])
			at_world[s] += ball - ball.rotated(Vector3.UP, -over)
			_off[s] = at_world[s] - spot
			_off_yaw[s] -= over
			_yaw[s] = turn + _off_yaw[s]
	elif kind == STAND:
		var limit: float = 0.13 if quick else 0.085
		if (far > limit or absf(_off_yaw[s]) > 0.42) and (_step[1 - s] < 0.0 or far > 0.40):
			_step[s] = 0.0
			_from[s] = _off[s]
			_from_yaw[s] = _off_yaw[s]


func _walk_on(s: int, delta: float, quick: bool) -> void:
	## One step on the spot, back under the body.
	_step[s] += delta / (0.13 if quick else 0.24)
	var t: float = smoothstep(0.0, 1.0, minf(_step[s], 1.0))
	_off[s] = _from[s] * (1.0 - t)
	_off_yaw[s] = _from_yaw[s] * (1.0 - t)
	held[s] = false
	if _step[s] >= 1.0:
		_step[s] = -1.0
		tapped = true


func _ground(s: int, from: Vector3, at: Transform3D, into: Basis, kind: int, delta: float, space: PhysicsDirectSpaceState3D, skip: RID) -> void:
	if space == null or kind == FREE or kind == PUSH:
		_rise[s] = lerpf(_rise[s], 0.0, 1.0 - exp(-10.0 * delta))
		_tilt[s] = _tilt[s].lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
		return
	if held[s] and (_frame + s * 3) % 6 != 0:
		return
	var top: Vector3 = Vector3(from.x, at.origin.y + 0.50, from.z)
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 1.0, 1 | (1 << 10), [skip])
	var hit: Dictionary = space.intersect_ray(q)
	var rise: float = 0.0
	var tilt: Vector2 = Vector2.ZERO
	if not hit.is_empty() and hit["normal"].y > 0.6:
		rise = clampf(hit["position"].y - at.origin.y, -0.42, 0.42)
		var n: Vector3 = into * (hit["normal"] as Vector3)
		tilt = Vector2(clampf(atan2(n.z, n.y), -0.6, 0.6), clampf(-atan2(n.x, n.y), -0.4, 0.4))
	var k: float = 1.0 - exp(-(28.0 if not held[s] else 60.0) * delta)
	_rise[s] = lerpf(_rise[s], rise, k)
	_tilt[s] = _tilt[s].lerp(tilt, k)


func _hips(p: Pose, kind: int, delta: float) -> void:
	## The pelvis sinks until both standing feet can reach the ground.
	var low: float = clampf(minf(_rise[0], _rise[1]), -0.30, 0.0) + clampf(maxf(_rise[0], _rise[1]), 0.0, 0.3) * 0.25 if kind != FREE else 0.0
	_drop = lerpf(_drop, low, 1.0 - exp(-14.0 * delta))
	p.v[Pose.HIP_P].y += _drop
	var need: float = 0.0
	if kind == STAND or kind == STEPS:
		var turn: Basis = Basis.from_euler(p.v[Pose.HIP_R])
		for s: int in 2:
			if not held[s]:
				continue
			var k: float = -1.0 if s == 0 else 1.0
			var hip: Vector3 = Vector3(0, HumanRig.DIMS["hip_y"], 0) + p.v[Pose.HIP_P] + turn * Vector3(float(HumanRig.DIMS["hip_x"]) * k, -0.02, 0)
			var to: Vector3 = p.v[Pose.FOOT_L + s] + Vector3(0, ANKLE, 0) - hip
			var across: float = minf(Vector2(to.x, to.z).length(), LEG * 0.92)
			need = maxf(need, -to.y - sqrt(LEG * LEG - across * across))
	_cut = clampf(maxf(need, _cut * exp(-12.0 * delta)), 0.0, 0.24)
	p.v[Pose.HIP_P].y -= _cut


func push(p: Pose, at: Transform3D, t: float, delta: float) -> bool:
	## The take-off: feet stay on the ground while the body rises, the heels come up, then the toes leave.
	## Returns false once both feet are off.
	var into: Transform3D = at.affine_inverse()
	var any: bool = false
	for s: int in 2:
		if held[s]:
			var ground: Vector3 = into * at_world[s]
			var k: float = -1.0 if s == 0 else 1.0
			var hip: Vector3 = Vector3(0, HumanRig.DIMS["hip_y"], 0) + p.v[Pose.HIP_P] + Vector3(float(HumanRig.DIMS["hip_x"]) * k, -0.02, 0)
			# The heels start up early and at a speed an ankle can manage.
			var tip: float = lerpf(minf(p.v[Pose.TREAD_L + s].x, 0.0) * 0.4, -1.05, smoothstep(0.0, 0.11, t))
			var ankle: Vector3 = ground + Vector3(0, ANKLE, 0) + IriGait.pivot(tip)
			var foot: Vector3 = ankle - Vector3(0, ANKLE, 0)
			if ankle.distance_to(hip) > LEG + 0.01:
				held[s] = false
			else:
				any = true
			_off[s] = at.basis * (foot - p.v[Pose.FOOT_L + s])
			_off_yaw[s] = 0.0
			_lift[s] = tip - p.v[Pose.TREAD_L + s].x
			p.v[Pose.FOOT_L + s] = foot
			p.v[Pose.TREAD_L + s].x = tip
			p.v[Pose.TOES][s] = -tip * 0.9
			_toe = -tip * 0.9
		else:
			_free(p, s, at, delta)
	return any



func _free(p: Pose, s: int, at: Transform3D, delta: float) -> void:
	_off[s] *= exp(-4.0 * delta)
	_lift[s] *= exp(-4.0 * delta)
	p.v[Pose.FOOT_L + s] += at.basis.inverse() * _off[s]
	p.v[Pose.TREAD_L + s].x += _lift[s]
	_toe *= exp(-7.0 * delta)
	p.v[Pose.TOES][s] = maxf(p.v[Pose.TOES][s], _toe)
