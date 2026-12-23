class_name Legs
extends RefCounted
## Feet that stay where they are put. Every foot stands at a place in the world until its turn in the stride comes,
## then swings to where the body will need it, so nothing slides however the rules move the animal.
## Fill in the shape, call `step` once in each frame, then read `hip`, `knee` and `foot` in the root's space.

## Shape, one entry for each leg. Hips belong to the body, homes lie on the ground under it.
var hips: PackedVector3Array = []
var homes: PackedVector3Array = []
var bends: PackedVector3Array = []
## When in the stride a foot lands, from 0 to 1. This is the footfall pattern.
var beats: PackedFloat32Array = []
var upper: float = 1.0
var lower: float = 1.0
## The longest and the shortest time for one stride.
var slow_s: float = 0.7
var quick_s: float = 0.25
## How far the body may pass over a standing foot, and the share of the stride a foot stands.
var reach: float = 0.5
var duty: float = 0.6
var lift: float = 0.15
## Standing still: how far a foot may be from its home before it takes a small step, how long that takes,
## and how many feet may be off the ground for it.
var slack: float = 0.15
var shuffle_s: float = 0.22
var shuffle_most: int = 1
## The slope of the ground under the root.
var floor_normal: Vector3 = Vector3.UP
## func(p: Vector3) -> float, the height of the ground. Without it the ground is the plane through the root.
var ground: Callable = Callable()

## 1 when the animal is off the ground. Feet then go to `hang`, given in the root's space.
var flight: float = 0.0:
	set(v):
		flight = v
		aloft.fill(v)
## The same for each leg by itself.
var aloft: PackedFloat32Array = []
var hang: PackedVector3Array = []
## Added to a foot in the root's space: a tap, a kick, a stamp.
var extra: PackedVector3Array = []
## True on something that moves: the feet then simply stay at their homes.
var riding: bool = false

## Results in the root's space.
var hip: PackedVector3Array = []
var knee: PackedVector3Array = []
var foot: PackedVector3Array = []
## Where each foot is in the world, and how far through its swing (-1 while it stands).
var at: PackedVector3Array = []
var air: PackedFloat32Array = []
## The way each foot points, as a yaw in the world.
var heading: PackedFloat32Array = []
## The middle of the standing feet's homes. The body leans over it.
var load_at: Vector3 = Vector3.ZERO
var landed: int = 0
var phase: float = 0.0
var speed: float = 0.0
var _a: PackedFloat32Array = []
var _b: PackedFloat32Array = []
var _stand: PackedVector3Array = []
var _from: PackedVector3Array = []
var _goal: PackedVector3Array = []
var _turned: PackedFloat32Array = []
var _swing: PackedFloat32Array = []
var _sure: PackedFloat32Array = []
var _home_was: PackedVector3Array = []
var _drift: PackedVector3Array = []
var _moving: bool = false
var _turn_of: int = 0


func add(hip_at: Vector3, home: Vector3, bend: Vector3, beat: float, a: float = 0.0, b: float = 0.0) -> void:
	## `a` and `b` are the lengths of its two bones, where they differ from `upper` and `lower`.
	_a.append(a if a > 0.0 else upper)
	_b.append(b if b > 0.0 else lower)
	aloft.append(0.0)
	hips.append(hip_at)
	homes.append(home)
	bends.append(bend)
	beats.append(beat)
	hang.append(home)
	extra.append(Vector3.ZERO)
	for list: PackedVector3Array in [hip, knee, foot, at, _stand, _from, _goal, _home_was, _drift]:
		list.append(Vector3.INF)
	for list: PackedFloat32Array in [heading, _turned, _sure]:
		list.append(0.0)
	air.append(-1.0)
	_swing.append(0.2)


func height(p: Vector3, root: Transform3D, exact: bool = true) -> float:
	if ground.is_valid():
		return float(ground.call(p)) if exact else root.origin.y
	var off: Vector3 = p - root.origin
	return root.origin.y - (floor_normal.x * off.x + floor_normal.z * off.z) / maxf(floor_normal.y, 0.5)


func place(root: Transform3D) -> void:
	## Puts every foot down at home at once.
	for i: int in homes.size():
		_plant(i, root * homes[i], root)
		_home_was[i] = root * homes[i]
		_drift[i] = Vector3.ZERO
		heading[i] = root.basis.get_euler().y


func _plant(i: int, p: Vector3, root: Transform3D, exact: bool = true) -> void:
	_stand[i] = Vector3(p.x, height(p, root, exact), p.z)
	at[i] = _stand[i]
	air[i] = -1.0


func step(root: Transform3D, body: Transform3D, delta: float) -> void:
	var n: int = homes.size()
	if riding or _stand[0] == Vector3.INF or _home_was[0].distance_to(root * homes[0]) > 2.0:
		place(root)
	landed = 0
	speed = 0.0
	var smooth: float = 1.0 - exp(-25.0 * delta)
	for i: int in n:
		var home: Vector3 = root * homes[i]
		if delta > 0.0:
			_drift[i] = _drift[i].lerp(Vector3(home.x - _home_was[i].x, 0.0, home.z - _home_was[i].z) / delta, smooth)
		_home_was[i] = home
		speed = maxf(speed, _drift[i].length())
	_moving = speed > (reach * 0.5 if _moving else reach * 1.1)
	var stand_s: float = minf(reach / maxf(speed, 0.01), slow_s * duty)
	var cycle: float = clampf(stand_s / duty, quick_s, slow_s)
	var share: float = minf(stand_s / cycle, duty)
	var grounded: bool = false
	for f: float in aloft:
		grounded = grounded or f < 0.5
	if _moving and grounded:
		phase = fposmod(phase + delta / cycle, 1.0)
	var up: int = 0
	for i: int in n:
		up += int(air[i] >= 0.0)
	var yaw: float = root.basis.get_euler().y
	var sum: Vector3 = Vector3.ZERO
	var held: float = 0.0
	for i: int in n:
		if aloft[i] >= 0.5:
			_plant(i, _home_was[i], root, aloft[i] < 0.9)
			heading[i] = yaw
		elif air[i] < 0.0:
			up += int(_leave(i, up, yaw, cycle, share))
		if air[i] >= 0.0:
			_carry(i, root, yaw, stand_s if _moving else 0.0, delta)
		else:
			sum += homes[i]
			held += 1.0
	load_at = sum / held if held > 0.0 else Vector3.ZERO
	_solve(root, body)


func _leave(i: int, up: int, yaw: float, cycle: float, share: float) -> bool:
	## Whether it is this foot's turn.
	var off: float = Vector2(_stand[i].x - _home_was[i].x, _stand[i].z - _home_was[i].z).length()
	if _moving:
		var p: float = fposmod(phase - beats[i], 1.0)
		if p >= share and p < 0.92 and off > reach * 0.08:
			_swing[i] = maxf((1.0 - p) * cycle, 0.06)
		elif off > reach * 0.85 + slack:
			_swing[i] = maxf((1.0 - share) * cycle * 0.7, 0.06)
		else:
			return false
	elif off > slack * 3.0 or (up < shuffle_most and (up == 0 or _turn_of == int(beats[i] * 2.0)) and (off > slack or absf(angle_difference(heading[i], yaw)) > 0.45)):
		# Only feet of one beat go together, so the others always hold it up.
		_turn_of = int(beats[i] * 2.0)
		_swing[i] = shuffle_s
	else:
		return false
	air[i] = 0.0
	_sure[i] = 0.0
	_from[i] = _stand[i]
	_turned[i] = heading[i]
	return true


func _carry(i: int, root: Transform3D, yaw: float, stand_s: float, delta: float) -> void:
	air[i] += delta / _swing[i]
	var t: float = minf(air[i], 1.0)
	# It lands ahead of its home, so that the body passes over it while it stands.
	var ahead: Vector3 = _drift[i] * ((1.0 - t) * _swing[i] + stand_s * 0.5)
	var goal: Vector3 = _home_was[i] + ahead
	# Near the end it has made up its mind. The ground is felt for once, just before that.
	if _sure[i] > 0.0:
		goal = _goal[i]
	else:
		_sure[i] = float(t > 0.7)
		goal.y = height(goal, root, t > 0.7)
		_goal[i] = goal
	# Off the ground first, over the place before it comes down.
	var e: float = smoothstep(0.04, 0.9, t)
	heading[i] = lerp_angle(_turned[i], yaw, e)
	if t >= 1.0:
		_stand[i] = goal
		at[i] = goal
		air[i] = -1.0
		landed += 1
		return
	# Up quickly, down gently: a foot is picked up, reaches, and is set down.
	var high: float = sin(PI * pow(t, 0.8))
	at[i] = _from[i].lerp(goal, e) + Vector3.UP * lift * high * (1.0 if _moving else 0.6)


func _solve(root: Transform3D, body: Transform3D) -> void:
	var back: Transform3D = root.affine_inverse()
	for i: int in homes.size():
		var from: Vector3 = body * hips[i]
		var to: Vector3 = back * at[i] + extra[i]
		var up: float = aloft[i]
		if up > 0.0:
			# Picked up on the way there and back, not dragged.
			to = to.lerp(hang[i], up) + Vector3.UP * 4.0 * up * (1.0 - up) * lift
		var longest: float = _a[i] + _b[i] - 0.012
		var line: Vector3 = to - from
		if line.length() > longest:
			to = from + line.normalized() * longest
		hip[i] = from
		foot[i] = to
		knee[i] = Limb.knee(from, to, bends[i], _a[i], _b[i])


func world_feet(root: Transform3D) -> PackedVector3Array:
	var out: PackedVector3Array = []
	for p: Vector3 in foot:
		out.append(root * p)
	return out


static func bone(from: Vector3, to: Vector3, length: float, wide: float = 1.0, face: Vector3 = Vector3.FORWARD) -> Transform3D:
	## A mesh that runs along +Y for `length` metres, laid from one point to another. `face` is where its -Z looks.
	var y: Vector3 = to - from
	var up: Vector3 = y.normalized()
	var side: Vector3 = face.cross(up)
	side = (Vector3.UP.cross(up) if side.length_squared() < 0.001 else side).normalized()
	return Transform3D(Basis(side * wide, y / length, side.cross(up) * wide), from)
