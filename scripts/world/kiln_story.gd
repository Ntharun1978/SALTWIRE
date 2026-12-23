class_name KilnStory
extends Chapter
## Quests B1 to B3 at Kiln Sound. The cart and the bowls are in kiln_bowls.gd, side stories in kiln_side.gd.

const SHOP_Y: float = 9.06

var region: RegionKiln
var side: KilnSide
var bowls: KilnBowls
var rumi: Npc
var breakfast: Breakfast
var _pane: MeshInstance3D
var _writing: Label3D
var _steam: CPUParticles3D
var _wet: float = 0.0
var _roll: Node3D
var _finishing: bool = false
var _said_hello: bool = false


func _ready() -> void:
	region = world.regions["B"]
	_make_room()
	_make_vents()
	bowls = KilnBowls.new()
	bowls.region = region
	region.add_child(bowls)
	side = KilnSide.new()
	side.region = region
	side.world = world
	region.add_child(side)
	rumi = Npc.make("Rumi", at("RUMI"), PI * 0.8, "work")
	region.add_child(rumi)
	rumi.on_talk(_talk, _can_talk)
	Events.scene_finished.connect(_on_scene)
	Events.quest_completed.connect(func(_id: String) -> void:
		if is_inside_tree():
			_restore())
	_restore()


func at(id: String) -> Vector3:
	return region.pt(id)


func step() -> int:
	return 2 if QuestBook.is_done("Q_B1") else int(QuestBook.puzzle("b1_step", 0))


# B1, six minutes of breakfast

func _make_room() -> void:
	breakfast = Breakfast.make("loop")
	region.add_child(breakfast)
	breakfast.global_position = at("TABLE") + Vector3(0, 0.06, 1.8)
	breakfast.ended.connect(func() -> void: _finishing = false)
	var table: MeshKit = MeshKit.new(3)
	KilnParts.table(table)
	breakfast.add_child(table.node())
	var w: Vector3 = region.site("WINDOW")
	_pane = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(4.6, 2.4)
	_pane.mesh = q
	_pane.material_override = Art.own("pane")
	region.add_child(_pane)
	_pane.global_position = w + Vector3.UP * 2.08
	# The letters face the room, so from the yard they run backwards.
	_writing = Label3D.new()
	_writing.font = Ui.font(true)
	_writing.font_size = 96
	_writing.pixel_size = 0.0052
	_writing.modulate = Art.c("glass_deep")
	_writing.outline_size = 0
	_writing.double_sided = true
	_writing.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_writing.text = ""
	region.add_child(_writing)
	_writing.global_position = w + Vector3(-1.95, 2.0, 0.02)
	var read: Interactable = Interactable.make("step_read", 2.4, func() -> void: Dialogue.request("B1_WINDOW"), func() -> bool: return step() >= 2 and _wet >= 1.0 and not Dialogue.heard("B1_WINDOW"))
	read.priority = 2
	region.add_child(read)
	read.global_position = at("WINDOW_IN")
	_roll = Node3D.new()
	var k: MeshKit = MeshKit.new(5)
	KilnParts.paper_roll(k)
	_roll.add_child(k.node())
	region.add_child(_roll)
	_roll.global_position = at("TABLE") + Vector3(3.6, 0.06, -0.8)
	var unroll: Interactable = Interactable.make("step_read", 2.6, func() -> void: Dialogue.request("B3_ROLL"), func() -> bool: return QuestBook.is_open("Q_B3") and Dialogue.heard("B3_LAUGH") and not Dialogue.heard("B3_ROLL"))
	unroll.priority = 2
	_roll.add_child(unroll)


func _make_vents() -> void:
	_steam = Steam.make(24, 1.6, 1.4, 0.8)
	region.add_child(_steam)
	_steam.global_position = region.site("WINDOW") + Vector3(0, 1.4, -0.5)
	var vent: PulseSource = PulseSource.make(region.rings["VENT_RING"], region.rings["WINDOW_RING"], func() -> bool: return step() < 2)
	vent.returned.connect(_steam_up)
	region.add_child(vent)
	# By the dock: the same trick with nothing at stake.
	var practice: PulseSource = PulseSource.make(region.rings["PRACTICE_VENT"], region.rings["PRACTICE_PANE"], func() -> bool: return not QuestBook.puzzle("kiln_practice", false))
	practice.returned.connect(func() -> void:
		QuestBook.set_puzzle("kiln_practice", true)
		Audio.play("steam_hiss", at("PRACTICE_PANE"))
		Events.toast.emit(Data.text("kiln_practice_done")))
	region.add_child(practice)


func _steam_up() -> void:
	QuestBook.set_puzzle("b1_step", 2)
	Audio.play("steam_hiss", region.site("WINDOW"))
	_steam.emitting = true
	region.open_gate("back_door")
	Dialogue.request("B1_STEAM")
	rumi.walk([region.enu(-31.4, -60.6, 4), region.enu(-30, -52.4, 9), region.enu(-30.4, -48.6, 9.1), region.enu(-31.6, -43.6, 9.1)], 2.2)


func _talk() -> void:
	if QuestBook.is_done("Q_B3"):
		Dialogue.request("B3_AFTER")
	elif QuestBook.is_open("Q_B3"):
		breakfast.play("finish")
		_finishing = true
	else:
		Dialogue.request("B1_RUMI")
		Dialogue.request("B1_ROUTES")


func _can_talk() -> bool:
	if QuestBook.is_done("Q_B3"):
		return not Dialogue.heard("B3_AFTER")
	if QuestBook.is_open("Q_B3"):
		return not _finishing and not Dialogue.heard("B3_LAUGH")
	return step() == 0


# What the save says

func _restore() -> void:
	var done: Callable = QuestBook.is_done
	region.set_restored(done.call("B_GB"))
	var home: Vector3 = at("RUMI")
	var turn: float = PI * 0.8
	if done.call("B_GB"):
		home = region.enu(-32.6, -43.4, SHOP_Y)
		turn = PI * 0.6
	elif QuestBook.puzzle("cart_left", false):
		home = region.enu(14.6, 54.0, 16)
		turn = 0.5
	elif step() >= 2 and rumi.path.is_empty():
		home = region.enu(-31.6, -43.6, SHOP_Y)
		turn = PI * 0.4
	if rumi.path.is_empty():
		rumi.position = home
		rumi.rotation.y = turn
	_roll.visible = done.call("B_GB")
	_wet = 1.0 if step() >= 2 else 0.0
	_show_wet()
	breakfast.visible = not done.call("Q_B3")
	if Dialogue.heard("B3_LAUGH"):
		breakfast.mother.visible = false
		breakfast.set_process(false)
	if done.call("Q_B3") and not QuestBook.puzzle("rumi_cup", false):
		QuestBook.set_puzzle("rumi_cup", true)


func _show_wet() -> void:
	_pane.material_override.set_shader_parameter("fog", 0.1 + 0.9 * minf(_wet * 2.0, 1.0))
	var words: String = Data.text("window_words")
	_writing.text = words.left(int(clampf(_wet * 2.0 - 1.0, 0.0, 1.0) * words.length()))


func _process(delta: float) -> void:
	if step() >= 2 and _wet < 1.0:
		_wet = minf(_wet + delta * 0.32, 1.0)
		_show_wet()
		if _wet >= 1.0:
			_steam.emitting = false
	if not _said_hello and world.region_now == "B" and world.player.is_settled() and Geo.flat_distance(world.player.global_position, at("POST_B0")) < 14.0:
		_said_hello = true
		Dialogue.request("B1_ARRIVE")
	if _finishing and breakfast.time > 8.0:
		Dialogue.request("B3_LAUGH")
	if QuestBook.puzzle("cart_left", false) and not QuestBook.is_done("B_GB") and rumi.position.y < 15.0 and rumi.path.is_empty() and bowls.cart.riding:
		_restore()


func _on_scene(id: String) -> void:
	match id:
		"B1_RUMI":
			if step() == 0:
				QuestBook.set_puzzle("b1_step", 1)
		"B1_WINDOW": QuestBook.complete("Q_B1")
		"B2_BOWL":
			QuestBook.complete("Q_B2")
			region.open_gate("upper")
		"B3_ROLL": QuestBook.complete("Q_B3")


# Where next

func goal(id: String) -> Variant:
	if world.region_now != "B" and not id.begins_with("S_") and world.player.skiff == null and Geo.flat_distance(world.player.global_position, Vector3.ZERO) < 150.0:
		return world.skiff.global_position
	match id:
		"Q_B1":
			if step() == 0:
				return at("RUMI")
			if step() == 1:
				return at("VENT_RING")
			return at("WINDOW_IN")
		"B_MB": return at("MB_ARENA")
		"Q_B2": return bowls.goal()
		"B_GB": return at("GB_ARENA") if world.player.global_position.y > 22.0 else at("POST_B1")
		"Q_B3":
			if world.player.global_position.y > 22.0:
				return at("RAMP_TOP")
			return at("TABLE") if not Dialogue.heard("B3_LAUGH") else _roll.global_position
	return side.goal(id)


func goal_line(id: String) -> String:
	match id:
		"Q_B1":
			var far: bool = step() == 1 and Geo.flat_distance(world.player.global_position, at("VENT_RING")) > 20.0
			return Data.text("b1_goal_%d" % (step() + (1 if step() == 2 or (step() == 1 and not far) else 0)))
		"Q_B2": return Data.text("b2_goal_%d" % bowls.goal_step())
		"Q_B3": return Data.text("b3_goal_%d" % (1 if Dialogue.heard("B3_LAUGH") else 0))
	return side.goal_line(id)
