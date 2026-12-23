class_name CameraRig
extends Node3D
## Third-person arm. Orbits by touch, eases behind travel, shortens at walls, frames a locked target by itself.

var player: Player
var cam: Camera3D
var yaw: float = 0.0
var pitch: float = 0.0
var feel: Dictionary = Data.file("feel_r1")["camera"]
## A cutscene shot: {from, look} in world space, or empty.
var shot: Dictionary = {}
var _arm: float = 4.8
var _back: float = 4.8
var _since_look: float = 99.0
var _pivot: Vector3 = Vector3.ZERO
var _shake: float = 0.0
var _probe: SphereShape3D = SphereShape3D.new()
var _shot_blend: float = 0.0
var _fov: float = 60.0
var _shot_fov: float = 60.0


func _ready() -> void:
	process_physics_priority = 10
	cam = Camera3D.new()
	cam.fov = Data.tune("camera", "fov_deg")
	cam.near = 0.12
	cam.far = 1600.0
	add_child(cam)
	cam.make_current()
	_probe.radius = feel["wall_radius"]
	pitch = default_pitch()
	Events.shake.connect(func(s: float) -> void:
		if Settings.get_value("camera_shake") and not Settings.get_value("reduced_motion"):
			_shake = maxf(_shake, s))


func default_pitch() -> float:
	return atan2(float(Data.tune("camera", "up")) - float(feel["pivot_up"]), float(Data.tune("camera", "back")))


func snap_behind() -> void:
	yaw = player.facing()
	pitch = default_pitch()
	_since_look = 99.0
	_pivot = _want_pivot()
	_back = Data.tune("camera", "back")
	_arm = _back
	_apply(0.0)


func subject() -> Node3D:
	## The enemy the camera frames: a locked one, or any active boss.
	if player.combat.lock != null and is_instance_valid(player.combat.lock):
		return player.combat.lock
	var b: Node3D = player.world.boss
	return b if b != null and is_instance_valid(b) and b.wants_framing() else null


func _want_pivot() -> Vector3:
	return player.global_position + Vector3.UP * (float(feel["pivot_up"]) + (0.6 if player.skiff != null else 0.0))


func _physics_process(delta: float) -> void:
	var look: Vector2 = Look.take()
	var stick: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	look += stick * float(feel["stick_deg_per_s"]) * delta
	if player.thread.is_previewing():
		player.thread.steer(look)
		look = Vector2.ZERO
	look *= Vector2(Settings.get_value("sens_x"), Settings.get_value("sens_y"))
	if Settings.get_value("invert_y"):
		look.y = -look.y
	_since_look = 0.0 if look.length() > 0.02 else _since_look + delta
	yaw = wrapf(yaw - deg_to_rad(look.x), -PI, PI)
	pitch = clampf(pitch + deg_to_rad(look.y), deg_to_rad(feel["pitch_min"]), deg_to_rad(feel["pitch_max"]))
	var target: Node3D = subject()
	if target != null and Data.tune("camera", "auto_frame_on_lock"):
		_frame(target, delta)
	else:
		_follow(delta)
	_apply(delta)


func _follow(delta: float) -> void:
	var want_back: float = Data.tune("camera", "back")
	var fov: float = Data.tune("camera", "fov_deg")
	# Only while she is being steered: the view must not swing on while she slows to a stop.
	var moving: bool = Geo.flat(player.velocity).length() > 1.0 and player.wish_dir() != Vector3.ZERO
	if player.skiff != null:
		want_back = feel["skiff_back"]
		fov = feel["skiff_fov"]
		moving = player.skiff.speed() > 1.0
	elif player.world.in_combat():
		want_back = feel["group_back"]
	_fov = lerpf(_fov, fov, 1.0 - exp(-3.0 * delta))
	_back = lerpf(_back, want_back, 1.0 - exp(-3.0 * delta))
	if Settings.get_value("auto_centre") and _since_look > float(Data.tune("camera", "recentre_s")) and moving:
		var behind: float = player.facing()
		var diff: float = absf(angle_difference(yaw, behind))
		# Running straight at the camera should not spin it around.
		if diff < 2.4:
			yaw = lerp_angle(yaw, behind, 1.0 - exp(-float(feel["yaw_ease"]) * 0.6 * delta))
		var rest: float = default_pitch() + (0.18 if player.skiff != null else 0.0)
		pitch = lerpf(pitch, rest, 1.0 - exp(-1.2 * delta))
	_pivot = _pivot.lerp(_want_pivot(), 1.0 - exp(-float(feel["follow_ease"]) * delta))


func _frame(target: Node3D, delta: float) -> void:
	## Keeps Iri low in the picture and the target above her, whatever the player does.
	var big: bool = target.is_in_group("boss")
	var aim: Vector3 = target.frame_point()
	var to: Vector3 = Geo.flat(aim - player.global_position)
	if to.length() > 1.5 and _since_look > 0.6:
		yaw = lerp_angle(yaw, atan2(-to.x, -to.z), 1.0 - exp(-5.0 * delta))
	var want: float = float(feel["boss_back"] if big else feel["lock_back"])
	var up: float = float(feel["boss_up"] if big else feel["lock_up"])
	_back = lerpf(_back, want, 1.0 - exp(-3.0 * delta))
	var rise: float = atan2(up - 1.4, want)
	# Look up a little at tall targets that stand close.
	var tall: float = atan2(aim.y - player.global_position.y - 3.0, maxf(to.length() + want, 4.0))
	pitch = lerpf(pitch, rise - clampf(tall, 0.0, 0.35), 1.0 - exp(-4.0 * delta))
	var mid: Vector3 = _want_pivot() + to.limit_length(4.0) * 0.35
	_pivot = _pivot.lerp(mid, 1.0 - exp(-8.0 * delta))


func _apply(delta: float) -> void:
	var dir: Vector3 = Basis.from_euler(Vector3(-pitch, yaw, 0)) * Vector3.BACK
	var free: float = _clear_distance(_pivot, dir, _back)
	_arm = free if free < _arm else minf(free, _arm + float(feel["arm_out_speed"]) * maxf(delta, 0.0001)) if delta > 0.0 else free
	var pos: Vector3 = _pivot + dir * _arm
	var goal: Transform3D = Transform3D(Basis.from_euler(Vector3(-pitch, yaw, 0)), pos)
	_shot_blend = move_toward(_shot_blend, 0.0 if shot.is_empty() else 1.0, delta * 1.6)
	if not shot.is_empty():
		_shot_fov = shot.get("fov", _fov)
		set_meta("last_shot", Transform3D(Basis.looking_at(shot["look"] - shot["from"]), shot["from"]))
	if _shot_blend > 0.0 and has_meta("last_shot"):
		goal = goal.interpolate_with(get_meta("last_shot"), smoothstep(0.0, 1.0, _shot_blend))
	cam.fov = lerpf(_fov, _shot_fov, smoothstep(0.0, 1.0, _shot_blend))
	global_transform = goal
	_shake = maxf(_shake - delta * 1.2, 0.0)
	cam.h_offset = randf_range(-1, 1) * _shake * 0.25
	cam.v_offset = randf_range(-1, 1) * _shake * 0.25


func _clear_distance(from: Vector3, dir: Vector3, length: float) -> float:
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = _probe
	q.collision_mask = 1 | Solids.CAMERA_ONLY
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = dir * length
	var hit: PackedFloat32Array = get_world_3d().direct_space_state.cast_motion(q)
	var free: float = length * (hit[0] if hit.size() > 0 else 1.0)
	# Stay above the water.
	if dir.y * free + from.y < 0.4 and dir.y < 0.0:
		free = minf(free, maxf((from.y - 0.4) / -dir.y, 0.2))
	return maxf(free, 0.05)
