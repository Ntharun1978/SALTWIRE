class_name PlayerMove
extends RefCounted
## Walking, jumping, mantling, swimming and climbing.

var p: Player
var feel: Dictionary = Data.file("feel_r1")["move"]
var on_bridge: bool = false
var sprinting: bool = false
var _coyote: float = 0.0
var _buffer: float = 0.0
var _tilt_time: float = 0.0
var _mantle_from: Vector3
var _mantle_to: Vector3
## How far through a climb over an edge she is, 0 to 1, and how long this one takes.
var mantle_part: float = 0.0
## What is left of it: how far up and how far on.
var mantle_left: Vector2 = Vector2.ZERO
var _mantle_s: float = 0.34
var _ladder: Node3D = null
var gravity: float
var jump_speed: float


func _init(player: Player) -> void:
	p = player
	var h: float = Data.tune("move", "jump_apex")
	var t: float = feel["jump_rise_s"]
	gravity = 2.0 * h / (t * t)
	jump_speed = gravity * t


func reset() -> void:
	_coyote = 0.0
	_buffer = 0.0
	_ladder = null
	sprinting = false


func buffer_jump() -> void:
	_buffer = Data.tune("move", "jump_buffer_s")


func target_speed(tilt: float, delta: float) -> float:
	if tilt < 0.05:
		_tilt_time = 0.0
		sprinting = false
		return 0.0
	if tilt < feel["walk_below"]:
		_tilt_time = 0.0
		sprinting = false
		return Data.tune("move", "walk") * lerpf(0.45, 1.0, clampf((tilt - 0.05) / 0.17, 0.0, 1.0))
	if tilt < feel["run_from"]:
		# Between a walk and a full run the stick chooses a jog.
		_tilt_time = 0.0
		sprinting = false
		return lerpf(feel["jog"], Data.tune("move", "run"), (tilt - float(feel["walk_below"])) / (float(feel["run_from"]) - float(feel["walk_below"])))
	_tilt_time = _tilt_time + delta if tilt > 0.95 and not p.world.in_combat() else 0.0
	sprinting = _tilt_time > feel["sprint_after_s"]
	return Data.tune("move", "sprint") if sprinting else Data.tune("move", "run")


func walk(delta: float) -> void:
	var wish: Vector3 = p.wish_dir()
	var grounded: bool = p.is_on_floor()
	_buffer -= delta
	_coyote = Data.tune("move", "coyote_s") if grounded else _coyote - delta
	var speed: float = target_speed(wish.length(), delta)
	var depth: float = -p.global_position.y
	if depth > feel["wade_depth_m"]:
		speed *= feel["wade_mult"]
	var want: Vector3 = wish.normalized() * speed if speed > 0.0 else Vector3.ZERO
	var flat: Vector3 = Geo.flat(p.velocity)
	flat = flat.move_toward(want, _push(flat, want, grounded) * delta)
	if want != Vector3.ZERO:
		p.turn_to(atan2(-want.x, -want.z), delta, feel["turn_rate"], 99.0 if p.world.in_combat() else deg_to_rad(feel["turn_max_deg"]))
	var vy: float = p.velocity.y
	if _buffer > 0.0 and _coyote > 0.0:
		_buffer = 0.0
		_coyote = 0.0
		vy = jump_speed
		p.set_state(Player.State.AIR)
		p.visual.cue("jump")
	elif grounded and vy <= 0.0:
		vy = 0.0
		p.set_state(Player.State.GROUND)
	else:
		p.set_state(Player.State.AIR)
	_integrate(flat, vy, delta, grounded and vy <= 0.0)
	if on_bridge and wish != Vector3.ZERO:
		_centre_on_bridge(delta)
	if depth > feel["swim_depth_m"] and p.velocity.y <= 0.5:
		p.set_state(Player.State.SWIM)
		p.velocity.y = 0.0
		Audio.play("step_wet", p.global_position)
		Burst.at(p.get_parent(), Vector3(p.global_position.x, 0.05, p.global_position.z), "splash")
		return
	_try_mantle(wish, grounded)
	if p.is_on_floor():
		if not grounded:
			p.visual.cue("land")
			Burst.at(p.get_parent(), p.global_position, "dust")
			_step_sound()
		elif p.visual.anim.footfall and flat.length() > 0.5:
			_step_sound()


func _push(flat: Vector3, want: Vector3, grounded: bool) -> float:
	## How hard she can change speed. Strong from a stand, less as she nears full speed, strongest against her own motion.
	if not grounded:
		return feel["air_accel"]
	# In a fight she is on her toes: warnings and openings are timed for these quicker starts and stops.
	if p.world.in_combat():
		return feel["accel_fight"] if want != Vector3.ZERO else feel["brake_fight"]
	if want == Vector3.ZERO or flat.dot(want) < 0.0:
		return feel["brake"]
	var part: float = clampf(flat.length() / want.length(), 0.0, 1.0)
	return lerpf(feel["accel"], feel["accel_top"], part * part)


func _integrate(flat: Vector3, vy: float, delta: float, stuck_to_floor: bool) -> void:
	## Velocity Verlet, so the jump apex does not depend on the frame rate.
	var g: float = gravity * (feel["fall_mult"] if vy <= 0.0 else 1.0)
	if stuck_to_floor:
		p.velocity = Vector3(flat.x, -0.5, flat.z)
		p.move_and_slide()
	else:
		p.velocity = Vector3(flat.x, vy - g * delta * 0.5, flat.z)
		p.move_and_slide()
		p.velocity.y = maxf(p.velocity.y - g * delta * 0.5, -float(feel["max_fall"]))


func drift(delta: float) -> void:
	## Comes to rest under gravity, used while casting or down.
	var flat: Vector3 = Geo.flat(p.velocity).move_toward(Vector3.ZERO, feel["brake"] * delta)
	_integrate(flat, p.velocity.y, delta, p.is_on_floor())


func dash(flat: Vector3, delta: float) -> void:
	_integrate(flat, minf(p.velocity.y, 0.0), delta, p.is_on_floor())


func plunge(speed: float, delta: float) -> void:
	_integrate(Geo.flat(p.velocity) * 0.9, -speed, delta, false)


func _step_sound() -> void:
	var wet: bool = p.global_position.y < 0.15
	Audio.play("step_wet" if wet else "step_wood", p.global_position, randf_range(0.9, 1.12))


func _centre_on_bridge(delta: float) -> void:
	var line: Variant = p.world.bridge_line_at(p.global_position)
	if line is Array:
		var a: Vector3 = line[0]
		var dir: Vector3 = Geo.flat(line[1] - a).normalized()
		var off: Vector3 = Geo.flat(p.global_position - a)
		var side: Vector3 = off - dir * off.dot(dir)
		p.global_position -= side * minf(1.0, float(feel["bridge_centre_pull"]) * delta)


# Mantle

func _ray(from: Vector3, to: Vector3, mask: int = 1) -> Dictionary:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, mask)
	q.exclude = [p.get_rid()]
	return p.get_world_3d().direct_space_state.intersect_ray(q)


func _try_mantle(wish: Vector3, grounded: bool) -> void:
	if wish.length() < 0.4 or (p.velocity.y > 3.0):
		return
	var dir: Vector3 = wish.normalized()
	var feet: Vector3 = p.global_position
	var limit: float = feel["mantle_run_max"] if grounded else Data.tune("move", "mantle_max")
	var top_from: Vector3 = feet + dir * 0.72 + Vector3.UP * (limit + 0.3)
	var top: Dictionary = _ray(top_from, feet + dir * 0.72 + Vector3.UP * 0.1)
	if top.is_empty() or top["normal"].y < 0.8 or not top["collider"].is_in_group("rim"):
		return
	var rise: float = top["position"].y - feet.y
	if rise < feel["mantle_min"] or rise > limit:
		return
	var wall: Dictionary = _ray(feet + Vector3.UP * (rise - 0.12), feet + dir * 0.8 + Vector3.UP * (rise - 0.12))
	if wall.is_empty() or not _ray(feet + Vector3.UP * 0.9, top["position"] + Vector3.UP * 1.5).is_empty():
		return
	_mantle_from = feet
	mantle_part = 0.0
	# A knee-high step is a hop. Chest height takes a pull, a knee and a push.
	_mantle_s = lerpf(feel["mantle_s"], feel["mantle_high_s"], smoothstep(0.4, 1.6, rise))
	_mantle_to = top["position"] + dir * 0.12 + Vector3.UP * 0.02
	p.yaw = atan2(-dir.x, -dir.z)
	p.set_state(Player.State.MANTLE)


func catch_edge(dir: Vector3) -> void:
	## A glide that meets a ledge ends in a climb over it.
	if dir.length() > 0.1:
		_try_mantle(dir.normalized(), false)


static func mantle_up(t: float) -> float:
	## The pull gathers speed, slows as the arms turn over from pulling to pushing, and ends as the knee straightens.
	return lerpf(smoothstep(0.0, 0.62, t) * 0.80, 1.0, smoothstep(0.50, 0.98, t))


static func mantle_on(t: float) -> float:
	return smoothstep(0.38, 0.96, t)


func mantle(_delta: float) -> void:
	var t: float = clampf(p.state_time / _mantle_s, 0.0, 1.0)
	mantle_part = t
	var up: float = mantle_up(t)
	var on: float = mantle_on(t)
	mantle_left = Vector2((_mantle_to.y - _mantle_from.y) * (1.0 - up), Geo.flat_distance(_mantle_from, _mantle_to) * (1.0 - on))
	p.global_position = Vector3(lerpf(_mantle_from.x, _mantle_to.x, on), lerpf(_mantle_from.y, _mantle_to.y, up), lerpf(_mantle_from.z, _mantle_to.z, on))
	p.velocity = Vector3.ZERO
	if t >= 1.0:
		p.set_state(Player.State.GROUND)


# Water and ladders

func swim(delta: float) -> void:
	var wish: Vector3 = p.wish_dir()
	var flat: Vector3 = Geo.flat(p.velocity).move_toward(wish * float(Data.tune("move", "swim")), feel["swim_accel"] * delta)
	if wish.length() > 0.1:
		p.turn_to(atan2(-wish.x, -wish.z), delta, 6.0)
	var depth: float = feel["swim_depth_m"]
	p.velocity = Vector3(flat.x, clampf((-depth - p.global_position.y) * 5.0, -2.0, 2.0), flat.z)
	p.move_and_slide()
	if p.is_on_floor() and p.global_position.y > -depth + 0.06:
		p.set_state(Player.State.GROUND)
		return
	_try_mantle(wish, false)


func start_climb(ladder: Node3D) -> void:
	_ladder = ladder
	p.velocity = Vector3.ZERO
	p.set_state(Player.State.CLIMB)
	p.yaw = ladder.climb_yaw()
	p.visual.rotation.y = p.yaw
	var going_down: bool = p.global_position.y > ladder.top().y - 1.0
	p.global_position = ladder.at_height(ladder.top().y - 0.4 if going_down else p.global_position.y + 0.1)


func climb(delta: float) -> void:
	if _ladder == null:
		p.set_state(Player.State.AIR)
		return
	var v: float = Input.get_axis("move_down", "move_up")
	var y: float = p.global_position.y + v * float(feel["climb_speed"]) * delta
	if Input.is_action_just_pressed("step") or Input.is_action_just_pressed("dodge"):
		_ladder = null
		p.set_state(Player.State.AIR)
		return
	if y >= _ladder.top().y:
		p.global_position = _ladder.exit_top()
		_ladder = null
		p.set_state(Player.State.GROUND)
	elif y <= _ladder.bottom().y - 0.05 and v < 0.0:
		_ladder = null
		p.set_state(Player.State.AIR)
	else:
		p.global_position = _ladder.at_height(y)


func after_move(_delta: float) -> void:
	on_bridge = false
	for i: int in p.get_slide_collision_count():
		var c: Object = p.get_slide_collision(i).get_collider()
		if c is CollisionObject3D and c.collision_layer & (1 << 10):
			on_bridge = true
