class_name LocksmithEel
extends Boss
## Mid-boss MD. It swims the channels, and a raised key shows where it will come up.
## Stand near a rail and step aside: the padlock bites the rail. Below half it locks one platform. Knock at the
## lamp, wait for the hand, then send the charge from its key through the open palm.

const WATER: float = EelCourse.WATER

var region: RegionDeep
var course: EelCourse
var model: EelModel
var water: EelWater
var props: EelProps
var head: Vector3
var locked: int = -1
var caught: bool = false
var lane_end: Vector3
var _move: String = ""
var _acting: EelActing = EelActing.new(self)
var _swim_s: float = 1.0
var _from: Vector3
var _dir: Vector3 = Vector3.FORWARD
var _entry: Vector3
var _side: float = 1.0
var _hit: bool = false
var _extra_key: bool = false
var _extra_palm: bool = false
var _tail_spot: Vector3
var _jets: Array[Vector3] = []
var _frame: Vector3
var _idle_turn: float = 0.0


func _ready() -> void:
	super()
	course = EelCourse.new(region, arena_centre, tune)
	model = EelModel.new()
	model.bed = course.bed
	add_child(model)
	water = EelWater.new()
	add_child(water)
	water.build(self)
	props = EelProps.new()
	props.eel = self
	add_child(props)
	Events.pulse_returned.connect(_on_pulse)
	Events.thread_linked.connect(_on_linked)
	entered(State.DORMANT)
	CaveKit.limit.call_deferred(self, 70.0)


func can_begin() -> bool:
	return QuestBook.is_done("Q_D1") and not QuestBook.is_done("B_MD")


func _pick_entry() -> Vector3:
	## A new side of Iri's platform each time: left, middle, right.
	var i: int = course.platform_at(world.player.global_position)
	var a: float = region.PLATFORMS[i]
	_side = -_side
	if opening_count % 2 == 1 and step % 2 == 0:
		return course.spot(a, tune["rest_in"])
	return course.spot(a + _side * float(tune["entry_deg"]), tune["lane_ring"])


# Flow

func entered(next: State) -> void:
	if model == null:
		return
	water.clear()
	_move = ""
	caught = caught and next in [State.ACT, State.EXPOSED]
	model.raised = -1
	if next != State.TELL and next != State.ACT:
		_stop_spark()
	match next:
		State.DORMANT:
			unlock()
			model.show_clasp(false, 0.0)
			head = course.spot(200.0, tune["lane_ring"])
			_entry = head
			model.settle(head, Vector3.FORWARD)
		State.INTRO:
			head = course.spot(150.0, tune["lane_ring"])
			Audio.play("eel_ripple", head)
			course.route(head, course.spot(36.0, tune["lane_ring"]))
			Dialogue.request("MD_START")
		State.EXPOSED:
			_extra_key = false
			_extra_palm = false
			model.raised = 3
		State.HALF_BREAK:
			course.route(head, course.spot(course.angle(head) + 160.0, tune["lane_ring"]))
			_lock_one()
			Dialogue.request("MD_HALF")
		State.RELEASED: unlock()


func go_move(next: State) -> void:
	var keep: String = _move
	go(next)
	_move = keep


func next_move(_delta: float) -> void:
	step += 1
	var list: Array = tune["half_one" if half == 1 else "half_two"]
	_move = list[step % list.size()]
	_hit = false
	_from = head
	var p: Vector3 = world.player.global_position
	match _move:
		"glide", "feint":
			_entry = _pick_entry()
			course.route(head, _entry)
			_swim_s = maxf(float(tune["glide_s" if _move == "glide" else "dash_s"]), course.path.get_baked_length() / float(tune["swim_speed"]))
			if _move == "feint":
				Audio.play("reed_1", head)
				go_move(State.TELL)
			else:
				Audio.play("reed_1", _entry)
				go_move(State.ACT)
		"tail":
			_tail_spot = course.ground_spot(p, 5.0)
			model.tail_root = course.channel_near(_tail_spot)
			Audio.play("crank_rail", model.tail_root)
			go_move(State.TELL)
		"chord":
			_jets.clear()
			Audio.play("eel_ripple", head, 1.25)
			go_move(State.TELL)
		"breach":
			_aim()
			Audio.play("eel_ripple", head)
			go_move(State.TELL)
		"spark":
			_entry = course.spot(region.PLATFORMS[course.platform_at(p)], 3.4)
			course.route(head, _entry)
			_swim_s = maxf(float(tune["dash_s"]), course.path.get_baked_length() / float(tune["swim_speed"]))
			Audio.play("reed_1", _entry, 1.2)
			go_move(State.TELL)


# Every frame

func run(delta: float) -> void:
	match state:
		State.DORMANT:
			if not QuestBook.is_done("B_MD"):
				head = course.spot(200.0 + fight_idle(delta), tune["lane_ring"], WATER - 0.35)
			else:
				_wander(delta)
		State.INTRO: _swim(time / float(tune["intro_s"]), 0.5)
		State.TELL: _run_tell(delta)
		State.ACT: _run_act(delta)
		State.CAPPED, State.HALF_BREAK: _run_recoil()
		State.RELEASED: _run_goodbye()
	if is_sparking():
		_run_spark(delta)
	global_position = head
	_acting.pose(state, _move, time, delta)
	_frame = _frame.lerp(arena_centre.lerp(head, 0.7), 1.0 - exp(-4.0 * delta))


func fight_idle(delta: float) -> float:
	_idle_turn += delta * 9.0
	return _idle_turn


func _wander(delta: float) -> void:
	## Free, it goes round playing to itself.
	head = course.spot(fight_idle(delta), tune["lane_ring"], WATER + 0.1 + 0.25 * sin(time * 0.8))
	model.play_keys = 0.8


func _swim(t: float, hump: float = 0.0) -> void:
	var u: float = clampf(smoothstep(0.0, 1.0, t), 0.0, 1.0)
	var p: Vector3 = course.path.sample_baked(u * course.path.get_baked_length())
	head = p + Vector3.UP * hump * maxf(0.0, sin(time * 5.0)) * 0.7


func _run_tell(_delta: float) -> void:
	match _move:
		"feint":
			water.ripple(head, time / float(tune["feint_s"]) * 0.7)
			water.arrow(_entry, region.platform(course.platform_at(world.player.global_position)))
			model.raised = 12
			if time >= float(tune["feint_s"]):
				go_move(State.ACT)
		"tail":
			var t: float = time / slow(tune["tail_tell_s"])
			if t < 0.6:
				_tail_spot = course.ground_spot(world.player.global_position, 5.0)
			model.tail_to = _tail_spot
			water.circle(0, _tail_spot, tune["tail_r"], t)
			if t >= 1.0:
				go_move(State.ACT)
		"chord": _run_chord()
		"breach":
			var t: float = time / tell_for("breach")
			if t < float(tune["breach_lock"]):
				_aim()
			water.ripple(_from, t)
			water.lane(_from, lane_end, tune["lane_w"], t)
			if t >= 1.0:
				caught = _will_catch()
				go_move(State.ACT)
		"spark":
			_swim(time / _swim_s)
			water.arrow(_entry, region.platform(course.platform_at(_entry)))
			if time >= _swim_s:
				props.spark = 0.0
				go_move(State.ACT)


func slow(seconds: float) -> float:
	## Extra warnings follow the same assist as the ones in bosses.json.
	return seconds * (float(Data.file("feel_r1")["combat"]["longer_tell_mult"]) if Settings.get_value("longer_tells") else 1.0)


func _run_chord() -> void:
	## Three keys, three spots, one after the other.
	var tell: float = slow(tune["chord_tell_s"])
	var gap: float = tune["chord_gap_s"]
	if _jets.size() < 3 and time >= _jets.size() * gap:
		_jets.append(course.ground_spot(world.player.global_position, 5.2))
		if _jets.size() > 1:
			Audio.play("reed_1", _jets[-1], 1.0 + 0.2 * _jets.size())
	model.raised = clampi(int(time / gap), 0, 2) * 2 + 1
	for i: int in _jets.size():
		var t: float = (time - i * gap) / tell
		water.circle(i, _jets[i], tune["chord_r"], t)
		if t >= 1.0 and not water.has_jet(i):
			water.jet(i, _jets[i])
			Audio.play("dodge", _jets[i], 0.6)
			var p: Player = world.player
			if Geo.flat_distance(p.global_position, _jets[i]) < float(tune["chord_r"]) and p.global_position.y < arena_centre.y + 1.4:
				p.combat.hurt("light")
	if time >= tell + 2.0 * gap + float(tune["chord_rest_s"]):
		go(State.PATTERN)


func _run_act(_delta: float) -> void:
	match _move:
		"glide", "feint":
			_swim(time / _swim_s, 0.5)
			water.arrow(_entry, region.platform(course.platform_at(world.player.global_position)))
			model.raised = 3 + int(time * 6.0) % 3
			if time >= _swim_s:
				go(State.PATTERN)
		"tail":
			water.circle(0, _tail_spot, tune["tail_r"], 1.0)
			if not _hit and time >= float(tune["tail_act_s"]) * 0.55:
				_hit = true
				Events.shake.emit(0.35)
				Audio.play("strike_heavy", _tail_spot)
				var p: Player = world.player
				if Geo.flat_distance(p.global_position, _tail_spot) < float(tune["tail_r"]) and absf(p.global_position.y - _tail_spot.y) < 1.0:
					p.combat.hurt("light")
			if time >= float(tune["tail_act_s"]) + float(tune["tail_rest_s"]):
				go(State.PATTERN)
		"breach": _run_breach()


# The breach

func _aim() -> void:
	## Through Iri, to the first open water behind her.
	var p: Vector3 = world.player.global_position
	var flat: Vector3 = Geo.flat(p - _from)
	_dir = flat.normalized() if flat.length() > 0.6 else Geo.flat(arena_centre - _from).normalized()
	var c: Vector3 = region.platform(course.platform_at(p))
	var at: Vector3 = p
	for i: int in 60:
		at += _dir * 0.2
		if Geo.flat_distance(at, c) > float(tune["platform_r"]) - 0.35:
			break
	lane_end = Vector3(at.x, arena_centre.y, at.z)


func _will_catch() -> bool:
	## The rail stops the jaw if Iri drew it to the edge.
	var to: Vector3 = Geo.flat(lane_end - _from)
	return Geo.flat(world.player.global_position - _from).dot(to.normalized()) > to.length() - float(tune["rail_reach"])


func _run_breach() -> void:
	var length: float = tune["breach_s"]
	var t: float = clampf(time / length, 0.0, 1.0)
	var goal: Vector3 = lane_end + Vector3.UP * 0.42 if caught else lane_end + _dir * 2.2 + Vector3.UP * WATER
	var top: float = 2.3
	head = _from.lerp(goal, t)
	head.y = lerpf(_from.y, goal.y, t) + sin(t * PI) * top
	water.lane(_from, lane_end, tune["lane_w"], 1.0)
	if time < 0.05:
		water.splash(_from)
	var p: Player = world.player
	var to: Vector3 = p.global_position + Vector3.UP * 0.9 - head
	if not _hit and t < 1.0 and Geo.flat(to).length() < float(tune["lane_w"]) / 2.0 + 0.35 and absf(to.y) < 2.4:
		_hit = p.combat.hurt(attack("breach")["damage"])
	if t < 1.0:
		return
	if caught:
		Events.shake.emit(0.4)
		Audio.play("jaw_catch", head)
		open_clasp()
		caught = true
	else:
		if time < length + 0.05:
			water.splash(head)
		if time >= length + float(tune["miss_s"]):
			head = Vector3(head.x, arena_centre.y + WATER, head.z)
			go(State.PATTERN)


# The second half

func _lock_one() -> void:
	## Never the platform Iri stands on.
	var here: int = course.platform_at(world.player.global_position)
	locked = (here + 1 + randi() % 2) % 3
	props.lock_platform(locked)


func unlock() -> void:
	locked = -1
	props.lock_platform(-1)


func _run_spark(delta: float) -> void:
	model.raised = 0
	model.play_keys = 1.0
	head = _entry + Vector3.UP * (0.75 + 0.1 * sin(props.spark * 6.0))
	if props.run_charge(delta):
		_stop_spark()
		head = Vector3(head.x, arena_centre.y + WATER, head.z)
		go(State.PATTERN)


func _stop_spark() -> void:
	model.play_keys = 0.0
	if props != null:
		props.stop_charge()


func is_sparking() -> bool:
	return props != null and props.spark >= 0.0


func _on_pulse(id: String) -> void:
	if id != "EEL_PALM" or not is_sparking():
		return
	if props.lamp.shown != ShutterLamp.Sign.PALM:
		# A barred shutter sends it back. Nothing is lost.
		Audio.play("thread_fail", props.lamp.global_position)
		Events.toast.emit(Data.text("lamp_barred"))
		return
	_stop_spark()
	props.lamp.show_sign(ShutterLamp.Sign.BARRED)
	var c: Vector3 = region.platform(course.platform_at(_entry))
	head = _entry.lerp(Vector3(c.x, _entry.y, c.z), 0.36)
	head.y = arena_centre.y + 0.42
	open_clasp()


# Openings

func take_hit(damage: float, from: Vector3) -> void:
	super(damage, from)
	# Striking from the side of the raised key holds the lock open a little longer, once.
	if state == State.EXPOSED and not _extra_key and from.distance_to(model.key_point()) < 2.6:
		_extra_key = true
		open_s += float(tune["key_bonus_s"])
		Audio.play("reed_1", head, 1.4)


func _on_linked(from: String, to: String, _kind: String) -> void:
	if from == "EEL_JAW" and to == "EEL_LATCH" and state == State.EXPOSED and not _extra_palm:
		_extra_palm = true
		open_s += float(tune["palm_bonus_s"])
		Audio.play("palm_lamp", head)


func _run_recoil() -> void:
	## Pulls free and slips back into the water.
	if state == State.HALF_BREAK:
		_swim(clampf((time - 0.4) / (float(tune["half_break_s"]) - 0.6), 0.0, 1.0), 0.8)
	else:
		var w: Vector3 = course.channel_near(head)
		head = head.lerp(w + Vector3.UP * 0.6 * maxf(0.0, 0.5 - time), 0.12)


func _run_goodbye() -> void:
	if not _set_free:
		head = head.lerp(Vector3(head.x, arena_centre.y + (0.42 if course.on_platform(head) else 0.2), head.z), 0.1)


func on_set_free() -> void:
	Dialogue.request("MD_FREE")
	course.route(head, course.spot(course.angle(head) + 170.0, tune["lane_ring"]))
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(v: float) -> void: _swim(v, 1.0), 0.0, 1.0, 4.0)
	t.tween_callback(func() -> void: go(State.DORMANT))


func flash() -> void:
	create_tween().tween_method(model.flash, 0.7, 0.0, 0.18)


func clasp_point() -> Vector3:
	return head + Vector3.UP * 0.5


func frame_point() -> Vector3:
	return Vector3(_frame.x, arena_centre.y + 2.2, _frame.z)


func hit_radius() -> float:
	return 1.0
