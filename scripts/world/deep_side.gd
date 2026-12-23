class_name DeepSide
extends Node
## Omi's small light, Una's watch over the model boats, the practice lamp and three discoveries.
## Both stories work before and after the guardian.

var world: Node
var region: RegionDeep
var boats: BoatPool
var omi: Npc
var practice: ShutterLamp
var tune: Dictionary = Data.file("fights_r1")["deep"]
var _old: Node3D
var _window: Node3D
var _slat: Node3D
var _ray: MeshInstance3D
var _reply: MeshInstance3D
var _practice_clock: float = 0.0
var _idle: float = 0.0
var _merry: Node3D
var _breath: Node3D
var _time: float = 0.0


func at(id: String) -> Vector3:
	return Data.point("deep", id)


func _ready() -> void:
	_make_omi()
	_make_practice()
	_make_mirror()
	boats = BoatPool.new()
	boats.world = world
	boats.region = region
	region.add_child(boats)
	for id: String in ["DISC_REEF_SHELF", "DISC_BRASS_EYELID", "DISC_BREATHING_CAVE"]:
		_discovery(id)
	Events.thread_linked.connect(_on_linked)
	Events.scene_finished.connect(_on_scene)
	for pair: Array in [["SD1_END", "S_D1"], ["SD2_END", "S_D2"]]:
		if Dialogue.heard(pair[0]) and QuestBook.is_open(pair[1]):
			QuestBook.complete(pair[1])
	_refresh()


func flag(id: String) -> bool:
	return QuestBook.puzzle(id, false)


# S-D1, a lamp for one person

func _make_omi() -> void:
	omi = Npc.make("Omi", at("OMI"), Geo.yaw_to(at("OMI"), at("DOCK")))
	region.add_child(omi)
	omi.on_talk(func() -> void: Dialogue.request("SD1_END" if _tested() else "SD1_START"), func() -> bool: return QuestBook.is_open("S_D1") and (not Dialogue.heard("SD1_START") or _tested()))
	_old = Node3D.new()
	var k: MeshKit = MeshKit.new(3)
	k.push(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.62, 0)))
	_shutter(k)
	k.pop()
	_old.add_child(k.node())
	region.add_child(_old)
	_old.global_position = region.on_ground(133, 157)
	_old.rotation.y = 0.8
	_old.add_child(Interactable.make("step_take", 2.4, func() -> void:
		QuestBook.set_puzzle("sd1_shutter", true)
		Audio.play("step_wood", _old.global_position)
		Events.toast.emit(Data.text("shutter_taken"))
		_refresh(), func() -> bool: return Dialogue.heard("SD1_START") and not flag("sd1_shutter")))
	var face: Vector3 = region.booth_line()
	_window = Node3D.new()
	region.add_child(_window)
	_window.global_position = at("OMI_WINDOW") + face * 0.1 + Vector3.UP * 1.1
	_window.rotation.y = atan2(face.x, face.z)
	var pane: MeshKit = MeshKit.new()
	pane.box(Vector3(0, 0, 0), Vector3(1.5, 1.3, 0.04), Art.c("lampwarm").darkened(0.5))
	_window.add_child(pane.node(Art.own("lampglass"), false))
	_slat = Node3D.new()
	_window.add_child(_slat)
	var frame: MeshKit = MeshKit.new(3)
	_shutter(frame)
	_slat.add_child(frame.node())
	_slat.position.z = 0.1
	_ray = CaveKit.shaft(at("OMI_WINDOW") + Vector3.UP * 1.1, at("KEEPER_BOOTH") + Vector3.UP * 2.2, 0.06, 0.5, Art.c("lampglow"), 0.9)
	_ray.material_override.set_shader_parameter("fall", 0.35)
	region.add_child(_ray)
	_ray.global_position = (at("OMI_WINDOW") + at("KEEPER_BOOTH")) / 2.0 + Vector3.UP * 1.65
	var answer: MeshKit = MeshKit.new()
	answer.ball(Vector3.ZERO, Vector3.ONE * 0.75, Art.c("lampglow"), 9, 6)
	_reply = answer.node(Art.own("lampglass"), false)
	region.add_child(_reply)
	_reply.global_position = at("KEEPER_BOOTH") + Geo.to_world(-1.5, 1.5, 2.1)
	var fit: Interactable = Interactable.make("step_fit", 2.6, _fit, func() -> bool: return flag("sd1_shutter") and not flag("sd1_fitted"))
	var turn: Interactable = Interactable.make("step_turn", 2.6, _turn_slat, func() -> bool: return flag("sd1_fitted"))
	for i: Interactable in [fit, turn]:
		i.priority = 1
		region.add_child(i)
		i.global_position = at("OMI_WINDOW") + face * 1.0


func _shutter(k: MeshKit) -> void:
	## A narrow aperture between two boards.
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.45 * s, 0, 0), Vector3(0.68, 1.3, 0.07), Art.c("shutter"))
		k.box(Vector3(0.45 * s, 0.4, 0.05), Vector3(0.62, 0.08, 0.05), Art.c("coral"))
		k.box(Vector3(0.45 * s, -0.4, 0.05), Vector3(0.62, 0.08, 0.05), Art.c("coral"))


func _fit() -> void:
	QuestBook.set_puzzle("sd1_fitted", true)
	Audio.play("knock", _window.global_position)
	Dialogue.request("SD1_FIT")
	_refresh()


func _turn_slat() -> void:
	## Closed is tested first. Both states count once each, in any order after that.
	var open: bool = flag("sd1_closed") and not flag("sd1_now_open")
	QuestBook.set_puzzle("sd1_now_open", open)
	QuestBook.set_puzzle("sd1_open" if open else "sd1_closed", true)
	Audio.play("palm_lamp" if open else "shutter_close", _window.global_position)
	Events.toast.emit(Data.text("shutter_open" if open else "shutter_closed"))
	_refresh()
	if _tested() and QuestBook.is_open("S_D1"):
		Dialogue.request("SD1_END")


func _tested() -> bool:
	return flag("sd1_closed") and flag("sd1_open")


# The practice lamp

func _make_practice() -> void:
	var r: ThreadRing = ThreadRing.make("PRACTICE_SOURCE", "rope", ["PRACTICE_LAMP"], "ring")
	region.add_child(r)
	r.global_position = at("PRACTICE_SOURCE")
	region.rings["PRACTICE_SOURCE"] = r
	var goal: ThreadRing = ThreadRing.make("PRACTICE_LAMP", "rope", [], "ring")
	region.add_child(goal)
	goal.global_position = at("PRACTICE_LAMP")
	region.rings["PRACTICE_LAMP"] = goal
	var line: Vector3 = Geo.flat(at("PRACTICE_SOURCE") - at("PRACTICE_LAMP")).normalized()
	practice = ShutterLamp.make(2.3)
	region.add_child(practice)
	practice.global_position = at("PRACTICE_LAMP") - line * 0.8
	practice.rotation.y = atan2(line.x, line.z)
	practice.show_sign(ShutterLamp.Sign.BARRED, false)
	practice.snap()
	# A little paper roundabout turns when the lamp has been answered.
	_merry = Node3D.new()
	var k: MeshKit = MeshKit.new(9)
	k.cone_roof(Vector3(0, 0.3, 0), Vector3(1.1, 0.4, 1.1), Art.c("coral"), 0.1)
	for i: int in 5:
		var a: float = TAU * i / 5.0
		var p: Vector3 = Vector3(cos(a) * 0.6, 0, sin(a) * 0.6)
		k.cyl(p + Vector3.UP * 0.35, p - Vector3.UP * 0.2, 0.015, 0.015, Art.c("brass"), 4)
		k.at(p - Vector3.UP * 0.3, -a, 0.3)
		Etch.draw(k, "fish", 0.7, Art.c("nacre"))
		k.pop()
	_merry.add_child(k.node())
	region.add_child(_merry)
	_merry.global_position = practice.global_position + Vector3.UP * 3.6


func _run_practice(delta: float) -> void:
	_practice_clock += delta
	var open: bool = practice.shown == ShutterLamp.Sign.PALM
	if _practice_clock > float(tune["practice_palm_s" if open else "practice_bar_s"]):
		_practice_clock = 0.0
		practice.show_sign(ShutterLamp.Sign.BARRED if open else ShutterLamp.Sign.PALM, Geo.flat_distance(world.player.global_position, practice.global_position) < 20.0)
	if flag("d1_practice"):
		_merry.rotation.y += delta * 1.2
		return
	# After ten idle seconds Tuck looks at the lamp that can be used.
	var near: bool = Geo.flat_distance(world.player.global_position, at("PRACTICE_SOURCE")) < 9.0
	_idle = _idle + delta if near and QuestBook.is_done("Q_00") else 0.0
	if _idle > float(tune["hint_s"]) and world.tuck.has_method("point_at"):
		_idle = 0.0
		world.tuck.point_at(at("PRACTICE_LAMP") + Vector3.UP * 2.0)


func _on_linked(from: String, _to: String, kind: String) -> void:
	if kind != "rope" or from != "PRACTICE_SOURCE":
		return
	_idle = 0.0
	if practice.shown != ShutterLamp.Sign.PALM:
		Audio.play("thread_fail", at("PRACTICE_LAMP"))
		Events.toast.emit(Data.text("lamp_wait"))
		return
	Audio.play("motif_3", at("PRACTICE_LAMP"))
	if not flag("d1_practice"):
		QuestBook.set_puzzle("d1_practice", true)
		Dialogue.request("D1_SIGN")
	Events.toast.emit(Data.text("lamp_practice_done"))


# The shade cave

func _make_mirror() -> void:
	## A striped beam, a black mirror, and a wall so bright that it looks like daylight.
	var line: Vector3 = Geo.flat(at("BLACK_MIRROR") - at("SHADE_BEAM")).normalized()
	var k: MeshKit = MeshKit.new(12)
	var m: Vector3 = at("BLACK_MIRROR") - Data.origin("deep") + line * 1.0 + line.cross(Vector3.UP) * 2.4
	k.push(Transform3D(Basis(Vector3.UP, atan2(-line.x, -line.z)), m))
	k.box(Vector3(0, 1.7, -0.1), Vector3(1.7, 3.2, 0.2), Art.c("brass_dark"))
	k.box(Vector3(0, 1.7, 0.02), Vector3(1.45, 2.95, 0.06), Art.c("ink").darkened(0.4))
	k.pop()
	var s: Vector3 = at("SHADE_BEAM") - Data.origin("deep") - line * 1.2
	k.cyl(s, s + Vector3.UP * 3.0, 0.2, 0.14, Art.c("reef_dark"), 7)
	k.at(s + Vector3.UP * 3.0)
	k.ball(Vector3.ZERO, Vector3.ONE * 0.5, Art.c("brass"), 9, 6)
	k.pop()
	var n: MeshInstance3D = k.node()
	region.add_child(n)
	n.global_position = Data.origin("deep")
	for i: int in 3:
		var side: Vector3 = line.cross(Vector3.UP) * (i - 1) * 0.55
		var ray: MeshInstance3D = CaveKit.shaft(Vector3.ZERO, Vector3.DOWN * 13.0, 0.12, 0.2, Art.c("lampglow"), 0.8)
		region.add_child(ray)
		CaveKit.aim(ray, region.to_local(at("SHADE_BEAM") + Vector3.UP * 3.0 + side * 0.2), region.to_local(at("BLACK_MIRROR") + Vector3.UP * 1.8 + side))


func _run_mirror() -> void:
	## The bright wall lets go while the shade lasts. It never closes on anyone inside.
	var p: Vector3 = Geo.from_world(world.player.global_position - Data.origin("deep"))
	var inside: bool = p.distance_to(Vector3(-118, 80, 3)) < 13.0 and p.y < 93.0
	var shade: ShadeCorridor = world.player.thread.shade
	var dark: bool = shade != null and is_instance_valid(shade) and shade.to_ring.ring_id in ["BLACK_MIRROR", "SHADE_BEAM"]
	region.mirror_wall.set_open(dark or inside or QuestBook.has_discovery("DISC_BREATHING_CAVE"))


# Discoveries

func _discovery(id: String) -> void:
	var n: Node3D = Node3D.new()
	DeepFinds.build(n, id)
	region.add_child(n)
	n.global_position = at(id)
	n.global_position.y = world.ground_height(at(id))
	if id == "DISC_BREATHING_CAVE":
		_breath = n.get_child(0)
	n.add_child(Interactable.make("step_listen" if id == "DISC_BREATHING_CAVE" else "step_look", 2.6, func() -> void:
		QuestBook.add_discovery(id)
		Audio.play("motif_2", n.global_position)
		Events.toast.emit(Data.text(id)), func() -> bool: return not QuestBook.has_discovery(id)))


# Shared

func una_at_beach() -> bool:
	return boats != null and (boats.home() >= 3 or QuestBook.is_done("S_D2")) and not QuestBook.is_open("Q_D2") and not (QuestBook.is_open("Q_D3") and Dialogue.heard("SD2_END"))


func _on_scene(id: String) -> void:
	match id:
		"SD1_END": QuestBook.complete("S_D1")
		"SD2_END": QuestBook.complete("S_D2")
	_refresh()


func _refresh() -> void:
	_old.visible = not flag("sd1_shutter")
	_slat.visible = flag("sd1_fitted")
	var open: bool = flag("sd1_now_open")
	_slat.scale.x = 1.0 if open else 0.84
	_ray.visible = open
	_reply.visible = open


func _process(delta: float) -> void:
	_time += delta
	if world.region_now != "D":
		return
	_run_practice(delta)
	_run_mirror()
	if _breath != null:
		_breath.scale = Vector3.ONE * (1.0 + 0.07 * sin(_time * 1.1))
	if _reply.visible:
		_reply.scale = Vector3.ONE * (0.8 + 0.3 * clampf(sin(_time * 3.0) * 4.0, 0.0, 1.0))


func goal(id: String) -> Variant:
	match id:
		"S_D1":
			if not Dialogue.heard("SD1_START"):
				return at("OMI")
			if not flag("sd1_shutter"):
				return at("OLD_SHUTTER")
			return at("OMI") if _tested() else at("OMI_WINDOW")
		"S_D2": return region.site("BOAT_NOTE")
	return null


func goal_line(id: String) -> String:
	match id:
		"S_D1":
			var n: int = 0 if not Dialogue.heard("SD1_START") else 1 if not flag("sd1_shutter") else 2 if not flag("sd1_fitted") else 3
			return Data.text("sd1_goal_%d" % n)
		"S_D2": return Data.text("sd2_goal_1" if Dialogue.heard("SD2_START") else "sd2_goal_0")
	return ""
