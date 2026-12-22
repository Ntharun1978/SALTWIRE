class_name Registrar
extends Boss
## Final boss BF. Three phases, each with its own rules in its own script: sort the names, stop the copies, wait for an answer.
## A finished phase is saved at once. Retry and return both start at the phase Iri had reached.

var hall: SortingHall
var model: RegistrarModel
var phase: int = 1
var phases: Array[RegistrarPhase] = []
## A fight at the Quay wheel. It always runs all three phases and saves nothing.
var practice: bool = false
var tries: int = 0
var wave: PaperWave
var drops: Array[MailDrop] = []
var _said: Dictionary = {}
var _shove: Vector3 = Vector3.ZERO
var _shove_left: float = 0.0
var _speak: float = 0.0
var _was_open: bool = false
## Marks the part that can be struck now.
var _glint: MeshInstance3D
var _intro_line: int = -1


func setup(id: String, centre: Vector3) -> void:
	# There is no single health number here. Each phase counts its own parts.
	boss_id = id
	arena_centre = centre
	spec = Data.boss(id)
	tune = Data.file("fights_r1").get(id, {}).duplicate()


func _ready() -> void:
	model = RegistrarModel.new()
	add_child(model)
	wave = PaperWave.make(world)
	add_child(wave)
	_glint = HallArt.halo(Color(Art.c("glow"), 0.95), 3.2)
	_glint.top_level = true
	_glint.sorting_offset = 3.0
	add_child(_glint)
	for i: int in 3:
		var d: MailDrop = MailDrop.make(world, tune["drop"])
		add_child(d)
		drops.append(d)
	for part: Array in [[SortPhase, "sort"], [CopyPhase, "copies"], [AnswerPhase, "answer"]]:
		var n: RegistrarPhase = part[0].new()
		n.setup(self, part[1])
		phases.append(n)
		hall.add_child(n)
	super()


func current() -> RegistrarPhase:
	return phases[phase - 1]


func saved_phase() -> int:
	return clampi(int(QuestBook.puzzle("bf_phase", 1)), 1, phases.size())


# Flow

func begin(_rank: int) -> void:
	tries += 1
	if not practice:
		phase = saved_phase()
	if practice or phase == 1:
		for n: RegistrarPhase in phases:
			n.renew()
	opening_count = 0
	fight_time = 0.0
	hall.on_fight(true)
	var first: bool = phase == 1 and not practice and not Dialogue.heard("BF_START")
	tune["intro_s"] = Data.file("fights_r1")["BF"]["intro_s" if first else "intro_short_s"]
	_enter_phase()
	go(State.INTRO)
	if first:
		_intro_line = 0
		world.player.set_state(Player.State.TALK)
		Dialogue.request("BF_START")
	Audio.play("sort_wheel", global_position)


func set_stage(on: bool) -> void:
	## From outside, nobody can make out the trays. They come out once Iri is in the room.
	for n: RegistrarPhase in phases:
		n.show_props(on and n == current() and (practice or not QuestBook.is_done("B_BF")))


func reset() -> void:
	for n: RegistrarPhase in phases:
		n.stop()
		n.show_props(n == current() and not QuestBook.is_done("B_BF"))
	wave.stop()
	for d: MailDrop in drops:
		d.stop()
	_shove_left = 0.0
	_set_free = false
	_end_intro()
	disarm(false)
	mute(false)
	model.spin = 0.35
	var over: bool = QuestBook.is_done("B_BF")
	model.lift = 3.0 if over else 0.0
	hall.settle_boats(1.0 if over else 0.0)
	hall.on_fight(false)
	hall.boat_pace = 1.0
	hall.set_tide(0.0)
	model.face.show_mask(true, QuestBook.is_done("B_BF"))
	model.face.show_eye(false)
	model.show_arms()
	for i: int in 3:
		rest_arm(i)
	go(State.DORMANT)


func _enter_phase() -> void:
	model.show_arms()
	model.lift = 0.0
	hall.settle_boats(0.0)
	for n: RegistrarPhase in phases:
		n.show_props(n == current())
	current().fails.clear()
	current().start()
	_count()


func finish_phase() -> void:
	## Called by a phase once it is won. Saving comes first, the show follows.
	if phase < phases.size():
		if not practice:
			QuestBook.set_puzzle("bf_phase", phase + 1)
		current().stop()
		phase += 1
		_enter_phase()


func win() -> void:
	## FINAL_CLEAR is on disk before anything else happens.
	disarm(false)
	mute(false)
	if not practice:
		QuestBook.set_puzzle("bf_phase", 1, false)
	_win()
	hall.on_fight(false)


func settled() -> void:
	## The last letter is written. From here on it is only a desk with a roof.
	go(State.DORMANT)
	if practice:
		practice = false
		world.story.after.end_practice()


func leave_point() -> Vector3:
	if practice:
		practice = false
		return Data.point("quay", "WALL_MAP") + Vector3(0, 0, 1.6)
	return hall.spot("OUTSIDE")


func intro_shot() -> Dictionary:
	## The entrance has its own two shots, see _run_intro.
	return {}


func retry_point() -> Vector3:
	return hall.spot("ENTRY")


func can_begin() -> bool:
	return false


func entered(next: State) -> void:
	if next == State.EXPOSED:
		_was_open = true
	elif _was_open and next == State.PATTERN:
		_was_open = false
		current().closed()
	else:
		_was_open = false


func next_move(delta: float) -> void:
	current().think(delta)


func run(delta: float) -> void:
	if world.boss == self and hall.to_local(world.player.global_position).y < -3.0 and world.player.state != Player.State.TALK:
		world.player.place(hall.spot("ENTRY") + Vector3.UP * 0.1, 0.0)  # Nobody can fall out of this fight.
	_glint.visible = state == State.EXPOSED
	if _glint.visible:
		_glint.global_position = clasp_point() + Geo.flat(world.player.camera.cam.global_position - clasp_point()).normalized() * 1.2
		_glint.scale = Vector3.ONE * (0.9 + 0.18 * sin(time * 9.0))
	if state == State.INTRO:
		_run_intro()
	if state != State.DORMANT:
		wave.tick(delta)
		for d: MailDrop in drops:
			d.tick(delta)
		if state != State.INTRO:
			current().tick(delta)
		_run_shove(delta)
	_count()
	_speak = maxf(_speak - delta, 0.0)
	model.speak = 1.0 if _speak > 0.0 else 0.0
	if state != State.DORMANT:
		var to: Vector3 = to_local(world.player.global_position)
		model.look_yaw = current().look_at_yaw(atan2(to.x, to.z))
	model.pose(delta)


func _run_intro() -> void:
	## Iri stops at the threshold, the mask prints its smile, the lines are said. Step or Strike cuts it short.
	if _intro_line < 0:
		return
	var cam: CameraRig = world.player.camera
	var a: float = clampf(time / float(tune["intro_s"]), 0.0, 1.0)
	var from: Vector3 = hall.to_global(Vector3(lerpf(-7.5, -2.0, a), lerpf(1.6, 3.2, a), lerpf(10.0, 13.0, a)))
	if time < 5.0:
		from = hall.to_global(Vector3(lerpf(3.4, 1.0, time / 5.0), 5.2, lerpf(2.4, 5.6, time / 5.0)))
	cam.shot = {"from": from, "look": global_position + Vector3(0, 6.5 if time < 5.0 else 5.6, 1.0)}
	model.smile = clampf((time - 0.8) / 1.4, 0.02, 1.0)
	model.nod = 0.1 * sin(time * 1.4)
	if _speak <= 0.0 and Dialogue.current == "BF_START" and Dialogue.line_index != 1:
		_speak = 0.3
	if time > 0.6 and (Input.is_action_just_pressed("step") or Input.is_action_just_pressed("strike")):
		time = float(tune["intro_s"])
	if time >= float(tune["intro_s"]) - 0.05:
		_end_intro()


func _end_intro() -> void:
	if _intro_line < 0:
		return
	_intro_line = -1
	model.smile = 1.0
	world.player.camera.shot = {}
	if world.player.state == Player.State.TALK:
		world.player.set_state(Player.State.GROUND)


func go(next: State) -> void:
	if state == State.INTRO and next != State.INTRO:
		_end_intro()
	super(next)


# Openings

func open_clasp(seconds: float = 0.0) -> void:
	open_s = seconds
	opening_count += 1
	go(State.EXPOSED)
	Audio.play("clasp_open", clasp_point())
	Events.opening_started.emit(boss_id, open_s)


func shut_clasp() -> void:
	## The part gave way. The chime tells the hand to stop.
	_was_open = false
	Audio.play("clasp_cap", clasp_point())
	Events.opening_capped.emit(boss_id)
	go(State.PATTERN)


func take_hit(damage: float, _from: Vector3) -> void:
	if state == State.EXPOSED:
		current().hit(damage)
		_count()
	elif is_lockable():
		Audio.play("thread_lock", clasp_point(), 0.6)


func _count() -> void:
	max_health = current().total()
	health = maxf(current().left(), 0.0)


func bar_marks() -> Array:
	return current().marks()


# Things every phase may do

func say(id: String) -> void:
	## A bark, once for each attempt at most. Scenes heard in an earlier attempt stay quiet.
	if not _said.has(id):
		_said[id] = true
		if Dialogue.request(id):
			_speak = 1.6


func call_name(seconds: float = 0.9) -> void:
	_speak = seconds


func send_wave(key: String, gap_off: float = 0.0, done: Callable = Callable()) -> void:
	var w: Dictionary = tune[key]
	wave.finished = done
	var at: Vector3 = to_local(world.player.global_position)
	wave.send(w, float(spec["phases"][1]["tell_s"]) * longer() if key == "wave_tall" else float(w["tell_s"]) * longer(), atan2(at.x, at.z) + gap_off)


func send_drop(up: float = 0.0) -> void:
	for d: MailDrop in drops:
		if not d.is_busy():
			d.send(hall.global_position.y + up, float(tune["drop"]["tell_s"]) * longer(), global_position + Vector3(0, 9, 0))
			return


func longer() -> float:
	return float(Data.file("feel_r1")["combat"]["longer_tell_mult"]) if Settings.get_value("longer_tells") else 1.0


func shove(from: Vector3, metres: float) -> void:
	## Pushes Iri away without harm. She stays on the floor and inside the walls.
	var away: Vector3 = Geo.flat(world.player.global_position - from)
	_shove = (away.normalized() if away.length() > 0.2 else Vector3.BACK) * metres
	_shove_left = float(tune["shove_s"])


func _run_shove(delta: float) -> void:
	if _shove_left <= 0.0:
		return
	var share: float = minf(delta, _shove_left) / float(tune["shove_s"])
	_shove_left -= delta
	world.player.move_and_collide(_shove * share)


func disarm(on: bool) -> void:
	if world != null and world.player != null:
		world.player.combat.disarmed = on


func mute(on: bool) -> void:
	AudioServer.set_bus_mute(0, on)


func _exit_tree() -> void:
	mute(false)


func rest_arm(i: int) -> void:
	model.heads[i] = RegistrarModel.rest(i)
	model.tilts[i] = 0.0
	model.rates[i] = 4.0


func set_free() -> void:
	# The release belongs to the last phase. There is no button for it.
	_set_free = true


func clasp_point() -> Vector3:
	return current().clasp()


func hit_radius() -> float:
	return current().clasp_radius()


func frame_point() -> Vector3:
	return current().frame()


func is_lockable() -> bool:
	return not state in [State.DORMANT, State.RELEASED, State.INTRO]
