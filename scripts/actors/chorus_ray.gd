class_name ChorusRay
extends Boss
## Guardian GC. Leave the narrowing fan, then thread the tail's broadcast into a muffled receiver.
## In the second half the two pulses must fill both receivers.

var model: RayModel
var bowl: RayBowl
var tail_ring: ThreadRing
var yaw: float = 0.0
var _move: String = ""
var _fan: FloorMark
var _echo_fan: FloorMark
var _wave: RayWave
var _drops: KiteDrops
var _angle: float = 0.0
var _from: Vector3
var _apex: Vector3
var _echo_apex: Vector3
var _dir: Vector3 = Vector3.FORWARD
var _echo_dir: Vector3 = Vector3.FORWARD
var _to: Vector3
var _hit: bool = false
var _signal: float = -1.0
var _sent: int = 0
var _dives: int = 0
var _landing: String = ""


func _ready() -> void:
	super()
	model = RayModel.new()
	add_child(model)
	var wide: Vector2 = Vector2.ONE * float(tune["dive_reach"]) * 2.0
	_fan = FloorMark.make("fan", wide)
	_echo_fan = FloorMark.make("fan", wide)
	add_child(_fan)
	add_child(_echo_fan)
	_wave = RayWave.new()
	_wave.tune = tune
	add_child(_wave)
	_drops = KiteDrops.new()
	_drops.boss = self
	add_child(_drops)
	tail_ring = ThreadRing.make("RAY_TAIL", "signal", ["RAY_WOOL_1", "RAY_WOOL_2"], "bell")
	tail_ring.is_source = true
	tail_ring.top_level = true
	tail_ring.visible = false
	tail_ring.enabled = func() -> bool: return _signal >= 0.0
	add_child(tail_ring)
	Events.pulse_returned.connect(_on_pulse)
	entered(State.DORMANT)


func can_begin() -> bool:
	return QuestBook.is_done("Q_C2") and not QuestBook.is_done("B_GC")


func tell_for(id: String) -> float:
	if tune.has(id + "_tell_s"):
		return float(tune[id + "_tell_s"]) * (float(Data.file("feel_r1")["combat"]["longer_tell_mult"]) if Settings.get_value("longer_tells") else 1.0)
	return super(id)


func entered(next: State) -> void:
	if model == null:
		return
	_fan.visible = false
	_echo_fan.visible = false
	_wave.stop()
	_move = ""
	_stop_signal()
	if not next in [State.PATTERN, State.TELL, State.ACT]:
		_drops.stop()
		for e: MeshInstance3D in bowl.echoes:
			e.visible = false
	match next:
		State.DORMANT:
			bowl.clear()
			bowl.shadow.visible = false
			visible = not QuestBook.is_done("B_GC")
		State.INTRO:
			bowl.clear()
			_from = global_position
			Dialogue.request("GC_START")
		State.HALF_BREAK:
			bowl.clear()
			_from = global_position
			Dialogue.request("GC_HALF")
		State.RELEASED: bowl.clear()


func go_move(next: State, id: String) -> void:
	go(next)
	_move = id


func next_move(_delta: float) -> void:
	step += 1
	var sets: Array = tune["half_one" if half == 1 else "half_two"]
	var list: Array = sets[opening_count % sets.size()]
	_hit = false
	_from = global_position
	var id: String = list[step % list.size()]
	match id:
		"circle":
			_angle = atan2(-(global_position.z - arena_centre.z), global_position.x - arena_centre.x)
			go_move(State.ACT, id)
		"kites":
			_drops.start(3 if half == 1 else 4)
			go_move(State.ACT, id)
		"dive":
			_plan_dive()
			Audio.play("ray_dive", global_position)
			go_move(State.TELL, id)
		"wave":
			_plan_wave()


func _rim(a: float, high: float) -> Vector3:
	return arena_centre + Vector3(cos(a), 0, -sin(a)) * 16.5 + Vector3.UP * high


func _plan_dive() -> void:
	## Comes from behind the far seats, so the whole stage is in the picture.
	_dives += 1
	var off: Vector3 = Geo.flat(arena_centre - world.player.global_position)
	var a: float = atan2(-off.z, off.x) if off.length() > 2.0 else _angle
	a += [0.3, -0.35, 0.0][_dives % 3]
	_apex = _rim(a, 0.0)
	_echo_apex = _rim(a + (1.25 if _dives % 2 else -1.25), 0.0)
	_dir = Geo.flat(world.player.global_position - _apex).normalized()


func _plan_wave() -> void:
	Audio.play("tell_wave", global_position)
	var to: Vector3 = Geo.flat(world.player.global_position - arena_centre)
	var a: float = atan2(-to.z, to.x) + deg_to_rad(float(tune["wave_off_deg"])) * (1.0 if _dives % 2 else -1.0)
	_from = global_position
	go_move(State.TELL, "wave")
	_wave.arm(arena_centre, a)


func run(delta: float) -> void:
	match state:
		State.DORMANT: _soar(delta, 24.0, 23.0, 0.22)
		State.INTRO, State.HALF_BREAK:
			var t: float = smoothstep(0.0, 1.0, clampf(time / 2.2, 0.0, 1.0))
			_fly(_from.lerp(arena_centre + Vector3.UP * (6.0 + 2.0 * sin(time * 2.0)), t), Geo.flat(world.player.global_position - global_position), delta)
		State.TELL: _run_tell(delta)
		State.ACT: _run_act(delta)
	if _signal >= 0.0:
		_run_signal(delta)
	_run_pose(delta)


func _soar(delta: float, radius: float, high: float, speed: float) -> void:
	_angle += delta * speed
	var at: Vector3 = arena_centre + Vector3(cos(_angle), 0, -sin(_angle)) * radius + Vector3.UP * (high + sin(_angle * 3.0) * 1.2)
	_fly(at, Vector3(-sin(_angle), 0, -cos(_angle)), delta)


func _fly(at: Vector3, ahead: Vector3, delta: float) -> void:
	global_position = global_position.lerp(at, 1.0 - exp(-4.0 * delta)) if global_position.distance_to(at) < 60.0 else at
	if ahead.length() > 0.1:
		yaw = lerp_angle(yaw, atan2(-ahead.x, -ahead.z), 1.0 - exp(-5.0 * delta))


# Warnings

func _run_tell(delta: float) -> void:
	if _move == "wave":
		_fly(arena_centre + Vector3.UP * 5.2, player_flat(), delta)
		if time >= tell_for("wave"):
			go(State.ACT)
			_move = "wave"
			_wave.release()
			Events.shake.emit(0.35)
		else:
			_wave.warn(time / tell_for("wave"))
		return
	var length: float = tell_for("dive")
	var t: float = time / length
	if t < float(tune["aim_lock"]):
		_dir = Geo.flat(world.player.global_position - _apex).normalized()
		_echo_dir = Geo.flat(world.player.global_position - _echo_apex).normalized()
	_fly(_apex + Vector3.UP * lerpf(8.0, 6.0, t) - _dir * 2.0, _dir, delta)
	# The fan closes to the width of the strike.
	var arc: float = deg_to_rad(lerpf(float(tune["fan_from_deg"]), float(tune["fan_to_deg"]), smoothstep(0.0, 0.85, t)))
	_fan.param("arc", arc)
	_fan.show_at(_apex, atan2(-_dir.x, -_dir.z), t)
	var reach: float = float(tune["dive_reach"])
	bowl.lay_shadow(bowl.shadow, _apex + _dir * reach * smoothstep(0.1, 1.0, t), atan2(-_dir.x, -_dir.z), 0.55 + 0.25 * t)
	if half == 2:
		# The echo has a fan that never fills, and its shadow has no flags.
		_echo_fan.param("arc", arc)
		_echo_fan.show_at(_echo_apex, atan2(-_echo_dir.x, -_echo_dir.z), 0.0)
		bowl.lay_shadow(bowl.echoes[0], _echo_apex + _echo_dir * reach * smoothstep(0.1, 1.0, t), atan2(-_echo_dir.x, -_echo_dir.z), 0.7)
	else:
		for i: int in 2:
			var a: float = _dives * 1.9 + i * 2.6
			bowl.lay_shadow(bowl.echoes[i], arena_centre + Vector3(cos(a), 0, sin(a)) * 8.5, a, 0.5)
	if time >= length:
		_from = global_position
		_to = _apex + _dir * (reach + 3.0) + Vector3.UP * 6.5
		go_move(State.ACT, "dive")


# Moves

func _run_act(delta: float) -> void:
	match _move:
		"circle":
			_soar(delta, 12.0, 8.0, float(tune["circle_speed"]) * (1.0 if _dives % 2 else -1.0))
			if time >= float(tune["circle_s"]):
				go(State.PATTERN)
		"kites":
			_soar(delta, 9.0, 9.0, 0.5)
			if _drops.done():
				go(State.PATTERN)
		"dive": _run_dive()
		"tail": _fly(_to, -_dir, delta)
		"wave":
			_fly(arena_centre + Vector3.UP * 6.5, player_flat(), delta)
			if not _hit and _wave.touches(world.player.global_position):
				_hit = world.player.combat.hurt(attack("wave")["damage"])
			if _wave.finished():
				go(State.PATTERN)
		"settle":
			var t: float = smoothstep(0.0, 1.0, time / float(tune["settle_s"]))
			global_position = _from.lerp(arena_centre + Vector3.UP * 1.0, t)
			yaw = lerp_angle(yaw, _clasp_yaw(), 0.12)
			if time >= float(tune["settle_s"]):
				bowl.clear()
				open_clasp()


func _clasp_yaw() -> float:
	## The windlass sits on the left wing root. It turns that side to Iri.
	return Geo.yaw_to(arena_centre, world.player.global_position) - PI / 2.0


func _run_dive() -> void:
	var t: float = clampf(time / float(tune["dive_s"]), 0.0, 1.0)
	var low: float = sin(clampf(t * 1.05, 0.0, 1.0) * PI)
	var flat: Vector3 = _from.lerp(_to, t)
	global_position = Vector3(flat.x, lerpf(_from.y, _to.y, t) - low * 5.0, flat.z)
	yaw = atan2(-_dir.x, -_dir.z)
	_fan.show_at(_apex, yaw, 1.0)
	bowl.lay_shadow(bowl.shadow, global_position, yaw, 0.95)
	if half == 2:
		var reach: float = float(tune["dive_reach"])
		bowl.lay_shadow(bowl.echoes[0], _echo_apex + _echo_dir * reach * t, atan2(-_echo_dir.x, -_echo_dir.z), 0.9)
	var p: Player = world.player
	var off: Vector3 = Geo.flat(p.global_position - _apex)
	var along: float = off.dot(_dir)
	var ahead: float = along - Geo.flat(global_position - _apex).dot(_dir)
	if not _hit and absf(ahead) < 2.6 and along > 1.0 and rad_to_deg(_dir.angle_to(off)) < float(tune["fan_to_deg"]) + 1.0 and p.global_position.y - arena_centre.y < 2.2:
		_hit = p.combat.hurt(attack("dive")["damage"])
	if t >= 1.0:
		_lower_tail()


# The broadcast

func _lower_tail() -> void:
	## The tail trails back over the stage and drops its last flag near Iri.
	var here: Vector3 = Geo.flat(world.player.global_position - arena_centre)
	var spot: Vector3 = arena_centre + here.limit_length(6.5) + _dir * 1.5
	go_move(State.ACT, "tail")
	_signal = 0.0
	_sent = 0
	model.tail_goal = bowl.floor_at(spot) + Vector3.UP * 0.5
	tail_ring.global_position = bowl.floor_at(spot)
	tail_ring.visible = true
	Audio.play("horn_call", tail_ring.global_position)
	if half == 2:
		bowl.lay_shadow(bowl.echoes[0], arena_centre + _echo_dir * 7.0, atan2(-_echo_dir.x, -_echo_dir.z), 0.8)


func pulse_at(n: int) -> float:
	return float(tune["signal_s"]) + signal_bonus() + n * float(tune["pulse_gap_s"])


func _run_signal(delta: float) -> void:
	_signal += delta
	var tool: ThreadTool = world.player.thread
	var pulses: int = 1 if half == 1 else 2
	var link: SignalLink = tool.link_from("RAY_TAIL")
	if _sent < pulses and _signal > pulse_at(_sent) - float(Data.tune("threat", "signal_min_lead_s")):
		tail_ring.lit = 1.0
		for i: int in 2:
			if not bowl.charged[i]:
				bowl.receivers[i].lit = 1.0
	if auto_pair() and link == null and _signal > 1.0 and _sent < pulses and Geo.flat_distance(tail_ring.global_position, world.player.global_position) < 7.0:
		tool.origin = tail_ring
		tool.target = bowl.receivers[1 if bowl.charged[0] else 0]
		tool.commit()
	if _sent < pulses and _signal >= pulse_at(_sent):
		_sent += 1
		Audio.play("motif_%d" % _sent, tail_ring.global_position)
		if link != null:
			link.send()
	if _sent >= pulses and _signal >= pulse_at(pulses - 1) + (2.0 if tool.link_from("RAY_TAIL") != null else 0.35):
		_stop_signal()
		_dives += 1
		_plan_wave()


func _stop_signal() -> void:
	_signal = -1.0
	tail_ring.visible = false
	model.tail_goal = null


func _on_pulse(id: String) -> void:
	if _signal < 0.0 or not id.begins_with("RAY_WOOL_"):
		return
	bowl.set_charged(int(id.right(1)) - 1, true)
	Audio.play("horn_muffled", bowl.receivers[int(id.right(1)) - 1].global_position)
	Burst.at(get_parent(), bowl.receivers[int(id.right(1)) - 1].global_position + Vector3.UP * 1.2, "paper")
	if half == 1 or bowl.both():
		_from = global_position
		go_move(State.ACT, "settle")


func on_armour_hit() -> void:
	for r: ThreadRing in bowl.receivers:
		r.lit = 1.0


# Pose

func _run_pose(delta: float) -> void:
	rotation.y = yaw
	var want: Dictionary = {"flap": 1.0, "spread": 1.0, "bank": 0.0, "pitch": 0.0, "settle": 0.0}
	match state:
		State.DORMANT: want["bank"] = -0.28
		State.INTRO, State.HALF_BREAK: want.merge({"flap": 1.7, "pitch": -0.35}, true)
		State.TELL:
			if _move == "wave":
				want.merge({"flap": 2.4, "pitch": -0.5 * time}, true)
			else:
				want.merge({"spread": 0.5, "pitch": 0.3, "flap": 0.25}, true)
		State.ACT:
			match _move:
				"circle", "kites": want["bank"] = -0.35 if _dives % 2 or _move == "kites" else 0.35
				"dive": want.merge({"spread": 0.55, "pitch": 0.5 - time, "flap": 0.1}, true)
				"tail": want["flap"] = 0.7
				"settle": want.merge({"flap": 0.2, "settle": 1.0}, true)
		State.EXPOSED: want.merge({"flap": 0.12, "settle": 1.0}, true)
		State.CAPPED: want.merge({"flap": 2.2, "pitch": -0.2}, true)
		State.RELEASED: want.merge({"flap": 0.15, "spread": 0.75, "settle": 1.0}, true)
	for key: String in want:
		model.pose[key] = lerpf(model.pose[key], want[key], 1.0 - exp(-6.0 * delta))
	if state != State.ACT and state != State.TELL and state != State.DORMANT:
		bowl.lay_shadow(bowl.shadow, global_position, yaw, clampf(1.1 - (global_position.y - arena_centre.y) * 0.04, 0.4, 1.0))
	elif state == State.ACT and _move != "dive":
		bowl.lay_shadow(bowl.shadow, global_position, yaw, 0.75)
	model.show_clasp(is_exposed(), time)


func flash() -> void:
	create_tween().tween_method(model.flash, 0.6, 0.0, 0.18)


func on_set_free() -> void:
	## Fifty kites remember that they are fifty kites.
	Dialogue.request("GC_FREE")
	model.part_goals = bowl.region.dressing.vane_tops()
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(1.0)
	t.tween_property(model, "parted", 1.0, 6.0)
	t.tween_callback(func() -> void:
		bowl.region.set_restored(true)
		go(State.DORMANT))


func clasp_point() -> Vector3:
	return model.clasp.global_position


func frame_point() -> Vector3:
	return global_position + Vector3.UP * (1.8 if is_exposed() else 0.0)


func hit_radius() -> float:
	return 1.3
