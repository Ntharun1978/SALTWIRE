class_name Skiff
extends CharacterBody3D
## Iri's boat. Push at 9 m/s, hold sail for 16, release to coast. It can never be damaged or lost.

var world: Node = null
var rider: Player = null
var feel: Dictionary = Data.file("feel_r1")["skiff"]
var heading_speed: float = 0.0
var berth: Dictionary = {}
var fog_push: float = 0.0
var _bob: float = 0.0
var _model: Node3D
var _landing: Variant = null
var _hail: Interactable = null
var _board: Interactable
var _stuck: float = 0.0
## The press that boards must not also land.
var _aboard: float = 0.0


func _init() -> void:
	name = "Skiff"
	collision_layer = 0
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING


func _ready() -> void:
	var s: CollisionShape3D = CollisionShape3D.new()
	var c: SphereShape3D = SphereShape3D.new()
	c.radius = feel["hull_radius"]
	s.shape = c
	s.position.y = c.radius - float(feel["draught_m"])
	add_child(s)
	_model = SkiffModel.new()
	add_child(_model)
	_board = Interactable.make("step_board", float(feel["board_m"]), board, func() -> bool: return rider == null and QuestBook.has_grant("skiff"))
	_board.height = 3.5
	_board.priority = 1
	add_child(_board)


func board() -> void:
	rider = world.player
	_aboard = 0.0
	rider.enter_skiff(self)
	rider.camera.yaw = rotation.y
	Audio.play("step_wood", global_position)


func speed() -> float:
	return absf(heading_speed)


func step_label() -> String:
	if _hail != null:
		return Data.text(_hail.label_key)
	return Data.text("step_land") if _landing != null else ""


func _physics_process(delta: float) -> void:
	_bob += delta
	_model.position.y = sin(_bob * 1.3) * 0.07
	_model.rotation.z = sin(_bob * 0.9) * 0.025
	if rider != null:
		_steer(delta)
	elif speed() > 0.05:
		heading_speed = move_toward(heading_speed, 0.0, float(feel["coast_drag"]) * 2.0 * delta)
		_move(delta)
	if rider != null:
		rider.global_position = _model.to_global(Vector3(0, 0.42, 0.9))
		rider.yaw = rotation.y
		rider.visual.rotation.y = rotation.y
		rider.velocity = Geo.yaw_dir(rotation.y) * heading_speed
		_aboard += delta
		_landing = _find_landing() if _aboard > 0.4 else null
		_hail = _find_hail() if _aboard > 0.4 else null
		if Input.is_action_just_pressed("step"):
			if _hail != null:
				_hail.use(rider)
			elif _landing != null:
				land()
	_model.set_sail(1.0 if rider != null and heading_speed > float(Data.tune("skiff", "push")) + 0.5 else (0.45 if rider != null else 0.0), heading_speed)


func _steer(delta: float) -> void:
	var wish: Vector3 = rider.wish_dir() if not Dialogue.is_blocking() else Vector3.ZERO
	var sailing: bool = Input.is_action_pressed("strike") and not Dialogue.is_blocking()
	var braking: bool = Input.is_action_pressed("dodge") or Dialogue.is_blocking()
	var top: float = float(Data.tune("skiff", "push"))
	if sailing:
		top = float(Data.tune("skiff", "sail")) * QuestBook.fitting_value("skiff_speed_mult", 1.0)
	var turn: float = deg_to_rad(float(feel["turn_deg_per_s"])) * QuestBook.fitting_value("skiff_turn_mult", 1.0)
	var stop: float = QuestBook.fitting_value("skiff_stop_mult", 1.0)
	if wish.length() > 0.15:
		var diff: float = angle_difference(rotation.y, atan2(-wish.x, -wish.z))
		rotation.y += clampf(diff, -turn * delta, turn * delta)
	if braking:
		heading_speed = move_toward(heading_speed, 0.0, float(feel["brake"]) / stop * delta)
	elif sailing or wish.length() > 0.15:
		var want: float = top * (1.0 if sailing else wish.length())
		var rate: float = float(feel["sail_accel"] if sailing else feel["accel"])
		heading_speed = move_toward(heading_speed, want, (rate if want > heading_speed else float(feel["coast_drag"])) * delta)
	else:
		heading_speed = move_toward(heading_speed, 0.0, float(feel["coast_drag"]) / stop * delta)
	_turn_back_at_fog(delta)
	_align_to_dock(delta)
	_move(delta)


func _turn_back_at_fog(delta: float) -> void:
	## Past the edge of Release 1 the fog turns the skiff around gently.
	var home: Vector3 = world.fog_return(global_position)
	fog_push = move_toward(fog_push, 0.0 if home == Vector3.ZERO else 1.0, delta * 0.8)
	if home != Vector3.ZERO:
		var diff: float = angle_difference(rotation.y, atan2(-home.x, -home.z))
		rotation.y += clampf(diff, -1.6 * delta, 1.6 * delta)
		if absf(diff) > 1.2:
			heading_speed = move_toward(heading_speed, 5.0, 12.0 * delta)


func _align_to_dock(delta: float) -> void:
	## Slides into a berth at low speed.
	if heading_speed > float(feel["dock_speed_max"]) or Input.is_action_pressed("strike") or rider.wish_dir().length() > 0.5:
		return
	for b: Dictionary in world.berths():
		var to: Vector3 = Geo.flat(b["pos"] - global_position)
		if to.length() < float(Data.tune("skiff", "dock_align_m")):
			global_position += to * minf(1.0, 1.6 * delta)
			rotation.y = lerp_angle(rotation.y, b["yaw"], minf(1.0, 2.0 * delta))
			heading_speed = move_toward(heading_speed, 0.0, 6.0 * delta)


func _move(delta: float) -> void:
	velocity = Geo.yaw_dir(rotation.y) * heading_speed
	var before: Vector3 = global_position
	move_and_slide()
	global_position.y = 0.0
	var ground: float = world.ground_height(global_position)
	if ground > -float(feel["draught_m"]) * 0.6:
		global_position = Vector3(before.x, 0, before.z)
		heading_speed = minf(heading_speed, 1.0)
		# Nose back towards deeper water, so running aground never traps the boat.
		var downhill: Vector3 = _deeper(global_position)
		global_position += downhill * 2.0 * delta
	if heading_speed > 2.0 and Geo.flat_distance(before, global_position) < heading_speed * delta * 0.25:
		heading_speed = move_toward(heading_speed, 1.0, 20.0 * delta)
		_stuck += delta
	else:
		_stuck = 0.0


func _deeper(at: Vector3) -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var low: float = world.ground_height(at)
	for i: int in 12:
		var d: Vector3 = Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0))
		var h: float = world.ground_height(at + d * 3.0)
		if h < low:
			low = h
			best = d
	return best


func _find_hail() -> Interactable:
	## The nearest thing that can be answered from the boat.
	var best: Interactable = null
	for i: Interactable in get_tree().get_nodes_in_group("interact"):
		if i.afloat and i.is_usable() and Geo.flat_distance(i.global_position, global_position) < (i.radius if best == null else Geo.flat_distance(best.global_position, global_position)):
			best = i
	return best


func _find_landing() -> Variant:
	## A dock step or dry, gentle ground close by.
	if heading_speed > float(feel["dock_speed_max"]) + 1.0:
		return null
	for b: Dictionary in world.berths():
		if Geo.flat_distance(b["pos"], global_position) < float(Data.tune("skiff", "dock_align_m")) + 1.0:
			return b["step"]
	for r: float in [2.5, 4.0, 5.5, float(feel["land_reach_m"])]:
		for i: int in 8:
			var a: float = rotation.y + (0.0 if i == 0 else ceilf(i / 2.0) * (PI / 4.0) * (1.0 if i % 2 == 0 else -1.0))
			var at: Vector3 = global_position + Geo.yaw_dir(a) * r
			var spot: Variant = world.dry_spot(at)
			if spot != null and spot.y < 2.4:
				return spot
	return null


func land() -> void:
	if _landing == null:
		return
	var who: Player = rider
	var to: Vector3 = _landing
	heading_speed = 0.0
	rider = null
	who.leave_skiff()
	who.global_position = to + Vector3.UP * 0.05
	who.velocity = Vector3.ZERO
	who.yaw = Geo.yaw_to(global_position, to)
	who.camera.snap_behind()
	_landing = null
	world.on_landed()


func moor(at: Vector3, face_yaw: float) -> void:
	if rider != null:
		rider.leave_skiff()
	global_position = Vector3(at.x, 0, at.z)
	rotation.y = face_yaw
	heading_speed = 0.0
	reset_physics_interpolation()
