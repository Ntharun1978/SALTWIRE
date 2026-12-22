class_name Scanner
extends Creature
## A glass ray. It draws the whole area it is about to look at, then sweeps a striped cone through it.
## Cover, shade or a returned pulse puts it on the ground for four seconds.

var ring: ThreadRing
var _model: ScannerModel
var _area: FloorMark
var _cone: FloorMark
var _dir: Vector3 = Vector3.FORWARD
var _side: float = 1.0
var _circle: float = 1.0
var _grounded: bool = false
var _sent: bool = false


func _make_body() -> Node3D:
	tell_s = float(spec["tell_s"])
	_area = FloorMark.make("fan", Vector2.ONE * float(tune["reach_m"]) * 2.0)
	_area.param("arc", deg_to_rad(float(tune["sweep_deg"]) + float(tune["arc_deg"])) / 2.0)
	_cone = FloorMark.make("fan", Vector2.ONE * float(tune["reach_m"]) * 2.0)
	_cone.param("arc", deg_to_rad(float(tune["arc_deg"])) / 2.0)
	add_child(_area)
	add_child(_cone)
	_circle = 1.0 if get_instance_id() % 2 else -1.0
	ring = ThreadRing.make("SCAN_%d" % get_instance_id(), "signal", ["MIRROR_" + camp], "ring")
	ring.is_source = true
	ring.enabled = func() -> bool: return state in [State.APPROACH, State.TELL, State.ACT, State.RECOVER]
	add_child(ring)
	Events.pulse_returned.connect(_on_pulse)
	_model = ScannerModel.new()
	return _model


func hit_radius() -> float:
	return 1.1


func _exposed_length() -> float:
	return float(tune["grounded_s"] if _grounded else tune["settle_s"])


func _approach(to: Vector3, delta: float) -> void:
	## Drifts in a slow circle just inside its reach.
	_face(to, delta, 4.0)
	var gap: float = to.length()
	var want: float = clampf(gap - float(tune["keep_m"]), -1.0, 1.0)
	_move((to.normalized() * want + to.normalized().cross(Vector3.UP) * 0.45 * _circle) * float(tune["glide"]), delta)
	if gap < float(tune["reach_m"]) - 0.6 and _rest <= 0.0 and director.ask_turn(self, tell_length()):
		_go(State.TELL)


func _entered(next: State) -> void:
	_area.visible = false
	_cone.visible = false
	_model.show_beam(null)
	match next:
		State.TELL:
			_grounded = false
			_sent = false
			_side = -_side
			Audio.play("scanner_trace", global_position)
		State.EXPOSED:
			if _grounded:
				Audio.play("clasp_open", global_position)
		State.RELEASED: _circle = -_circle


func _tell(to: Vector3, delta: float) -> void:
	var t: float = time / tell_length()
	if t < float(tune["aim_lock"]) and to.length() > 0.1:
		_dir = to.normalized()
	_face(_dir, delta, 12.0)
	_move(Vector3.ZERO, delta)
	_area.show_at(global_position, atan2(-_dir.x, -_dir.z), t)
	if t >= 1.0:
		_go(State.ACT)


func looking() -> Vector3:
	## The middle of the cone right now.
	var half: float = deg_to_rad(float(tune["sweep_deg"])) / 2.0
	return _dir.rotated(Vector3.UP, lerpf(-half, half, clampf(time / float(tune["sweep_s"]), 0.0, 1.0)) * _side)


func _act(delta: float) -> void:
	_move(Vector3.ZERO, delta)
	var look: Vector3 = looking()
	_face(look, delta, 20.0)
	_area.show_at(global_position, atan2(-_dir.x, -_dir.z), 0.0)
	_cone.show_at(global_position, atan2(-look.x, -look.z), 1.0)
	_model.show_beam(global_position + look * float(tune["reach_m"]) * 0.72)
	if not _sent:
		_sent = true
		var link: SignalLink = world.player.thread.link_from(ring.ring_id)
		if link != null:
			link.send()
	var p: Player = world.player
	var to: Vector3 = Geo.flat(p.global_position - global_position)
	if to.length() < float(tune["reach_m"]) and to.length() > 0.3 and rad_to_deg(look.angle_to(to)) < float(tune["arc_deg"]) / 2.0 and absf(p.global_position.y - global_position.y) < 3.0:
		if hidden(p.global_position):
			_ground()
			return
		p.combat.hurt_field(delta)
	if time >= float(tune["sweep_s"]) and world.player.thread.link_from(ring.ring_id) == null:
		_go(State.EXPOSED)


func hidden(at: Vector3) -> bool:
	## Behind something solid, or in the shade.
	if ShadeCorridor.covers(get_tree(), at):
		return true
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_model.lens_point(), at + Vector3.UP * 0.9, 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _ground() -> void:
	_grounded = true
	_go(State.EXPOSED)


func _on_pulse(id: String) -> void:
	if id == "MIRROR_" + camp and _sent and state in [State.ACT, State.RECOVER, State.EXPOSED, State.APPROACH] and not _grounded:
		_ground()


func _pose(delta: float) -> void:
	_model.pose(State.keys()[state], time, tell_length(), Geo.flat(velocity).length(), delta)
