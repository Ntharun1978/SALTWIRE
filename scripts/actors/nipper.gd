class_name Nipper
extends Creature
## A slate-blue crab with a stapler claw. Three clicks and a dashed lane, then a lunge.

var _lane: FloorMark
var _dir: Vector3 = Vector3.FORWARD
var _from: Vector3
var _hit: bool = false
var _model: NipperModel


func _make_body() -> Node3D:
	tell_s = float(spec["tell_s"])
	_lane = FloorMark.make("lane", Vector2(tune["lane_w_m"], tune["lunge_m"]))
	add_child(_lane)
	_model = NipperModel.new()
	return _model


func _approach(to: Vector3, delta: float) -> void:
	_face(to, delta)
	var gap: float = to.length()
	var speed: float = 0.0
	if gap > float(tune["lunge_from_m"]):
		speed = float(base["walk"])
	elif gap < 3.0:
		speed = -float(base["walk"]) * 0.6
	_move(to.normalized() * speed, delta)
	if gap < float(tune["lunge_from_m"]) + 0.5 and _rest <= 0.0 and director.ask_turn(self, tell_length()):
		_go(State.TELL)


func _entered(next: State) -> void:
	_lane.visible = false
	if next == State.TELL:
		Audio.play("tell_nipper", global_position)
	elif next == State.ACT:
		_from = global_position
		_hit = false


func _tell(to: Vector3, delta: float) -> void:
	var t: float = time / tell_length()
	if t < float(tune["aim_lock"]):
		_dir = to.normalized() if to.length() > 0.1 else _dir
	_face(_dir, delta, 14.0)
	_move(Vector3.ZERO, delta)
	_lane.show_at(global_position + _dir * float(tune["lunge_m"]) / 2.0, atan2(-_dir.x, -_dir.z), t)
	if t >= 1.0:
		_go(State.ACT)


func _act(delta: float) -> void:
	_move(_dir * float(tune["lunge_m"]) / float(tune["lunge_s"]), delta)
	var to: Vector3 = Geo.flat(world.player.global_position - global_position)
	if not _hit and to.length() < 1.0 and absf(world.player.global_position.y - global_position.y) < 1.1:
		_hit = world.player.combat.hurt(spec["damage"])
	if time >= float(tune["lunge_s"]):
		_go(State.EXPOSED)


func _pose(delta: float) -> void:
	_model.pose(State.keys()[state], time, tell_length(), float(tune["lunge_s"]), Geo.flat(velocity).length(), delta)
