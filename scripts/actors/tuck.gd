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
var _spread: float = 1.0
var _folded: float = 0.0
var _jaw: float = 0.0
var _chirp: float = 0.0
var _beak: Vector2 = Vector2.ZERO
var _rest: float = 0.0
var _hop: float = 0.0
var _bank: float = 0.0
var _side: float = -1.0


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
	at.origin = at * Vector3(-0.150, 0.176, 0.030)
	at.basis = Basis(Vector3.UP, body.global_rotation.y + 0.55)
	at.origin.y += 0.078
	return at


func _sit(p: Node3D, delta: float) -> void:
	var seat: Transform3D = _seat(p)
	var far: float = global_position.distance_to(seat.origin)
	_hop = move_toward(_hop, 1.0, delta / (0.30 if mode == Mode.FOLD else 0.8))
	if far > 3.0:
		_chase(seat.origin, SPEED * 1.6, delta)
		return
	# Glide in, then ride along exactly.
	var k: float = 1.0 if _hop >= 1.0 and far < 0.12 else 1.0 - exp(-lerpf(3.0, 22.0, _hop) * delta)
	var arc: Vector3 = Vector3(0, minf(far * 0.25, 0.3) * (1.0 - _hop), 0)
	global_position = global_position.lerp(seat.origin + arc, k)
	_vel = p.velocity
	var turn: Basis = seat.basis.orthonormalized()
	global_basis = Basis(global_basis.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), k))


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
	var turned: float = lerp_angle(yaw, aim, 1.0 - exp(-7.0 * delta))
	_bank = lerpf(_bank, clampf(angle_difference(yaw, turned) / maxf(delta, 0.001) * 0.16, -0.9, 0.9), 1.0 - exp(-6.0 * delta))
	var climb: float = clampf(_vel.y * 0.10, -0.6, 0.5) - clampf(flat.length() * 0.012, 0.0, 0.12)
	global_rotation = Vector3(lerpf(global_rotation.x if absf(global_rotation.x) < 1.2 else 0.0, climb, 1.0 - exp(-8.0 * delta)), turned, _bank)
	# Beats hard when climbing or speeding up, otherwise glides between short bursts.
	var effort: float = clampf(_vel.y * 0.6 + (_vel - before).length() / maxf(delta, 0.001) * 0.06, 0.0, 1.0)
	var burst: float = smoothstep(0.1, 0.5, sin(_time * 1.35))
	_beat = lerpf(_beat, maxf(effort, burst * 0.75 if flat.length() > 1.0 else 0.8), 1.0 - exp(-6.0 * delta))


func _animate(p: Node3D, delta: float) -> void:
	var seated: bool = mode in [Mode.PERCH, Mode.FOLD] and global_position.distance_to(_seat(p).origin) < 0.25
	_flap += delta * lerpf(10.0, 24.0, _beat)
	_spread = move_toward(_spread, 0.0 if seated else 1.0, delta / 0.22)
	_folded = move_toward(_folded, 1.0 if mode == Mode.FOLD and seated else 0.0, delta / 0.16)
	_chirp = maxf(_chirp - delta, 0.0)
	_jaw = absf(sin(_chirp * 21.0)) if _chirp > 0.0 else 0.0
	var want: Vector2 = Vector2(0.6 * sin(_time * 0.8) * signf(sin(_time * 2.3)), 0.12 * sin(_time * 1.1)) if seated else Vector2.ZERO
	if _goal_look is Vector3:
		var at: Vector3 = global_basis.inverse() * ((_goal_look as Vector3) - global_position)
		want = Vector2(clampf(atan2(-at.x, -at.z), -1.3, 1.3), clampf(atan2(at.y, Vector2(at.x, at.z).length()), -0.6, 0.6))
	# Small quick turns, like a bird.
	_beak = _beak.lerp(want, 1.0 - exp(-16.0 * delta))
	var wing: float = sin(_flap) * 0.75 * _beat + 0.16 * (1.0 - _beat) + 0.05
	model.pose(wing * _spread, _spread, _folded, _beak, _jaw, 0.10 + 0.25 * _spread, 1.0 if seated and mode == Mode.PERCH else 0.0)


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
