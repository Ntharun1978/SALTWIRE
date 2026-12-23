class_name KilnSide
extends Node3D
## Side stories S-B1 (Dev and the medicine case) and S-B2 (three warped lenses), and the discoveries of Kiln Sound.

const SHAPES: Array[String] = ["spider", "fish", "leaf"]
const SHORT: Array[Vector2] = [Vector2(-107, -147.4), Vector2(-91, -133.4), Vector2(-70, -119.4), Vector2(-54, -105.4), Vector2(-37, -99), Vector2(-26, -95), Vector2(-16, -86.4)]
const LONG: Array[Vector2] = [Vector2(-104, -167.6), Vector2(-84, -166), Vector2(-62, -162), Vector2(-50, -147), Vector2(-38, -132), Vector2(-36.6, -115), Vector2(-36, -100), Vector2(-26, -95), Vector2(-16, -86.4)]

var world: Node
var region: RegionKiln
var dev: Npc
var potter: Npc
var heat: float = 0.0
var _case: MeshInstance3D
var _case_mat: ShaderMaterial
var _awnings: Array[Node3D] = []
var _lenses: Array[Node3D] = []
var _fitted: Node3D
var _shoal: MultiMeshInstance3D
var _resting: bool = false
var _leg: int = 0
var _looked: Array[int] = []
var tune: Dictionary = Data.file("fights_r1")["escort"]


func _ready() -> void:
	_make_dev()
	_make_potter()
	for id: String in ["DISC_KILN_RIM", "DISC_CRACKED_LENS", "DISC_SINGING_SAND"]:
		_discovery(id)
	Events.thread_linked.connect(_on_linked)
	Events.scene_finished.connect(_on_scene)
	_refresh()


func at(id: String) -> Vector3:
	return region.pt(id)


# S-B1, fragile, this way up

func dev_step() -> int:
	return int(QuestBook.puzzle("dev_step", 0))


func _make_dev() -> void:
	dev = Npc.make("Dev", at("DEV"), deg_to_rad(20), "idle")
	add_child(dev)
	dev.on_talk(_talk_dev, func() -> bool: return QuestBook.is_open("S_B1") and dev_step() in [0, 3])
	_case_mat = Art.own("solid")
	_case_mat.set_shader_parameter("flash_colour", Art.c("molten"))
	var k: MeshKit = MeshKit.new(9)
	KilnParts.medicine_case(k)
	_case = k.node(_case_mat)
	dev.add_child(_case)
	_case.position = Vector3(0, 0.95, -0.42)
	for i: int in 2:
		var a: Vector3 = at("SHADE_RING_%d" % (1 + i * 2))
		var b: Vector3 = at("SHADE_RING_%d" % (2 + i * 2))
		var n: Node3D = KilnFinds.awning(a, b, region.terrain)
		add_child(n)
		_awnings.append(n)
		var mine: int = i
		for id: String in ["SHADE_RING_%d" % (1 + i * 2), "SHADE_RING_%d" % (2 + i * 2)]:
			region.rings[id].enabled = func() -> bool: return not has_shade(mine)
	var lever: Interactable = Interactable.make("step_pull", 2.2, _pull_lever, func() -> bool: return not QuestBook.puzzle("gallery_open", false))
	add_child(lever)
	lever.global_position = at("TUNNEL_LEVER")


func has_shade(i: int) -> bool:
	return QuestBook.puzzle("kiln_shade_%d" % i, false)


func _talk_dev() -> void:
	Dialogue.request("SB1_START" if dev_step() == 0 else "SB1_END")


func _pull_lever() -> void:
	QuestBook.set_puzzle("gallery_open", true)
	region.open_gate("gallery")
	Events.toast.emit(Data.text("gallery_open"))
	_try_leave()


func _on_linked(from: String, to: String, kind: String) -> void:
	if kind != "rope" or not from.begins_with("SHADE_RING"):
		return
	var i: int = 0 if from in ["SHADE_RING_1", "SHADE_RING_2"] else 1
	if has_shade(i):
		return
	QuestBook.set_puzzle("kiln_shade_%d" % i, true)
	Audio.play("bridge_cross", at(to))
	Events.toast.emit(Data.text("shade_up"))
	_refresh()
	_try_leave()


func _try_leave() -> void:
	## Dev picks whichever way is ready first. One shade is enough to start; he waits at its end for the next.
	if dev_step() != 1 or not (has_shade(0) or QuestBook.puzzle("gallery_open", false)):
		return
	QuestBook.set_puzzle("dev_route", "short" if has_shade(0) else "long")
	QuestBook.set_puzzle("dev_step", 2)
	Dialogue.request("SB1_GO")


func route() -> Array[Vector2]:
	return SHORT if QuestBook.puzzle("dev_route", "short") == "short" else LONG


func _shaded(p: Vector3) -> bool:
	if QuestBook.puzzle("dev_route", "short") == "long":
		return true
	for i: int in 2:
		if has_shade(i) and KilnFinds.near_line(p, at("SHADE_RING_%d" % (1 + i * 2)), at("SHADE_RING_%d" % (2 + i * 2))) < 3.6:
			return true
	return Geo.flat_distance(p, at("FORGE")) < 9.0 or Geo.flat_distance(p, at("DEV")) < 4.0


func _walk_dev(delta: float) -> void:
	var way: Array[Vector2] = route()
	var shade: bool = _shaded(dev.global_position)
	heat = clampf(heat + delta * (-1.0 / float(tune["cool_s"]) if shade else 1.0 / float(tune["heat_s"])), 0.0, 1.0)
	_case_mat.set_shader_parameter("flash", heat * 0.55)
	if heat >= 1.0 and not _resting and _leg > 0:
		_resting = true
		_leg = _last_shelter()
		dev.walk([_spot(way, _leg)], float(tune["pace"]))
		if not Dialogue.request("SB1_HOT"):
			Audio.play("salt_crackle", dev.global_position)
	if _resting:
		if heat <= 0.02 and dev.path.is_empty():
			_resting = false
		return
	var waits: bool = Geo.flat_distance(dev.global_position, world.player.global_position) > float(tune["wait_m"])
	if way == SHORT and _leg == 1 and not has_shade(1) and dev.path.is_empty():
		waits = true
	if waits:
		if not dev.path.is_empty() and Geo.flat_distance(dev.global_position, world.player.global_position) > float(tune["wait_m"]) + 4.0:
			dev.path.clear()
			dev.model.play("idle")
		return
	if not dev.path.is_empty():
		return
	if Geo.flat_distance(dev.global_position, _spot(way, _leg)) < 1.0:
		if _leg >= way.size() - 1:
			QuestBook.set_puzzle("dev_step", 3)
			heat = 0.0
			_refresh()
			return
		_leg += 1
		QuestBook.set_puzzle("dev_leg", _leg, false)
	dev.walk([_spot(way, _leg)], float(tune["pace"]))


func _last_shelter() -> int:
	return 1 if _leg <= 2 else 3


func _spot(way: Array[Vector2], i: int) -> Vector3:
	return region.on_ground(way[i].x, way[i].y)


# S-B2, a useful mistake

func _make_potter() -> void:
	potter = Npc.make("Potter", at("POTTER"), deg_to_rad(150), "work")
	add_child(potter)
	potter.on_talk(func() -> void: Dialogue.request("SB2_START"), func() -> bool: return QuestBook.is_open("S_B2") and not Dialogue.heard("SB2_START"))
	for i: int in 3:
		var n: Node3D = Node3D.new()
		var k: MeshKit = MeshKit.new(i)
		KilnFinds.lens_stand(k)
		n.add_child(k.node())
		var glass: Node3D = KilnFinds.lens(SHAPES[i])
		glass.position = Vector3(0, 1.45, 0)
		n.add_child(glass)
		n.set_meta("glass", glass)
		var mark: MeshInstance3D = KilnFinds.lens_shadow(SHAPES[i])
		n.add_child(mark)
		mark.position = Vector3(1.9, 0.05, 1.5)
		mark.visible = false
		n.set_meta("mark", mark)
		add_child(n)
		n.global_position = at("POTTER") + Vector3(-2.6 + i * 2.6, 0, -3.0)
		n.add_child(Interactable.make("step_hold_up", 1.25, _hold_up.bind(i), func() -> bool: return _can_lens() and not i in _looked))
		n.add_child(Interactable.make("step_take", 1.25, _take_lens.bind(i), func() -> bool: return _can_lens() and i in _looked and int(QuestBook.puzzle("lens", -1)) != i))
		_lenses.append(n)
	var door: Vector3 = at("NURSERY") + Vector3(-3.6, 0, 0)
	var fit: Interactable = Interactable.make("step_place", 2.6, _fit_lens, func() -> bool: return QuestBook.is_open("S_B2") and int(QuestBook.puzzle("lens", -1)) >= 0)
	fit.priority = 1
	add_child(fit)
	fit.global_position = door
	_fitted = KilnFinds.lens("fish")
	add_child(_fitted)
	_fitted.global_position = door + Vector3(-0.1, 3.42, 0)
	_fitted.rotation.y = PI / 2.0
	_shoal = KilnFinds.shoal(18)
	add_child(_shoal)
	_shoal.global_position = at("NURSERY") + Vector3(0, 3.76, 0)


func _can_lens() -> bool:
	return QuestBook.is_open("S_B2") and Dialogue.heard("SB2_START")


func _hold_up(i: int) -> void:
	_looked.append(i)
	_lenses[i].get_meta("mark").visible = true
	Audio.play("motif_%d" % (i + 1), _lenses[i].global_position)
	Events.toast.emit(Data.text("sun_" + SHAPES[i]))


func _take_lens(i: int) -> void:
	QuestBook.set_puzzle("lens", i)
	Events.toast.emit(Data.text("lens_taken"))
	_refresh()


func _fit_lens() -> void:
	if SHAPES[int(QuestBook.puzzle("lens", -1))] != "fish":
		QuestBook.set_puzzle("lens", -1)
		Audio.play("thread_fail", _fitted.global_position)
		Events.toast.emit(Data.text("lens_wrong"))
		_refresh()
		return
	QuestBook.set_puzzle("lens_fitted", true)
	Audio.play("motif_3", _fitted.global_position)
	_refresh()
	Dialogue.request("SB2_END")


# Discoveries

func _discovery(id: String) -> void:
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(21)
	KilnFinds.discovery(k, id)
	n.add_child(k.node())
	add_child(n)
	n.global_position = at(id)
	n.global_position.y = region.terrain.height_at(at(id))
	n.add_child(Interactable.make("step_listen" if id == "DISC_SINGING_SAND" else "step_look", 2.4, func() -> void:
		QuestBook.add_discovery(id)
		Audio.play("sand_song" if id == "DISC_SINGING_SAND" else "motif_1", n.global_position)
		if id == "DISC_KILN_RIM":
			_look_north()
		Events.toast.emit(Data.text(id)), func() -> bool: return not QuestBook.has_discovery(id)))


func _look_north() -> void:
	var from: Vector3 = at("DISC_KILN_RIM") + Vector3(3, 4.5, 3)
	world.player.camera.shot = {"from": from, "look": from.lerp(Data.origin("bellwake") + Vector3.UP * 40.0, 0.2)}
	await get_tree().create_timer(3.5, false, true).timeout
	if is_inside_tree():
		world.player.camera.shot = {}


# State

func _on_scene(id: String) -> void:
	match id:
		"SB1_START":
			if dev_step() == 0:
				QuestBook.set_puzzle("dev_step", 1)
				_try_leave()
		"SB1_END": QuestBook.complete("S_B1")
		"SB2_END": QuestBook.complete("S_B2")


func _refresh() -> void:
	for i: int in 2:
		_awnings[i].visible = has_shade(i)
	_leg = int(QuestBook.puzzle("dev_leg", 0))
	if QuestBook.is_done("S_B1") or dev_step() == 3:
		dev.position = _spot(SHORT, SHORT.size() - 1)
		_case_mat.set_shader_parameter("flash", 0.0)
	elif dev_step() == 2 and dev.path.is_empty():
		dev.position = _spot(route(), clampi(_leg - 1, 0, 99)) if _leg > 0 else at("DEV")
	for i: int in 3:
		_lenses[i].get_meta("glass").visible = int(QuestBook.puzzle("lens", -1)) != i
	var fitted: bool = QuestBook.puzzle("lens_fitted", false)
	_fitted.visible = fitted
	_shoal.visible = fitted
	if fitted:
		_lenses[1].get_meta("glass").visible = false


func _physics_process(delta: float) -> void:
	if dev_step() == 2 and Dialogue.current != "SB1_GO":
		_walk_dev(delta)
	if _shoal.visible:
		KilnFinds.swim(_shoal, delta)


func goal(id: String) -> Variant:
	match id:
		"S_B1":
			if dev_step() == 1:
				return at("SHADE_RING_1") if not has_shade(0) else at("SHADE_RING_3")
			return dev.global_position
		"S_B2":
			if not Dialogue.heard("SB2_START"):
				return at("POTTER")
			return at("NURSERY") if int(QuestBook.puzzle("lens", -1)) >= 0 else _lenses[1].global_position
	return null


func goal_line(id: String) -> String:
	if id == "S_B1" and dev_step() > 0:
		return Data.text("sb1_goal_%d" % dev_step())
	if id == "S_B2" and Dialogue.heard("SB2_START"):
		return Data.text("sb2_goal_%d" % (2 if int(QuestBook.puzzle("lens", -1)) >= 0 else 1))
	return ""
