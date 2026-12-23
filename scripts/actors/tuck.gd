class_name Tuck
extends Node3D
## The mechanical paper swift. Follows Iri, perches when she rests and folds flat when there is danger.

enum Mode {FLY, PERCH, FOLD, POINT}

const SPEED: float = 9.5

var mode: Mode = Mode.FLY
## Off until the envelope opens. Q_00 grants him, and a scene may wake him sooner.
var awake: bool = false
var model: TuckModel = TuckModel.new()
var _goal_look: Variant = null
var _vel: Vector3 = Vector3.ZERO
var _flap: float = 0.0
var _beat: float = 0.0
var _time: float = 0.0
var _spread: Spring = Spring.new(1.0)
var _folded: Spring = Spring.new()
var _jaw: float = 0.0
var _chirp: float = 0.0
var _beak: Array[Spring] = [Spring.new(), Spring.new()]
var _turn: Spring = Spring.new()
var _tilt: Spring = Spring.new()
## How hard he brakes with open wings, just before he sits down.
var _flare: Spring = Spring.new()
## His weight on his one foot. It gives when he lands and when he jumps off.
var _sink: Spring = Spring.new()
var _was_seated: bool = false
var _rest: float = 0.0
var _hop: float = 0.0
var _bank: float = 0.0
var _side: float = -1.0
var _carried: Vector3 = Vector3.ZERO


func _ready() -> void:
	top_level = true
	add_child(model)
	process_physics_priority = 5
	model.visible = false


func wake(at: Variant = null) -> void:
	## Shows him, for the scene in which he drops out of the envelope.
	awake = true
	if at is Vector3:
		global_position = at
		_vel = Vector3(0, 1.5, 0)


func point_at(target: Variant) -> void:
	## Turns his beak to a place in the world. Null lets him go.
	_goal_look = target


func chirp() -> void:
	_chirp = 0.55


func perched() -> bool:
	return mode == Mode.PERCH


func _player() -> Node3D:
	return App.world.player if App.world != null and "player" in App.world else null


func _physics_process(delta: float) -> void:
	_time += delta
	var p: Node3D = _player()
	if p == null:
		return
	if not awake:
		if not QuestBook.has_grant("tuck"):
			model.visible = false
			return
		awake = true
		global_position = p.global_position + Vector3(0, 2.4, 0)
	model.visible = true
	_choose(p, delta)
	match mode:
		Mode.PERCH, Mode.FOLD: _sit(p, delta)
		_: _fly(p, delta)
	_animate(p, delta)
	_keep_clear(p)


func _choose(p: Node3D, delta: float) -> void:
	var calm: bool = p.velocity.length() < 0.5 and not p.state in [Player.State.SWIM, Player.State.DOWN, Player.State.CLIMB, Player.State.DODGE, Player.State.STRIKE]
	_rest = _rest + delta if calm or p.state == Player.State.SKIFF else 0.0
	var next: Mode = Mode.FLY
	if App.world.in_combat():
		next = Mode.FOLD
	elif _goal_look is Vector3 and p.state != Player.State.SKIFF:
		next = Mode.POINT
	elif _rest > 2.2 or (mode == Mode.PERCH and _rest > 0.0):
		next = Mode.PERCH
	if next != mode:
		if _was_seated and next in [Mode.FLY, Mode.POINT]:
			# He jumps before he flies, and the first beat is the strongest.
			_vel += Vector3(0, 1.9, 0)
			_sink.v -= 0.5
			_flap = 0.0
			_beat = 1.0
		mode = next
		_hop = 0.0


func _seat(p: Node3D) -> Transform3D:
	## Her left shoulder when he perches, the top of the satchel when he hides.
	var body: IriModel = p.visual as IriModel
	if body == null or body.rig == null:
		return Transform3D(Basis(Vector3.UP, p.yaw), p.global_position + Vector3(0, 1.4, 0))
	if mode == Mode.FOLD:
		return body.global_transform * body.rig.bone_at(HumanRig.HIPS) * Transform3D(Basis.from_euler(Vector3(0.15, 0.12, 1.35)), Vector3(-0.262, 0.035, 0.03))
	var at: Transform3D = body.global_transform * body.rig.bone_at(HumanRig.CHEST)
	at.origin = at * Vector3(-0.158, 0.176, 0.018)
	# A little inward, so that the long wings and tail lie outside her neck.
	at.basis = Basis(Vector3.UP, body.global_rotation.y - 0.16)
	at.origin.y += 0.078
	return at


func _sit(p: Node3D, delta: float) -> void:
	var seat: Transform3D = _seat(p)
	var far: float = global_position.distance_to(seat.origin)
	_hop = move_toward(_hop, 1.0, delta / (0.30 if mode == Mode.FOLD else 0.8))
	if far > 3.0:
		_chase(seat.origin, SPEED * 1.6, delta)
		return
	# He keeps his way and brakes in the air beside her, then rides along exactly.
	var omega: float = lerpf(5.0, 34.0, _hop * _hop)
	var k: float = omega * delta
	var off: Vector3 = global_position - seat.origin
	var slip: Vector3 = _vel - _carried
	slip = (slip - off * (k * omega)) / (1.0 + 2.0 * k + k * k)
	_carried = p.velocity
	_vel = slip + _carried
	global_position = seat.origin + off + slip * delta
	_flare.to(smoothstep(0.7, 0.25, far) * (1.0 - _hop) if mode == Mode.PERCH else 0.0, 14.0, delta)
	var turn: Basis = seat.basis.orthonormalized()
	global_basis = Basis(global_basis.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), 1.0 if _hop >= 1.0 and far < 0.05 else 1.0 - exp(-lerpf(3.0, 22.0, _hop) * delta)))
	_turn.snap(global_rotation.y)
	_tilt.snap(clampf(global_rotation.x, -1.2, 1.2))
	_bank = clampf(global_rotation.z, -0.9, 0.9)
	_beat = lerpf(_beat, 1.0, 1.0 - exp(-8.0 * delta))


func _spot(p: Node3D) -> Vector3:
	if mode == Mode.POINT:
		# Hovers on the way to the thing, close enough to be seen.
		var to: Vector3 = (_goal_look as Vector3) - p.global_position
		var flat: Vector3 = Geo.flat(to).limit_length(1.7)
		return p.global_position + flat + Vector3(0, 1.75 + clampf(to.y * 0.15, -0.3, 0.8), 0) + flat.cross(Vector3.UP).normalized() * 0.45
	var ahead: Vector3 = Geo.yaw_dir(p.yaw)
	var right: Vector3 = ahead.cross(Vector3.UP)
	var pace: float = Geo.flat(p.velocity).length()
	var wander: Vector3 = Vector3(sin(_time * 0.9) * 0.22, sin(_time * 1.7) * 0.10, cos(_time * 0.7) * 0.22)
	return p.global_position + right * _side * 0.95 + ahead * (0.25 + pace * 0.11) + Vector3(0, 1.85, 0) + wander


func _fly(p: Node3D, delta: float) -> void:
	_chase(_spot(p), SPEED + Geo.flat(p.velocity).length() * 0.9, delta)


func _chase(goal: Vector3, top: float, delta: float) -> void:
	var to: Vector3 = goal - global_position
	if to.length() > 30.0:
		global_position = goal + Vector3(0, 1.5, 0)
		_vel = Vector3.ZERO
		return
	var want: Vector3 = (to * 3.4).limit_length(top)
	var before: Vector3 = _vel
	_carried = Vector3.ZERO
	_flare.to(0.0, 10.0, delta)
	_vel = _vel.lerp(want, 1.0 - exp(-5.5 * delta))
	global_position += _vel * delta
	var flat: Vector3 = Geo.flat(_vel)
	var yaw: float = global_rotation.y
	var aim: float = yaw
	if mode == Mode.POINT and to.length() < 1.2:
		var at: Vector3 = Geo.flat((_goal_look as Vector3) - global_position)
		aim = atan2(-at.x, -at.z)
	elif flat.length() > 0.5:
		aim = atan2(-flat.x, -flat.z)
	# He rolls first and the turn follows, as wide as his speed asks for.
	_turn.x = yaw
	var turned: float = _turn.turn(aim, 9.0, delta)
	_bank = lerpf(_bank, clampf(_turn.v * 0.17, -0.9, 0.9), 1.0 - exp(-9.0 * delta))
	var climb: float = clampf(_vel.y * 0.10, -0.6, 0.5) - clampf(flat.length() * 0.012, 0.0, 0.12)
	global_rotation = Vector3(_tilt.to(climb, 13.0, delta), turned, _bank)
	# Beats hard when climbing or speeding up, otherwise glides between short bursts.
	var effort: float = clampf(_vel.y * 0.6 + (_vel - before).length() / maxf(delta, 0.001) * 0.06, 0.0, 1.0)
	var burst: float = smoothstep(0.1, 0.5, sin(_time * 1.35))
	_beat = lerpf(_beat, maxf(effort, burst * 0.75 if flat.length() > 1.0 else 0.8), 1.0 - exp(-6.0 * delta))


func _animate(p: Node3D, delta: float) -> void:
	var seated: bool = mode in [Mode.PERCH, Mode.FOLD] and global_position.distance_to(_seat(p).origin) < 0.25
	if seated and not _was_seated:
		_sink.v -= 0.9
	_was_seated = seated
	_flap += delta * lerpf(13.0, 32.0, _beat)
	# Now and then he shakes his wings into place.
	var shrug: float = maxf(0.0, sin(_time * 0.83) - 0.985) * 12.0 * absf(sin(_time * 26.0)) if seated and mode == Mode.PERCH else 0.0
	var spread: float = clampf(_spread.to(shrug if seated else 1.0, 17.0, delta), 0.0, 1.05)
	var folded: float = clampf(_folded.to(1.0 if mode == Mode.FOLD and seated else 0.0, 32.0, delta), 0.0, 1.0)
	_chirp = maxf(_chirp - delta, 0.0)
	_jaw = absf(sin(_chirp * 21.0)) if _chirp > 0.0 else 0.0
	# A bird does not sweep its eyes. It looks, holds still, and looks somewhere else.
	var pick: float = floorf(_time * 1.25 + 0.35 * sin(_time * 0.7))
	var want: Vector2 = Vector2(sin(pick * 12.9) * 0.85, sin(pick * 7.7) * 0.22) if seated else Vector2(clampf(_turn.v * 0.12, -0.5, 0.5), 0.0)
	if _goal_look is Vector3:
		var at: Vector3 = global_basis.inverse() * ((_goal_look as Vector3) - global_position)
		want = Vector2(clampf(atan2(-at.x, -at.z), -1.3, 1.3), clampf(atan2(at.y, Vector2(at.x, at.z).length()), -0.6, 0.6))
	# The head stays level while the body pitches, banks and bobs under it.
	var still: float = 0.0 if seated else 0.75
	var brake: float = _flare.x
	_beak[0].to(want.x, 34.0, delta, 0.8)
	_beak[1].to(want.y - (_tilt.x + brake * 0.8) * still, 34.0, delta, 0.8)
	model.level = -_bank * still
	# Down hard and open, up quickly and half closed. The blade comes after the arm.
	var force: float = maxf(_beat, brake)
	var stroke: float = sin(_flap + 0.4 * cos(_flap))
	var rate: float = cos(_flap)
	var wing: float = stroke * 0.75 * force + 0.16 * (1.0 - force) + 0.05
	model.wrist = -rate * 0.42 * force * spread
	model.flex = maxf(rate, 0.0) * 0.55 * force + 0.18 * (1.0 - force)
	model.breath = 0.035 * sin(_time * 4.2) if seated else 0.0
	model.steer = clampf(-_vel.y * 0.05, -0.3, 0.3) * (0.0 if seated else 1.0) + brake * 0.5 + _sink.x * 5.0
	var give: float = _sink.to(0.0, 26.0, delta, 0.4)
	model.position.y = clampf(give, -0.03, 0.03) - stroke * 0.016 * force * spread * (1.0 - folded)
	model.rotation.x = brake * 0.8 + (0.05 * sin(_time * 1.9) + _beak[1].x * 0.15 if seated and mode == Mode.PERCH else 0.0) * (1.0 - folded)
	model.pose(wing * minf(spread, 1.0), spread, folded, Vector2(_beak[0].x, _beak[1].x), _jaw, 0.10 + 0.25 * spread + 0.35 * brake + absf(_bank) * 0.2, maxf(1.0 if seated and mode == Mode.PERCH else 0.0, brake))


func _keep_clear(p: Node3D) -> void:
	## Out of the way when the camera comes close.
	if p.camera == null or p.camera.cam == null:
		return
	var eye: Vector3 = p.camera.cam.global_position
	var d: float = eye.distance_to(global_position)
	model.visible = d > 0.9
	var ahead: Vector3 = -p.camera.cam.global_basis.z
	var to: Vector3 = global_position - eye
	if mode == Mode.FLY and d < 3.2 and to.normalized().dot(ahead) > 0.93:
		_side = -1.0 if to.dot(p.camera.cam.global_basis.x) < 0.0 else 1.0
		global_position += p.camera.cam.global_basis.x * _side * 0.03
