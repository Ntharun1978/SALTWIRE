class_name InwardLight
extends Boss
## Guardian GD. A hermit crab that carries a lighthouse and has looked inward for too long.
## Hide behind a screen while its eye sweeps past. The dish beside that screen keeps the light: link it to the lamp
## with the open palm, and the light turns the shell until the winding key shows. Below half it breaks hiding
## places, and a barred lamp lights first.

const WALK: float = 5.5

var region: RegionDeep
var model: CrabModel
var yard: LightYard
var spot: Vector3
var yaw: float = PI
var beam_deg: float = 180.0
var _wall: AnimatableBody3D
var _acting: CrabActing = CrabActing.new(self)
var _move: String = ""
var _start: float = 0.0
var _turn: float = 1.0
var _hit: bool = false
## Seconds since a dish caught the light, or -1.
var _held: float = -1.0
var _sent: bool = false
var _palm: int = 0
var _last_screen: int = 0
var _aim: Vector3 = Vector3.ZERO
var _drops: Array[Vector3] = []
var _trail: Array[Vector3] = []
var _at_sea: bool = false


func _ready() -> void:
	super()
	model = CrabModel.new()
	model.ground = _floor
	add_child(model)
	yard = LightYard.new()
	yard.boss = self
	add_child(yard)
	_wall = AnimatableBody3D.new()
	_wall.collision_layer = 1
	_wall.collision_mask = 0
	_wall.sync_to_physics = false
	_wall.top_level = true
	var s: CollisionShape3D = CollisionShape3D.new()
	var c: CylinderShape3D = CylinderShape3D.new()
	c.radius = 2.5
	c.height = 8.0
	s.shape = c
	s.position.y = 4.0
	_wall.add_child(s)
	add_child(_wall)
	Events.pulse_returned.connect(_on_pulse)
	spot = arena_centre
	model.stand(spot, yaw)
	entered(State.DORMANT)
	if QuestBook.is_done("B_GD"):
		_settle_at_sea()


func can_begin() -> bool:
	return QuestBook.is_done("Q_D2") and not QuestBook.is_done("B_GD")


func _floor(at: Vector3) -> float:
	return region.terrain.height_at(at)


func deg_of(at: Vector3) -> float:
	var p: Vector3 = Geo.from_world(at - arena_centre)
	return rad_to_deg(atan2(p.y, p.x))


func slow(seconds: float) -> float:
	return seconds * (float(Data.file("feel_r1")["combat"]["longer_tell_mult"]) if Settings.get_value("longer_tells") else 1.0)


# Flow

func entered(next: State) -> void:
	if model == null:
		return
	yard.clear()
	_move = ""
	model.reach = [null, null]
	model.show_clasp(false)
	if next != State.ACT:
		_held = -1.0
		_sent = false
		yard.clear_light()
	match next:
		State.DORMANT:
			yard.raise_all()
			if not _at_sea:
				spot = arena_centre
		State.INTRO:
			Audio.play("light_sweep", model.eye_point(), 0.8)
			Dialogue.request("GD_START")
		State.EXPOSED: Audio.play("crank_rail", spot, 0.8)
		State.HALF_BREAK:
			Audio.play("claw_slam", spot)
			Events.shake.emit(0.4)
			Dialogue.request("GD_HALF")
		State.RELEASED: yard.raise_all()


func go_move(next: State) -> void:
	var keep: String = _move
	go(next)
	_move = keep


func next_move(_delta: float) -> void:
	if time < float(tune["gap_s"]) or spot.distance_to(arena_centre) > 0.4:
		return
	step += 1
	var list: Array = tune["half_one" if half == 1 else "half_two"]
	_move = list[step % list.size()]
	_hit = false
	var p: Vector3 = world.player.global_position
	match _move:
		"beam":
			# It starts on her far side and turns towards her.
			_turn = -_turn
			_start = deg_of(p) - _turn * 120.0
			Audio.play("light_sweep", model.eye_point())
		"claw":
			_last_screen = _nearest_screen(p)
			_aim = yard.screen_at(_last_screen) + Geo.flat(yard.screen_at(_last_screen) - arena_centre).normalized() * 1.5
			Audio.play("crank_rail", _aim)
		"scuttle":
			_aim = Geo.flat(p - arena_centre).normalized()
			Audio.play("scanner_trace", spot, 0.7)
		"glass":
			_drops.clear()
			Audio.play("glass_hum", model.eye_point(), 1.3)
	go_move(State.TELL)


func _nearest_screen(at: Vector3) -> int:
	var best: int = 0
	for i: int in 4:
		if Geo.flat_distance(at, yard.screen_at(i)) < Geo.flat_distance(at, yard.screen_at(best)):
			best = i
	return best


# Every frame

func run(delta: float) -> void:
	var turn_to: float = yaw
	match state:
		State.DORMANT: _look_around(delta)
		State.TELL:
			match _move:
				"beam": _tell_beam()
				"claw":
					yard.spot(_aim, time / tell_for("claw"))
					turn_to = Geo.yaw_to(spot, _aim)
					if time >= tell_for("claw"):
						go_move(State.ACT)
				"scuttle":
					var t: float = time / slow(tune["scuttle_tell_s"])
					if t < 0.6:
						_aim = Geo.flat(world.player.global_position - arena_centre).normalized()
					yard.lane(_aim, t)
					# A crab runs sideways.
					turn_to = atan2(-_aim.x, -_aim.z) + PI / 2.0
					if t >= 1.0:
						go_move(State.ACT)
				"glass": _run_glass()
		State.ACT:
			match _move:
				"beam": _act_beam(delta)
				"claw": _act_claw()
				"scuttle": _act_scuttle()
		State.EXPOSED: turn_to = Geo.yaw_to(world.player.global_position, spot) if time < 1.2 else yaw
		State.RELEASED: _walk_out(delta)
	if state in [State.PATTERN, State.CAPPED, State.HALF_BREAK, State.INTRO] or (state == State.ACT and _move == "scuttle" and time > float(tune["scuttle_s"]) + 0.5):
		spot = spot.move_toward(arena_centre, WALK * delta)
	if state in [State.PATTERN, State.INTRO]:
		turn_to = Geo.yaw_to(spot, world.player.global_position)
	if state != State.RELEASED and not _at_sea:
		yaw = lerp_angle(yaw, turn_to, 1.0 - exp(-(5.0 if state == State.EXPOSED else 3.0) * delta))
	global_position = spot
	if not _at_sea:
		_wall.global_position = spot
		_acting.pose(delta)


func _look_around(delta: float) -> void:
	## Untouched, the eye wanders along the windows, and the rooms go dark one by one.
	if _at_sea:
		if world.region_now == "D":
			_turn_at_sea(delta)
		return
	beam_deg += delta * 14.0
	model.eye_yaw = Geo.yaw_to(arena_centre, yard.at_angle(beam_deg, 5.0))
	var near: bool = Geo.flat_distance(world.player.global_position, arena_centre) < 60.0
	yard.beam(model.eye_point(), beam_deg, near)
	region.dress.watch(deg_to_rad(beam_deg), 1.0)


# The beam

func _tell_beam() -> void:
	var t: float = time / tell_for("beam")
	beam_deg = _start
	yard.fan(_start, _turn, t, true)
	if t >= 1.0:
		go_move(State.ACT)


func _act_beam(delta: float) -> void:
	if _held >= 0.0:
		_hold_light(delta)
		return
	var turned: float = float(tune["beam_turn_deg"]) * minf(time / float(tune["beam_s"]), 1.0)
	var before: float = beam_deg
	beam_deg = _start + _turn * turned
	yard.fan(beam_deg, _turn, 0.0, false)
	yard.beam(model.eye_point(), beam_deg, true)
	region.dress.watch(deg_to_rad(beam_deg), 1.0)
	var p: Player = world.player
	var off: float = wrapf(deg_of(p.global_position) - beam_deg, -180.0, 180.0)
	var out: float = Geo.flat_distance(p.global_position, arena_centre)
	if absf(off) < float(tune["beam_arc_deg"]) / 2.0 and out < float(tune["beam_reach"]):
		var safe: int = yard.hides(p.global_position)
		if safe < 0:
			if not _hit:
				_hit = p.combat.hurt(attack("beam")["damage"])
		elif not _hit and signf(off) != signf(wrapf(deg_of(p.global_position) - before, -180.0, 180.0)):
			_catch(safe)
			return
	if time >= float(tune["beam_s"]):
		go(State.PATTERN)


func _catch(screen: int) -> void:
	## The dish beside the screen keeps what the screen turned away.
	_held = 0.0
	_sent = false
	_last_screen = screen
	yard.collect(screen)
	yard.clear()
	Audio.play("mirror_ring", yard.dishes[screen].global_position)
	_palm = 0 if yard.screen_at(screen).z < arena_centre.z else 1
	if half == 1:
		yard.lamps[_palm].show_sign(ShutterLamp.Sign.PALM)
	else:
		# Someone is not ready. That is an answer too.
		_palm = 1 - _palm if randf() < 0.5 else _palm
		yard.lamps[1 - _palm].show_sign(ShutterLamp.Sign.DARK, false)
		yard.lamps[1 - _palm].show_sign(ShutterLamp.Sign.BARRED)


func _hold_light(delta: float) -> void:
	_held += delta
	var wait: float = float(tune["decoy_s"]) if half == 2 else 0.0
	if half == 2 and _held >= wait and yard.lamps[_palm].shown != ShutterLamp.Sign.PALM:
		yard.lamps[_palm].show_sign(ShutterLamp.Sign.PALM)
	var length: float = wait + float(tune["charge_hold_s"]) + signal_bonus()
	var tool: ThreadTool = world.player.thread
	var from: String = yard.dishes[_last_screen].ring_id
	var link: SignalLink = tool.link_from(from)
	if auto_pair() and _held > wait + 1.0 and link == null and Geo.flat_distance(yard.dishes[_last_screen].global_position, world.player.global_position) < 6.0:
		tool.origin = yard.dishes[_last_screen]
		tool.target = yard.palms[_palm]
		tool.commit()
	if _held >= length and not _sent:
		_sent = true
		if link != null:
			link.send()
	if _held >= length + (1.8 if link != null else 0.3):
		go(State.PATTERN)


func is_waiting_for_light() -> bool:
	return _held >= 0.0


func _on_pulse(id: String) -> void:
	if not is_waiting_for_light() or not id.begins_with("LIGHT_PALM_"):
		return
	var lamp: ShutterLamp = yard.lamps[int(id.right(1))]
	if lamp.shown != ShutterLamp.Sign.PALM:
		Audio.play("thread_fail", lamp.global_position)
		Events.toast.emit(Data.text("lamp_barred"))
		return
	open_clasp()


# Claw, run and falling glass

func _act_claw() -> void:
	var strike: float = tune["claw_act_s"]
	if not _hit and time >= strike:
		_hit = true
		Audio.play("claw_slam", _aim)
		Events.shake.emit(0.5)
		yard.slam(_last_screen)
		if Geo.flat_distance(world.player.global_position, _aim) < float(tune["claw_r"]):
			world.player.combat.hurt(attack("claw")["damage"])
	if time >= strike + float(tune["claw_rest_s"]):
		go(State.PATTERN)


func _act_scuttle() -> void:
	var length: float = tune["scuttle_s"]
	var t: float = clampf(time / length, 0.0, 1.0)
	var reach_out: float = float(tune["scuttle_len"]) - 3.4
	if time < length + 0.5:
		spot = arena_centre + _aim * reach_out * smoothstep(0.0, 1.0, t)
	var to: Vector3 = Geo.flat(world.player.global_position - arena_centre)
	var along: float = to.dot(_aim)
	if not _hit and t < 1.0 and along > 0.0 and along < reach_out * t + 3.4 and (to - _aim * along).length() < float(tune["scuttle_w"]) / 2.0 + 0.2:
		_hit = world.player.combat.hurt("light")
	if time >= length + float(tune["scuttle_rest_s"]):
		go(State.PATTERN)


func _run_glass() -> void:
	## Drops shake loose from the old lantern, each over the place where Iri stood.
	var tell: float = slow(tune["glass_tell_s"])
	var gap: float = tune["glass_gap_s"]
	if _drops.size() < 3 and time >= _drops.size() * gap:
		_drops.append(world.player.global_position)
	for i: int in _drops.size():
		var t: float = (time - i * gap) / tell
		yard.drop(i, _drops[i], t)
		if t >= 1.0 and _drops[i].y > -900.0:
			Audio.play("glass_break", _drops[i])
			Burst.at(yard, Vector3(_drops[i].x, arena_centre.y + 0.4, _drops[i].z), "needle")
			if Geo.flat_distance(world.player.global_position, _drops[i]) < float(tune["glass_r"]):
				world.player.combat.hurt("light")
			_drops[i].y = -999.0
	if time >= tell + 2.0 * gap + float(tune["glass_rest_s"]):
		go(State.PATTERN)


# Goodbye

func on_set_free() -> void:
	Dialogue.request("GD_FREE")
	_trail = [arena_centre + Geo.to_world(13, 0, 0), arena_centre + Geo.to_world(26, 0, 0), region.enu(70, 0, 0), region.enu(130, 6, 0), region.pt("REEF_LIGHT")]
	_wall.collision_layer = 0


func _walk_out(delta: float) -> void:
	if not _set_free or _trail.is_empty():
		return
	var to: Vector3 = Geo.flat(_trail[0] - spot)
	yaw = lerp_angle(yaw, atan2(-to.x, -to.z), 1.0 - exp(-2.5 * delta))
	spot += to.limit_length(WALK * delta)
	spot.y = lerpf(spot.y, _floor(spot), 1.0 - exp(-4.0 * delta))
	if to.length() < 1.0:
		_trail.pop_front()
		if _trail.is_empty():
			_settle_at_sea()


func _settle_at_sea() -> void:
	## Home: on the outer reef, looking outwards. It hangs from the ground so that ships see it from far away.
	_at_sea = true
	_wall.collision_layer = 0
	spot = region.pt("REEF_LIGHT")
	spot.y = _floor(spot)
	yaw = -PI / 2.0
	if model.get_parent() == self:
		remove_child(model)
		region.keep_far(model)
	CaveKit.limit(model, 0.0)
	model.stand(spot, yaw)
	if state != State.DORMANT:
		go(State.DORMANT)


func _turn_at_sea(delta: float) -> void:
	model.eye_yaw = yaw + 1.1 * sin(time * 0.25)
	model.narrow = 0.1
	model.power = 1.2
	model.warm = 1.0
	model.duck = 0.0
	model.pose(delta)


# What combat asks

func on_armour_hit() -> void:
	model.duck = 1.0


func flash() -> void:
	create_tween().tween_method(model.flash, 0.7, 0.0, 0.18)


func clasp_point() -> Vector3:
	return model.key.global_position + model.global_basis.z * 0.5 if model != null else arena_centre


func frame_point() -> Vector3:
	return arena_centre + Vector3.UP * 4.2


func hit_radius() -> float:
	return 1.4
