class_name PlayerCombat
extends RefCounted
## Strike, dodge, drink, hurt and defeat.

var p: Player
var feel: Dictionary = Data.file("feel_r1")["combat"]
var arms: Dictionary = Data.file("weapons_r1")
var swing: Dictionary = {}
var swing_kind: String = "chain"
var _since_dodge: float = 99.0
var _strike_after_dodge: bool = false
var health: float = 100.0
var flasks: int = 3
var dodge_charge: float = 2.0
var protection: float = 0.0
var lock: Node3D = null
## Set while there is nothing left to hit, such as at the final prompt. Strike does nothing then.
var disarmed: bool = false
var chain: int = 0
var _swing_time: float = 0.0
var _struck: bool = false
var _queued: bool = false
var _since_hit: float = 99.0
var _dash: Vector3 = Vector3.ZERO
var _stagger_left: float = 0.0
var _hidden_time: float = 0.0


func _init(player: Player) -> void:
	p = player
	refill()


func refill() -> void:
	health = QuestBook.max_health()
	flasks = int(Data.tune("player", "flask_charges"))
	dodge_charge = float(Data.tune("dodge", "charges"))
	protection = 0.0


func tick(delta: float) -> void:
	protection = maxf(protection - delta, 0.0)
	_since_hit += delta
	_since_dodge += delta
	var full: float = float(Data.tune("dodge", "charges"))
	var wait: float = float(Data.tune("dodge", "recharge_s")) + QuestBook.fitting_value("dodge_recharge_add", 0.0)
	if p.state != Player.State.DODGE:
		dodge_charge = minf(dodge_charge + delta / wait, full)
	_tick_lock(delta)


func forgive(seconds: float) -> void:
	protection = maxf(protection, seconds)


# Lock

func _tick_lock(delta: float) -> void:
	if Input.is_action_just_pressed("lock"):
		lock = null if lock != null else best_target(float(Data.tune("lock", "range_m")), 180.0)
	if Look.tap is Vector2:
		var hit: Node3D = _target_at(Look.tap)
		Look.tap = null
		if hit != null:
			lock = null if lock == hit else hit
	if lock == null:
		return
	if not is_instance_valid(lock) or not lock.is_lockable() or lock.global_position.distance_to(p.global_position) > float(Data.tune("lock", "range_m")) + 3.0:
		lock = null
		return
	_hidden_time = 0.0 if can_see(lock) else _hidden_time + delta
	if _hidden_time > float(Data.tune("lock", "break_behind_cover_s")):
		lock = null
		_hidden_time = 0.0


func _target_at(screen: Vector2) -> Node3D:
	var best: Node3D = null
	var best_d: float = 70.0
	for e: Node3D in p.get_tree().get_nodes_in_group("hittable"):
		if not e.is_lockable() or p.camera.cam.is_position_behind(e.clasp_point()):
			continue
		var d: float = p.camera.cam.unproject_position(e.clasp_point()).distance_to(screen)
		if d < best_d and e.global_position.distance_to(p.global_position) < float(Data.tune("lock", "range_m")):
			best = e
			best_d = d
	return best


func can_see(e: Node3D) -> bool:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 1.3, e.clasp_point(), 1)
	var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit["position"].distance_to(e.clasp_point()) < e.hit_radius() + 0.4


func best_target(reach: float, cone_deg: float) -> Node3D:
	## The nearest visible enemy in a cone. A locked enemy always wins.
	if lock != null and is_instance_valid(lock):
		return lock
	var ahead: Vector3 = p.wish_dir() if p.wish_dir().length() > 0.3 else Geo.yaw_dir(p.yaw)
	var best: Node3D = null
	var best_d: float = reach
	for e: Node3D in p.get_tree().get_nodes_in_group("hittable"):
		if not e.is_lockable():
			continue
		var to: Vector3 = Geo.flat(e.clasp_point() - p.global_position)
		var d: float = maxf(to.length() - e.hit_radius(), 0.0)
		if d < best_d and (d < float(feel["touching_gap"]) or rad_to_deg(ahead.angle_to(to)) <= cone_deg) and can_see(e):
			best = e
			best_d = d
	return best


# Strike

func weapon() -> String:
	var id: String = QuestBook.puzzle("weapon", "shuttle")
	return id if id in owned() else "shuttle"


func owned() -> Array[String]:
	var out: Array[String] = []
	for id: String in arms["order"]:
		if arms[id]["from"] == "" or QuestBook.is_done(arms[id]["from"]):
			out.append(id)
	return out


func swap(step: int = 1) -> void:
	## The next weapon Iri owns. A swing in progress finishes first.
	var have: Array[String] = owned()
	if have.size() < 2 or p.state == Player.State.STRIKE:
		return
	QuestBook.set_puzzle("weapon", have[posmod(have.find(weapon()) + step, have.size())], false)
	chain = 0
	p.visual.cue("swap")
	Audio.play("swap", p.global_position)


func try_strike() -> bool:
	## The same button gives a chain on the ground, a dash attack out of a dodge and a falling attack in the air.
	if disarmed:
		return false
	var arm: Dictionary = arms[weapon()]
	if p.state == Player.State.AIR:
		if _height() < float(arms["drop_min_height"]):
			return false
		_begin_swing("drop", arm["drop"])
	elif _since_dodge < float(arms["dash_window_s"]):
		_begin_swing("dash", arm["dash"])
	else:
		if _since_hit > float(Data.tune("strike", "chain_reset_s")):
			chain = 0
		_begin_swing("chain", arm["chain"][chain % arm["chain"].size()])
	p.set_state(Player.State.STRIKE)
	return true


func _height() -> float:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 0.2, p.global_position + Vector3.DOWN * 3.0, p.collision_mask)
	var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(q)
	return 3.0 if hit.is_empty() else p.global_position.y - hit["position"].y


func _begin_swing(kind: String, move: Dictionary) -> void:
	_swing_time = 0.0
	_struck = false
	_queued = false
	_since_dodge = 99.0
	swing_kind = kind
	swing = move
	p.visual.cue("strike_%d" % (chain + 1) if kind == "chain" else "strike_" + kind)


func strike(delta: float) -> void:
	_swing_time += delta
	if swing_kind != "drop" and Input.is_action_just_pressed("dodge") and try_dodge():
		return
	if Input.is_action_just_pressed("strike"):
		_queued = true
	if Settings.get_value("hold_to_attack") and Input.is_action_pressed("strike"):
		_queued = true
	if swing_kind == "drop":
		_fall(delta)
		return
	_drive_swing(delta)
	var length: float = float(swing["at_s"])
	if not _struck and _swing_time >= length - 0.0001:
		_finish_hit()
		if _queued:
			_begin_swing("chain", arms[weapon()]["chain"][chain])
	elif _struck and _swing_time >= length + float(feel["strike_recover_s"]):
		p.set_state(Player.State.GROUND)


func _finish_hit() -> void:
	_struck = true
	_since_hit = 0.0
	var sound: String = "strike_heavy" if swing_kind == "drop" else str(arms[weapon()]["sound"])
	Audio.play(sound if sound != "tune" else "strike_%d" % (mini(chain, 2) + 1), p.global_position)
	_land_hit()
	if swing_kind == "chain":
		chain = (chain + 1) % arms[weapon()]["chain"].size()
	else:
		chain = 0


func _fall(delta: float) -> void:
	## Straight down, then one hit where Iri lands.
	if not _struck:
		p.mover.plunge(float(arms["drop_speed"]), delta)
		if p.is_on_floor():
			_finish_hit()
			_swing_time = 0.0
			Events.shake.emit(0.2)
		elif p.global_position.y < 0.0 or _swing_time > 2.0:
			p.set_state(Player.State.AIR)
	else:
		p.mover.drift(delta)
		if _swing_time >= float(arms["drop_recover_s"]):
			p.set_state(Player.State.GROUND)


func _drive_swing(delta: float) -> void:
	## Turns to the target and closes the last step.
	var speed: float = swing.get("lunge", feel["strike_lunge_speed"])
	var target: Node3D = best_target(float(feel["target_seek_m"]), float(Data.tune("lock", "cone_deg")))
	var push: Vector3 = Vector3.ZERO
	if target != null:
		var to: Vector3 = Geo.flat(target.clasp_point() - p.global_position)
		if to.length() > 0.05:
			p.turn_to(atan2(-to.x, -to.z), delta, 16.0)
		if to.length() - target.hit_radius() > float(feel["strike_stop_gap"]):
			push = to.normalized() * speed
	elif p.wish_dir().length() > 0.3 or swing_kind == "dash":
		push = (p.wish_dir() if p.wish_dir().length() > 0.3 else Geo.yaw_dir(p.yaw)) * speed * 0.6
		p.turn_to(atan2(-push.x, -push.z), delta, 10.0)
	if _struck or (push != Vector3.ZERO and not _ground_ahead(push.normalized())):
		push = Vector3.ZERO
	p.mover.dash(push, delta)


func _ground_ahead(dir: Vector3) -> bool:
	var from: Vector3 = p.global_position + dir * 0.8 + Vector3.UP * 0.5
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.6, p.collision_mask)
	return not p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _land_hit() -> void:
	## Most moves hit the nearest enemy. Moves marked "all" hit everyone in the arc.
	var hits: Array[Node3D] = []
	for e: Node3D in p.get_tree().get_nodes_in_group("hittable"):
		var to: Vector3 = e.clasp_point() - p.global_position
		if Geo.flat(to).length() - e.hit_radius() > float(swing["reach"]) or absf(to.y) > 4.5:
			continue
		if Geo.flat(to).length() > 0.6 and rad_to_deg(Geo.yaw_dir(p.yaw).angle_to(Geo.flat(to))) > float(swing["arc"]):
			continue
		hits.append(e)
	hits.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _gap(a) < _gap(b))
	for e: Node3D in hits if swing.get("all", false) else hits.slice(0, 1):
		e.take_hit(float(swing["damage"]), p.global_position)
		var spark: String = "heavy" if swing_kind == "drop" else str({"needles": "needle", "spool": "heavy"}.get(weapon(), "hit"))
		Burst.at(p.get_parent(), e.clasp_point(), spark)


func _gap(e: Node3D) -> float:
	return Geo.flat(e.clasp_point() - p.global_position).length() - e.hit_radius()


# Dodge

func try_dodge() -> bool:
	if dodge_charge < 1.0 or not (p.is_on_floor() or p.state == Player.State.STRIKE):
		return false
	dodge_charge -= 1.0
	_strike_after_dodge = false
	var wish: Vector3 = p.wish_dir()
	var dir: Vector3 = wish.normalized() if wish.length() > 0.25 else -Geo.yaw_dir(p.yaw)
	var length: float = QuestBook.fitting_value("dodge_distance_set", float(Data.tune("dodge", "distance_m")))
	_dash = dir * length / float(Data.tune("dodge", "time_s"))
	if wish.length() > 0.25:
		p.yaw = atan2(-dir.x, -dir.z)
	p.set_state(Player.State.DODGE)
	p.visual.cue("dodge")
	Audio.play("dodge", p.global_position)
	return true


func dodge(delta: float) -> void:
	if Input.is_action_just_pressed("strike"):
		_strike_after_dodge = true
	# The body swings into the direction of the roll while it drops.
	p.visual.rotation.y = lerp_angle(p.visual.rotation.y, p.yaw, 1.0 - exp(-26.0 * delta))
	p.mover.dash(_dash, delta)
	if p.state_time >= float(Data.tune("dodge", "time_s")) - 0.0001:
		p.velocity = _dash.limit_length(3.0)
		_since_dodge = 0.0
		if _strike_after_dodge:
			try_strike()
			return
		p.set_state(Player.State.GROUND)


func is_protected() -> bool:
	if protection > 0.0 or Settings.get_value("invulnerable"):
		return true
	return p.state == Player.State.DODGE and p.state_time >= float(Data.tune("dodge", "safe_from_s")) and p.state_time <= float(Data.tune("dodge", "safe_to_s"))


# Drink and hurt

func try_drink() -> bool:
	if flasks <= 0 or health >= QuestBook.max_health() - 0.5 or not p.is_on_floor() or not QuestBook.puzzle("has_flask", false):
		return false
	_stagger_left = QuestBook.fitting_value("drink_s_set", float(Data.tune("player", "drink_s")))
	p.set_state(Player.State.DRINK)
	p.visual.cue("drink")
	Audio.play("drink", p.global_position)
	return true


func stagger(delta: float) -> void:
	_stagger_left -= delta
	p.mover.drift(delta)
	if _stagger_left > 0.0:
		return
	if p.state == Player.State.DRINK:
		flasks -= 1
		var heal: float = float(Data.tune("player", "flask_heal")) + QuestBook.fitting_value("flask_heal_add", 0.0)
		health = minf(health + heal, QuestBook.max_health())
	p.set_state(Player.State.GROUND)


func damage_for(kind: String) -> float:
	var base: float = float(Data.tune("threat", kind))
	return base * float(Data.tuning["difficulty"][SaveStore.state["difficulty"]]["damage_in"])


func hurt(kind: String) -> bool:
	## Applies one light or heavy hit. Returns false if it was avoided.
	if p.state in [Player.State.DOWN, Player.State.TALK, Player.State.SKIFF] or is_protected() or Dialogue.is_blocking():
		return false
	_lose(damage_for(kind))
	protection = float(Data.tune("player", "hit_protection_s"))
	if health > 0.0:
		_stagger_left = float(feel["flinch_s"])
		p.set_state(Player.State.HURT)
		p.visual.cue("hurt")
	return true


func hurt_field(delta: float) -> void:
	## Steady harm from standing in something. It never staggers.
	if not is_protected() and not Dialogue.is_blocking() and not p.state in [Player.State.DOWN, Player.State.TALK]:
		_lose(damage_for("field_per_s") * delta, false)


func _lose(amount: float, loud: bool = true) -> void:
	health = maxf(health - amount, 0.0)
	Events.player_hurt.emit(amount)
	if loud:
		Audio.play("hurt")
		Events.shake.emit(0.25)
		if Settings.get_value("haptics"):
			Input.vibrate_handheld(40)
	if health <= 0.0:
		p.set_state(Player.State.DOWN)
		p.visual.cue("down")
		lock = null
		Events.player_downed.emit()
