class_name DeepStory
extends Chapter
## Quests D1 to D3 on Lantern Deep: the night gate, the palm hall, the wall of switches and the turned light.
## Side stories, the practice lamp and discoveries are in deep_side.gd. Tide and light pools are in deep_tide.gd.

const MARKS: Dictionary = {"LAMP_SOURCE_FISH": "PALM_FISH", "LAMP_SOURCE_BELL": "PALM_BELL"}

var region: RegionDeep
var side: DeepSide
var tide: DeepTide
var una: Npc
var riding: bool = false
var lamps: Dictionary = {}
var _links: Dictionary = {}
var _visit: float = 0.0


func _ready() -> void:
	region = world.regions["D"]
	side = DeepSide.new()
	side.world = world
	side.region = region
	add_child(side)
	tide = DeepTide.new()
	tide.world = world
	tide.region = region
	region.add_child(tide)
	_make_gate()
	_make_palms()
	_make_lift()
	_make_wall()
	una = Npc.make("Una", at("NIGHT_GATE"), 0.0)
	region.add_child(una)
	una.on_talk(_talk_una, func() -> bool: return _una_scene() != "")
	Events.scene_finished.connect(_on_scene)
	Events.quest_completed.connect(func(_id: String) -> void:
		if is_inside_tree():
			_restore(false))
	Events.thread_linked.connect(_on_linked)
	_catch_up()
	_restore(true)
	for n: Node in region.get_children():
		if n is Node3D and not n is DeepDress and not n is DeepVillage:
			CaveKit.limit(n, 62.0)


func at(id: String) -> Vector3:
	return Data.point("deep", id)


func step() -> int:
	return 4 if QuestBook.is_done("Q_D1") else int(QuestBook.puzzle("d1_step", 0))


func _set_step(n: int) -> void:
	if step() < n:
		QuestBook.set_puzzle("d1_step", n)


func _catch_up() -> void:
	## A scene can finish just before the app closes. What follows from it is worked out again here.
	if Dialogue.heard("D1_PALMS"):
		_set_step(3)
	if Dialogue.heard("D1_OPEN"):
		_set_step(4)
	for pair: Array in [["D2_LENS", "Q_D2"], ["D3_HOME", "Q_D3"]]:
		if Dialogue.heard(pair[0]) and QuestBook.is_open(pair[1]):
			QuestBook.complete(pair[1])


# D1, knock before entering

func _make_gate() -> void:
	var lamp: ShutterLamp = region.knock_lamp
	lamp.wait_s = Data.file("fights_r1")["deep"]["knock_wait_s"]
	var knock: Interactable = Interactable.make("step_knock", 2.8, func() -> void:
		if not lamp.waiting:
			Dialogue.request("D1_BAR")
		lamp.knock(), func() -> bool: return step() == 0 and QuestBook.is_done("Q_00"))
	knock.priority = 2
	lamp.add_child(knock)
	lamp.rushed.connect(func() -> void:
		Dialogue.request("D1_RUSHED")
		Events.toast.emit(Data.text("lamp_rushed")))
	lamp.answered.connect(func() -> void:
		_set_step(2)
		region.night_gate.set_open(true)
		_place_una()
		Dialogue.request("D1_GATE"))


func _make_palms() -> void:
	## Two lanterns, two open hands with the same marks, and one room that would rather not.
	var middle: Vector3 = region.enu(-50, 42, 12)
	for id: String in ["LAMP_SOURCE_FISH", "LAMP_SOURCE_BELL", "PALM_FISH", "PALM_BELL", "PALM_SHUT"]:
		var source: bool = MARKS.has(id)
		var mark: String = "fish" if id.ends_with("FISH") else "bell" if id.ends_with("BELL") else "ring"
		var r: ThreadRing = ThreadRing.make(id, "rope", ["PALM_FISH", "PALM_BELL", "PALM_SHUT"] if source else [], mark)
		r.enabled = func() -> bool: return step() == 3 and not (source and linked(id)) and not (not source and MARKS.find_key(id) != null and linked(MARKS.find_key(id)))
		region.add_child(r)
		r.global_position = at(id)
		region.rings[id] = r
		var out: Vector3 = Geo.flat(at(id) - middle).normalized()
		if source:
			var k: MeshKit = MeshKit.new(7)
			k.lathe([Vector2(0.0, 0.0), Vector2(0.5, 0.0), Vector2(0.36, 0.3), Vector2(0.14, 0.4)], 9, [Art.c("brass_dark")], false)
			k.cyl(Vector3(0, 0.4, 0), Vector3(0, 2.3, 0), 0.06, 0.05, Art.c("brass_dark"), 6)
			k.ring(Vector3(0, 2.55, 0), Vector3.BACK, 0.3, 0.05, Art.c("brass"), 14, 5)
			var n: MeshInstance3D = k.node()
			region.add_child(n)
			n.global_position = at(id) + out * 0.7
			var bulb: MeshKit = MeshKit.new()
			bulb.ball(Vector3(0, 2.55, 0), Vector3.ONE * 0.22, Art.c("lampglow"), 9, 6)
			n.add_child(bulb.node(Art.own("lampglass"), false))
		else:
			var lamp: ShutterLamp = ShutterLamp.make(2.3, 1.15)
			region.add_child(lamp)
			lamp.global_position = at(id) + out * 0.95
			lamp.rotation.y = atan2(-out.x, -out.z)
			lamp.show_sign(ShutterLamp.Sign.BARRED if id == "PALM_SHUT" else ShutterLamp.Sign.PALM, false)
			lamp.snap()
			lamps[id] = lamp


func linked(source: String) -> bool:
	return QuestBook.puzzle("d1_" + source.to_lower(), false)


func _on_linked(from: String, to: String, kind: String) -> void:
	if kind != "rope" or not MARKS.has(from) or step() != 3:
		return
	if MARKS[from] != to:
		# Nothing breaks and nothing is used up.
		Audio.play("thread_fail", at(to))
		Events.toast.emit(Data.text("lamp_barred" if to == "PALM_SHUT" else "lamp_bounce"))
		_bounce(from, to)
		Dialogue.request("D1_BOUNCE")
		return
	QuestBook.set_puzzle("d1_" + from.to_lower(), true)
	Audio.play("motif_1" if from.ends_with("FISH") else "motif_2", at(to))
	_show_links()
	if linked("LAMP_SOURCE_FISH") and linked("LAMP_SOURCE_BELL"):
		Dialogue.request("D1_OPEN")


func _bounce(from: String, to: String) -> void:
	var strip: LinkStrip = LinkStrip.new(0.18)
	region.add_child(strip)
	strip.lay(LinkStrip.arc(region.rings[from].anchor(), region.rings[to].anchor(), 0.05, 14), false)
	var t: Tween = strip.create_tween()
	t.tween_method(strip.set_reveal, 0.0, 1.0, 0.25)
	t.tween_method(strip.set_reveal, 1.0, 0.0, 0.35)
	t.tween_callback(strip.queue_free)


func _show_links() -> void:
	for source: String in MARKS:
		if linked(source) and not _links.has(source):
			var strip: LinkStrip = LinkStrip.new(0.16)
			region.add_child(strip)
			strip.lay(LinkStrip.arc(at(source) + Vector3.UP * 2.4, at(MARKS[source]) + Vector3.UP * 2.3, 0.05, 16), false)
			strip.set_reveal(1.0)
			_links[source] = strip


# D2, the glass lift and the wall

func _make_lift() -> void:
	DeepLift.build(region.lift)
	for down: bool in [true, false]:
		var ride: Interactable = Interactable.make("step_ride", 3.2, func() -> void: _ride_lift(down), func() -> bool: return QuestBook.is_done("B_MD") and not riding)
		ride.priority = 2
		region.add_child(ride)
		ride.global_position = region.site("LIFT_TOP") if down else at("GLASS_LIFT")


func _ride_lift(down: bool) -> void:
	riding = true
	var foot: Vector3 = at("GLASS_LIFT") + Vector3.UP * 0.12
	var top: Vector3 = Vector3(foot.x, region.site("LIFT_TOP").y + 0.1, foot.z)
	var pts: Array[Vector3] = [region.site("LIFT_TOP") + Vector3.UP * 0.1, top, foot]
	if not down:
		pts.reverse()
	region.lift.global_position = top if down else foot
	Audio.play("lift_glass", foot)
	world.player.ride(pts, 5.0)
	while world.player.state == Player.State.TALK:
		region.lift.global_position = Vector3(foot.x, clampf(world.player.global_position.y - 0.06, foot.y - 0.06, top.y), foot.z)
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	riding = false


func _make_wall() -> void:
	var look: Interactable = Interactable.make("step_look", 3.4, func() -> void: Dialogue.request("D3_SWITCHES"), func() -> bool: return QuestBook.is_open("Q_D3") and not Dialogue.heard("D3_SWITCHES"))
	look.priority = 2
	region.add_child(look)
	look.global_position = at("SWITCH_WALL")
	var book: Interactable = Interactable.make("step_look", 2.8, func() -> void: Dialogue.request("D3_REGISTER"), func() -> bool: return QuestBook.is_open("Q_D3") and Dialogue.heard("D3_SWITCHES") and not Dialogue.heard("D3_REGISTER"))
	book.priority = 3
	region.add_child(book)
	book.global_position = register_spot()


func register_spot() -> Vector3:
	return region.enu(-11.2, -34.4, 3)


# Una

func _una_scene() -> String:
	if QuestBook.is_open("Q_D2") and Dialogue.heard("D2_WALL") and not Dialogue.heard("D2_LENS"):
		return "D2_LENS"
	if QuestBook.is_open("Q_D3") and Dialogue.heard("D3_REGISTER") and not Dialogue.heard("D3_HOME"):
		return "D3_HOME"
	return ""


func _talk_una() -> void:
	var id: String = _una_scene()
	if id == "D3_HOME":
		var far: Vector3 = at("REEF_LIGHT")
		world.player.camera.shot = {"from": far + Geo.to_world(-46, 34, 13), "look": far + Geo.to_world(0, 0, 7)}
	Dialogue.request(id)


func _place_una() -> void:
	var spot: Vector3
	var face: Vector3
	if QuestBook.is_done("Q_D3"):
		spot = region.site("UNA_BEACH") if side.una_at_beach() else region.site("UNA_BOOTH")
		face = region.site("BOAT_POOL") if side.una_at_beach() else at("NIGHT_GATE")
	elif side.una_at_beach():
		spot = region.site("UNA_BEACH")
		face = region.site("BOAT_POOL")
	elif QuestBook.is_done("Q_D1"):
		spot = region.site("UNA_GALLERY")
		face = at("SWITCH_WALL")
	elif step() >= 3 or (step() == 2 and Geo.flat_distance(world.player.global_position, at("PALM_HALL")) < 62.0):
		spot = region.site("UNA_PALMS")
		face = at("PALM_HALL")
	elif step() == 2:
		spot = region.site("UNA_HALL")
		face = at("NIGHT_GATE")
	else:
		spot = region.site("UNA_GATE")
		face = at("NIGHT_GATE")
	if una.position.distance_to(spot) > 0.5:
		una.position = spot
		una.rotation.y = Geo.yaw_to(spot, face)


func _on_scene(id: String) -> void:
	_catch_up()
	match id:
		"D1_OPEN":
			region.side_door.set_open(true)
		"D3_SWITCHES", "D3_REGISTER":
			if id == "D3_REGISTER":
				Events.toast.emit(Data.text("register_sealed"))
		"D3_HOME": world.player.camera.shot = {}
	_place_una()


func _restore(at_once: bool) -> void:
	region.night_gate.set_open(step() >= 2, at_once)
	region.side_door.set_open(step() >= 4, at_once)
	region.eel_gate.set_open(QuestBook.is_done("B_MD"), at_once)
	region.wall_gate.set_open(QuestBook.is_done("Q_D2"), at_once)
	region.sea_gate.set_open(QuestBook.is_done("B_GD"), at_once)
	if at_once:
		region.knock_lamp.show_sign(ShutterLamp.Sign.PALM if step() >= 2 else ShutterLamp.Sign.DARK, false)
		region.knock_lamp.snap()
	region.dress.tower.set_restored(QuestBook.is_done("B_GD"), at_once)
	_show_links()
	_place_una()


func _process(delta: float) -> void:
	var p: Player = world.player
	if world.region_now != "D":
		return
	_visit_rooms(delta)
	if not p.is_settled():
		return
	if QuestBook.is_done("Q_00") and Geo.flat_distance(p.global_position, at("DOCK")) < 14.0:
		Dialogue.request("D1_ARRIVE")
	if step() == 2:
		_place_una()
		if near("PALM_HALL", 11.0):
			Dialogue.request("D1_PALMS")
	if step() >= 4 and QuestBook.is_open("Q_D1") and near("MD_PAD", 4.0):
		QuestBook.complete("Q_D1")
	if QuestBook.is_open("Q_D2") and near("SWITCH_WALL", 9.0):
		Dialogue.request("D2_WALL")


func near(id: String, reach: float) -> bool:
	var here: Vector3 = world.player.global_position
	return Geo.flat_distance(here, at(id)) < reach and absf(here.y - at(id).y) < 3.0


func _visit_rooms(delta: float) -> void:
	## A narrow beam looks into the three kitchens in turn. Each goes dark while it is watched.
	if not Geo.flat_distance(world.player.global_position, at("PALM_HALL")) < 60.0:
		return
	_visit += delta
	var free: bool = QuestBook.is_done("B_GD")
	var spots: Array[Vector3] = region.kitchens()
	var turn: float = fposmod(_visit / 5.0, 3.0)
	var i: int = int(turn)
	var t: float = smoothstep(0.55, 1.0, turn - i)
	var look: Vector3 = spots[i].lerp(spots[(i + 1) % 3], t)
	region.dress.rooms.look_in(look, not free)
	for j: int in 3:
		region.dress.rooms.set_kitchen(j, free or look.distance_to(spots[j]) > 3.4)
	if look.distance_to(spots[i]) < 0.5 and world.player.global_position.distance_to(spots[i]) < 9.0 and step() >= 3:
		Dialogue.request("D1_ROOMS")


# Where to go

func goal(id: String) -> Variant:
	var here: Vector3 = world.player.global_position
	if world.region_now != "D" and world.player.skiff == null and Geo.flat_distance(here, world.regions[world.region_now].berth()["pos"]) < 220.0:
		return world.skiff.global_position
	if world.region_now != "D":
		return at("DOCK")
	match id:
		"Q_D1":
			if step() < 2:
				return at("KNOCK_LAMP")
			if step() == 2:
				return at("PALM_HALL")
			if step() == 3:
				return at("LAMP_SOURCE_BELL") if linked("LAMP_SOURCE_FISH") else at("LAMP_SOURCE_FISH")
			return at("MD_PAD")
		"B_MD": return at("MD_ARENA")
		"Q_D2":
			if here.y > 9.0:
				return region.site("LIFT_TOP")
			return una.global_position if Dialogue.heard("D2_WALL") else at("SWITCH_WALL")
		"B_GD": return at("GD_ARENA") if here.y < 9.0 else region.site("LIFT_TOP")
		"Q_D3":
			if not Dialogue.heard("D3_SWITCHES"):
				return at("SWITCH_WALL")
			return register_spot() if not Dialogue.heard("D3_REGISTER") else una.global_position
	return side.goal(id)


func goal_line(id: String) -> String:
	match id:
		"Q_D1":
			if step() == 0:
				return Data.text("d1_goal_1" if region.knock_lamp.waiting else "d1_goal_0")
			return Data.text("d1_goal_%d" % step())
		"Q_D2":
			if world.player.global_position.y > 9.0 or world.region_now != "D":
				return Data.text("d2_goal_0")
			return Data.text("d2_goal_2" if Dialogue.heard("D2_WALL") else "d2_goal_1")
		"Q_D3":
			return Data.text("d3_goal_0" if not Dialogue.heard("D3_SWITCHES") else "d3_goal_1" if not Dialogue.heard("D3_REGISTER") else "d3_goal_2")
	return side.goal_line(id)
