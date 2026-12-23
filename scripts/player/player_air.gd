class_name PlayerAir
extends RefCounted
## The two techniques used in the air: Heatstep over a striped updraft, and Sailskin, the gliding cape.

var p: Player
var feel: Dictionary = Data.file("feel_r1")["techniques"]
## Seconds of glide left. Ground and wind lifts refill it.
var glide_left: float = 0.0
var _held: float = 0.0
var _lifted: bool = false
var _toggled: bool = false
var _fresh: bool = false


func _init(player: Player) -> void:
	p = player
	reset()


func reset() -> void:
	glide_left = feel["glide_s"]
	_held = 0.0
	_lifted = false
	_toggled = false
	_fresh = false


func tick(delta: float) -> void:
	if p.state in [Player.State.GROUND, Player.State.SWIM, Player.State.CLIMB, Player.State.SKIFF]:
		reset()
	# Glide starts from a press made in the air, or from holding on after the jump has peaked.
	if Input.is_action_just_pressed("step"):
		_fresh = p.state == Player.State.AIR
	_held = _held + delta if Input.is_action_pressed("step") and p.state in [Player.State.AIR, Player.State.GLIDE] else 0.0


func draft_here(kind: String) -> Updraft:
	for d: Updraft in p.get_tree().get_nodes_in_group("updrafts"):
		if d.kind == kind and d.holds(p.global_position):
			return d
	return null


func can_lift() -> bool:
	return p.state in [Player.State.AIR, Player.State.GLIDE] and not _lifted and QuestBook.has_grant("tech_heatstep") and draft_here("heat") != null


func try_lift() -> bool:
	## Jump again over striped hot air. The next lift needs solid ground first, or another vent.
	if not can_lift():
		return false
	var d: Updraft = draft_here("heat")
	var top: float = maxf(d.global_position.y, p.global_position.y) + float(feel["lift_m"])
	p.velocity.y = sqrt(2.0 * p.mover.gravity * (top - p.global_position.y))
	_lifted = true
	_fresh = false
	_held = -float(feel["lift_grace_s"])
	p.set_state(Player.State.AIR)
	p.visual.cue("lift")
	d.puff()
	Audio.play("dodge", p.global_position, 0.7)
	return true


func can_glide() -> bool:
	return p.state == Player.State.AIR and glide_left > 0.05 and QuestBook.has_grant("tech_sailskin") and p.velocity.y < 1.0


func try_glide(_delta: float) -> bool:
	if not can_glide():
		return false
	if Settings.get_value("glide_toggle"):
		if not (_fresh and Input.is_action_just_pressed("step")):
			return false
		_toggled = true
	elif _held < float(feel["glide_hold_s"]):
		return false
	p.set_state(Player.State.GLIDE)
	p.visual.cue("glide")
	Audio.play("dodge", p.global_position, 0.85)
	return true


func glide(delta: float) -> void:
	var pressed: bool = Input.is_action_just_pressed("step")
	if pressed and try_lift():
		return
	var stop: bool = glide_left <= 0.0
	if _toggled:
		stop = stop or (pressed and p.state_time > 0.15)
	else:
		stop = stop or not Input.is_action_pressed("step")
	if stop or Input.is_action_just_pressed("dodge"):
		_toggled = false
		p.set_state(Player.State.AIR)
		return
	var wish: Vector3 = p.wish_dir()
	if wish.length() > 0.2:
		var turn: float = wrapf(atan2(-wish.x, -wish.z) - p.yaw, -PI, PI)
		p.yaw += clampf(turn, -float(feel["glide_turn"]) * delta, float(feel["glide_turn"]) * delta)
		p.visual.rotation.y = p.yaw
	var flat: Vector3 = Geo.flat(p.velocity).move_toward(Geo.yaw_dir(p.yaw) * float(feel["glide_speed"]), feel["glide_accel"] * delta)
	var wind: Updraft = draft_here("wind")
	var want: float = -float(feel["glide_sink"])
	if wind != null:
		want = float(feel["wind_rise"])
		glide_left = feel["glide_s"]
	else:
		glide_left -= delta
	p.velocity = Vector3(flat.x, move_toward(p.velocity.y, want, feel["wind_accel"] * delta), flat.z)
	p.move_and_slide()
	if p.is_on_floor():
		p.set_state(Player.State.GROUND)
		p.visual.cue("land")
	elif p.global_position.y < -float(p.mover.feel["swim_depth_m"]):
		p.set_state(Player.State.SWIM)
	elif p.is_on_wall():
		p.mover.catch_edge(-Geo.flat(p.get_wall_normal()))


func label() -> String:
	if can_lift():
		return Data.text("act_lift")
	if p.state == Player.State.GLIDE or can_glide():
		return Data.text("act_glide")
	return ""
