class_name QuayStory
extends Chapter
## Q00, the last shift. The step number is saved, so a closed game resumes at the same lesson.

const SCALE: int = 0
const WHEEL: int = 1
const REFIT: int = 2
const TAG: int = 3
const CANAL: int = 4
const NIPPER: int = 5
const BUOY: int = 6
const STAMP: int = 7

var seller: Npc
var sela: Npc
var customers: Array[Npc] = []
var crossed: int = 0
var _wheel: Node3D
var _tags: Node3D
var _nipper: Creature
var _bell: Node3D
var _roll: float = -1.0
var season: HomeSeason
var _region: Region


func step() -> int:
	return STAMP + 1 if QuestBook.is_done("Q_00") else int(QuestBook.puzzle("q00_step", 0))


func _set_step(n: int) -> void:
	if step() < n and not QuestBook.is_done("Q_00"):
		QuestBook.set_puzzle("q00_step", n)
		world.safe_autosave()


func at(id: String) -> Vector3:
	return Data.point("quay", id)


func _ready() -> void:
	_region = world.regions["H"]
	season = HomeSeason.new()
	season.region = _region
	_region.add_child(season)
	sela = Npc.make("Sela", at("SELA_DESK") + Vector3(0.6, 0, -1.0), PI, "work")
	_region.add_child(sela)
	seller = Npc.make("Fish seller", at("CANAL_RING_E") + Vector3(2.2, 0, -1.2), PI / 2.0)
	_region.add_child(seller)
	for i: int in 4:
		var c: Npc = Npc.make("Villager %d" % (i + 1), at("CANAL_RING_E") + Vector3(4.0 + i * 1.1, 0, 1.4 + (i % 2) * 1.0), PI / 2.0)
		_region.add_child(c)
		customers.append(c)
	_make_wheel()
	_make_tags()
	_make_bell()
	var bench: Interactable = Interactable.make("step_bench", 2.4, func() -> void: App.push_screen("bench"), func() -> bool: return QuestBook.is_done("Q_00"))
	_region.add_child(bench)
	bench.global_position = at("BENCH")
	var buoy: PulseSource = PulseSource.make(_region.rings["BUOY_RING"], _region.rings["BELL_RING"], func() -> bool: return step() == BUOY)
	buoy.returned.connect(_ring_bell)
	_region.add_child(buoy)
	Events.scene_started.connect(func(id: String) -> void:
		if id == "Q00_VOICE":
			world.tuck.wake(at("WALL_MAP") + Vector3(0.3, 1.2, 0.8)))
	Events.scene_finished.connect(_on_scene)
	Events.post_stamped.connect(_on_stamp)
	if QuestBook.is_done("Q_00") or step() > CANAL:
		_settle_market()
	elif step() == SCALE:
		Dialogue.request("Q00_SCALE")


func _make_wheel() -> void:
	_wheel = Node3D.new()
	var k: MeshKit = MeshKit.new()
	k.ring(Vector3.ZERO, Vector3.BACK, 0.55, 0.09, Art.c("brass"), 20, 6)
	for i: int in 5:
		var d: Vector3 = Vector3(cos(TAU * i / 5.0), sin(TAU * i / 5.0), 0)
		k.cyl(Vector3.ZERO, d * 0.55, 0.045, 0.035, Art.c("brass_dark"), 5)
	k.ball(Vector3.ZERO, Vector3(0.14, 0.14, 0.1), Art.c("brass"), 8, 5)
	_wheel.add_child(k.node())
	_region.add_child(_wheel)
	var take: Interactable = Interactable.make("step_take", 2.2, _take_wheel, func() -> bool: return step() == WHEEL and _roll < 0.0)
	take.priority = 2
	_wheel.add_child(take)
	_place_wheel()
	var fit: Interactable = Interactable.make("step_use", 2.6, _fit_wheel, func() -> bool: return step() == REFIT)
	fit.priority = 2
	_region.add_child(fit)
	fit.global_position = at("WALL_MAP")


func _place_wheel() -> void:
	match step():
		SCALE: _wheel.global_position = at("WALL_MAP") + Vector3(0, 1.5, -1.4)
		WHEEL: _wheel.global_position = at("SPAWN") + Vector3(6.5, 0.6, 2.5)
		REFIT: _wheel.visible = false
		_:
			_wheel.visible = true
			_wheel.global_position = at("WALL_MAP") + Vector3(0, 1.9, -1.9)


func _make_tags() -> void:
	## Paper name tags spat out by the map. One of them is Teo's.
	_tags = Node3D.new()
	var k: MeshKit = MeshKit.new(5)
	for i: int in 26:
		k.push(Transform3D(Basis(Vector3.UP, k.rng.randf() * TAU), Vector3(k.rng.randf_range(-1.8, 1.8), 0.03, k.rng.randf_range(-0.4, 1.8))))
		k.box(Vector3.ZERO, Vector3(0.34, 0.015, 0.17), Art.c("paper") if i % 3 else Art.c("cream"))
		k.box(Vector3(0.1, 0.01, 0), Vector3(0.04, 0.01, 0.04), Art.c("ink"))
		k.pop()
	k.box(Vector3(0.3, 0.06, 0.8), Vector3(0.44, 0.03, 0.22), Art.c("apricot"))
	_tags.add_child(k.node(null, false))
	_region.add_child(_tags)
	_tags.global_position = at("WALL_MAP")
	_tags.visible = step() == TAG
	var read: Interactable = Interactable.make("step_read", 2.4, func() -> void: Dialogue.request("Q00_VOICE"), func() -> bool: return step() == TAG)
	read.priority = 2
	_tags.add_child(read)
	read.position = Vector3(0.3, 0, 0.8)


func _make_bell() -> void:
	_bell = Node3D.new()
	var k: MeshKit = MeshKit.new()
	k.lathe([Vector2(0.62, -0.7), Vector2(0.52, -0.5), Vector2(0.38, 0.0), Vector2(0.24, 0.3), Vector2(0.0, 0.42)], 14, [Art.c("brass")])
	k.cyl(Vector3(0, -0.3, 0), Vector3(0, -0.85, 0), 0.05, 0.1, Art.c("brass_dark"), 6)
	_bell.add_child(k.node())
	_region.add_child(_bell)
	_bell.global_position = at("BELL_RING") + Vector3(0, 3.6, -0.6)


func _take_wheel() -> void:
	_set_step(REFIT)
	_place_wheel()
	Audio.play("thread_lock", world.player.global_position)


func _fit_wheel() -> void:
	_set_step(TAG)
	_place_wheel()
	_tags.visible = true
	create_tween().tween_property(_wheel, "rotation:z", TAU * 2.0, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	Audio.play("post_stamp", at("WALL_MAP"))
	Dialogue.request("Q00_TAGS")


func _on_scene(id: String) -> void:
	match id:
		"Q00_SCALE":
			_set_step(WHEEL)
			_roll = 0.0
			Dialogue.request("Q00_WHEEL")
		"Q00_VOICE":
			_tags.visible = false
			_set_step(CANAL)
			Audio.play("motif_1")
			get_tree().create_timer(0.4, false).timeout.connect(func() -> void: Audio.play("motif_2"))
			_teach_the_way()
		"Q00_CROSSED":
			QuestBook.set_puzzle("has_flask", true)
			_set_step(NIPPER)
		"Q00_PULSE": _set_step(BUOY)
		"Q00_SEND": _show_leads()


func _physics_process(delta: float) -> void:
	if _roll >= 0.0:
		_run_wheel(delta)
	var p: Player = world.player
	_lead_the_way(p)
	match step():
		CANAL:
			if Geo.flat_distance(p.global_position, at("CANAL_RING_E")) < 6.5:
				Dialogue.request("Q00_CANAL")
			_watch_crossing()
		NIPPER:
			if _nipper == null and world.region_now == "H":
				_nipper = world.fights.add_creature("nipper", at("NIPPER_1"))
			if Geo.flat_distance(p.global_position, at("NIPPER_1")) < 14.0:
				Dialogue.request("Q00_NIPPER")
			if _nipper != null and (not is_instance_valid(_nipper) or _nipper.is_released()):
				Dialogue.request("Q00_PULSE")


func _lead_the_way(p: Player) -> void:
	## From the envelope to the post Tuck flies ahead, because the letter says to follow the bird.
	## He points where the compass points: along the way, round the next corner.
	if step() < CANAL or step() > STAMP:
		return
	if not world.tuck.awake:
		world.tuck.wake(p.global_position + Vector3(0, 2.4, 0))
	world.tuck.point_at(world.nav.aim())


func _teach_the_way() -> void:
	## Once, with the first walk of the game: the trail shows itself, and a line says how to ask for it again.
	await get_tree().create_timer(1.0, false).timeout
	if step() == CANAL:
		world.nav.show_way()
		Events.toast.emit(Data.text("way_teach_" + App.router.mode))


func _run_wheel(delta: float) -> void:
	## Rolls out of the door and across the terrace.
	_roll += delta
	var from: Vector3 = at("WALL_MAP") + Vector3(0, 0.6, -0.6)
	var goal: Vector3 = at("SPAWN") + Vector3(6.5, 0.6, 2.5)
	var t: float = smoothstep(0.0, 1.0, _roll / 3.2)
	_wheel.global_position = from.lerp(goal, t)
	_wheel.rotation.z = -t * 24.0
	if _roll >= 3.2:
		_roll = -1.0


func _watch_crossing() -> void:
	## The seller and the queue behind walk over as soon as Iri's bridge holds.
	var b: ThreadBridge = world.player.thread.bridge
	if b == null or not is_instance_valid(b) or not b.formed or b.bridge_id != "BR_H_CANAL" or not seller.path.is_empty() or crossed > 0:
		return
	if Geo.flat_distance(world.player.global_position, at("CANAL_RING_W")) > 7.0:
		return
	crossed = 1
	var over: Array = [at("CANAL_RING_E") + Vector3(0.6, 0, 0), at("CANAL_RING_W") + Vector3(-1.0, 0, 0)]
	b.travellers.append(seller)
	seller.walk(over + [at("CANAL_RING_W") + Vector3(-3.0, 0, -1.5)], 2.6)
	seller.arrived.connect(func() -> void:
		world.player.thread.keep_bridge()
		Dialogue.request("Q00_CROSSED"), CONNECT_ONE_SHOT)
	for i: int in customers.size():
		var c: Npc = customers[i]
		b.travellers.append(c)
		get_tree().create_timer(0.7 + i * 0.8, false, true).timeout.connect(func() -> void:
			if is_instance_valid(c):
				c.arrived.connect(func() -> void: crossed += 1, CONNECT_ONE_SHOT)
				c.walk(over + [_stall(i)], 2.1))


func _stall(i: int) -> Vector3:
	return at("MARKET") + [Vector3(-3, 0, 2), Vector3(2.5, 0, 3), Vector3(3, 0, -2.5), Vector3(-2, 0, -4)][i]


func _settle_market() -> void:
	seller.position = at("MARKET") + Vector3(0, 0, -1.4)
	seller.rest_clip = "work"
	for i: int in customers.size():
		customers[i].position = _stall(i)
		customers[i].rotation.y = i * 1.7


func _ring_bell() -> void:
	Audio.play("motif_3", _bell.global_position)
	var t: Tween = create_tween()
	for a: float in [0.5, -0.42, 0.3, -0.2, 0.1, 0.0]:
		t.tween_property(_bell, "rotation:z", a, 0.28).set_trans(Tween.TRANS_SINE)
	_set_step(STAMP)
	Dialogue.request("Q00_NOTES")


func _on_stamp(id: String) -> void:
	if id == "POST_H0" and step() == STAMP:
		QuestBook.complete("Q_00")
		world.tuck.point_at(null)
		Dialogue.request("Q00_SEND")


func _show_leads() -> void:
	## The horizon clears. A short look at each landmark, ending on Rainroot. Any press skips it.
	var cam: CameraRig = world.player.camera
	var eye: Vector3 = at("POST_H0") + Vector3(-13, 9, 6)
	var goals: Array[Vector3] = []
	for l: Dictionary in Data.file("presentation_r1")["landmarks"].values():
		goals.append(Geo.to_world(l["at"][0], l["at"][1], 40))
	goals.append(Data.origin("rainroot") + Vector3.UP * 40)
	for g: Vector3 in goals:
		cam.shot = {"from": eye, "look": g}
		for i: int in 105:
			await get_tree().physics_frame
			if not is_inside_tree():
				return
			if Input.is_action_just_pressed("step") or Input.is_action_just_pressed("strike"):
				cam.shot = {}
				return
	cam.shot = {}
	cam.yaw = Geo.yaw_to(world.player.global_position, Data.origin("rainroot"))


func goal(_id: String = "") -> Variant:
	match step():
		WHEEL: return _wheel.global_position
		REFIT, TAG: return at("WALL_MAP")
		CANAL: return at("CANAL_RING_E") if crossed == 0 and world.player.global_position.x > -20.0 else at("CANAL_RING_W")
		NIPPER: return at("NIPPER_1")
		BUOY: return at("BUOY_RING")
		STAMP: return at("POST_H0")
	return null


func goal_line(_id: String) -> String:
	return Data.text("q00_goal_%d" % step()) if step() > 0 else ""


func allows_stamp() -> bool:
	return QuestBook.is_done("Q_00") or step() >= STAMP
