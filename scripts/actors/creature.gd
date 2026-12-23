class_name Creature
extends CharacterBody3D
## Shared field creature logic: Idle, Notice, Approach, Tell, Act, Recover, Exposed, Return, Released.
## Only Exposed accepts damage. The full tell always plays before harm.

enum State {IDLE, NOTICE, APPROACH, TELL, ACT, RECOVER, EXPOSED, RETURN, RELEASED}

var kind: String = ""
var camp: String = ""
var world: Node
var director: EncounterDirector
var state: State = State.IDLE
var time: float = 0.0
var home: Vector3
var health: float = 30.0
var max_health: float = 30.0
var yaw: float = 0.0
var spec: Dictionary
var tune: Dictionary
var base: Dictionary = Data.file("fights_r1")["creature"]
var tell_s: float = 1.0
var body: Node3D
var _rest: float = 0.0
## What is seen follows the rules with some weight: no jerk at a start or a stop, no turn at an even rate.
var _turn: Spring = Spring.new()
var _glide: Spring.Glide = Spring.Glide.new()
var _slope: Vector3 = Vector3.UP
var _hum: float = 0.0


func _ready() -> void:
	spec = Data.enemy(kind)
	tune = Data.file("fights_r1")[kind]
	max_health = float(spec["health"])
	health = max_health
	collision_layer = 1 << 3
	collision_mask = 1
	floor_snap_length = 0.4
	add_to_group("hittable")
	var s: CollisionShape3D = CollisionShape3D.new()
	var c: SphereShape3D = SphereShape3D.new()
	c.radius = 0.5
	s.shape = c
	s.position.y = 0.52
	add_child(s)
	body = _make_body()
	add_child(body)
	yaw = randf() * TAU
	_turn.snap(yaw)
	Art.hide_beyond.call_deferred(self, 70.0)


func _make_body() -> Node3D:
	return Node3D.new()


# What combat asks

func clasp_point() -> Vector3:
	return global_position + Vector3.UP * 0.7


func frame_point() -> Vector3:
	return clasp_point()


func hit_radius() -> float:
	return 0.6


func is_lockable() -> bool:
	return state != State.RELEASED and is_inside_tree()


func is_attacking() -> bool:
	return state in [State.TELL, State.ACT]


func is_hunting() -> bool:
	return state in [State.NOTICE, State.APPROACH, State.TELL, State.ACT, State.RECOVER, State.EXPOSED]


func is_released() -> bool:
	return state == State.RELEASED


func take_hit(damage: float, _from: Vector3) -> void:
	if state != State.EXPOSED:
		_on_clink()
		return
	health -= damage
	_flash()
	if health <= 0.0:
		_go(State.RELEASED)
		Burst.at(get_parent(), clasp_point(), "paper")
		Audio.play("clasp_open", global_position)
		director.on_released(self)


func _on_clink() -> void:
	Audio.play("thread_lock", global_position, 0.7)
	if state == State.IDLE:
		_go(State.NOTICE)


func _flash() -> void:
	for m: Node in body.find_children("*", "GeometryInstance3D", true, false):
		var t: Tween = create_tween()
		t.tween_method(func(v: float) -> void:
			if is_instance_valid(m) and m.material_override is ShaderMaterial:
				m.material_override.set_shader_parameter("flash", v), 0.8, 0.0, 0.2)


# States

func _go(next: State) -> void:
	state = next
	time = 0.0
	_entered(next)


func _entered(_next: State) -> void:
	pass


func pace() -> float:
	return float(Data.file("feel_r1")["combat"]["slow_combat_scale"]) if Settings.get_value("slow_combat") else 1.0


func tell_length() -> float:
	return tell_s * (float(Data.file("feel_r1")["combat"]["longer_tell_mult"]) if Settings.get_value("longer_tells") else 1.0)


func _physics_process(raw: float) -> void:
	var delta: float = raw * pace()
	time += delta
	_rest = maxf(_rest - delta, 0.0)
	_hum += delta
	var player: Player = world.player
	var to: Vector3 = Geo.flat(player.global_position - global_position)
	var strayed: bool = Geo.flat_distance(global_position, home) > float(Data.tune("threat", "leash_m"))
	var gone: bool = Geo.flat_distance(player.global_position, home) > float(Data.tune("threat", "leash_m")) + 4.0
	if state in [State.NOTICE, State.APPROACH] and (strayed or gone or player.state in [Player.State.DOWN, Player.State.SKIFF]):
		_go(State.RETURN)
	match state:
		State.IDLE:
			_move(Vector3.ZERO, delta)
			if to.length() < float(base["notice_m"]) and absf(player.global_position.y - global_position.y) < 4.0 and not player.state in [Player.State.DOWN, Player.State.SKIFF, Player.State.TALK]:
				_go(State.NOTICE)
		State.NOTICE:
			_face(to, delta)
			_move(Vector3.ZERO, delta)
			if time > float(base["notice_s"]):
				_go(State.APPROACH)
		State.APPROACH: _approach(to, delta)
		State.TELL: _tell(to, delta)
		State.ACT: _act(delta)
		State.EXPOSED:
			_move(Vector3.ZERO, delta)
			if time > _exposed_length():
				_go(State.RECOVER)
		State.RECOVER:
			_move(Vector3.ZERO, delta)
			if time > float(base["recover_s"]):
				_rest = float(base["cooldown_s"])
				_go(State.APPROACH)
		State.RETURN:
			var back: Vector3 = Geo.flat(home - global_position)
			_face(back, delta)
			_move(back.limit_length(1.0) * float(base["return_speed"]), delta)
			if back.length() < 0.8 or time > 25.0:
				health = max_health
				_go(State.IDLE)
		State.RELEASED:
			if time > float(base["release_s"]) + 6.0:
				scale = scale.move_toward(Vector3.ONE * 0.02, delta)
				if scale.x < 0.05:
					queue_free()
	_settle_body(delta)
	_pose(delta)


func _settle_body(delta: float) -> void:
	if is_on_floor():
		_slope = _slope.lerp(get_floor_normal(), 1.0 - exp(-10.0 * delta))
	body.rotation.y = _turn.turn(yaw, float(base["turn_omega"]), delta)
	body.position = _glide.follow(global_position, delta, float(base["glide_omega"]), float(base["glide_m"]))
	if body is FieldBody:
		body.ride(_slope, _glide, _turn.v)


func _exposed_length() -> float:
	return float(base["exposed_s"])


func _approach(_to: Vector3, _delta: float) -> void:
	pass


func _tell(_to: Vector3, _delta: float) -> void:
	pass


func _act(_delta: float) -> void:
	pass


func _pose(_delta: float) -> void:
	pass


func _face(dir: Vector3, delta: float, rate: float = 7.0) -> void:
	if dir.length() > 0.05:
		yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * delta))


func _move(flat: Vector3, delta: float) -> void:
	velocity = Vector3(flat.x, velocity.y - 18.0 * delta if not is_on_floor() else -0.5, flat.z)
	move_and_slide()


func go_home_now() -> void:
	if state == State.RELEASED:
		return
	global_position = home
	velocity = Vector3.ZERO
	health = max_health
	_go(State.IDLE)
