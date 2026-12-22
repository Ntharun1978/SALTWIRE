class_name BoatPool
extends Node3D
## S-D2. Three model boats cross a tide pool, one lamp at a time, in the order printed on their flags.
## A wrong lamp only sends the boat round in a circle.

const SIDES: Array[String] = ["left", "centre", "right"]
const ORDERS: Array = [["left", "centre", "right"], ["right", "left", "centre"], ["centre", "right", "left"]]
const ANGLES: Array[float] = [-75.0, -47.0, -19.0]
const RADIUS: float = 13.6

var world: Node
var region: RegionDeep
var lamps: Array[Node3D] = []
var boats: Array[Node3D] = []
var progress: int = 0
var moving: bool = false
var loops: int = 0
var _glass: Array[ShaderMaterial] = []
var _power: Array[float] = [0.2, 0.2, 0.2]


func _ready() -> void:
	for i: int in 3:
		_make_lamp(i)
		_make_boat(i)
	var note: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(2)
	k.cyl(Vector3.ZERO, Vector3(0, 1.1, 0), 0.07, 0.06, Art.c("wood"), 6)
	k.push(Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 1.15, 0)))
	k.box(Vector3.ZERO, Vector3(0.7, 0.05, 0.5), Art.c("wood_light"))
	k.box(Vector3(0, 0.04, 0), Vector3(0.5, 0.02, 0.36), Art.c("paper"))
	k.pop()
	note.add_child(k.node())
	add_child(note)
	var spot: Vector3 = region.site("BOAT_NOTE")
	note.global_position = Vector3(spot.x, world.ground_height(spot), spot.z)
	note.rotation.y = Geo.yaw_to(note.global_position, region.site("BOAT_POOL"))
	note.add_child(Interactable.make("step_read", 2.4, func() -> void: Dialogue.request("SD2_START"), func() -> bool: return QuestBook.is_open("S_D2") and not Dialogue.heard("SD2_START")))
	Events.scene_finished.connect(func(id: String) -> void:
		if id == "SD2_START":
			_tell_flag())
	if home() >= 3 and QuestBook.is_open("S_D2"):
		Dialogue.request.call_deferred("SD2_END")


func home() -> int:
	return int(QuestBook.puzzle("sd2_home", 0))


func active() -> bool:
	return QuestBook.is_open("S_D2") and Dialogue.heard("SD2_START") and home() < 3


func _ring_point(i: int, r: float) -> Vector3:
	var a: float = deg_to_rad(ANGLES[i])
	return region.site("BOAT_POOL") + Geo.to_world(cos(a), sin(a)) * r


func _make_lamp(i: int) -> void:
	## Each lamp carries one, two or three brass bands, the same as on the flags.
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(i)
	k.cyl(Vector3.ZERO, Vector3(0, 1.5, 0), 0.12, 0.09, Art.c("reef_dark"), 7)
	k.lathe([Vector2(0.3, 1.5), Vector2(0.34, 1.6), Vector2(0.3, 1.62)], 9, [Art.c("brass")], false)
	k.cone_roof(Vector3(0, 2.2, 0), Vector3(0.62, 0.3, 0.62), Art.c("plum"), 0.08)
	for j: int in 4:
		k.cyl(Vector3(0.27 * (1 if j % 2 else -1), 1.6, 0.27 * (1 if j > 1 else -1)), Vector3(0.27 * (1 if j % 2 else -1), 2.2, 0.27 * (1 if j > 1 else -1)), 0.03, 0.03, Art.c("brass"), 4)
	_board(k, i, Vector3(0, 0.95, 0.14), 1.0)
	n.add_child(k.node())
	var b: MeshKit = MeshKit.new()
	b.ball(Vector3(0, 1.9, 0), Vector3(0.2, 0.26, 0.2), Art.c("lampglow"), 9, 6)
	var glass: ShaderMaterial = Art.own("lampglass")
	n.add_child(b.node(glass, false))
	_glass.append(glass)
	add_child(n)
	var at: Vector3 = _ring_point(i, RADIUS)
	n.global_position = Vector3(at.x, world.ground_height(at), at.z)
	n.rotation.y = Geo.yaw_to(region.site("BOAT_POOL"), at) + PI
	var use: Interactable = Interactable.make("step_light", 2.3, func() -> void: light(i), func() -> bool: return active() and not moving)
	use.priority = 1
	n.add_child(use)
	lamps.append(n)


func _board(k: MeshKit, slot: int, at: Vector3, size: float) -> void:
	## Three boxes in a row with one filled: which lamp this is, seen from the shore.
	k.box(at, Vector3(0.62, 0.26, 0.04) * size, Art.c("paper"))
	for j: int in 3:
		k.box(at + Vector3((j - 1) * 0.19, 0, 0.03) * size, Vector3(0.14, 0.17, 0.02) * size, Art.c("cobalt") if j == slot else Art.c("mist").darkened(0.1))


func _make_boat(i: int) -> void:
	var n: Node3D = Node3D.new()
	var hull: Color = [Art.c("coral"), Art.c("cobalt"), Art.c("leaf")][i]
	var k: MeshKit = MeshKit.new(i)
	k.grid([PackedVector3Array([Vector3(0, 0.3, -1.0), Vector3(0, 0.3, -1.0), Vector3(0, 0.1, -0.9), Vector3(0, 0.3, -1.0), Vector3(0, 0.3, -1.0)]),
		PackedVector3Array([Vector3(-0.34, 0.24, -0.3), Vector3(-0.26, 0.0, -0.3), Vector3(0, -0.12, -0.3), Vector3(0.26, 0.0, -0.3), Vector3(0.34, 0.24, -0.3)]),
		PackedVector3Array([Vector3(-0.34, 0.24, 0.5), Vector3(-0.26, 0.0, 0.5), Vector3(0, -0.1, 0.5), Vector3(0.26, 0.0, 0.5), Vector3(0.34, 0.24, 0.5)]),
		PackedVector3Array([Vector3(-0.22, 0.28, 0.8), Vector3(-0.16, 0.08, 0.8), Vector3(0, 0.0, 0.8), Vector3(0.16, 0.08, 0.8), Vector3(0.22, 0.28, 0.8)])] as Array[PackedVector3Array], [hull, hull.lightened(0.1), hull], false, false)
	k.box(Vector3(0, 0.2, 0.15), Vector3(0.6, 0.05, 1.1), Art.c("wood_light"))
	k.cyl(Vector3(0, 0.2, 0), Vector3(0, 1.9, 0), 0.035, 0.025, Art.c("wood"), 5)
	k.sheet(Vector3(0.0, 0.45, 0.06), Vector3(0.0, 0.45, 0.85), Vector3(0.0, 0.6, 0.8), Vector3(0.0, 1.4, 0.06), Art.c("cream"))
	# The flag reads from top to bottom.
	for j: int in 3:
		_board(k, SIDES.find(ORDERS[i][j]), Vector3(0, 2.6 - j * 0.32, 0), 1.15)
		k.push(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
		_board(k, 2 - SIDES.find(ORDERS[i][j]), Vector3(0, 2.6 - j * 0.32, 0.03), 1.15)
		k.pop()
	k.cyl(Vector3(0, 1.9, -0.02), Vector3(0, 2.8, -0.02), 0.03, 0.02, Art.c("wood"), 5)
	n.add_child(k.node())
	add_child(n)
	boats.append(n)
	n.global_position = _dock(i) if i < home() else _start(i)
	n.rotation.y = 0.6 * i


func _start(i: int) -> Vector3:
	return region.site("BOAT_POOL") + Geo.to_world(-5.0 + 1.0 * i, 3.2 + 2.0 * i, 0.02)


func _dock(i: int) -> Vector3:
	return region.site("BOAT_POOL") + Geo.to_world(-4.6 + i * 1.7, -6.6, 0.02)


func _tell_flag() -> void:
	if home() < 3:
		var o: Array = ORDERS[home()]
		Events.toast.emit(Data.text("boat_flag", [home() + 1, Data.text("side_" + o[0]), Data.text("side_" + o[1]), Data.text("side_" + o[2])]))


func light(i: int) -> void:
	var n: int = home()
	_power[i] = 1.4
	Audio.play("motif_%d" % (i + 1), lamps[i].global_position)
	var boat: Node3D = boats[n]
	if ORDERS[n][progress] != SIDES[i]:
		progress = 0
		loops += 1
		Events.toast.emit(Data.text("boat_loop"))
		Dialogue.request("SD2_LOOP")
		var c: Vector3 = boat.global_position
		var s: Vector3 = _start(n)
		_sail(boat, [c, c + Vector3(1.6, 0, 1.2), c + Vector3(0.4, 0, 2.6), s.lerp(c, 0.3) + Vector3(-1.2, 0, 0.6), s], _tell_flag)
		return
	progress += 1
	var goal: Vector3 = _ring_point(i, 5.6)
	goal.y = _start(n).y
	if progress < 3:
		_sail(boat, [boat.global_position, boat.global_position.lerp(goal, 0.5) + Vector3(0.6, 0, -0.6), goal], Callable())
		return
	_sail(boat, [boat.global_position, goal, _dock(n)], func() -> void:
		progress = 0
		QuestBook.set_puzzle("sd2_home", n + 1)
		Events.toast.emit(Data.text("boat_home", [n + 1]))
		if home() >= 3:
			Dialogue.request("SD2_END")
		else:
			_tell_flag())


func _sail(boat: Node3D, points: Array, then: Callable) -> void:
	moving = true
	var curve: Curve3D = Curve3D.new()
	for i: int in points.size():
		var before: Vector3 = points[maxi(i - 1, 0)]
		var after: Vector3 = points[mini(i + 1, points.size() - 1)]
		curve.add_point(points[i], (before - after) / 6.0, (after - before) / 6.0)
	var long: float = curve.get_baked_length()
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(v: float) -> void:
		var here: Vector3 = curve.sample_baked(v * long)
		var to: Vector3 = curve.sample_baked(minf(v * long + 0.3, long)) - here
		boat.global_position = here
		if to.length() > 0.05:
			boat.rotation.y = lerp_angle(boat.rotation.y, atan2(-to.x, -to.z), 0.12), 0.0, 1.0, maxf(long / float(Data.file("fights_r1")["deep"]["boat_speed"]), 0.6))
	t.tween_callback(func() -> void:
		moving = false
		if then.is_valid():
			then.call())


func _process(delta: float) -> void:
	for i: int in 3:
		_power[i] = move_toward(_power[i], 0.55 if active() else 0.25, delta * 0.7)
		_glass[i].set_shader_parameter("power", _power[i])
	for i: int in 3:
		boats[i].get_child(0).rotation.z = 0.06 * sin(Time.get_ticks_msec() * 0.0013 + i)
