class_name QuayFerry
extends Node3D
## Ending A. The new ferry keeps a timetable at the Quay. Iri may ride it or let it go.

enum Leg {MOORED, OUT, AWAY, BACK}

const PATH: Array = [[-53.4, 6.0], [-66.0, 4.0], [-88.0, 22.0], [-112.0, 96.0]]
const MOORED_S: float = 40.0
const SAIL_S: float = 16.0
const AWAY_S: float = 25.0

var world: Node
var leg: Leg = Leg.MOORED
var time: float = 0.0
var riding: bool = false
var _curve: Curve3D = Curve3D.new()
var _model: FerryModel
var _clock: float = 0.0


func _ready() -> void:
	for p: Array in PATH:
		_curve.add_point(Geo.to_world(p[0], p[1], 0), Vector3.ZERO if p == PATH[0] else Vector3(6, 0, 0), Vector3(-6, 0, 0))
	_model = FerryModel.new()
	add_child(_model)
	var board: Interactable = Interactable.make("step_ferry", 4.6, ride, func() -> bool: return leg == Leg.MOORED and not riding and world.boss == null)
	board.height = 3.0
	add_child(board)
	_place(0.0)


func _place(v: float) -> void:
	var far: float = v * _curve.get_baked_length()
	global_position = _curve.sample_baked(far)
	var ahead: Vector3 = _curve.sample_baked(minf(far + 1.0, _curve.get_baked_length())) - _curve.sample_baked(maxf(far - 1.0, 0.0))
	rotation.y = atan2(-ahead.x, -ahead.z) + (PI if leg == Leg.BACK and v > 0.12 else 0.0)


func deck() -> Vector3:
	return global_position + Vector3.UP * 0.62


func ride() -> void:
	riding = true
	world.player.thread.retract_empty()
	world.player.set_state(Player.State.TALK)
	_next(Leg.OUT)


func _next(to: Leg) -> void:
	leg = to
	time = 0.0
	visible = to != Leg.AWAY
	if to == Leg.OUT:
		Audio.play("boat_whistle", global_position)


func _physics_process(delta: float) -> void:
	_clock += delta
	time += delta
	_model.position.y = 0.05 * sin(_clock * 1.2)
	_model.rotation.z = 0.02 * sin(_clock * 0.9)
	match leg:
		Leg.MOORED:
			if time > MOORED_S:
				_next(Leg.OUT)
		Leg.OUT:
			_place(smoothstep(0.0, 1.0, time / SAIL_S))
			if time >= SAIL_S:
				_next(Leg.AWAY)
				if riding:
					_land()
		Leg.AWAY:
			if time > AWAY_S:
				_next(Leg.BACK)
		Leg.BACK:
			_place(1.0 - smoothstep(0.0, 1.0, time / SAIL_S))
			if time >= SAIL_S:
				_next(Leg.MOORED)
				_place(0.0)
	if riding:
		world.player.global_position = deck()
		world.player.yaw = rotation.y


func _land() -> void:
	## Bellwake if its dock is there, otherwise a round trip.
	await App.travel_cover(true)
	riding = false
	if not is_inside_tree():
		return
	if await world.ensure_region("E"):
		world.arrive(Data.point("bellwake", "DOCK"), 0.0, "E")
	else:
		world.arrive(Data.point("quay", "DOCK"), 0.0, "H")
	world.player.set_state(Player.State.GROUND)
	await App.travel_cover(false)
