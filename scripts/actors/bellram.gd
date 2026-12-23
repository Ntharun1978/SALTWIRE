class_name Bellram
extends Boss
## Mid-boss MC. Two hoof taps mean a straight run. Wool stops it, canvas throws it back.

var stage: BandStage
var model: BellramModel
var yaw: float = 0.0
var _move: String = ""
var _lanes: Array[FloorMark] = []
var _blare: FloorMark
var _dir: Vector3 = Vector3.FORWARD
var _from: Vector3
var _run_m: float = 0.0
var _screen: WoolScreen = null
var _hit: bool = false
var _taps: int = 0
var _to: Vector3
var _turn_at: Vector3
var _speed: float = 0.0
var _side: float = 1.0
var _nose: bool = false
var _hooks: int = 0


func _ready() -> void:
	super()
	model = BellramModel.new()
	add_child(model)
	for i: int in 2:
		var m: FloorMark = FloorMark.make("lane", Vector2(tune["lane_w"], 10.0))
		add_child(m)
		_lanes.append(m)
	_blare = FloorMark.make("circle", Vector2.ONE * float(tune["blare_r"]) * 2.0)
	add_child(_blare)
	entered(State.DORMANT)


func can_begin() -> bool:
	return QuestBook.is_done("Q_C1") and not QuestBook.is_done("B_MC")


func tell_for(id: String) -> float:
	## The charge has its own warning in each half. Extra moves keep theirs in the fight data.
	var s: float = float(tune[id + "_tell_s"]) if tune.has(id + "_tell_s") else float(half_spec()["attacks"][0]["tell_s"])
	return s * (float(Data.file("feel_r1")["combat"]["longer_tell_mult"]) if Settings.get_value("longer_tells") else 1.0)


func entered(next: State) -> void:
	if model == null:
		return
	for m: FloorMark in _lanes:
		m.visible = false
	_blare.visible = false
	_move = ""
	_speed = 0.0
	match next:
		State.DORMANT:
			stage.set_loose(false)
			model.show_wool(false)
			if QuestBook.is_done("B_MC"):
				_nose = true
				model.bell.visible = false
				global_position = stage.region.on_ground(-26, 26)
				yaw = PI * 0.8
			else:
				global_position = _floor(arena_centre + Vector3(2.5, 0, 0.5))
				yaw = PI / 2.0
		State.INTRO: Dialogue.request("MC_START")
		State.EXPOSED: model.show_wool(true)
		State.CAPPED, State.PATTERN: model.show_wool(false)
		State.HALF_BREAK:
			_from = global_position
			_to = stage.first.global_position + stage.first.face() * 3.0
			Dialogue.request("MC_HALF")
		State.RELEASED: stage.set_loose(false)


func _floor(at: Vector3) -> Vector3:
	return Vector3(at.x, arena_centre.y, at.z)


func go_move(next: State, id: String) -> void:
	go(next)
	_move = id


func next_move(_delta: float) -> void:
	step += 1
	var sets: Array = tune["half_one" if half == 1 else "half_two"]
	var list: Array = sets[opening_count % sets.size()]
	var id: String = list[step % list.size()]
	_hit = false
	_taps = 0
	_from = global_position
	_dir = player_flat().normalized() if player_flat().length() > 0.2 else Vector3.FORWARD
	match id:
		"trot":
			# Heads for the far side of the ring, by a different way round each time.
			_side = -_side
			var away: Vector3 = Geo.flat(arena_centre - world.player.global_position)
			away = away.normalized() if away.length() > 1.0 else Vector3.RIGHT
			_to = _floor(arena_centre + away.rotated(Vector3.UP, 0.35 * _side) * 7.6)
			go_move(State.ACT, id)
		"feint":
			Audio.play("tell_hoof_one", global_position)
			go_move(State.ACT, id)
		"blare":
			Audio.play("tell_blare", global_position)
			go_move(State.TELL, id)
		"charge", "hook":
			if id == "hook":
				_hooks += 1
				_turn_at = _hook_point()
			Audio.play("tell_hoof" if half == 1 else "tell_shake", global_position)
			go_move(State.TELL, id)


func _hook_point() -> Vector3:
	## A corner beside the ram, inside the ring.
	var side: Vector3 = _dir.rotated(Vector3.UP, PI / 2.0 * (1.0 if _hooks % 2 else -1.0))
	var at: Vector3 = global_position + (side + _dir * 0.25) * 6.0
	return _floor(arena_centre + Geo.flat(at - arena_centre).limit_length(10.0))


func run(delta: float) -> void:
	match state:
		State.TELL: _run_tell(delta)
		State.ACT: _run_act(delta)
		State.HALF_BREAK: _run_break()
	_run_pose(delta)


# Warnings

func _aim(from: Vector3, dir: Vector3) -> void:
	## Works out where a run ends: in wool that holds, or in the canvas.
	_screen = null
	_run_m = stage.rim_hit(from, dir)
	for s: WoolScreen in [stage.first, stage.second]:
		var m: float = s.meets(from, dir)
		if m > 0.0 and m < _run_m + 2.5:
			_screen = s
			_run_m = maxf(m - 1.5, 0.5)
			return


func _lane(i: int, from: Vector3, dir: Vector3, length: float, fill: float) -> void:
	var m: FloorMark = _lanes[i]
	var size: Vector2 = Vector2(float(tune["lane_w"]), maxf(length, 0.5))
	(m.mesh as PlaneMesh).size = size
	m.param("size", size)
	m.show_at(_floor(from + dir * length / 2.0), atan2(-dir.x, -dir.z), fill)


func bounce_dir(from: Vector3, dir: Vector3, length: float) -> Vector3:
	var n: Vector3 = Geo.flat(arena_centre - (from + dir * length)).normalized()
	var out: Vector3 = (dir - n * 2.0 * dir.dot(n)).normalized()
	# A glancing hit still comes back across the ring.
	return (out + n * 0.35).normalized()


func _run_tell(delta: float) -> void:
	if _move == "blare":
		_face(player_flat(), delta)
		_blare.show_at(_floor(global_position), 0.0, time / tell_for("blare"))
		if time >= tell_for("blare"):
			_blare.visible = false
			Events.shake.emit(0.3)
			if player_flat().length() < float(tune["blare_r"]) and world.player.global_position.y - arena_centre.y < 1.6:
				world.player.combat.hurt(tune["blare_damage"])
			go_move(State.ACT, "blare")
		return
	if _move == "bounce":
		_lane(0, global_position, _dir, _run_m, time / tell_for("bounce"))
		if time >= tell_for("bounce"):
			_start_run("bounce")
		return
	var length: float = tell_for("charge")
	var corner: Vector3 = _turn_at if _move == "hook" else global_position
	if time < length * float(tune["aim_lock"]):
		var to: Vector3 = Geo.flat(world.player.global_position - corner)
		_dir = to.normalized() if to.length() > 0.2 else _dir
	_aim(corner, _dir)
	if _move == "hook":
		var way: Vector3 = Geo.flat(_turn_at - global_position)
		_face(way, delta, 10.0)
		_lane(1, global_position, way.normalized(), way.length(), time / length)
		_lane(0, corner, _dir, _run_m, time / length)
	else:
		_face(_dir, delta, 12.0)
		_lane(0, global_position, _dir, _run_m, time / length)
		if _screen == null or not _screen.ready_to_muffle():
			# The way it will come back is drawn before it leaves.
			var end: Vector3 = global_position + _dir * _run_m
			var back: Vector3 = bounce_dir(global_position, _dir, _run_m)
			_lane(1, end, back, stage.rim_hit(end, back), 0.0)
		else:
			_lanes[1].visible = false
	_count_taps(length)
	if time >= length:
		_start_run(_move)


func _count_taps(length: float) -> void:
	var due: int = int(time / length > 0.16) + int(time / length > 0.5)
	if due > _taps:
		_taps = due
		Events.shake.emit(0.12)


func _start_run(id: String) -> void:
	_from = global_position
	_hit = false
	go_move(State.ACT, id)


# Runs

func _run_act(delta: float) -> void:
	match _move:
		"trot":
			var to: Vector3 = Geo.flat(_to - global_position)
			var pull: Vector3 = to.normalized() * float(tune["trot"])
			# Arcs around Iri instead of walking through her.
			var gap: Vector3 = player_flat()
			if gap.length() < 5.0:
				pull += -gap.normalized() * float(tune["trot"]) * 0.8
			_speed = pull.length()
			global_position = _floor(arena_centre + Geo.flat(global_position + pull * delta - arena_centre).limit_length(9.5))
			_face(pull, delta)
			if to.length() < 0.6 or time > float(tune["trot_s"]):
				go(State.PATTERN)
		"feint":
			_face(player_flat(), delta)
			if time >= float(tune["feint_s"]):
				go(State.PATTERN)
		"blare", "rest":
			if time >= float(tune["gap_s"]):
				go(State.PATTERN)
		"hook":
			var way: Vector3 = Geo.flat(_turn_at - _from)
			_speed = float(tune["run"])
			global_position = _floor(_from + way.limit_length(time * _speed))
			_face(way, delta, 14.0)
			_try_hit(_from, way.normalized(), way.length())
			if time * _speed >= way.length():
				_aim(_turn_at, _dir)
				_lane(0, _turn_at, _dir, _run_m, 1.0)
				_start_run("charge")
		"charge", "bounce":
			_speed = float(tune["run"]) if _move == "charge" else float(tune["bounce_run"])
			var done: float = minf(time * _speed, _run_m)
			global_position = _floor(_from + _dir * done)
			_face(_dir, delta, 18.0)
			_try_hit(_from, _dir, _run_m)
			if done >= _run_m:
				_arrive()


func _try_hit(from: Vector3, dir: Vector3, length: float) -> void:
	## Only the ram itself hurts, not the whole lane at once.
	var p: Player = world.player
	var off: Vector3 = Geo.flat(p.global_position - from)
	var along: float = off.dot(dir)
	var ahead: float = along - Geo.flat(global_position - from).dot(dir)
	var across: float = (off - dir * along).length()
	if not _hit and along > -0.5 and along < length + 1.6 and absf(ahead) < 1.5 and across < float(tune["lane_w"]) / 2.0 + 0.2 and p.global_position.y - arena_centre.y < 1.5:
		_hit = p.combat.hurt(tune["bounce_damage"] if _move == "bounce" else attack("charge")["damage"])


func _arrive() -> void:
	if _screen != null:
		var held: bool = _screen.ready_to_muffle()
		_screen.take_blow(held)
		if held:
			Audio.play("horn_muffled", global_position)
			Burst.at(get_parent(), _screen.global_position + Vector3.UP * 1.4, "heavy")
			Events.shake.emit(0.4)
			if _screen == stage.first:
				stage.snap_tie()
			open_clasp()
			return
		Events.toast.emit(Data.text("mc_loose"))
	stage.strike_canvas(global_position)
	Burst.at(get_parent(), global_position + _dir * 1.4 + Vector3.UP * 0.4, "dust")
	Events.shake.emit(0.3)
	if _move == "bounce":
		go_move(State.ACT, "rest")
		return
	# The canvas stretches, then slings it back.
	Audio.play("ram_bounce", global_position)
	_dir = bounce_dir(_from, _dir, _run_m)
	_aim(global_position, _dir)
	go_move(State.TELL, "bounce")


func _run_break() -> void:
	## Shakes itself, trots to the first screen and kicks it loose.
	var t: float = clampf((time - 0.5) / 1.3, 0.0, 1.0)
	global_position = _floor(_from.lerp(_to, smoothstep(0.0, 1.0, t)))
	_speed = _from.distance_to(_to) / 1.3 if t > 0.0 and t < 1.0 else 0.0
	var way: Vector3 = Geo.flat(_to - _from) if t < 1.0 else stage.first.face()
	yaw = lerp_angle(yaw, atan2(-way.x, -way.z), 0.14)
	if time > 2.2 and not stage.first.free:
		stage.set_loose(true)
		stage.first.take_blow(false)
		Audio.play("ram_bounce", stage.first.global_position)
		Events.shake.emit(0.5)


func on_armour_hit() -> void:
	## Shows what stops it.
	stage.first.flash(0.5)
	stage.second.flash(0.5)
	create_tween().tween_method(func(v: float) -> void:
		stage.first.flash(v)
		stage.second.flash(v), 0.5, 0.0, 0.5)


# Pose

func _face(dir: Vector3, delta: float, rate: float = 7.0) -> void:
	if dir.length() > 0.1:
		yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * delta))


func _run_pose(delta: float) -> void:
	rotation.y = yaw
	seat.settle(self, model, delta, 15.0, 8.0, 0.35, 0.6)
	var want: Dictionary = {}
	var rate: float = 10.0
	match state:
		State.DORMANT: want = _calm_pose()
		State.INTRO: want = {"neck": -0.5, "head": 0.5, "chest": 0.6 + 0.4 * sin(time * 9.0), "lift": 0.1}
		State.TELL: want = _tell_pose()
		State.ACT:
			if _move in ["charge", "hook", "bounce"]:
				want = {"neck": 1.0, "head": 0.55, "crouch": 0.35, "pitch": 0.12, "back": -0.1}
				rate = 18.0
			elif _move == "feint":
				# One tap, a snort and a sidelong look. No run follows.
				var t: float = time / float(tune["feint_s"])
				want = {"tap": sin(clampf(t * 2.6, 0.0, 1.0) * PI), "turn": sin(t * PI) * 0.9 * _side, "head": -0.3}
			elif _move in ["blare", "rest"]:
				want = {"neck": -0.3, "chest": 1.0 - time / float(tune["gap_s"]), "head": -0.4}
			else:
				want = {"neck": -0.25, "head": 0.1}
		State.EXPOSED: want = {"sit": 1.0, "neck": -0.4, "head": -0.25 + 0.1 * sin(time * 5.0), "turn": sin(time * 3.2) * 0.5, "chest": 0.35}
		State.CAPPED: want = {"turn": sin(time * 16.0) * 0.9, "lift": 0.15, "neck": -0.4}
		State.HALF_BREAK:
			want = {"turn": sin(time * 14.0) * 0.8} if time < 0.6 else {}
			if time > 1.8 and time < 2.5:
				want = {"pitch": 0.45, "neck": 0.9, "crouch": 0.3, "kick": sin(clampf((time - 2.0) / 0.45, 0.0, 1.0) * PI)}
		State.RELEASED: want = {"sit": 0.8, "neck": 0.5} if not _set_free else {"neck": 0.4, "head": -0.3, "turn": 0.3 * sin(time * 1.3)}
	model.drive(want, delta, rate)
	model.show_clasp(is_exposed(), time)


func _tell_pose() -> Dictionary:
	if _move == "blare":
		var t: float = time / tell_for("blare")
		return {"chest": t * (1.0 + 0.3 * sin(time * 26.0)), "neck": -0.7 * t, "head": -0.5 * t, "lift": 0.12 * t}
	if _move == "bounce":
		return {"crouch": 0.9, "pitch": -0.2, "neck": 0.9, "head": 0.4, "back": 0.25}
	var u: float = time / tell_for("charge")
	# Taps at one sixth and at one half, then it lowers its head.
	var tap: float = sin(clampf(u / 0.16, 0.0, 1.0) * PI) + sin(clampf((u - 0.34) / 0.16, 0.0, 1.0) * PI)
	var low: float = smoothstep(0.5, 0.9, u)
	return {"tap": tap, "crouch": 0.5 * low, "neck": 0.95 * low, "head": 0.4 * low, "pitch": -0.1 * low, "back": 0.28 * low, "chest": 0.25 + 0.6 * tap, "turn": sin(time * 15.0) * 0.75 * (1.0 - low) if half == 2 else 0.0}


func _calm_pose() -> Dictionary:
	if not _nose:
		return {"chest": 0.35 + 0.35 * sin(time * 2.6), "neck": -0.2}
	# The quiet animal grazes, and lifts its nose when Iri comes close.
	var to: Vector3 = player_flat()
	if to.length() < 5.0:
		_face(to, 1.0 / 60.0, 2.0)
		return {"neck": 0.35, "head": -0.55 + 0.1 * sin(time * 2.0)}
	return {"neck": 1.25, "head": 0.3 + 0.12 * sin(time * 4.0), "turn": 0.3 * sin(time * 0.5)}


func flash() -> void:
	create_tween().tween_method(model.flash, 0.7, 0.0, 0.18)


func on_set_free() -> void:
	model.show_wool(false)
	model.bell.visible = false
	stage.region.stair.lower()
	Dialogue.request("MC_FREE")
	# It leaves the ring by the ribbon and finds some grass.
	var goal: Array[Vector3] = [_floor(arena_centre + BandStage.dir(BandStage.DOORS[1]) * 9.0), _floor(arena_centre + BandStage.dir(BandStage.DOORS[1]) * 16.0), stage.region.on_ground(-26, 26)]
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(2.0)
	var from: Vector3 = global_position
	for q: Vector3 in goal:
		var leg: float = from.distance_to(q) / 3.4
		var a: Vector3 = from
		t.tween_method(func(v: float) -> void:
			global_position = a.lerp(q, v)
			_speed = 3.4
			yaw = lerp_angle(yaw, Geo.yaw_to(a, q), 0.12), 0.0, 1.0, leg)
		from = q
	t.tween_callback(func() -> void: go(State.DORMANT))


func clasp_point() -> Vector3:
	return global_position + Basis(Vector3.UP, yaw) * Vector3(0, 1.45, -1.1)


func frame_point() -> Vector3:
	return global_position + Vector3.UP * 2.4


func hit_radius() -> float:
	return 1.4
