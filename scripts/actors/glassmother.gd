class_name Glassmother
extends Boss
## Guardian GB. A furnace that never stopped keeping one breakfast warm.
## Her breath heats a black panel. Thread the panel to a cooling nozzle and the shock opens her door.
## Second half: the back wall shows a second neck that copies the sweep a beat late and never hurts.

const SIZE: float = 1.2

var region: RegionKiln
var model: GlassmotherModel
var _pose: MotherPose
var ground: KilnFloor
var image: NeckImage
var yaw: float = 0.0
var _move: String = ""
var _aim: float = 0.0
var _side: float = 1.0
var _hit: bool = false
var _breaths: int = 0
var _flame: MeshInstance3D
var _shadow: MeshInstance3D
var _fan: FloorMark
var _line: FloorMark
var _spots: Array[FloorMark] = []
var _gobs: Array[MeshInstance3D] = []
var _landed: int = 0
var _finger: int = 0
var _walk_to: Vector3 = Vector3.ZERO
var _shaken: Array[bool] = [false, false, false, false]
var _copied: bool = false
var _panel: int = -1
var _nozzle: int = -1


func _ready() -> void:
	super()
	ground = KilnFloor.make(region, tune)
	region.add_child(ground)
	ground.global_position = arena_centre + Vector3.UP * 0.05
	model = GlassmotherModel.new()
	add_child(model)
	model.scale = Vector3.ONE * SIZE
	_pose = MotherPose.new(self)
	global_position = arena_centre
	yaw = Geo.yaw_to(arena_centre, region.pt("GB_PAD"))
	rotation.y = yaw
	_flame = KilnFire.flame(0.0)
	add_child(_flame)
	_shadow = KilnFire.shadow()
	add_child(_shadow)
	image = NeckImage.make(self)
	region.add_child(image)
	_fan = FloorMark.make("fan", Vector2.ONE * float(tune["reach_m"]) * 2.0)
	_fan.param("arc", deg_to_rad(float(tune["sweep_deg"])) / 2.0)
	_line = FloorMark.make("lane", Vector2(0.9, tune["reach_m"]))
	add_child(_fan)
	add_child(_line)
	for i: int in int(tune["gobs"]):
		var m: FloorMark = FloorMark.make("circle", Vector2.ONE * float(tune["gob_r"]) * 2.0)
		add_child(m)
		_spots.append(m)
		_gobs.append(KilnFire.gob())
		add_child(_gobs[i])
	Events.pulse_returned.connect(_on_pulse)
	entered(State.DORMANT)


func can_begin() -> bool:
	return QuestBook.is_done("Q_B2") and not is_free()


func is_free() -> bool:
	return QuestBook.is_done("B_GB")


func entered(next: State) -> void:
	if ground == null or image == null:
		return
	for m: FloorMark in _spots:
		m.visible = false
	for g: MeshInstance3D in _gobs:
		g.visible = false
	_fan.visible = false
	_line.visible = false
	_flame.visible = false
	_shadow.visible = false
	model.held.clear()
	_move = ""
	if next != State.PATTERN and next != State.ACT and next != State.TELL:
		image.stop()
	match next:
		State.DORMANT:
			ground.reset()
			if is_free():
				ground.retire()
			_panel = -1
			_breaths = 0
			_walk_to = arena_centre
			global_position = arena_centre
		State.INTRO:
			Dialogue.request("GB_START")
			Audio.play("bellows_in", global_position)
		State.CAPPED: ground.cool()
		State.HALF_BREAK:
			ground.cool()
			Dialogue.request("GB_HALF")
			Audio.play("glass_hum", global_position)
			_walk_to = arena_centre
		State.RELEASED:
			ground.cool()
			_walk_to = arena_centre


# What she does

func next_move(_delta: float) -> void:
	step += 1
	var sets: Array = tune["half_one" if half == 1 else "half_two"]
	var list: Array = sets[opening_count % sets.size()]
	var pick: String = list[step % list.size()]
	_hit = false
	match pick:
		"crawl":
			var to: Vector3 = Geo.flat(world.player.global_position - arena_centre).normalized()
			_side = -_side
			_walk_to = arena_centre + to.rotated(Vector3.UP, _side * 0.7) * float(tune["roam_m"])
			go_move("crawl", State.ACT)
		"slam":
			_finger = _near_finger()
			Audio.play("tell_finger", global_position)
			go_move("slam", State.TELL)
		"gobs":
			_landed = 0
			_place_gobs()
			Audio.play("bellows_in", global_position, 1.3)
			go_move("gobs", State.TELL)
		"fan":
			_breaths += 1
			_side = 1.0 if _breaths % 3 != 2 else -1.0
			_aim = Geo.yaw_to(global_position, world.player.global_position)
			_walk_to = global_position
			ground.cool()
			_shaken.fill(false)
			_copied = false
			if half == 2:
				ground.keep_two(world.player.global_position)
			Audio.play("bellows_in", global_position)
			go_move("fan", State.TELL)
		"rest":
			go_move("rest", State.ACT)


func go_move(id: String, next: State) -> void:
	go(next)
	_move = id


func tell_length() -> float:
	if _move == "fan":
		return tell_for("fan")
	return float(tune[_move + "_tell_s"]) * tell_for("fan") / float(attack("fan")["tell_s"])


func _near_finger() -> int:
	var best: int = 0
	for i: int in 6:
		if Geo.flat_distance(model.home(i), world.player.global_position) < Geo.flat_distance(model.home(best), world.player.global_position):
			best = i
	return best


func _place_gobs() -> void:
	## One where Iri is, the others round about, so that standing still is wrong and one step is enough.
	var here: Vector3 = world.player.global_position
	var out: Vector3 = Geo.flat(here - global_position).normalized() * float(tune["gob_gap"])
	for i: int in _spots.size():
		var off: Vector3 = Vector3.ZERO if i == 0 else out.rotated(Vector3.UP, TAU * (i - 0.5) / (_spots.size() - 1))
		_spots[i].global_position = _floor(here + off)


func _floor(at: Vector3) -> Vector3:
	var p: Vector3 = arena_centre + Geo.flat(at - arena_centre).limit_length(15.0)
	return Vector3(p.x, arena_centre.y + 0.06, p.z)


func run(delta: float) -> void:
	if state == State.TELL:
		_run_tell()
	elif state == State.ACT:
		_run_act()
	_run_link()
	if state in [State.ACT, State.HALF_BREAK, State.RELEASED, State.DORMANT]:
		var way: Vector3 = Geo.flat(_walk_to - global_position)
		global_position += way.limit_length(float(tune["crawl_speed"]) * delta)
	_pose.run(delta)


func _run_tell() -> void:
	var t: float = time / tell_length()
	var p: Vector3 = world.player.global_position
	match _move:
		"fan":
			if t < float(tune["aim_lock"]):
				_aim = Geo.yaw_to(global_position, p)
			_fan.show_at(global_position, _aim, t)
			# The chalk line runs the route once before the breath does.
			var a: float = _aim + _side * _half_arc() * (1.0 - 2.0 * smoothstep(0.15, 0.95, t))
			_line.show_at(global_position + Geo.yaw_dir(a) * float(tune["reach_m"]) / 2.0, a, 1.0)
		"slam":
			if t < float(tune["aim_lock"]):
				var to: Vector3 = Geo.flat(p - global_position).limit_length(float(tune["slam_reach"]))
				_spots[0].global_position = _floor(global_position + to)
			_spots[0].show_at(_spots[0].global_position, 0.0, t)
			# It hangs over the mark and falls in the last moment, so that it lands when it hits.
			var fall: float = clampf(1.0 - (tell_length() - time) / 0.14, 0.0, 1.0)
			model.held[_finger] = model.home(_finger).lerp(_spots[0].global_position, smoothstep(0.0, 0.7, t)) + Vector3.UP * 4.2 * sin(minf(t * 1.2, 1.0) * PI / 2.0) * (1.0 - fall * fall)
		"gobs":
			for i: int in _spots.size():
				_spots[i].show_at(_spots[i].global_position, 0.0, t - 0.12 * i)
	if t < 1.0:
		return
	var move: String = _move
	var spots: Array[Vector3] = []
	for m: FloorMark in _spots:
		spots.append(m.global_position)
	go_move(move, State.ACT)
	match move:
		"fan": Audio.play("flame_fan", global_position)
		"slam": _slam(spots[0])
		"gobs":
			for i: int in spots.size():
				_spots[i].show_at(spots[i], 0.0, 1.0)


func _half_arc() -> float:
	return deg_to_rad(float(tune["sweep_deg"])) / 2.0


func _low() -> bool:
	return world.player.global_position.y - arena_centre.y < 1.3


func _slam(at: Vector3) -> void:
	model.held[_finger] = at
	model.thud()
	_walk_to = global_position
	Audio.play("glass_slam", at)
	Burst.at(region, at + Vector3.UP * 0.2, "heavy")
	if Geo.flat_distance(world.player.global_position, at) < float(tune["gob_r"]) + 0.1 and _low():
		world.player.combat.hurt(tune["extra_damage"])


func _run_act() -> void:
	match _move:
		"crawl":
			if time > float(tune["crawl_s"]):
				go(State.PATTERN)
		"slam":
			if time > float(tune["slam_rest_s"]):
				go(State.PATTERN)
		"rest":
			if time > float(tune["rest_s"]):
				go(State.PATTERN)
		"gobs": _run_gobs()
		"fan": _run_fan()


func _run_gobs() -> void:
	var fly: float = float(tune["gob_fly_s"])
	for i: int in _spots.size():
		var t: float = (time - i * float(tune["gob_step_s"])) / fly
		var goal: Vector3 = _spots[i].global_position
		_gobs[i].visible = t > 0.0
		if t < 1.0:
			var from: Vector3 = model.head.global_position
			_gobs[i].global_position = from.lerp(goal, maxf(t, 0.0)) + Vector3.UP * 5.0 * sin(clampf(t, 0.0, 1.0) * PI)
			_gobs[i].scale = Vector3.ONE
			continue
		# It lands flat, and is glass a second later.
		_gobs[i].global_position = goal
		_gobs[i].scale = Vector3(1.9, 0.45, 1.9)
		if _landed == i:
			_landed += 1
			_spots[i].visible = false
			Audio.play("gob_drop", goal)
			Burst.at(region, goal, "splash")
			if Geo.flat_distance(world.player.global_position, goal) < float(tune["gob_r"]) and _low():
				world.player.combat.hurt(tune["extra_damage"])
	if time > fly + _spots.size() * float(tune["gob_step_s"]) + 0.5:
		go(State.PATTERN)


func _run_fan() -> void:
	var t: float = time / float(tune["sweep_s"])
	if half == 2 and not _copied:
		_copied = true
		image.sweep(_side, float(tune["image_late_s"]))
	if t >= 1.0:
		go(State.PATTERN)
		return
	var a: float = _aim + _side * _half_arc() * (1.0 - 2.0 * t)
	_fan.show_at(global_position, _aim, 0.0)
	var from: Vector3 = global_position
	var tip: Vector3 = from + Geo.yaw_dir(a) * float(tune["reach_m"])
	var stone: int = ground.shield(from, tip)
	var length: float = float(tune["reach_m"])
	if stone >= 0:
		length = Geo.flat_distance(from, ground.baffles[stone].global_position)
	_lay_flame(_flame, model.head.global_position, a, length - 2.6)
	(_flame.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("power", minf(minf(t * 9.0, (1.0 - t) * 7.0), 1.0))
	_shadow.visible = true
	_shadow.global_transform = Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(1, 1, length)), _floor(from) + Vector3.UP * 0.1)
	for i: int in 4:
		if absf(angle_difference(a, ground.bearing_of(i, from, true))) < 0.1 and not _shaken[i]:
			_shaken[i] = true
			Burst.at(region, ground.baffles[i].global_position + Vector3.UP * 3.0, "dust")
		if absf(angle_difference(a, ground.bearing_of(i, from, false))) < 0.08:
			ground.warm(i)
	var p: Player = world.player
	var to: Vector3 = Geo.flat(p.global_position - from)
	var near: bool = to.length() > float(tune["under_m"]) and to.length() < float(tune["reach_m"]) and _low()
	if near and not _hit and absf(angle_difference(a, atan2(-to.x, -to.z))) < float(tune["flame_half"]) and not ground.covers(from, p.global_position):
		_hit = p.combat.hurt(attack("fan")["damage"])


func _lay_flame(n: MeshInstance3D, from: Vector3, a: float, length: float) -> void:
	n.visible = true
	n.global_transform = Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(1, 1, maxf(length, 1.0))), from)


# The thread

func _run_link() -> void:
	var tool: ThreadTool = world.player.thread
	if state in [State.DORMANT, State.INTRO, State.EXPOSED, State.CAPPED, State.HALF_BREAK, State.RELEASED]:
		return
	for i: int in 4:
		if not ground.is_hot(i) and i != _panel:
			continue
		var link: SignalLink = tool.link_from(ground.panels[i].ring_id)
		if link != null:
			if link._age > float(tune["shock_s"]) and not link.is_carrying():
				_panel = i
				_nozzle = ground.nozzles.find(link.receiver)
				link.send()
		elif auto_pair() and tool.link == null and _move == "rest" and time > 0.8 and Geo.flat_distance(ground.panels[i].global_position, world.player.global_position) < 6.0:
			tool.origin = ground.panels[i]
			tool.target = ground.nozzles[i]
			tool.commit()


func _on_pulse(id: String) -> void:
	if _panel < 0 or _nozzle < 0 or id != ground.nozzles[_nozzle].ring_id:
		return
	var i: int = _panel
	_panel = -1
	if not state in [State.PATTERN, State.TELL, State.ACT]:
		return
	ground.quench(i, _nozzle)
	_aim = Geo.yaw_to(global_position, world.player.global_position)
	_walk_to = global_position
	open_clasp()


func flash() -> void:
	create_tween().tween_method(model.flash, 0.7, 0.0, 0.18)


func on_set_free() -> void:
	## She stays. From now on she fires everybody's bowls.
	Dialogue.request("GB_FREE")
	Audio.play("glass_hum", global_position)
	go(State.DORMANT)


func clasp_point() -> Vector3:
	return global_position + Basis(Vector3.UP, yaw) * Vector3(0, 1.45, -2.3)


func frame_point() -> Vector3:
	return global_position + Vector3.UP * (2.2 if is_exposed() else 3.8)


func hit_radius() -> float:
	return 1.5
