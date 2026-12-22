class_name Repeater
extends Creature
## A kite that repeats the last attack it saw, once, 1.6 s later and in the same place.
## It also copies Iri's own swing. Cutting its ground tie cancels the copy and brings it down.

var _model: RepeaterModel
var _lanes: Array[FloorMark] = []
var _rings: Array[FloorMark] = []
var _is_lane: bool = false
var _at: Vector3
var _dir: Vector3 = Vector3.FORWARD
var _seen: Dictionary = {}
var _hit: bool = false


func _make_body() -> Node3D:
	tell_s = float(spec["tell_s"])
	for grow: float in [0.0, 0.7]:
		var m: FloorMark = FloorMark.make("lane", Vector2(float(tune["lane_w_m"]) + grow, float(tune["lane_m"]) + grow))
		add_child(m)
		_lanes.append(m)
		var r: FloorMark = FloorMark.make("circle", Vector2.ONE * (float(tune["ring_r_m"]) * 2.0 + grow))
		add_child(r)
		_rings.append(r)
	_model = RepeaterModel.new()
	return _model


func _approach(to: Vector3, delta: float) -> void:
	_face(to, delta)
	var gap: float = to.length()
	var pull: float = 1.0 if gap > float(tune["far_m"]) else (-0.7 if gap < float(tune["near_m"]) else 0.0)
	_move(to.normalized() * float(tune["drift"]) * pull, delta)
	if _rest <= 0.0 and _listen() and director.ask_turn(self, tell_length()):
		_go(State.TELL)


func _listen() -> bool:
	## Anything that strikes nearby is worth repeating. A copy is never copied.
	var ear: float = float(tune["hears_m"])
	for c: Variant in director.creatures:
		if not is_instance_valid(c) or c is Repeater or c.global_position.distance_to(global_position) > ear:
			continue
		var fresh: bool = c.state == State.ACT and not _seen.get(c.get_instance_id(), false)
		_seen[c.get_instance_id()] = c.state == State.ACT
		if fresh:
			_is_lane = c is Nipper
			_dir = Geo.yaw_dir(c.yaw)
			_at = c.global_position if _is_lane else world.player.global_position
			return true
	var p: Player = world.player
	var swings: bool = p.state == Player.State.STRIKE
	var new_swing: bool = swings and not _seen.get("iri", false)
	_seen["iri"] = swings
	if new_swing and p.global_position.distance_to(global_position) < ear:
		_is_lane = false
		_at = p.global_position + Geo.yaw_dir(p.yaw) * 1.2
		return true
	return false


func _entered(next: State) -> void:
	for m: FloorMark in _lanes + _rings:
		m.visible = false
	if next == State.TELL:
		Audio.play("tell_echo", global_position)
	elif next == State.ACT:
		_hit = false


func _tell(_to: Vector3, delta: float) -> void:
	_move(Vector3.ZERO, delta)
	_draw_marks(time / tell_length())
	if time >= tell_length():
		_go(State.ACT)


func _draw_marks(fill: float) -> void:
	for i: int in 2:
		if _is_lane:
			_lanes[i].show_at(_at + _dir * float(tune["lane_m"]) / 2.0, atan2(-_dir.x, -_dir.z), fill if i == 0 else 0.0)
		else:
			_rings[i].show_at(_at, 0.0, fill if i == 0 else 0.0)


func covers(at: Vector3) -> bool:
	var off: Vector3 = Geo.flat(at - _at)
	if absf(at.y - _at.y) > 1.4:
		return false
	if not _is_lane:
		return off.length() < float(tune["ring_r_m"])
	var along: float = off.dot(_dir)
	return along > 0.0 and along < float(tune["lane_m"]) and (off - _dir * along).length() < float(tune["lane_w_m"]) / 2.0 + 0.1


func _act(delta: float) -> void:
	_move(Vector3.ZERO, delta)
	if not _hit and covers(world.player.global_position):
		_hit = world.player.combat.hurt(spec["damage"])
	if time >= float(tune["act_s"]):
		_go(State.RECOVER)


func _on_clink() -> void:
	## A strike at the peg cuts the tie, whatever it was about to say.
	Audio.play("thread_fail", global_position)
	_go(State.EXPOSED)


func _exposed_length() -> float:
	return float(tune["exposed_s"])


func _pose(delta: float) -> void:
	_model.pose(State.keys()[state], time, tell_length(), delta)
