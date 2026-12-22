class_name Drummer
extends Creature
## A barrel on legs. Two mallets go up, then a ring runs over the ground. Jump it or dodge through it.
## A beat that meets nobody breaks its rhythm, and the lid flies open.

var _ring: FloorMark
var _warn: FloorMark
var _reach: float = 0.0
var _passed: bool = false
var _hit: bool = false
var _model: DrummerModel


func _make_body() -> Node3D:
	tell_s = float(spec["tell_s"])
	var size: Vector2 = Vector2.ONE * float(tune["ring_m"]) * 2.0
	_warn = FloorMark.make("circle", Vector2.ONE * 3.2)
	_ring = FloorMark.make("ring", size)
	add_child(_warn)
	add_child(_ring)
	_model = DrummerModel.new()
	return _model


func hit_radius() -> float:
	return 0.8


func clasp_point() -> Vector3:
	return global_position + Vector3.UP * 1.1


func _exposed_length() -> float:
	return float(tune["exposed_s"])


func _approach(to: Vector3, delta: float) -> void:
	_face(to, delta)
	var gap: float = to.length()
	var speed: float = float(tune["walk"]) if gap > float(tune["beat_from_m"]) else 0.0
	_move(to.normalized() * speed, delta)
	if gap < float(tune["beat_from_m"]) + 0.6 and _rest <= 0.0 and director.ask_turn(self, tell_length()):
		_go(State.TELL)


func _entered(next: State) -> void:
	_warn.visible = false
	_ring.visible = false
	if next == State.TELL:
		Audio.play("drum_mallet", global_position)
	elif next == State.ACT:
		_reach = 0.3
		_passed = false
		_hit = false
		Audio.play("drum_ring", global_position)


func _tell(to: Vector3, delta: float) -> void:
	_face(to, delta)
	_move(Vector3.ZERO, delta)
	# The skin of the drum fills up, and a thin line shows how far the beat will carry.
	_warn.show_at(global_position, 0.0, time / tell_length())
	_ring.show_at(global_position)
	_ring.param("width", 0.012)
	_ring.param("radius", 0.985)
	if time >= tell_length():
		_go(State.ACT)


func _act(delta: float) -> void:
	_move(Vector3.ZERO, delta)
	_reach += float(tune["ring_speed"]) * delta
	_ring.show_at(global_position)
	_ring.param("width", 0.05)
	_ring.param("radius", _reach / float(tune["ring_m"]))
	var p: Player = world.player
	var gap: float = Geo.flat_distance(p.global_position, global_position)
	if not _passed and _reach > gap - 0.35:
		var low: bool = p.global_position.y - world.ground_height(p.global_position) < 0.35 and absf(p.global_position.y - global_position.y) < 1.2
		if low and gap < float(tune["ring_m"]):
			_hit = p.combat.hurt(spec["damage"]) or _hit
		_passed = _hit or _reach > gap + 0.35
	if _reach >= float(tune["ring_m"]):
		_go(State.RECOVER if _hit else State.EXPOSED)


func _pose(delta: float) -> void:
	_model.pose(State.keys()[state], time, tell_length(), Geo.flat(velocity).length(), delta)
