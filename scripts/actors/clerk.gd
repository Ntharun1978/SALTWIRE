class_name RootClerk
extends Boss
## Guardian GA. Lure a stamping foot onto a rain jet, then thread the charged drawer to the drain with the same cut-out.

const SYMBOLS: Array[String] = ["fish", "drum", "bird"]

var model: ClerkModel
var region: RegionRainroot
var drains: Array[ThreadRing] = []
var sources: Array[ThreadRing] = []
var jets: Array[FloorMark] = []
var jets_on: bool = false
var charged: int = -1
var symbol: int = 0
var shift: int = 0
var _move: String = ""
var _foot: int = 0
var _spots: Array[Vector3] = []
var _marks: Array[FloorMark] = []
var _wave: FloorMark
var _hit: bool = false
var _from: Vector3
var _to: Vector3
var _charge: float = 0.0
var _sent: bool = false
var _drain_turn: float = 0.0
var _plumes: Array[Node3D] = []


func _ready() -> void:
	super()
	global_position = arena_centre
	model = ClerkModel.new()
	add_child(model)
	for i: int in 2:
		var m: FloorMark = FloorMark.make("circle", Vector2.ONE * float(tune["foot_r"]) * 2.0)
		add_child(m)
		_marks.append(m)
	_wave = FloorMark.make("ring", Vector2.ONE * float(tune["wave_max"]) * 2.0)
	_wave.param("width", float(tune["ring_w"]) / float(tune["wave_max"]) * 0.6)
	add_child(_wave)
	for i: int in 3:
		var j: FloorMark = FloorMark.make("circle", Vector2.ONE * float(tune["jet_r"]) * 2.0)
		add_child(j)
		jets.append(j)
		_plumes.append(_plume(jet_point(i)))
		var d: ThreadRing = ThreadRing.make("DRAIN_" + SYMBOLS[i].to_upper(), "signal", [], SYMBOLS[i])
		region.add_child(d)
		d.global_position = drain_point(i, 0.0)
		drains.append(d)
	for i: int in 3:
		var s: ThreadRing = ThreadRing.make("CLERK_" + SYMBOLS[i].to_upper(), "signal", drains.map(func(r: ThreadRing) -> String: return r.ring_id), SYMBOLS[i])
		s.is_source = true
		s.top_level = true
		s.visible = false
		var mine: int = i
		s.enabled = func() -> bool: return charged >= 0 and symbol == mine and not _sent
		add_child(s)
		sources.append(s)
	Events.pulse_returned.connect(_on_pulse)


func _plume(at: Vector3) -> Node3D:
	## A column of rising rain that marks a live jet.
	var p: CPUParticles3D = CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 1.0
	p.direction = Vector3.UP
	p.spread = 7.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, -5.0, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.0
	var drop: BoxMesh = BoxMesh.new()
	drop.size = Vector3(0.05, 0.4, 0.05)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(Art.c("glow"), 0.85)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = m
	p.mesh = drop
	p.emitting = false
	region.add_child(p)
	p.global_position = at
	return p


func can_begin() -> bool:
	return QuestBook.is_done("Q_A2") and not QuestBook.is_done("B_GA")


func _socket(i: float) -> float:
	return deg_to_rad(100.0 + i * 120.0)


func drain_point(i: int, extra: float) -> Vector3:
	## Clockwise seen from above.
	var a: float = _socket(float(i)) - (shift + extra) * TAU / 3.0
	return arena_centre + Vector3(cos(a), 0, -sin(a)) * 11.6


func jet_point(i: int) -> Vector3:
	var a: float = _socket(i + 0.5)
	return arena_centre + Vector3(cos(a), 0, -sin(a)) * 7.2


func entered(next: State) -> void:
	if model == null:
		return
	_wave.visible = false
	for m: FloorMark in _marks:
		m.visible = false
	if next != State.TELL and next != State.ACT and next != State.PATTERN:
		_clear_charge()
		_set_jets(false)
	_move = ""
	match next:
		State.DORMANT:
			shift = 0
			symbol = 0
			global_position = arena_centre
			for i: int in 4:
				model.feet[i] = ClerkModel.rest_foot(i)
			for i: int in 3:
				drains[i].global_position = drain_point(i, 0.0)
		State.INTRO: Dialogue.request("GA_START")
		State.HALF_BREAK: Dialogue.request("GA_HALF")


func open_clasp(seconds: float = 0.0) -> void:
	super(seconds)
	symbol = (symbol + 1) % 3


func _set_jets(on: bool) -> void:
	jets_on = on
	for i: int in 3:
		jets[i].visible = on
		_plumes[i].emitting = on
		if on:
			jets[i].show_at(jet_point(i), 0.0, 0.0)


func next_move(_delta: float) -> void:
	step += 1
	var list: Array = tune["half_one" if half == 1 else "half_two"]
	if step >= list.size():
		step = list.find("jets")
	var id: String = list[step]
	_hit = false
	_from = global_position
	_spots = [_ground(world.player.global_position)]
	match id:
		"stamp", "stamp_jet", "double":
			_foot = _nearest_foot(_spots[0])
			model.rustle()
			Audio.play("tell_stamp", global_position)
			go_move(State.TELL, id)
		"step":
			var to: Vector3 = Geo.flat(world.player.global_position - arena_centre).limit_length(2.6)
			_to = arena_centre + to
			go_move(State.ACT, id)
		"wave":
			model.rustle()
			Audio.play("tell_ring", global_position)
			go_move(State.TELL, id)
		"jets", "shift":
			if id == "shift":
				model.rustle()
				Audio.play("tell_ring", global_position)
			go_move(State.ACT, id)


func go_move(next: State, id: String) -> void:
	go(next)
	_move = id


func _ground(at: Vector3) -> Vector3:
	var p: Vector3 = arena_centre + Geo.flat(at - arena_centre).limit_length(12.0)
	return Vector3(p.x, arena_centre.y, p.z)


func _nearest_foot(at: Vector3) -> int:
	var best: int = 0
	for i: int in 4:
		if Geo.flat_distance(to_global(ClerkModel.rest_foot(i)), at) < Geo.flat_distance(to_global(ClerkModel.rest_foot(best)), at):
			best = i
	return best


func run(delta: float) -> void:
	match state:
		State.TELL: _run_tell()
		State.ACT: _run_act(delta)
	if charged >= 0:
		_run_charge(delta)
	_run_pose(delta)


func _run_tell() -> void:
	if _move == "wave":
		if time >= tell_for("ring_wave"):
			go_move(State.ACT, "wave")
		return
	var length: float = tell_for("stamp" if half == 1 or _move != "double" else "double_stamp")
	if time < length * float(tune["stamp_lock"]):
		_spots[0] = _ground(world.player.global_position)
	_marks[0].show_at(_spots[0], 0.0, time / length)
	if time >= length:
		go_move(State.ACT, _move)


func _run_act(delta: float) -> void:
	var p: Player = world.player
	match _move:
		"stamp", "stamp_jet":
			if time >= float(tune["stamp_act_s"]) and not _hit:
				_hit = true
				_land(_spots[0])
				if _move == "stamp_jet" and _try_charge():
					return
			if time >= float(tune["stamp_act_s"]) + float(tune["gap_s"]):
				go(State.PATTERN)
		"double":
			_run_double()
		"step":
			global_position = _from.lerp(_to, smoothstep(0.0, 1.0, time / float(tune["step_s"])))
			if time >= float(tune["step_s"]):
				go(State.PATTERN)
		"wave":
			var r: float = time * float(tune["ring_speed"])
			_wave.show_at(_ground(global_position))
			_wave.param("radius", r / float(tune["wave_max"]))
			var gap: float = Geo.flat_distance(p.global_position, global_position)
			if not _hit and absf(gap - r) < float(tune["ring_w"]) / 2.0 and p.global_position.y - arena_centre.y < 0.45:
				_hit = p.combat.hurt(attack("ring_wave")["damage"])
			if r >= float(tune["wave_max"]):
				go(State.PATTERN)
		"jets":
			if not jets_on:
				_set_jets(true)
			if time >= float(tune["jets_wait_s"]):
				go_move(State.PATTERN, "")
		"shift":
			var t: float = clampf(time / float(tune["drain_shift_s"]), 0.0, 1.0)
			for i: int in 3:
				drains[i].global_position = drain_point(i, smoothstep(0.0, 1.0, t))
				drains[i].lit = 1.0
			if t >= 1.0:
				shift += 1
				go(State.PATTERN)


func _run_double() -> void:
	## The second circle appears when the first foot lands.
	var length: float = tell_for("double_stamp")
	if not _hit and time >= float(tune["stamp_act_s"]):
		_hit = true
		_land(_spots[0])
		_marks[0].visible = false
		_spots.append(_ground(world.player.global_position))
		_foot = (_foot + 2) % 4
		Audio.play("tell_stamp", global_position)
	if _spots.size() > 1:
		var t: float = time - float(tune["stamp_act_s"])
		if t < length * float(tune["stamp_lock"]):
			_spots[1] = _ground(world.player.global_position)
		_marks[1].show_at(_spots[1], 0.0, t / length)
		if t >= length:
			_land(_spots[1])
			go(State.PATTERN)


func _land(at: Vector3) -> void:
	Audio.play("post_stamp", at)
	Events.shake.emit(0.45)
	var p: Player = world.player
	if Geo.flat_distance(p.global_position, at) < float(tune["foot_r"]) and p.global_position.y - arena_centre.y < 2.0:
		p.combat.hurt(attack("stamp")["damage"])


# The charged drawer

func _try_charge() -> bool:
	for i: int in 3:
		if Geo.flat_distance(_spots[0], jet_point(i)) < float(tune["jet_r"]) + float(tune["foot_r"]) * 0.4:
			charged = _foot
			_charge = 0.0
			_sent = false
			_set_jets(false)
			sources[symbol].global_position = _spots[0]
			sources[symbol].visible = true
			Audio.play("salt_crackle", _spots[0])
			_point_tuck(drains[symbol].global_position)
			return true
	return false


func _run_charge(delta: float) -> void:
	_charge += delta
	drains[symbol].lit = 1.0
	var mine: ThreadRing = sources[symbol]
	var tool: ThreadTool = world.player.thread
	if auto_pair() and _charge > 1.2 and tool.link_from(mine.ring_id) == null and Geo.flat_distance(mine.global_position, world.player.global_position) < 7.0:
		tool.origin = mine
		tool.target = drains[symbol]
		tool.commit()
	var link: SignalLink = tool.link_from(mine.ring_id)
	if link != null and not link.is_carrying() and _charge > 0.5:
		link.send()
	if link == null and _charge >= float(tune["charge_s"]) + signal_bonus():
		_clear_charge()
		go(State.PATTERN)


func _clear_charge() -> void:
	charged = -1
	_sent = false
	for s: ThreadRing in sources:
		s.visible = false
	_point_tuck(null)


func _on_pulse(id: String) -> void:
	if charged < 0 or not id.begins_with("DRAIN_"):
		return
	if id == drains[symbol].ring_id:
		open_clasp()
	else:
		# The wrong drain fizzles and costs nothing. The charge starts again.
		_charge = 0.0
		Audio.play("thread_fail", world.player.global_position)
		_point_tuck(drains[symbol].global_position)


func on_armour_hit() -> void:
	drains[symbol].lit = 1.0
	Audio.play("motif_1", drains[symbol].global_position)
	_point_tuck(drains[symbol].global_position)


func _point_tuck(at: Variant) -> void:
	if world != null and world.tuck != null and world.tuck.has_method("point_at"):
		world.tuck.point_at(at)


# Pose

func _run_pose(delta: float) -> void:
	for i: int in 4:
		var goal: Vector3 = ClerkModel.rest_foot(i)
		var rate: float = 6.0
		if state == State.ACT and _move == "step":
			# Alternate diagonal pairs lift and plant while the body moves.
			var t: float = clampf(time / float(tune["step_s"]), 0.0, 1.0)
			var mine: float = clampf(t * 2.0 - (0.0 if i % 2 == 0 else 1.0), 0.0, 1.0)
			goal = to_local(_from + ClerkModel.rest_foot(i)).lerp(to_local(_to + ClerkModel.rest_foot(i)), mine) + Vector3.UP * sin(mine * PI) * 1.2
			rate = 30.0
		elif i == _foot and not _spots.is_empty() and _move in ["stamp", "stamp_jet", "double"]:
			var spot: Vector3 = to_local(_spots.back())
			if state == State.TELL or (_spots.size() > 1 and time < float(tune["stamp_act_s"]) + tell_for("double_stamp")):
				goal = spot.limit_length(6.0) + Vector3.UP * 3.2
				rate = 5.0
			else:
				goal = spot.limit_length(7.0)
				rate = 34.0
		elif i == charged:
			goal = to_local(sources[symbol].global_position).limit_length(7.0)
		model.feet[i] = model.feet[i].lerp(goal, 1.0 - exp(-rate * delta))
	var kneel: float = 0.0
	if is_exposed():
		kneel = 1.0
	elif state == State.RELEASED:
		kneel = 0.0 if _set_free else 0.9
	elif state == State.DORMANT:
		kneel = 0.75
	model.pose(kneel, charged, is_exposed(), delta)
	if state != State.DORMANT and state != State.EXPOSED and charged < 0:
		var to: Vector3 = player_flat()
		if to.length() > 1.0:
			model.trunk.rotation.y = lerp_angle(model.trunk.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-2.0 * delta))


func flash() -> void:
	create_tween().tween_method(model.flash, 0.6, 0.0, 0.18)


func on_set_free() -> void:
	Dialogue.request("GA_FREE")


func clasp_point() -> Vector3:
	return global_position + Basis(Vector3.UP, model.trunk.rotation.y) * Vector3(0, 1.4, -1.8)


func frame_point() -> Vector3:
	return global_position + Vector3.UP * 4.0


func hit_radius() -> float:
	return 1.5
