class_name Player
extends CharacterBody3D
## Iri. Owns her state and hands each frame to the part that handles it.

enum State {GROUND, AIR, MANTLE, SWIM, CLIMB, DODGE, STRIKE, HURT, DRINK, THREAD, SKIFF, TALK, DOWN, GLIDE}

const HEIGHT: float = 1.62
const RADIUS: float = 0.32

var state: State = State.GROUND
var state_time: float = 0.0
var world: Node = null
var camera: CameraRig
var mover: PlayerMove
var combat: PlayerCombat
var air: PlayerAir
var thread: ThreadTool
var visual: Node3D
var interactor: Interactor
var skiff: Node3D = null
var idle_time: float = 0.0
## The yaw Iri faces. 0 looks north.
var yaw: float = 0.0

var health: float:
	get: return combat.health
var flasks: int:
	get: return combat.flasks
var dodge_charge: float:
	get: return combat.dodge_charge


func _init() -> void:
	name = "Iri"
	collision_layer = 1 << 1
	collision_mask = (1 << 0) | (1 << 10)
	floor_max_angle = deg_to_rad(float(Data.tune("move", "max_slope_deg")) + 0.5)
	floor_snap_length = 0.35
	floor_block_on_wall = true
	safe_margin = 0.02
	add_to_group("player")


func _ready() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = HEIGHT
	shape.shape = cap
	shape.position.y = HEIGHT / 2.0
	add_child(shape)
	visual = IriModel.new()
	add_child(visual)
	mover = PlayerMove.new(self)
	combat = PlayerCombat.new(self)
	air = PlayerAir.new(self)
	thread = ThreadTool.new()
	thread.player = self
	add_child(thread)
	interactor = Interactor.new()
	interactor.player = self
	add_child(interactor)
	camera = CameraRig.new()
	camera.player = self
	camera.top_level = true
	add_child(camera)


func set_state(next: State) -> void:
	if next == state:
		return
	state = next
	state_time = 0.0


func _physics_process(delta: float) -> void:
	state_time += delta
	combat.tick(delta)
	air.tick(delta)
	if Dialogue.is_blocking() and state in [State.GROUND, State.AIR, State.SWIM]:
		if state != State.SWIM:
			mover.drift(delta)
		thread.cancel()
		visual.animate(self, delta)
		return
	idle_time = 0.0 if Geo.flat(velocity).length() > 0.4 else idle_time + delta
	match state:
		State.GROUND, State.AIR:
			if not _start_action() and not air.try_glide(delta):
				mover.walk(delta)
		State.GLIDE: air.glide(delta)
		State.SWIM:
			if not interactor.try_step():
				mover.swim(delta)
		State.CLIMB: mover.climb(delta)
		State.MANTLE: mover.mantle(delta)
		State.DODGE: combat.dodge(delta)
		State.STRIKE: combat.strike(delta)
		State.HURT, State.DRINK: combat.stagger(delta)
		State.THREAD: mover.drift(delta)
		State.DOWN: mover.drift(delta)
		State.SKIFF, State.TALK: velocity = Vector3.ZERO
	mover.after_move(delta)
	visual.animate(self, delta)


func _start_action() -> bool:
	## Buffers and starts dodge, strike, heal and step from the ground or air.
	if Input.is_action_just_pressed("dodge") and combat.try_dodge():
		return true
	if thread.is_previewing():
		return false
	if Input.is_action_just_pressed("swap"):
		combat.swap()
	if Input.is_action_just_pressed("strike") and combat.try_strike():
		return true
	if Input.is_action_just_pressed("heal") and combat.try_drink():
		return true
	if Input.is_action_just_pressed("step"):
		if interactor.try_step():
			return true
		if air.try_lift():
			return false
		mover.buffer_jump()
	return false


func wish_dir() -> Vector3:
	## Stick direction turned into world space by the camera.
	var v: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var b: Basis = Basis(Vector3.UP, camera.yaw)
	return b * Vector3(v.x, 0, v.y)


func facing() -> float:
	return skiff.rotation.y if skiff != null else yaw


func turn_to(target_yaw: float, delta: float, rate: float = 13.0, most: float = 99.0) -> void:
	## Eases round, never faster than `most` radians a second.
	var turn: float = angle_difference(yaw, target_yaw) * (1.0 - exp(-rate * delta))
	yaw = wrapf(yaw + clampf(turn, -most * delta, most * delta), -PI, PI)
	visual.rotation.y = yaw


func place(at: Vector3, face_yaw: float) -> void:
	## Moves Iri without physics, clearing everything in progress.
	leave_skiff()
	set_state(State.GROUND)
	velocity = Vector3.ZERO
	world.wake_regions(at)
	global_position = at
	yaw = face_yaw
	visual.rotation.y = yaw
	thread.cancel()
	mover.reset()
	air.reset()
	camera.snap_behind()


func ride(points: Array[Vector3], seconds: float) -> void:
	## Carries Iri along a path, such as the rain lift. Returns when she can move again.
	set_state(State.TALK)
	var curve: Curve3D = Curve3D.new()
	for p: Vector3 in points:
		curve.add_point(p)
	var t: Tween = create_tween()
	t.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(v: float) -> void:
		global_position = curve.sample_baked(v * curve.get_baked_length()), 0.0, 1.0, seconds)
	await t.finished
	if state == State.TALK:
		set_state(State.AIR)


func enter_skiff(boat: Node3D) -> void:
	skiff = boat
	set_state(State.SKIFF)
	thread.cancel()
	collision_layer = 0


func leave_skiff() -> void:
	if skiff == null:
		return
	skiff.rider = null
	skiff = null
	collision_layer = 1 << 1
	set_state(State.GROUND)


func is_settled() -> bool:
	## Standing on dry, ordinary ground with nothing in progress.
	return state == State.GROUND and is_on_floor() and not mover.on_bridge and global_position.y > 0.05


# What the HUD asks

func max_dodges() -> int:
	return int(Data.tune("dodge", "charges"))


func show_heal() -> bool:
	return QuestBook.puzzle("has_flask", false) and (combat.health < QuestBook.max_health() - 0.5 or world.in_combat())


func label_for(id: String) -> String:
	match id:
		"swap": return Data.file("weapons_r1")[combat.weapon()]["name"]
		"step": return interactor.label()
		"thread": return thread.label()
		"strike" when combat.disarmed: return ""
		"strike": return Data.text("act_strike_sail" if skiff != null else "act_strike")
		"dodge": return Data.text("act_dodge_brake" if skiff != null else "act_dodge")
	return Data.text("act_" + id)


func is_action_live(id: String) -> bool:
	match id:
		"step": return interactor.current != null
		"thread": return thread.target != null
	return false
