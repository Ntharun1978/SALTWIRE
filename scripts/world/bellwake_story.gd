class_name BellwakeStory
extends Chapter
## Quests 41 to 43: the reply, the medicine, Teo's platform and the climb to the hall door.

var region: RegionBellwake
var _crate: Node3D
var _door: Interactable
var _wheel: float = 0.0


func _ready() -> void:
	region = world.regions["E"]
	region.brace.tied.connect(func(_n: int) -> void: _catch_up())
	_make_crate_spot()
	_make_talks()
	_make_door()
	_make_haul()
	Events.scene_finished.connect(_on_scene)
	Events.quest_completed.connect(func(_id: String) -> void: _show())
	_catch_up.call_deferred()


func at(id: String) -> Vector3:
	return region.pt(id)


func near(id: String, reach: float) -> bool:
	return world.player.global_position.distance_to(at(id)) < reach


func has_crate() -> bool:
	return QuestBook.puzzle("bell_crate", false) and QuestBook.is_open("Q_41")


func _spot(key: String, where: Vector3, reach: float, action: Callable, when: Callable) -> Interactable:
	var i: Interactable = Interactable.make(key, reach, action, when)
	i.priority = 1
	region.add_child(i)
	i.global_position = where
	return i


# Q41, one small boat

func _make_crate_spot() -> void:
	_spot("step_take", at("CRATES"), 2.6, _take_crate, func() -> bool: return region.reveal.launch.has_crates() and not has_crate())
	_crate = Node3D.new()
	var k: MeshKit = MeshKit.new(18)
	BellLaunch.crate(k, Vector3.ZERO, 0.0)
	_crate.add_child(k.node())
	_crate.position = Vector3(0, 0.95, -0.55)
	world.player.visual.add_child(_crate)
	_show()


func _take_crate() -> void:
	QuestBook.set_puzzle("bell_crate", true)
	Audio.play("tray_click", world.player.global_position, 0.7)
	Events.toast.emit(Data.text("crate_taken"))
	_show()


func _make_talks() -> void:
	_spot("step_talk", at("NURSE"), 2.8, _ask.bind("Q41_NURSE"), func() -> bool: return has_crate() and not Dialogue.is_blocking())
	_once("step_look", "Q41_PARCELS", at("PARCEL_WALL"), 3.4)
	_once("step_talk", "Q41_BAKER", at("BAKERY"), 3.0)
	_once("step_talk", "Q41_CHILD", at("CHILDREN"), 3.0)


func _once(key: String, scene: String, where: Vector3, reach: float) -> void:
	_spot(key, where, reach, _ask.bind(scene), func() -> bool: return Dialogue.can_play(scene) and not Dialogue.heard(scene) and not Dialogue.is_blocking())


func _ask(scene: String) -> void:
	## A conversation Iri starts herself does not wait for a passing remark to end.
	if Dialogue.current != "" and Dialogue.is_bark(Dialogue.current):
		Dialogue.skip()
	Dialogue.request(scene)


func _show() -> void:
	_crate.visible = has_crate()
	region.reveal.launch.visible = region.reveal.launch.visible or (region.is_open() and region.reveal.launch.moored)


# Q42, the other end of the thread

func _catch_up() -> void:
	## Asks for whatever the saved progress implies. Heard scenes are never asked for twice.
	if QuestBook.is_open("Q_41") and Dialogue.heard("Q41_NURSE"):
		_finish_medicine()
	if QuestBook.is_open("Q_42"):
		var n: int = region.brace.done()
		if n >= 1:
			Dialogue.request("Q42_LATE")
		if n >= 2:
			Dialogue.request("Q42_SORRY")
			if Dialogue.heard("Q42_SORRY"):
				Dialogue.request(answer_scene())
		if n >= 3:
			Dialogue.request("Q42_TELL")
			if Dialogue.heard("Q42_TELL"):
				QuestBook.complete("Q_42")


static func answer_scene() -> String:
	## Both answers are kind. The epilogue reads the choice again.
	var options: Array = Data.scene("Q42_SORRY")["choice"]["options"]
	return "Q42_BOAT" if SaveStore.state["choices"].get("C_APOLOGY", options[0]) == options[1] else "Q42_SEAT"


func _finish_medicine() -> void:
	QuestBook.complete("Q_41")
	Events.toast.emit(Data.text("oar_got"))
	_show()


func _on_scene(id: String) -> void:
	if id.begins_with("Q41") or id.begins_with("Q42"):
		_catch_up()


# Q43, up to the sorting hall

func _make_door() -> void:
	_door = _spot("step_enter_hall", at("BF_PAD") + Vector3(0, 0, -4.4), 3.4, enter_hall, func() -> bool: return QuestBook.is_open("B_BF"))


func _make_haul() -> void:
	## The rope crew at the foot of the tower. A fall costs a short ride, never the climb.
	_spot("step_haul", haul_spot(), 2.6, region.climb.haul, func() -> bool:
		return QuestBook.is_done("Q_42") and region.climb.best > 0 and region.climb.best < 7 and not region.climb.riding)
	for i: int in 2:
		var n: Npc = Npc.make("Sailor %d" % (i + 3), haul_spot() + Vector3(0.9 + i * 0.7, 0, 0.8 - i * 0.9), PI * 0.6, "work")
		region.add_child(n)


func enter_hall() -> void:
	## The hall asks once more by itself.
	world.safe_autosave()
	if region.hall != null and region.hall.has_method("request_enter"):
		region.hall.call("request_enter")
	else:
		Events.toast.emit(Data.text("hall_shut"))


func _click(delta: float) -> void:
	## Behind the door a sorting wheel turns.
	_wheel -= delta
	if _wheel <= 0.0 and world.player.global_position.y > 40.0 and near("BF_PAD", 13.0) and not world.in_combat():
		_wheel = 1.15
		Audio.play("tray_click", at("BF_PAD") + Vector3(0, 1.0, -4.0), 0.8)


func _process(delta: float) -> void:
	_click(delta)
	if not region.is_open() or not world.player.is_settled():
		return
	if QuestBook.is_open("Q_41"):
		if near("DOCK", 7.0):
			Dialogue.request("Q41_DOCK")
	elif QuestBook.is_open("Q_42"):
		if near("TEO", 9.0):
			Dialogue.request("Q42_BRACE")
	elif QuestBook.is_open("Q_43") and Geo.flat_distance(world.player.global_position, at("BF_PAD")) < 2.6 and world.player.global_position.y > 44.0:
		Dialogue.request("Q43_DOOR")
		QuestBook.complete("Q_43")
		world.safe_autosave()


# Goals

func goal(id: String) -> Variant:
	var here: Vector3 = world.player.global_position
	match id:
		"Q_41":
			if not region.is_open():
				return region.reveal.buoy_near(here)
			if has_crate():
				return at("NURSE")
			return at("CRATES") if world.player.skiff == null and Geo.flat_distance(here, region.middle()) < 130.0 else at("DOCK")
		"Q_42": return region.brace.spot(region.brace.start_along())
		"Q_43": return _climb_goal(here)
		"B_BF": return at("BF_PAD")
		"Q_50A", "Q_50B", "Q_50C":
			# The desk stands in the hall behind the last door.
			var hall: SortingHall = region.hall as SortingHall
			return hall.to_global(SortingHall.local("DESK")) if hall != null and hall.inside else at("BF_PAD")
	return null


func _climb_goal(here: Vector3) -> Vector3:
	var on: int = region.climb.ledge_at(here)
	var up: float = Geo.from_world(here).z
	if on == 0 and region.climb.best > 0 and up < 9.0:
		return haul_spot()
	if on >= 7 or up > 45.0:
		return at("BF_PAD")
	match on:
		1: return region.enu(17.5, 58.6, 14)
		2: return region.enu(17.5, 71.2, 18.2)
		3: return at("LEDGE_ROPE")
		4: return region.climb.rope_foot()
		5: return at("LEDGE_MIRROR")
		6: return at("LIFT_TOP")
	return at("CABLE_RING_LOW")


func haul_spot() -> Vector3:
	return region.enu(20.0, 43.0, region.spec["deck_up"])


func goal_line(id: String) -> String:
	match id:
		"Q_41":
			if not region.is_open():
				return Data.text("q41_goal_0")
			if has_crate():
				return Data.text("q41_goal_3")
			return Data.text("q41_goal_1" if world.player.skiff != null else "q41_goal_2")
		"Q_42":
			var n: int = region.brace.done()
			return Data.text("q42_goal_2" if n >= 3 else ("q42_goal_1" if n > 0 or region.brace.holding else "q42_goal_0"))
		"Q_43":
			var on: int = region.climb.ledge_at(world.player.global_position)
			if on == 0 and region.climb.best > 0 and world.player.global_position.y < 9.0:
				return Data.text("q43_goal_8")
			return Data.text("q43_goal_%d" % [0, 1, 1, 3, 4, 5, 6, 6][on])
	return ""
