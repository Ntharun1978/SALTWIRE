class_name Spring
extends RefCounted
## A number that moves as if it had weight: it leaves gently, keeps its speed when the goal changes, and arrives.
## `omega` is how quickly it answers. With `damp` below 1 it swings past the goal and settles, like an ear or a tail.
## The step is implicit, so it never blows up, whatever the frame time.

var x: float = 0.0
var v: float = 0.0


func _init(at: float = 0.0) -> void:
	x = at


func to(goal: float, omega: float, delta: float, damp: float = 1.0) -> float:
	var k: float = omega * delta
	v = (v + k * omega * (goal - x)) / (1.0 + 2.0 * damp * k + k * k)
	x += v * delta
	return x


func turn(goal: float, omega: float, delta: float, damp: float = 1.0) -> float:
	## The same for an angle, the short way round.
	x = goal - angle_difference(x, goal)
	return to(goal, omega, delta, damp)


func snap(at: float) -> void:
	x = at
	v = 0.0


## The same for a place.
class Place extends RefCounted:
	var x: Vector3 = Vector3.ZERO
	var v: Vector3 = Vector3.ZERO

	func _init(at: Vector3 = Vector3.ZERO) -> void:
		x = at

	func to(goal: Vector3, omega: float, delta: float, damp: float = 1.0) -> Vector3:
		var k: float = omega * delta
		v = (v + (goal - x) * (k * omega)) / (1.0 + 2.0 * damp * k + k * k)
		x += v * delta
		return x

	func snap(at: Vector3) -> void:
		x = at
		v = Vector3.ZERO


## A whole pose of named numbers. Goals may be left out, they then go to `rest`.
## Muscles do not pull with full force at once, so a new goal is taken up over a few hundredths of a second.
class Many extends RefCounted:
	var x: Dictionary = {}
	var rest: Dictionary = {}
	var _v: Dictionary = {}
	var _goal: Dictionary = {}

	func _init(start: Dictionary, home: Dictionary = {}) -> void:
		x = start.duplicate()
		for id: String in x:
			_v[id] = 0.0
			_goal[id] = float(x[id])
			rest[id] = float(home.get(id, 0.0))

	func to(want: Dictionary, omega: float, delta: float, damp: float = 1.0) -> void:
		var k: float = omega * delta
		var push: float = k * omega
		var take: float = 1.0 - exp(-1.4 * k)
		var over: float = 1.0 / (1.0 + 2.0 * damp * k + k * k)
		for id: String in x:
			var goal: float = lerpf(_goal[id], want.get(id, rest[id]), take)
			_goal[id] = goal
			var v: float = (float(_v[id]) + push * (goal - float(x[id]))) * over
			_v[id] = v
			x[id] = float(x[id]) + v * delta

	func speed(id: String) -> float:
		return _v[id]


## Takes the jerk out of a body that the rules start, stop and turn within one frame. The rules keep their exact
## place. Only what is seen trails a little at first and is level again a moment later, at any steady speed.
class Glide extends RefCounted:
	var off: Vector3 = Vector3.ZERO
	## The speed that is seen, for lean and stride.
	var speed: Vector3 = Vector3.ZERO
	## How hard the body is pushed, in m/s2, smoothed. For leaning into a start and sitting back in a stop.
	var push: Vector3 = Vector3.ZERO
	var _v: Vector3 = Vector3.ZERO
	var _was: Vector3 = Vector3.INF
	var _rules: Vector3 = Vector3.ZERO
	var _slip: Place = Place.new()
	## How quickly a jump of the rules is walked off.
	var catch_up: float = 4.5

	func follow(at: Vector3, delta: float, omega: float = 11.0, limit: float = 0.12, jump: float = INF) -> Vector3:
		## Returns how far from its true place the body is drawn. Call it once in every frame.
		## A step longer than `jump` metres is a correction by the rules. The body walks it off instead of leaping.
		if delta <= 0.0:
			return off
		if _was == Vector3.INF or _was.distance_to(at) > (12.0 if jump < 12.0 else 1.6):
			_slip.snap(Vector3.ZERO)
			_was = at
			off = Vector3.ZERO
			_v = Vector3.ZERO
			_rules = Vector3.ZERO
			speed = Vector3.ZERO
		var now: Vector3 = (at - _was) / delta
		if _was.distance_to(at) > jump:
			_slip.x -= at - _was - _rules * delta
			now = _rules
		_was = at
		_v -= now - _rules
		_rules = now
		var k: float = omega * delta
		_v = (_v - off * (k * omega)) / (1.0 + 2.0 * k + k * k)
		off += _v * delta
		if off.length() > limit:
			off = off.limit_length(limit)
			_v = _v.limit_length(limit * omega)
		var seen: Vector3 = now + _v
		push = push.lerp((seen - speed) / delta, 1.0 - exp(-14.0 * delta))
		speed = seen + _slip.v
		return off + _slip.to(Vector3.ZERO, catch_up, delta)


## Seats a body on the node that the rules move: turn, place, lean. One for each thing that is seen.
class Seat extends RefCounted:
	var turn: Spring = Spring.new()
	var glide: Glide = Glide.new()
	var _begun: bool = false

	func settle(rules: Node3D, body: Node3D, delta: float, turn_omega: float = 12.0, glide_omega: float = 8.0, limit: float = 0.3, jump: float = INF) -> void:
		## Call it after the rules have moved, before the pose.
		var yaw: float = rules.rotation.y
		if not _begun:
			_begun = true
			turn.snap(yaw)
		body.rotation.y = angle_difference(yaw, turn.turn(yaw, turn_omega, delta))
		body.position = rules.global_basis.inverse() * glide.follow(rules.global_position, delta, glide_omega, limit, jump)
		if body is FieldBody:
			body.ride(Vector3.UP, glide, turn.v)
