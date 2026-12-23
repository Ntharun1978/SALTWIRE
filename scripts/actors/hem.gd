class_name Hem
extends Boss
## Mid-boss MA. Bait the needle into a chalk seam in the first half. In the second, thread its charge to the wheel.

var model: HemModel
var yaw: float = 0.0
var region: RegionRainroot
var needle_ring: ThreadRing
var wheel: ThreadRing
var pinned: bool = false
var seam_at: Vector3 = Vector3.ZERO
var perched: bool = false
var _move: String = ""
var _lane: FloorMark
var _fan: FloorMark
var _seam: FloorMark
var _dir: Vector3 = Vector3.FORWARD
var _from: Vector3
var _to: Vector3
var _hit: bool = false
var _sparking: float = -1.0
var _sent: bool = false
var _sweep_side: float = 1.0


func _ready() -> void:
	super()
	model = HemModel.new()
	add_child(model)
	_lane = FloorMark.make("lane", Vector2(tune["stitch_w"], tune["stitch_len"]))
	_fan = FloorMark.make("fan", Vector2.ONE * float(tune["wing_reach"]) * 2.0)
	_fan.param("arc", deg_to_rad(float(tune["wing_arc_deg"]) / 2.0))
	_seam = FloorMark.make("seam", Vector2(1.5, 3.4))
	for m: FloorMark in [_lane, _fan, _seam]:
		add_child(m)
	needle_ring = ThreadRing.make("HEM_NEEDLE", "signal", ["WHEEL_RING"], "wheel")
	needle_ring.is_source = true
	needle_ring.top_level = true
	needle_ring.visible = false
	needle_ring.enabled = func() -> bool: return _sparking >= 0.0
	add_child(needle_ring)
	Events.pulse_returned.connect(_on_pulse)
	entered(State.DORMANT)


func can_begin() -> bool:
	return QuestBook.is_done("Q_A1") and not QuestBook.is_done("B_MA")


func _floor(at: Vector3) -> Vector3:
	return Vector3(at.x, world.ground_height(at), at.z)


func _in_arena(at: Vector3, r: float) -> Vector3:
	return _floor(arena_centre + Geo.flat(at - arena_centre).limit_length(r))


func entered(next: State) -> void:
	if model == null:
		return
	for m: FloorMark in [_lane, _fan, _seam]:
		m.visible = false
	_move = ""
	pinned = pinned and next in [State.ACT, State.EXPOSED]
	if next != State.TELL and next != State.ACT:
		_stop_spark()
	match next:
		State.DORMANT:
			if QuestBook.is_done("B_MA"):
				_perch()
			else:
				global_position = _floor(arena_centre + Vector3(-3, 0, -4))
				yaw = PI + 0.6
		State.INTRO: Dialogue.request("MA_START")
		State.HALF_BREAK: region.drop_arch()
		State.RELEASED: model.show_clasp(false, 0.0)


func _perch() -> void:
	perched = true
	global_position = _floor(region.site("HEM_PERCH"))
	yaw = Geo.yaw_to(region.site("HEM_PERCH"), region.site("AQUEDUCT_END"))
	model.stitches.visible = false


func next_move(_delta: float) -> void:
	step += 1
	pinned = false
	var list: Array = tune["half_one" if half == 1 else "half_two"]
	_move = list[step % list.size()]
	_hit = false
	_from = global_position
	var to: Vector3 = player_flat()
	match _move:
		"hop":
			# Lands in front of Iri, a different side each time.
			var side: Vector3 = (-to.normalized() if to.length() > 0.5 else Vector3.BACK).rotated(Vector3.UP, 0.9 if step % 2 == 0 else -1.1)
			_to = _in_arena(world.player.global_position + side * 5.6, 9.5)
			go_move(State.ACT)
		"wing":
			_sweep_side = 1.0 if step % 2 == 0 else -1.0
			_dir = to.normalized()
			Audio.play("tell_wing", global_position)
			go_move(State.TELL)
		"stitch", "stitch_spark":
			_dir = to.normalized()
			if half == 1:
				_place_seam(to)
			Audio.play("tell_stitch", global_position)
			go_move(State.TELL)


func go_move(next: State) -> void:
	var keep: String = _move
	go(next)
	_move = keep


func _place_seam(to: Vector3) -> void:
	## Close to Iri, off to the side that keeps it inside the arena.
	var side: Vector3 = to.normalized().rotated(Vector3.UP, PI / 2.0) * 2.7
	var here: Vector3 = world.player.global_position
	if Geo.flat_distance(here + side, arena_centre) > Geo.flat_distance(here - side, arena_centre):
		side = -side
	seam_at = _in_arena(here + side, 8.5)


func run(delta: float) -> void:
	match state:
		State.TELL: _run_tell(delta)
		State.ACT: _run_act(delta)
	if _sparking >= 0.0:
		_run_spark(delta)
	_run_pose(delta)


func _run_tell(delta: float) -> void:
	if _move == "wing":
		var length: float = tell_for("wing")
		if time < length * 0.7:
			_dir = player_flat().normalized()
		_face(_dir, delta)
		_fan.show_at(global_position, atan2(-_dir.x, -_dir.z), time / length)
		if time >= length:
			_fan.visible = false
			go_move(State.ACT)
	else:
		var length: float = tell_for("stitch")
		if time < length * float(tune["stitch_lock"]):
			_dir = player_flat().normalized()
		_face(_dir, delta, 12.0)
		_lane.show_at(global_position + _dir * float(tune["stitch_len"]) / 2.0, atan2(-_dir.x, -_dir.z), time / length)
		if half == 1:
			_seam.show_at(seam_at, atan2(-_dir.x, -_dir.z) + PI / 2.0, 0.0)
		if time >= length:
			_aim_stitch()
			go_move(State.ACT)


func _aim_stitch() -> void:
	## Works out where the needle lands. A seam on the line catches it.
	var to: Vector3 = Geo.flat(seam_at - global_position)
	var along: float = to.dot(_dir)
	var off: float = (to - _dir * along).length()
	pinned = half == 1 and along > 0.0 and off <= float(tune["seam_reach"])
	var land: float = along if pinned else player_flat().length() + 1.0
	var tip: Vector3 = _in_arena(global_position + _dir * land, 8.5)
	_to = _in_arena(tip - _dir * 3.0, 11.0)
	needle_ring.global_position = _floor(tip)


func _run_act(delta: float) -> void:
	var p: Player = world.player
	match _move:
		"hop":
			var t: float = clampf(time / float(tune["hop_s"]), 0.0, 1.0)
			global_position = _from.lerp(_to, smoothstep(0.1, 0.85, t))
			_face(player_flat(), delta)
			if time >= float(tune["hop_s"]) + float(tune["gap_s"]):
				go(State.PATTERN)
		"wing":
			var to: Vector3 = player_flat()
			var inside: bool = to.length() < float(tune["wing_reach"]) and rad_to_deg(_dir.angle_to(to)) < float(tune["wing_arc_deg"]) / 2.0 + 4.0
			var low: bool = p.global_position.y - world.ground_height(p.global_position) < 0.45
			if not _hit and time < float(tune["wing_act_s"]) and inside and low:
				_hit = p.combat.hurt(attack("wing")["damage"])
			if time >= float(tune["wing_act_s"]) + float(tune["gap_s"]):
				go(State.PATTERN)
		"stitch", "stitch_spark":
			var t: float = clampf(time / float(tune["stitch_act_s"]), 0.0, 1.0)
			global_position = _from.lerp(_to, t)
			if t < 1.0 or not _hit:
				_try_stitch_hit(p, t)
			if t >= 1.0:
				_after_stitch()


func _try_stitch_hit(p: Player, t: float) -> void:
	var to: Vector3 = Geo.flat(p.global_position - _from)
	var along: float = to.dot(_dir)
	var off: float = (to - _dir * along).length()
	if t <= 1.0 and time < float(tune["stitch_act_s"]) + 0.05 and along > 0.0 and along < float(tune["stitch_len"]) and off < float(tune["stitch_w"]) / 2.0 + 0.15 and absf(p.global_position.y - global_position.y) < 2.5:
		_hit = p.combat.hurt(attack("stitch")["damage"]) or _hit


func _after_stitch() -> void:
	if pinned:
		open_clasp()
		pinned = true
	elif _move == "stitch_spark":
		if _sparking < 0.0 and not _sent:
			_sparking = 0.0
			needle_ring.visible = true
	elif time >= float(tune["stitch_act_s"]) + float(tune["stuck_s"]):
		go(State.PATTERN)


# The second half: a charged needle

func _run_spark(delta: float) -> void:
	_sparking += delta
	wheel.lit = 1.0
	var length: float = float(tune["spark_s"]) + signal_bonus()
	var tool: ThreadTool = world.player.thread
	if auto_pair() and _sparking > 1.0 and tool.link_from("HEM_NEEDLE") == null and Geo.flat_distance(needle_ring.global_position, world.player.global_position) < 6.0:
		tool.origin = needle_ring
		tool.target = wheel
		tool.commit()
	if _sparking >= length - float(tune["pulse_early_s"]) and not _sent:
		var link: SignalLink = tool.link_from("HEM_NEEDLE")
		_sent = true
		if link != null:
			link.send()
	if _sparking >= length + (2.0 if world.player.thread.link_from("HEM_NEEDLE") != null else 0.3):
		_stop_spark()
		go(State.PATTERN)


func _stop_spark() -> void:
	_sparking = -1.0
	_sent = false
	needle_ring.visible = false


func _on_pulse(id: String) -> void:
	if id == "WHEEL_RING" and state in [State.ACT, State.TELL, State.PATTERN] and half == 2:
		region.spin_wheel()
		_stop_spark()
		open_clasp()
		pinned = true


# Pose

func _face(dir: Vector3, delta: float, rate: float = 6.0) -> void:
	if dir.length() > 0.1:
		yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * delta))


func _run_pose(delta: float) -> void:
	rotation.y = yaw
	seat.settle(self, model, delta, 14.0)
	var want: Dictionary = {}
	var rate: float = 9.0
	match state:
		State.INTRO: want = {"spread": 1.0, "neck": 0.1, "head": -0.5, "flap": 0.5}
		State.TELL:
			if _move == "wing":
				want = {"spread": 1.0, "sweep": _sweep_side * 0.9, "crouch": 0.6, "neck": 0.6}
			else:
				want = {"neck": 1.0, "head": -0.2, "crouch": 0.4, "lean": -0.12}
		State.ACT:
			rate = 16.0
			if _move == "hop":
				want = _hop_pose(clampf(time / float(tune["hop_s"]), 0.0, 1.0))
			elif _move == "wing":
				want = {"spread": 1.0, "sweep": -_sweep_side * 1.5, "crouch": 0.9, "lean": 0.25}
			else:
				want = _stab_pose()
				want["air"] = float(time < float(tune["stitch_act_s"]))
				rate = 22.0
		State.EXPOSED:
			want = _stab_pose() if pinned else {"crouch": 1.0, "neck": 0.8}
			# It braces its legs and pulls, and the needle does not come.
			var tug: float = pow(maxf(sin(time * 2.6), 0.0), 2.0)
			want.merge({"flap": 0.12 + 0.3 * tug, "spread": 0.45 + 0.15 * tug, "crouch": 0.75 + 0.2 * tug}, true)
		State.CAPPED: want = {"spread": 0.8, "neck": 0.0, "lean": -0.3, "flap": 0.3}
		State.HALF_BREAK:
			var t: float = clampf(time / 2.6, 0.0, 1.0)
			want = {"spread": 1.0, "flap": 1.0, "lift": 2.6 * sin(t * PI), "air": float(t > 0.05 and t < 0.93), "reach": smoothstep(0.5, 0.9, t) * 1.4 - 0.5}
		State.RELEASED:
			if not _set_free:
				want = {"crouch": 1.35, "neck": 0.9, "spread": 0.5}
			else:
				want = {"spread": 1.0, "flap": 0.6, "neck": 0.05}
				if global_position.y - world.ground_height(global_position) > 0.25:
					want.merge({"air": 1.0, "flap": 0.95, "lean": 0.3, "reach": -0.9}, true)
	if state in [State.PATTERN, State.ACT] and not _move.begins_with("stitch"):
		want["look"] = clampf(angle_difference(yaw, Geo.yaw_to(global_position, world.player.global_position)), -0.8, 0.8)
	model.drive(want, delta, rate)
	model.show_clasp(is_exposed(), time)


func _hop_pose(t: float) -> Dictionary:
	## A deep crouch, one push with both legs, two beats, then she sits back on her wings and reaches for the ground.
	var away: float = clampf((t - 0.09) / 0.79, 0.0, 1.0)
	var out: Dictionary = {"crouch": 0.15, "spread": 0.35 + 0.65 * sin(minf(t * 1.6, 1.0) * PI / 2.0), "flap": 0.95}
	if t < 0.09:
		out["crouch"] = 0.95
		out["lean"] = 0.18
	elif away < 1.0:
		out["lift"] = 2.35 * sin(away * PI)
		out["air"] = 1.0
		out["reach"] = -0.9 + 1.75 * smoothstep(0.35, 0.85, away)
		out["lean"] = 0.22 - 0.62 * smoothstep(0.45, 0.85, away)
		out["neck"] = 0.12 + 0.35 * smoothstep(0.1, 0.5, away)
	else:
		# The landing goes into the knees, and the wings fold after it.
		var after: float = time - float(tune["hop_s"]) * 0.88
		out["crouch"] = 0.15 + 0.75 * exp(-4.5 * after)
		out["flap"] = 0.3 * exp(-5.0 * after)
		out["spread"] = 0.12 + 0.6 * exp(-3.5 * after)
	return out


func _stab_pose() -> Dictionary:
	return {"lean": 0.62, "neck": -0.12, "head": 1.15, "crouch": 0.75, "spread": 0.5}


func flash() -> void:
	var t: Tween = create_tween()
	t.tween_method(model.flash, 0.7, 0.0, 0.18)


func on_set_free() -> void:
	model.stitches.visible = false
	Dialogue.request("MA_FREE")
	var goal: Vector3 = _floor(region.site("HEM_PERCH"))
	var from: Vector3 = global_position
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(1.4)
	t.tween_method(func(v: float) -> void:
		global_position = from.lerp(goal, v) + Vector3.UP * sin(v * PI) * 5.0
		yaw = lerp_angle(yaw, Geo.yaw_to(from, goal), 0.1), 0.0, 1.0, 2.6)
	t.tween_callback(func() -> void:
		go(State.DORMANT))


func clasp_point() -> Vector3:
	return global_position + Basis(Vector3.UP, yaw) * Vector3(-0.3, 0.6, 0.2)


func frame_point() -> Vector3:
	return global_position + Vector3.UP * 3.4


func hit_radius() -> float:
	return 1.1
