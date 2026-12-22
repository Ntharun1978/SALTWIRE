class_name BellBrace
extends Node3D
## The collapsed platform under the bell. Iri takes its weight on half an oar and walks sideways while Teo lashes it.

signal tied(count: int)

const PLANK: float = BoatKit.PLANK

var region: RegionBellwake
var teo: Npc
var holding: bool = false
## 0 to 1 while Teo works on the next lashing.
var tie: float = 0.0
var _platform: Node3D
var _oar: Node3D
var _along: float = 0.0
var _level: float = 0.0
var _ropes: Array[Node3D] = []
var _spec: Dictionary
var _hinted: bool = false
var _creak: float = 0.0
var _step: float = 0.0


func _ready() -> void:
	_spec = region.spec["brace"]
	_make_platform()
	teo = Npc.make("Teo", region.pt("TEO"), Geo.yaw_to(region.pt("TEO"), region.pt("DOCK")), "work")
	add_child(teo)
	_oar = Node3D.new()
	var k: MeshKit = MeshKit.new(4)
	k.cyl(Vector3.ZERO, Vector3(0, 1.75, 0), 0.05, 0.05, Color(Art.c("wood_light"), PLANK), 8)
	k.box(Vector3(0, 0.02, 0), Vector3(0.24, 0.5, 0.05), Color(Art.c("hull_mint"), PLANK))
	k.cyl(Vector3(0, 1.2, 0), Vector3(0, 1.34, 0), 0.075, 0.075, Color(Art.c("brass"), 0.5), 8)
	k.box(Vector3(0, 1.8, 0), Vector3(0.5, 0.1, 0.24), Color(Art.c("wood"), PLANK))
	_oar.add_child(k.node(region.paint))
	add_child(_oar)
	_oar.visible = false
	var take: Interactable = Interactable.make("step_brace", 2.6, start, func() -> bool: return is_waiting() and not holding)
	take.priority = 2
	add_child(take)
	take.name = "BraceSpot"
	_show()


func done() -> int:
	return int(QuestBook.puzzle("bell_brace", 0))


func is_waiting() -> bool:
	return QuestBook.is_open("Q_42") and done() < 3 and not Dialogue.is_blocking()


func spot(along: float) -> Vector3:
	return region.enu(lerpf(_spec["from"], _spec["to"], along), _spec["n"], region.spec["deck_up"])


func start_along() -> float:
	return 0.0 if done() == 0 else float(_spec["stops"][done() - 1])


func start() -> void:
	holding = true
	_along = start_along()
	tie = 0.0
	var p: Player = App.world.player
	p.set_state(Player.State.TALK)
	p.visual.anim.over = _brace_pose
	Audio.play("step_wood", p.global_position, 0.7)
	if not _hinted:
		_hinted = true
		Events.toast.emit(Data.text("brace_hint"))


func here_now() -> Vector3:
	return spot(_along)


func _brace_pose(p: Pose, t: float) -> void:
	## Both hands on the oar, one over the other, knees soft. While she walks the feet step sideways.
	var v: PackedVector3Array = p.v
	var strain: float = 0.006 * sin(t * 9.0)
	var stride: float = sin(t * 7.0) * _step
	v[Pose.HIP_P] = Vector3(0, -0.05 + 0.012 * absf(stride) + strain, 0.02)
	v[Pose.SPINE] = Vector3(0.05, 0, -0.04)
	v[Pose.CHEST] = Vector3(0.09, -0.10, 0)
	v[Pose.HEAD] = Vector3(0.04, 0.46, -0.05)
	v[Pose.HAND_R] = Vector3(0.27, 0.34 + strain, -0.20)
	v[Pose.HAND_L] = Vector3(0.20, -0.02 + strain, -0.25)
	v[Pose.POLE_R] = Vector3(0.9, -0.5, 0.3)
	v[Pose.POLE_L] = Vector3(-0.8, -0.8, 0.2)
	v[Pose.CURL] = Vector3(0.95, 0.95, 0.03)
	v[Pose.FOOT_L] = Vector3(-0.17 + 0.07 * stride, 0.05 * maxf(stride, 0.0), 0.05)
	v[Pose.FOOT_R] = Vector3(0.17 + 0.07 * stride, 0.05 * maxf(-stride, 0.0), -0.06)
	v[Pose.KNEE] = Vector3(0.22, 0.22, 0)
	p.v = v


func let_go() -> void:
	holding = false
	App.world.player.visual.anim.over = Callable()
	region.hearth.focus = null
	App.world.player.camera.shot = {}
	if App.world.player.state == Player.State.TALK:
		App.world.player.set_state(Player.State.GROUND)


func _physics_process(delta: float) -> void:
	var up: float = 1.0 if done() >= 3 or holding else 0.18 * done()
	_level = move_toward(_level, up, delta * (2.2 if holding else 0.8))
	_platform.rotation.x = deg_to_rad(10.0) * (1.0 - _level)
	_oar.visible = holding
	var spot_node: Node3D = get_node("BraceSpot")
	spot_node.global_position = spot(start_along())
	if holding:
		_hold(delta)
	elif not QuestBook.is_done("Q_42") and teo.path.is_empty():
		_teo_to(start_along(), delta)


func _hold(delta: float) -> void:
	var p: Player = App.world.player
	if p.state != Player.State.TALK or done() >= 3:
		let_go()
		return
	if Input.is_action_just_pressed("dodge") and not Dialogue.is_blocking():
		let_go()
		return
	var goal: float = _spec["stops"][done()]
	var wide: float = float(_spec["to"]) - float(_spec["from"])
	var push: float = p.wish_dir().x
	var moving: bool = absf(push) > 0.25
	if moving:
		_along = clampf(_along + signf(push) * float(_spec["speed"]) * delta / wide, start_along(), goal)
	_creak -= delta
	if moving and _creak <= 0.0:
		_creak = 1.3
		Audio.play("bridge_cross", here_now(), 0.7)
	var ready: bool = absf(_along - goal) < 0.02
	tie = tie + delta / float(_spec["tie_s"]) if ready else 0.0
	var here: Vector3 = p.global_position.lerp(spot(_along), 1.0 - exp(-10.0 * delta))
	p.global_position = here
	p.turn_to(PI - 0.25, delta, 8.0)
	p.visual.position.y = -0.03 + 0.02 * sin(Time.get_ticks_msec() * 0.008) * (1.0 if moving else 0.0)
	_step = move_toward(_step, 1.0 if moving else 0.0, delta * 5.0)
	var turn: Basis = p.visual.global_basis.orthonormalized()
	_oar.global_transform = Transform3D(turn * Basis(Vector3.BACK, 0.03 * sin(_along * 40.0)), here + turn * Vector3(0.25, 0.5, -0.28))
	_teo_to(_along, delta)
	# Low, close and in front of them: two faces, four hands and the bell above.
	var mid: Vector3 = (here + teo.global_position) / 2.0
	region.hearth.focus = mid + Vector3(0.9, 2.0, 2.3)
	p.camera.shot = {"from": mid + Vector3(0.7, 0.62, 3.9), "look": mid + Vector3(0.0, 1.55, 0.0)}
	if tie >= 1.0:
		tie = 0.0
		_finish_one()


func _teo_to(along: float, delta: float) -> void:
	## Teo works an arm's length ahead of the oar.
	var at: Vector3 = spot(along) + Vector3(1.35, 0, 0.35)
	teo.global_position = teo.global_position.move_toward(at, delta * 2.4)
	teo.rotation.y = lerp_angle(teo.rotation.y, PI + 0.5, 1.0 - exp(-6.0 * delta))


func _finish_one() -> void:
	var n: int = done() + 1
	QuestBook.set_puzzle("bell_brace", n)
	Audio.play("hold_lever", teo.global_position)
	_show()
	tied.emit(n)


func _show() -> void:
	for i: int in _ropes.size():
		_ropes[i].visible = done() > i


func _make_platform() -> void:
	## Hinged on its north edge. The south edge hangs until it is lashed to three posts.
	var r: Array = _spec["platform"]
	var hinge: Vector3 = region.enu(0, r[3], r[4])
	var deep: float = float(r[3]) - float(r[1])
	_platform = Node3D.new()
	add_child(_platform)
	_platform.global_position = hinge
	var k: MeshKit = MeshKit.new(8)
	k.jitter = 0.1
	for i: int in 17:
		var x: float = lerpf(r[0], r[2], (i + 0.5) / 17.0)
		k.box(Vector3(x, 0, deep / 2.0 + 0.1 * (i % 3)), Vector3(0.66, 0.12, deep), Color(Art.c("wood_light"), PLANK))
	for z: float in [0.3, deep * 0.5, deep - 0.3]:
		k.box(Vector3(0, -0.18, z), Vector3(float(r[2]) - float(r[0]), 0.24, 0.26), Color(Art.c("bell_timber"), PLANK))
	_platform.add_child(k.node(region.paint))
	var posts: MeshKit = MeshKit.new(9)
	for e: float in [r[0], r[2]]:
		posts.beam(region.enu(e, r[3], 1.2), region.enu(e, r[3], 5.4), 0.3, 0.3, Color(Art.c("bell_timber"), PLANK))
	for i: int in 3:
		var x: float = lerpf(_spec["from"], _spec["to"], _spec["stops"][i]) + 1.35
		posts.beam(region.enu(x, float(r[1]) + 0.35, 1.2), region.enu(x, float(r[1]) + 0.35, 5.2), 0.2, 0.2, Color(Art.c("bell_timber"), PLANK))
		var rope: Node3D = Node3D.new()
		var q: MeshKit = MeshKit.new(i)
		for t: int in 4:
			q.ring(region.enu(x, float(r[1]) + 0.35, float(r[4]) - 0.3 + t * 0.12), Vector3.UP, 0.2, 0.045, Color(Art.c("bell_canvas"), 1.0), 12, 5)
		rope.add_child(q.node(region.paint))
		add_child(rope)
		_ropes.append(rope)
	add_child(posts.node(region.paint))
	region.solids.solid(region.enu(0, (float(r[1]) + float(r[3])) / 2.0 + 1.6, float(r[4])), Vector3(float(r[2]) - float(r[0]), 0.3, deep - 3.2))
	region.town.lamp(region.enu(-5.6, 63.2, 3.0), 2.2, true, true)
	region.town.lamp(region.enu(6.0, 63.2, 3.0), 2.2, false, true)
