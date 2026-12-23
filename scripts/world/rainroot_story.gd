class_name RainrootStory
extends Chapter
## Quests A1 to A3 on Rainroot. Side stories and discoveries are in rainroot_side.gd.

const FACES: Array[String] = ["leaf", "fish", "drum", "bird", "bell"]
const WANTED: Array[String] = ["fish", "drum", "bird"]

var region: RegionRainroot
var side: RainrootSide
var sign_board: DockSign
var lio: Npc
var daughter: Npc
var ferry: Ferry
var baskets: Array[Node3D] = []
var lift: Node3D
var riding: bool = false
var _rack: Array[Node3D] = []
var _tangle: Node3D
var _order: Node3D
var _homing: bool = false


func _ready() -> void:
	region = world.regions["A"]
	side = RainrootSide.new()
	side.world = world
	side.region = region
	add_child(side)
	_make_people()
	_make_tiles()
	_make_baskets()
	_make_lift()
	_make_tangle()
	_make_rides()
	sign_board = DockSign.new()
	region.add_child(sign_board)
	sign_board.global_position = region.on_ground(185.0, -126.0)
	sign_board.rotation.y = Geo.yaw_to(region.berth()["step"], sign_board.global_position)
	var sluice: PulseSource = PulseSource.make(region.rings["SLUICE_RING"], region.rings["DRUM_RING"], func() -> bool: return step() >= 2 and not QuestBook.is_done("Q_A1"))
	sluice.returned.connect(_open_sluice)
	region.add_child(sluice)
	Events.scene_finished.connect(_on_scene)
	Events.quest_completed.connect(func(_id: String) -> void: _restore())
	_restore()


func at(id: String) -> Vector3:
	return Data.point("rainroot", id)


func step() -> int:
	return int(QuestBook.puzzle("a1_step", 0))


# A1, a boat for Nobody

func _make_people() -> void:
	lio = Npc.make("Lio", at("LIO"), deg_to_rad(-60))
	region.add_child(lio)
	lio.on_talk(func() -> void: Dialogue.request("A1_ARRIVE"), func() -> bool: return step() < 2 and Dialogue.can_play("A1_ARRIVE") and not Dialogue.heard("A1_ARRIVE"))
	daughter = Npc.make("Daughter", at("LIO") + Vector3(1.5, 0, 0.9), deg_to_rad(-30), "sleep")
	region.add_child(daughter)
	daughter.on_talk(_compare, func() -> bool: return step() == 1 or (step() == 0 and Dialogue.heard("A1_ARRIVE")), "step_look")
	ferry = Ferry.new()
	ferry.world = world
	world.add_child(ferry)


func _make_tiles() -> void:
	## Three tiles hang on the rack. Only one matches the coat.
	var symbols: Array[String] = ["leaf", "fish", "bell"]
	for i: int in 3:
		var n: Node3D = Node3D.new()
		var k: MeshKit = MeshKit.new(i)
		k.cyl(Vector3(0, 0, 0), Vector3(0, 1.35, 0), 0.05, 0.05, Art.c("wood"), 6)
		k.box(Vector3(0, 1.15, 0.05), Vector3(0.5, 0.5, 0.06), Art.c("cream"))
		k.push(Transform3D(Basis.IDENTITY, Vector3(0, 1.15, 0.1)))
		Etch.draw(k, symbols[i], 0.17, Art.c("ink"))
		k.pop()
		n.add_child(k.node())
		region.add_child(n)
		n.global_position = region.on_ground(172 + (i - 1) * 1.7, -104)
		n.rotation.y = 0.6
		var take: Interactable = Interactable.make("step_take", 1.3, func() -> void: _take_tile(symbols[i]), func() -> bool: return step() < 2 and QuestBook.puzzle("tile", "") != symbols[i])
		n.add_child(take)
		n.set_meta("symbol", symbols[i])
		_rack.append(n)


func _take_tile(symbol: String) -> void:
	QuestBook.set_puzzle("tile", symbol)
	if step() == 0:
		QuestBook.set_puzzle("a1_step", 1)
	Audio.play("step_wood", world.player.global_position)
	Events.toast.emit(Data.text("tile_taken", [Data.text("symbol_" + symbol)]))
	_show_rack()


func _show_rack() -> void:
	for n: Node3D in _rack:
		n.visible = step() < 2 and n.get_meta("symbol") != QuestBook.puzzle("tile", "")


func _compare() -> void:
	var tile: String = QuestBook.puzzle("tile", "")
	if tile == "fish":
		# Whoever found the tile first still hears what it is for.
		Dialogue.request("A1_ARRIVE")
		Dialogue.request("A1_DAUGHTER")
	elif tile == "":
		Events.toast.emit(Data.text("coat_fish"))
	else:
		Audio.play("thread_fail")
		Events.toast.emit(Data.text("coat_wrong"))


func _open_sluice() -> void:
	region.open_gate()
	Audio.play("tell_ring", at("DRUM_RING"))
	Dialogue.request("A1_SLUICE")
	QuestBook.complete("Q_A1")


# A2, the orchard overhead

func _make_baskets() -> void:
	for i: int in 3:
		var root: Node3D = Node3D.new()
		region.add_child(root)
		root.global_position = region.on_ground(-26 + i * 6.0, 43 + (i % 2) * 2.5)
		var b: Node3D = Node3D.new()
		b.position.y = 1.9
		root.add_child(b)
		BasketArt.build(root, b, WANTED[i], FACES)
		var turn: Interactable = Interactable.make("step_turn", 2.0, func() -> void: _turn(i), func() -> bool: return QuestBook.is_done("B_MA") and not baskets_match())
		turn.priority = 1
		root.add_child(turn)
		baskets.append(b)
		b.rotation.y = -TAU * FACES.find(face(i)) / 5.0


func face(i: int) -> String:
	var v: Variant = QuestBook.puzzle("orchard_basket_%d" % (i + 1))
	return v if v is String else FACES[(i * 2 + 3) % 5] if FACES[(i * 2 + 3) % 5] != WANTED[i] else "leaf"


func baskets_match() -> bool:
	return range(3).all(func(i: int) -> bool: return face(i) == WANTED[i])


func _turn(i: int) -> void:
	var next: String = FACES[(FACES.find(face(i)) + 1) % 5]
	QuestBook.set_puzzle("orchard_basket_%d" % (i + 1), next)
	var b: Node3D = baskets[i]
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(b, "rotation:y", b.rotation.y - angle_difference(-TAU * FACES.find(next) / 5.0, b.rotation.y), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if next == WANTED[i]:
		Audio.play("motif_%d" % (i + 1), b.global_position)
	else:
		Audio.play("step_wood", b.global_position)
		for a: float in [0.09, -0.08, 0.05, 0.0]:
			t.tween_property(b, "rotation:z", a, 0.07)
	if baskets_match():
		Dialogue.request("A2_BASKETS")


func _make_lift() -> void:
	lift = Node3D.new()
	var k: MeshKit = MeshKit.new(8)
	k.lathe([Vector2(0.0, 0.0), Vector2(1.1, 0.04), Vector2(1.9, 0.2), Vector2(2.25, 0.5)], 14, [Art.c("leaf_light"), Art.c("leaf"), Art.c("leaf_deep")], true, Vector2(1.0, 0.8))
	k.lathe([Vector2(2.25, 0.5), Vector2(1.9, 0.16), Vector2(0.0, -0.1)], 14, [Art.c("leaf_deep")], true, Vector2(1.0, 0.8))
	k.cyl(Vector3(0, -0.1, 0), Vector3(0, -1.2, 0), 0.16, 0.05, Art.c("leaf_deep"), 7)
	lift.add_child(k.node())
	region.add_child(lift)
	lift.global_position = at("RAIN_LIFT") + Vector3.UP * 0.05
	for low: bool in [true, false]:
		var ride: Interactable = Interactable.make("step_ride", 2.8, func() -> void: _ride_lift(low), func() -> bool: return baskets_match() and not riding and QuestBook.is_done("B_MA"))
		ride.priority = 2
		region.add_child(ride)
		ride.global_position = at("RAIN_LIFT") if low else region.site("LIFT_TOP")


func _ride_lift(up: bool) -> void:
	riding = true
	var foot: Vector3 = at("RAIN_LIFT") + Vector3.UP * 0.1
	var top: Vector3 = region.site("LIFT_TOP")
	var above: Vector3 = Vector3(foot.x, top.y + 1.5, foot.z)
	var pts: Array[Vector3] = [foot, above, top + Vector3.UP * 0.1]
	if not up:
		pts.reverse()
	lift.global_position = pts[0]
	Audio.play("tell_ring", foot)
	world.player.ride(pts, 4.2)
	while world.player.state == Player.State.TALK:
		lift.global_position = world.player.global_position - Vector3.UP * 0.12
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	riding = false
	lift.global_position = foot


func _make_tangle() -> void:
	## A hundred names on one hook, by the cistern rim.
	_tangle = Node3D.new()
	var k: MeshKit = MeshKit.new(6)
	k.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.1, 1.6, 0), Vector3(0.7, 2.5, 0), Vector3(0.9, 2.0, 0)]), [0.13, 0.11, 0.09, 0.05], 7, [Art.c("brass_dark")])
	for i: int in 70:
		var a: float = i * 2.4
		var r: float = 0.16 + 0.42 * sin(PI * (i % 23) / 23.0)
		k.push(Transform3D(Basis(Vector3(0.3, 1, 0.1).normalized(), a), Vector3(0.9 + cos(a) * r, 1.9 - (i % 23) * 0.055, sin(a) * r)))
		k.box(Vector3.ZERO, Vector3(0.26, 0.13, 0.015), Art.c("paper") if i % 4 else Art.c("cream"))
		k.pop()
	k.box(Vector3(0.9, 1.0, 0.5), Vector3(0.34, 0.17, 0.03), Art.c("apricot"))
	_tangle.add_child(k.node())
	region.add_child(_tangle)
	_tangle.global_position = region.on_ground(-61, 81)
	var look: Interactable = Interactable.make("step_look", 2.4, func() -> void: Dialogue.request("A2_NAMES"), func() -> bool: return QuestBook.is_open("Q_A2") and baskets_match())
	look.priority = 1
	_tangle.add_child(look)


func _make_rides() -> void:
	var wing: Interactable = Interactable.make("step_ride", 4.0, _ride_wing, func() -> bool: return QuestBook.is_done("B_MA") and region.hem.perched and not riding)
	wing.priority = 1
	wing.height = 4.0
	region.add_child(wing)
	wing.global_position = region.site("HEM_PERCH")
	for id: String in ["SHORTCUT_RING_TOP", "SHORTCUT_RING_LOW"]:
		var clasp: Interactable = Interactable.make("step_clasp", 2.6, world.player.thread.keep_bridge, func() -> bool:
			var b: ThreadBridge = world.player.thread.bridge
			return b != null and is_instance_valid(b) and b.formed and b.bridge_id == "BR_A_SHORTCUT")
		clasp.priority = 1
		region.add_child(clasp)
		clasp.global_position = at(id)
	var slide: Interactable = Interactable.make("step_slide", 2.6, _slide, func() -> bool: return not riding)
	region.add_child(slide)
	slide.global_position = at("DISC_CROWN_NEST") + Vector3(-2.4, 0, -1.0)


func _ride_wing() -> void:
	riding = true
	QuestBook.set_puzzle("orchard_seen", true)
	var a: Vector3 = world.player.global_position
	var b: Vector3 = region.site("AQUEDUCT_START") + Vector3.UP * 0.1
	var mid: Vector3 = Vector3(lerpf(a.x, b.x, 0.5), b.y + 1.4, lerpf(a.z, b.z, 0.5))
	await world.player.ride([a, Vector3(a.x, a.y + 2.5, a.z), mid, b] as Array[Vector3], 2.4)
	riding = false


func _slide() -> void:
	riding = true
	var a: Vector3 = world.player.global_position
	var b: Vector3 = region.site("SLIDE_END") + Vector3.UP * 0.2
	await world.player.ride([a, a.lerp(b, 0.35) + Vector3.UP * 1.0, a.lerp(b, 0.7) - Vector3.UP * 1.5, b] as Array[Vector3], 4.0)
	riding = false


# A3 and the restored island

func _restore() -> void:
	_show_rack()
	var won: bool = QuestBook.is_done("B_GA")
	region.set_restored(won)
	_tangle.visible = not won
	sign_board.settle(won)
	ferry.home = QuestBook.is_done("Q_A3")
	daughter.visible = not ferry.home
	if won and _order == null:
		_order = Node3D.new()
		var k: MeshKit = MeshKit.new()
		k.cyl(Vector3.ZERO, Vector3(0, 0.95, 0), 0.09, 0.07, Art.c("wood"), 7)
		k.push(Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0, 1.05, 0)))
		k.box(Vector3.ZERO, Vector3(0.8, 0.05, 0.6), Art.c("wood_light"))
		k.box(Vector3(0, 0.04, 0), Vector3(0.6, 0.02, 0.46), Art.c("paper"))
		k.pop()
		_order.add_child(k.node())
		_order.position = region.on_ground(-72, 94)
		region.add_child.call_deferred(_order)
		var read: Interactable = Interactable.make("step_read", 2.6, func() -> void: Dialogue.request("A3_NOTE"), func() -> bool: return QuestBook.is_open("Q_A3") and not Dialogue.heard("A3_NOTE"))
		read.priority = 2
		_order.add_child(read)
	if won and not QuestBook.is_done("Q_A3"):
		lio.position = region.on_ground(-70, 92.6)
		lio.rotation.y = -0.6
	elif QuestBook.is_done("Q_A3"):
		lio.position = at("LIO")


func _process(_delta: float) -> void:
	if step() < 2 and world.region_now == "A" and world.player.is_settled() and Geo.flat_distance(world.player.global_position, at("LIO")) < 9.0:
		Dialogue.request("A1_ARRIVE")
	if Dialogue.heard("A3_NOTE") and QuestBook.is_open("Q_A3") and Dialogue.current == "" and not _homing:
		_bring_home()


func _bring_home() -> void:
	## The ferry reaches the right house. Also plays after a relaunch, because the quest is still open.
	_homing = true
	var house: Vector3 = region.site("FERRY_HOUSE")
	world.player.camera.shot = {"from": house + Vector3(-30, 13, 26), "look": house + Vector3(-6, 2, 4)}
	ferry.go_home()
	await get_tree().create_timer(3.4, false, true).timeout
	if not is_inside_tree():
		return
	QuestBook.complete("Q_A3")
	Dialogue.request("A3_HOME")


func _on_scene(id: String) -> void:
	match id:
		"A1_DAUGHTER":
			QuestBook.set_puzzle("a1_step", 2)
			_show_rack()
		"A2_NAMES": QuestBook.complete("Q_A2")
		"A3_HOME": world.player.camera.shot = {}


func goal(id: String) -> Variant:
	if world.region_now != "A" and not id.begins_with("S_") and world.player.skiff == null and Geo.flat_distance(world.player.global_position, Vector3.ZERO) < 150.0:
		return world.skiff.global_position
	match id:
		"Q_A1":
			if step() == 0:
				return at("LIO") if not Dialogue.heard("A1_ARRIVE") else at("NAME_TILE")
			if step() == 1:
				return at("LIO") if QuestBook.puzzle("tile", "") == "fish" else at("NAME_TILE")
			return at("SLUICE_RING")
		"B_MA": return at("MA_ARENA")
		"Q_A2":
			if baskets_match():
				return at("RAIN_LIFT") if world.player.global_position.y < 24.0 else _tangle.global_position
			return at("ORCHARD") if world.player.global_position.y > 12.0 else region.site("HEM_PERCH")
		"B_GA": return at("GA_ARENA") if world.player.global_position.y > 24.0 else at("RAIN_LIFT")
		"Q_A3": return _order.global_position if _order != null else at("GA_ARENA")
	return side.goal(id)


func goal_line(id: String) -> String:
	match id:
		"Q_A1":
			return Data.text("a1_goal_tile" if step() == 0 and Dialogue.heard("A1_ARRIVE") else "a1_goal_%d" % step())
		"Q_A2":
			var up: float = world.player.global_position.y
			if baskets_match():
				return Data.text("a2_goal_2" if up < 24.0 else "a2_goal_3")
			return Data.text("a2_goal_1" if up > 12.0 else "a2_goal_0")
	return side.goal_line(id)
