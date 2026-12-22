class_name CinderTwins
extends Boss
## Mid-boss MB. Two ceramic hares, one of them an image. This node is the real one: it has weight, a shadow and prints.
## First half: follow the prints after they land. Second half: steam hides them until a vent frosts the cold wall.

const RIM: float = 11.6

var region: RegionKiln
var model: HareModel
var image: TwinImage
var prints: HarePrints
var frost: FrostWall
var yaw: float = 0.0
var _move: String = ""
var _marks: Array[FloorMark] = []
var _waves: Array[FloorMark] = []
var _lanes: Array[FloorMark] = []
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _turn: Array[float] = [0.0, 0.0]
var _flight: float = -1.0
var _hit: bool = false
var _springs: int = 0
var _side: float = 1.0
var _venting: float = -1.0
var _cool: float = 0.0
var _next_hop: float = 0.0
var _hiss: float = 0.0
var _steam: Array[CPUParticles3D] = []
var _vents: Array[ThreadRing] = []
var _wall: ThreadRing


func _ready() -> void:
	super()
	model = HareModel.make(false)
	add_child(model)
	image = TwinImage.new()
	image.twins = self
	region.add_child(image)
	prints = HarePrints.new()
	region.add_child(prints)
	prints.global_position = arena_centre
	for i: int in 2:
		_marks.append(FloorMark.make("circle", Vector2.ONE * float(tune["land_r"]) * 2.0))
		_waves.append(FloorMark.make("ring", Vector2.ONE * float(tune["wave_m"]) * 2.0))
		_lanes.append(FloorMark.make("lane", Vector2(tune["dash_w"], tune["dash_m"])))
	for m: FloorMark in _marks + _waves + _lanes:
		add_child(m)
	_make_vents()
	Events.pulse_returned.connect(_on_pulse)
	Events.quest_completed.connect(func(id: String) -> void:
		if id == "B_MB" and state == State.DORMANT and is_inside_tree():
			entered(State.DORMANT))
	entered(State.DORMANT)


func _make_vents() -> void:
	_wall = ThreadRing.make("COLD_WALL", "signal", ["MB_VENT_1", "MB_VENT_2"], "drum")
	region.add_child(_wall)
	_wall.global_position = region.pt("COLD_WALL")
	for id: String in ["MB_VENT_1", "MB_VENT_2"]:
		var r: ThreadRing = ThreadRing.make(id, "signal", ["COLD_WALL"], "drum")
		r.is_source = true
		r.enabled = func() -> bool: return _venting >= 0.0
		region.add_child(r)
		r.global_position = region.pt(id)
		_vents.append(r)
	for a: float in [0.4, 1.7, 2.9, 4.1, 5.4]:
		var s: CPUParticles3D = Steam.make(9, 3.4, 0.35, 2.4)
		region.add_child(s)
		s.global_position = arena_centre + Vector3(cos(a), 0.05, sin(a)) * 7.0
		_steam.append(s)
	for r: ThreadRing in _vents:
		var s: CPUParticles3D = Steam.make(12, 1.3, 2.6, 0.9)
		region.add_child(s)
		s.global_position = r.global_position + Vector3.UP * 0.4
		_steam.append(s)
	frost = FrostWall.new()
	region.add_child(frost)
	frost.global_position = region.pt("COLD_WALL") + Vector3(0, 0, -0.42)


func can_begin() -> bool:
	return QuestBook.is_done("Q_B1") and not QuestBook.is_done("B_MB")


func is_free() -> bool:
	return QuestBook.is_done("B_MB")


func _place(at: Vector3) -> Vector3:
	var p: Vector3 = arena_centre + Geo.flat(at - arena_centre).limit_length(RIM)
	return Vector3(p.x, arena_centre.y, p.z)


func entered(next: State) -> void:
	if image == null or image.model == null:
		return
	for m: FloorMark in _marks + _waves + _lanes:
		m.visible = false
	_move = ""
	if next != State.TELL and next != State.ACT:
		_stop_vents()
	if next == State.PATTERN and half == 2:
		frost.clear()
	match next:
		State.DORMANT:
			_flight = -1.0
			prints.clear()
			frost.clear()
			_fog(false)
			visible = not is_free()
			for i: int in 2:
				_to[i] = _place(arena_centre + Vector3(-6.5 if i == 0 else 6.5, 0, -2.5))
				_turn[i] = -PI / 2.0 if i == 0 else PI / 2.0
			_stand()
			yaw = _turn[0]
		State.INTRO: Dialogue.request("MB_START")
		State.HALF_BREAK:
			Dialogue.request("MB_HALF")
			Audio.play("steam_hiss", arena_centre)
			_leap_to(arena_centre + Vector3(-3.4, 0, -7.6), arena_centre + Vector3(3.4, 0, -7.6))
		State.CAPPED: _trade_places()
		State.RELEASED:
			_fog(false)
			model.frost(0.0)


func _fog(on: bool) -> void:
	for s: CPUParticles3D in _steam:
		s.emitting = on


# What they do

func next_move(_delta: float) -> void:
	step += 1
	var sets: Array = tune["half_one" if half == 1 else "half_two"]
	var list: Array = sets[opening_count % sets.size()]
	_hit = false
	var pick: String = list[step % list.size()]
	if pick == "vent" and _cool > 0.0:
		pick = "hop"
		step -= 1
	match pick:
		"hop":
			_hop()
			go_move("hop", State.ACT)
		"spring":
			_springs += 1
			_side = 1.0 if _springs % 2 else -1.0
			_aim_spring()
			Audio.play("tell_hare", arena_centre)
			go_move("spring", State.TELL)
		"cross":
			Audio.play("tell_hare", arena_centre)
			go_move("cross", State.TELL)
		"thump":
			Audio.play("drum_mallet", arena_centre)
			go_move("thump", State.TELL)
		"vent":
			_open_vents()
			go_move("vent", State.ACT)


func go_move(id: String, next: State) -> void:
	go(next)
	_move = id


func _hop() -> void:
	## Opposite arcs round the yard, so eyes alone cannot keep them apart.
	var a: Vector3 = Geo.flat(_to[0] - arena_centre)
	var turned: Vector3 = (a.normalized() if a.length() > 0.5 else Vector3.RIGHT).rotated(Vector3.UP, float(tune["hop_turn"]) * _side) * float(tune["hop_r"])
	_side = -_side
	_leap_to(arena_centre + turned, arena_centre - turned)


func _trade_places() -> void:
	_leap_to(_to[1], _to[0])


func _leap_to(real: Vector3, false_one: Vector3) -> void:
	prints.press(_to[0], _turn[0])
	for i: int in 2:
		_from[i] = _to[i]
		_to[i] = _place(real if i == 0 else false_one)
		var way: Vector3 = _to[i] - _from[i]
		if way.length() > 0.3:
			_turn[i] = atan2(-way.x, -way.z)
	_flight = 0.0


func _aim_spring() -> void:
	## One ring on Iri, one beside her. Which of them will hold the real hare changes.
	var here: Vector3 = _place(world.player.global_position)
	var across: Vector3 = Geo.flat(here - _to[0]).normalized().rotated(Vector3.UP, PI / 2.0) * float(tune["ring_gap"])
	var beside: Vector3 = here + across * _side
	if Geo.flat_distance(beside, arena_centre) > RIM:
		beside = here - across * _side
	var near_is_real: bool = _springs % 3 != 1
	_marks[0].global_position = here if near_is_real else _place(beside)
	_marks[1].global_position = _place(beside) if near_is_real else here


func run(delta: float) -> void:
	_cool = maxf(_cool - delta, 0.0)
	match state:
		State.TELL: _run_tell()
		State.ACT: _run_act(delta)
	if _flight >= 0.0:
		_fly(delta)
	if _venting >= 0.0:
		_run_vents(delta)
	_run_pose(delta)


func tell_length() -> float:
	if _move == "spring":
		return tell_for("spring")
	return float(tune[_move + "_tell_s"]) * tell_for("spring") / float(attack("spring")["tell_s"])


func _run_tell() -> void:
	var t: float = time / tell_length()
	match _move:
		"spring":
			if t < float(tune["aim_lock"]):
				_aim_spring()
			for i: int in 2:
				_marks[i].show_at(Vector3(_marks[i].global_position.x, arena_centre.y, _marks[i].global_position.z), 0.0, t)
				_look(i, _marks[i].global_position)
		"cross":
			for i: int in 2:
				if t < float(tune["aim_lock"]):
					_look(i, world.player.global_position)
				_lanes[i].show_at(_to[i] + _dir(i) * float(tune["dash_m"]) / 2.0, _turn[i], t)
		"thump":
			for i: int in 2:
				_look(i, world.player.global_position)
				_marks[i].show_at(_to[i], 0.0, t)
				_waves[i].param("width", 0.012)
				_waves[i].param("radius", 0.985)
				_waves[i].show_at(_to[i])
	if t >= 1.0:
		_strike()


func _strike() -> void:
	var move: String = _move
	var spots: Array[Vector3] = [_marks[0].global_position, _marks[1].global_position]
	go_move(move, State.ACT)
	match move:
		"spring": _leap_to(spots[0], spots[1])
		"cross":
			var run_m: float = float(tune["dash_m"])
			var ends: Array[Vector3] = [_to[0] + _dir(0) * run_m, _to[1] + _dir(1) * run_m]
			_leap_to(ends[0], ends[1])
			Audio.play("dodge", _from[0])
		"thump":
			Audio.play("drum_ring", _to[0])
			prints.press(_to[0], _turn[0])


func _dir(i: int) -> Vector3:
	return Geo.yaw_dir(_turn[i])


func _look(i: int, at: Vector3) -> void:
	var way: Vector3 = Geo.flat(at - _to[i])
	if way.length() > 0.3:
		_turn[i] = atan2(-way.x, -way.z)


func _low() -> bool:
	return world.player.global_position.y - arena_centre.y < 1.1


func _run_act(delta: float) -> void:
	var p: Player = world.player
	match _move:
		"hop":
			if time > float(tune["hop_s"]) + float(tune["gap_s"]):
				go(State.PATTERN)
		"spring":
			for i: int in 2:
				_marks[i].visible = _flight >= 0.0
			if _flight < 0.0:
				if half == 1:
					open_clasp()
				else:
					go(State.PATTERN)
		"cross":
			var way: Vector3 = Geo.flat(_to[0] - _from[0]).normalized()
			var to: Vector3 = Geo.flat(p.global_position - _from[0])
			var along: float = to.dot(way)
			if _flight >= 0.0 and not _hit and _low() and absf(along - Geo.flat_distance(global_position, _from[0])) < 1.5 and (to - way * along).length() < float(tune["dash_w"]) / 2.0:
				_hit = p.combat.hurt(tune["extra_damage"])
			if _flight < 0.0 and time > float(tune["dash_s"]) + float(tune["gap_s"]) + 0.3:
				go(State.PATTERN)
		"thump": _run_waves(p)
		"vent":
			_next_hop -= delta
			if _next_hop <= 0.0 and _flight < 0.0:
				_next_hop = float(tune["vent_hop_s"])
				_hop()


func _run_waves(p: Player) -> void:
	var reach: float = float(tune["wave_speed"]) * time
	for i: int in 2:
		_waves[i].show_at(_to[i])
		_waves[i].param("radius", reach / float(tune["wave_m"]))
		_waves[i].param("width", 0.05 if i == 0 else 0.018)
	var gap: float = Geo.flat_distance(p.global_position, _to[0])
	var standing: bool = p.global_position.y - world.ground_height(p.global_position) < 0.35
	if not _hit and standing and absf(reach - gap) < 0.4 and gap < float(tune["wave_m"]):
		_hit = p.combat.hurt(tune["extra_damage"])
	if reach > float(tune["wave_m"]):
		go(State.PATTERN)


func _fly(delta: float) -> void:
	var length: float = float(tune["dash_s"] if _move == "cross" else tune["spring_s"] if _move == "spring" else tune["hop_s"])
	_flight += delta / length
	var t: float = minf(_flight, 1.0)
	var high: float = 0.5 if _move == "cross" else 5.2 if _move == "spring" else 2.2
	var up: Vector3 = Vector3.UP * high * 4.0 * t * (1.0 - t)
	global_position = _from[0].lerp(_to[0], t) + up
	image.global_position = _from[1].lerp(_to[1], t) + up
	if _flight >= 1.0:
		_flight = -1.0
		_land()


func _land() -> void:
	prints.press(_to[0], _turn[0])
	Audio.play("hare_thump", _to[0])
	Burst.at(region, _to[0] + Vector3.UP * 0.1, "dust")
	if _move != "spring" or _hit:
		return
	var p: Player = world.player
	if Geo.flat_distance(p.global_position, _to[0]) < float(tune["land_r"]) - 0.1 and _low():
		_hit = p.combat.hurt(attack("spring")["damage"])


# Steam

func _open_vents() -> void:
	_venting = 0.0
	_next_hop = 0.2
	_hiss = 0.0
	if not _steam[0].emitting:
		_fog(true)


func _run_vents(delta: float) -> void:
	_venting += delta
	_hiss -= delta
	if _hiss <= 0.0:
		_hiss = 1.6
		Audio.play("steam_hiss", _vents[int(_venting) % 2].global_position, 0.7)
	var tool: ThreadTool = world.player.thread
	var linked: SignalLink = null
	for r: ThreadRing in _vents:
		linked = tool.link_from(r.ring_id) if linked == null else linked
		r.lit = 1.0
		if auto_pair() and tool.link == null and _venting > 1.0 and Geo.flat_distance(r.global_position, world.player.global_position) < 6.0:
			tool.origin = r
			tool.target = _wall
			tool.commit()
	if linked != null and linked._age > float(tune["vent_send_s"]):
		linked.send()
	if _venting > float(tune["vent_s"]) + signal_bonus() + (2.0 if linked != null else 0.0):
		# Nobody caught the steam. It blows off harmlessly and the vents need a moment.
		Audio.play("steam_hiss", arena_centre)
		_stop_vents()
		_cool = float(tune["vent_reset_s"])
		go(State.PATTERN)


func _stop_vents() -> void:
	_venting = -1.0


func _on_pulse(id: String) -> void:
	if id != "COLD_WALL" or half != 2 or _move != "vent":
		return
	_flight = -1.0
	global_position = _to[0]
	image.global_position = _to[1]
	_stop_vents()
	Audio.play("cold_shock", frost.global_position)
	open_clasp()


func on_image_hit() -> void:
	## A puff, a quiet pop, and a hint.
	Audio.play("hare_puff", image.global_position)
	Burst.at(region, image.clasp_point(), "dust")
	prints.point_out()


# Pose

func _stand() -> void:
	global_position = _to[0]
	image.global_position = _to[1]


func _run_pose(delta: float) -> void:
	if not visible:
		image.tick(delta, false)
		return
	yaw = lerp_angle(yaw, _turn[0], 1.0 - exp(-9.0 * delta))
	rotation.y = yaw
	image.rotation.y = lerp_angle(image.rotation.y, _turn[1], 1.0 - exp(-9.0 * delta))
	image.tick(delta, not (is_exposed() and half == 2) and state != State.RELEASED)
	var want: Dictionary = {"lungs": 0.5 + 0.2 * sin(time * 2.4), "ears": 0.0}
	var rate: float = 9.0
	match state:
		State.DORMANT: want = {"crouch": 1.0, "head": 0.4, "ears": 0.9, "lungs": 0.5 + 0.45 * sin(time * 1.6)}
		State.INTRO: want = {"stand": smoothstep(0.2, 0.6, time), "ears": -0.3, "lungs": 1.0, "beat": 1.0 if time > 1.0 else 0.0}
		State.TELL:
			var t: float = time / tell_length()
			if _move == "thump":
				want = {"stand": 0.35, "stamp": t, "beat": 0.6, "ears": -0.2, "lungs": 0.8}
			elif _move == "cross":
				want = {"crouch": 0.7, "tip": -0.1, "head": 0.3, "ears": 1.2, "lungs": 0.4 + t, "stamp": 0.35}
			else:
				want = {"crouch": 1.0, "tip": -0.16 * t, "ears": 0.7, "lungs": 0.3 + 1.1 * t}
		State.EXPOSED:
			# Winded. The bellows work hard, and the chest hangs open.
			want = {"crouch": 0.55, "tip": 0.12, "head": 0.25, "ears": 0.55, "lungs": 0.7 + 0.6 * sin(time * 8.0)}
		State.CAPPED: want = {"stand": 0.5, "ears": -0.4, "lungs": 1.2}
		State.HALF_BREAK: want = {"stand": 1.0, "beat": 1.0, "ears": -0.4, "lungs": 1.2}
		State.RELEASED: want = {"crouch": 0.8, "head": 0.2, "ears": 0.5, "lungs": 0.5}
	if _flight >= 0.0:
		var t: float = minf(_flight, 1.0)
		want.merge({"stretch": sin(minf(t * 1.25, 1.0) * PI), "stand": 0.0, "stamp": 0.0, "crouch": 0.0, "tip": lerpf(0.45, -0.40, t), "ears": 1.0}, true)
		rate = 18.0
	model.drive(want, delta, rate, is_exposed())
	image.model.drive(want, delta, rate, is_exposed() and half == 1)
	var seen: bool = is_exposed() and half == 2
	model.frost(1.0 if seen else 0.0)
	if seen:
		frost.draw_hare(global_position)


func flash() -> void:
	create_tween().tween_method(model.flash, 0.7, 0.0, 0.18)


func on_set_free() -> void:
	## Both of them jump on the cart. The image has weight now: something finally holds it.
	Dialogue.request("MB_FREE")
	var seats: Array[Vector3] = [region.cart.pump_seat(0), region.cart.pump_seat(1)]
	var starts: Array[Vector3] = [global_position, image.global_position]
	image.model.visible = true
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(1.6)
	t.tween_method(func(v: float) -> void:
		for i: int in 2:
			var n: Node3D = self if i == 0 else image
			n.global_position = starts[i].lerp(seats[i], v) + Vector3.UP * 5.0 * sin(v * PI)
			n.scale = Vector3.ONE * lerpf(1.0, KilnCart.PUMP_SIZE, v), 0.0, 1.0, 1.7)
	t.tween_callback(func() -> void:
		scale = Vector3.ONE
		image.scale = Vector3.ONE
		go(State.DORMANT)
		region.cart.show_pumps())


func clasp_point() -> Vector3:
	return global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0.95, -0.7)


func frame_point() -> Vector3:
	if is_exposed():
		return global_position + Vector3.UP * 1.8
	return global_position.lerp(image.global_position, 0.5) + Vector3.UP * 1.8


func hit_radius() -> float:
	return 1.2
