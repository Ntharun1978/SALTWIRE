class_name Knot
extends Creature
## An animated coil under a patterned grate. A rising spiral warns of a snare.
## Moving out avoids it. Striking the loop frees Iri.

var _spiral: FloorMark
var _model: KnotModel
var _caught: bool = false


func _make_body() -> Node3D:
	tell_s = float(spec["tell_s"])
	_spiral = FloorMark.make("spiral", Vector2.ONE * float(tune["reach_m"]) * 2.0)
	add_child(_spiral)
	_model = KnotModel.new()
	return _model


func hit_radius() -> float:
	return 1.2


func _exposed_length() -> float:
	return float(tune["exposed_s"])


func _approach(to: Vector3, delta: float) -> void:
	_face(to, delta)
	_move(Vector3.ZERO, delta)
	if to.length() < float(tune["reach_m"]) - 0.4 and _rest <= 0.0 and director.ask_turn(self, tell_length()):
		_go(State.TELL)


func _entered(next: State) -> void:
	_spiral.visible = false
	_caught = false
	if next == State.TELL:
		Audio.play("tell_knot", global_position)


func _tell(_to: Vector3, delta: float) -> void:
	_move(Vector3.ZERO, delta)
	_spiral.show_at(global_position, 0.0, time / tell_length())
	if time >= tell_length():
		_go(State.ACT)


func _act(delta: float) -> void:
	_spiral.show_at(global_position, 0.0, 1.0)
	var p: Player = world.player
	var to: Vector3 = Geo.flat(p.global_position - global_position)
	if time < delta * 2.0 and to.length() < float(tune["reach_m"]) and absf(p.global_position.y - global_position.y) < 1.0 and not p.combat.is_protected():
		_caught = true
	if _caught:
		p.combat.hurt_field(delta)
		if to.length() > 1.6:
			p.global_position -= to.normalized() * minf(to.length() - 1.6, 5.0 * delta)
	if time >= float(tune["snare_s"]):
		_go(State.EXPOSED)


func _on_clink() -> void:
	if state == State.ACT:
		_go(State.EXPOSED)
		Audio.play("clasp_open", global_position)
	else:
		super()


func _pose(delta: float) -> void:
	_model.pose(State.keys()[state], time, tell_length(), delta)
