class_name FoldStory
extends Chapter
## Quests C1 to C3 on The Fold. Side stories and discoveries are in fold_side.gd.

## The scarf, read left to right: two short knots and a loop.
const WANTED: Array[WindOrgan.Set] = [WindOrgan.Set.SHORT, WindOrgan.Set.SHORT, WindOrgan.Set.SHUT]
const START: Array[WindOrgan.Set] = [WindOrgan.Set.LONG, WindOrgan.Set.SHUT, WindOrgan.Set.SHORT]

var region: RegionFold
var side: FoldSide
var venn: Npc
var winder: Npc
var organs: Array[WindOrgan] = []
var scarf: ScarfBars
var horn: ListenHorn
var last_speaker: Blare
var _screens: Array[WoolScreen] = []
var _playing: bool = false


func _ready() -> void:
	region = world.regions["C"]
	for n: Node in world.get_children():
		if n is Landmarks:
			(n as Landmarks).hide_one("C")
	side = FoldSide.new()
	side.world = world
	side.region = region
	add_child(side)
	_make_people()
	_make_speakers()
	_make_organs()
	_make_horn()
	_make_stage()
	_make_shortcut()
	region.dressing.lighten()
	Events.scene_finished.connect(_on_scene)
	Events.quest_completed.connect(func(_id: String) -> void: _restore())
	_restore()


func at(id: String) -> Vector3:
	return Data.point("fold", id)


# C1, the space between calls

func _make_people() -> void:
	venn = Npc.make("Venn", at("VENN"), Geo.yaw_to(at("VENN"), at("POST_C0")))
	region.add_child(venn)
	venn.on_talk(_talk_venn, func() -> bool: return _venn_scene() != "")
	winder = Npc.make("Winder", region.on_ground(-178, 112), deg_to_rad(40), "work")
	region.add_child(winder)
	winder.on_talk(func() -> void: Dialogue.request("C1_HANDS"), func() -> bool: return not Dialogue.heard("C1_HANDS"))
	var other: Npc = Npc.make("Bale keeper", region.on_ground(-176.4, 113.6), deg_to_rad(-140), "work")
	region.add_child(other)


func _venn_scene() -> String:
	## What Venn has to say where they stand now, or "".
	var id: String = "C1_ARRIVE"
	if QuestBook.is_done("Q_C3"):
		id = "C3_AFTER"
	elif QuestBook.is_done("B_GC"):
		id = "C3_SAIL"
	elif QuestBook.is_done("B_MC"):
		id = "C2_SCARF"
	return id if Dialogue.can_play(id) and not Dialogue.heard(id) else ""


func _talk_venn() -> void:
	Dialogue.request(_venn_scene())


func _make_speakers() -> void:
	## The practice pair by the landing and the loud pair on the cliff follow the same rule.
	_pair("PRACTICE_HORN", "PRACTICE_WOOL", 0.8, func() -> bool: return Dialogue.heard("C1_ARRIVE") and not QuestBook.puzzle("c1_practice", false), func() -> void:
		QuestBook.set_puzzle("c1_practice", true)
		Dialogue.request("C1_PRACTICE"))
	_pair("HORN_RING", "WOOL_RING", 1.25, func() -> bool: return not QuestBook.is_done("Q_C1"), _open_door)


func _pair(from: String, to: String, size: float, loud: Callable, done: Callable) -> void:
	var out: Vector3 = Geo.flat(at(to) - at(from)).normalized()
	var speaker: Blare = Blare.make(size, loud)
	region.add_child(speaker)
	speaker.global_position = at(from) - out * 1.5
	speaker.rotation.y = Geo.yaw_to(at(from), at(to))
	region.solids.pillar(speaker.global_position, 1.9 * size, 0.35 * size)
	var wool: WoolScreen = WoolScreen.new()
	region.add_child(wool)
	wool.scale = Vector3.ONE * (0.62 if size < 1.0 else 0.95)
	wool.global_position = at(to) + out * 1.5
	wool.rotation.y = Geo.yaw_to(at(to), at(from))
	_screens.append(wool)
	var pulse: PulseSource = PulseSource.make(region.rings[from], region.rings[to], loud)
	pulse.returned.connect(func() -> void:
		wool.take_blow(false)
		Audio.play("horn_muffled", wool.global_position)
		done.call())
	region.add_child(pulse)


func _open_door() -> void:
	region.sound_gate.set_open(true)
	Dialogue.request("C1_ARRIVE")
	QuestBook.complete("Q_C1")
	Dialogue.request("C1_SILENCE")


# C2, a song with a hole in it

func _make_organs() -> void:
	scarf = ScarfBars.new()
	region.add_child(scarf)
	scarf.global_position = at("SCARF_BARS")
	var again: Interactable = Interactable.make("step_replay", 2.6, scarf.play, func() -> bool: return QuestBook.is_open("Q_C2") and not organs_match() and not scarf.is_playing())
	scarf.add_child(again)
	for i: int in 3:
		var o: WindOrgan = WindOrgan.new()
		o.index = i
		o.setting = int(QuestBook.puzzle("organ_%d" % (i + 1), START[i])) as WindOrgan.Set
		region.add_child(o)
		o.global_position = at("ORGAN_%d" % (i + 1))
		o.rotation.y = Geo.yaw_to(o.global_position, at("SCARF_BARS"))
		region.solids.pillar(o.global_position + Basis(Vector3.UP, o.rotation.y) * Vector3(0, 0, 0.5), 3.0, 1.0)
		var turn: Interactable = Interactable.make("step_turn", 2.9, func() -> void: _turn(i), func() -> bool: return QuestBook.is_done("B_MC") and not organs_match() and not _playing)
		turn.priority = 1
		o.add_child(turn)
		organs.append(o)


func organs_match() -> bool:
	return range(3).all(func(i: int) -> bool: return organs[i].setting == WANTED[i])


func _turn(i: int) -> void:
	var next: WindOrgan.Set = (organs[i].setting + 1) % 3 as WindOrgan.Set
	organs[i].change(next)
	QuestBook.set_puzzle("organ_%d" % (i + 1), int(next))
	Events.toast.emit(Data.text("organ_%d" % int(next)))


func _play_pattern() -> void:
	## Short, short, and one breath of nothing. Then the reply. Also runs after a relaunch in between.
	_playing = true
	await _wait(0.9)
	for i: int in 3:
		if not is_inside_tree():
			return
		organs[i].sound()
		await _wait(0.8)
	if not is_inside_tree():
		return
	Audio.play("far_reply", at("HORN"))
	await _wait(1.8)
	if not is_inside_tree():
		return
	QuestBook.set_puzzle("organ_solved", true)
	region.organ_gate.set_open(true)
	Dialogue.request("C2_PLAY")
	_playing = false


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout


func _make_horn() -> void:
	horn = ListenHorn.make(region.site("QUIET_SAIL"), at("HORN"), int(QuestBook.puzzle("horn_stop", 2)))
	region.add_child(horn)
	region.solids.pillar(at("HORN"), 1.6, 1.9)
	var turn: Interactable = Interactable.make("step_turn", 4.4, _turn_horn, func() -> bool: return QuestBook.is_open("Q_C2") and organs_match() and not horn.is_right())
	turn.priority = 2
	horn.add_child(turn)


func _turn_horn() -> void:
	horn.turn()
	QuestBook.set_puzzle("horn_stop", horn.stop)
	if not horn.is_right():
		Audio.play("horn_call", horn.global_position)
		Events.toast.emit(Data.text("horn_loud"))
	else:
		Audio.play("far_reply", horn.global_position)


# C3, an answer at last

func _make_stage() -> void:
	last_speaker = Blare.make(0.8, func() -> bool: return false)
	region.add_child(last_speaker)
	last_speaker.global_position = at("GC_ARENA") + Vector3(3.5, 0, 3.0)
	last_speaker.rotation.y = PI * 0.8
	var hear: Interactable = Interactable.make("step_listen", 2.8, func() -> void: Dialogue.request("C3_VOICE"), func() -> bool: return QuestBook.is_open("Q_C3") and not Dialogue.heard("C3_VOICE"))
	hear.priority = 2
	last_speaker.add_child(hear)


func _make_shortcut() -> void:
	for id: String in ["SHORT_TOP", "SHORT_LOW"]:
		var clasp: Interactable = Interactable.make("step_clasp", 2.6, world.player.thread.keep_bridge, func() -> bool:
			var b: ThreadBridge = world.player.thread.bridge
			return b != null and is_instance_valid(b) and b.formed and b.bridge_id == "BR_C_SHORTCUT")
		clasp.priority = 1
		region.add_child(clasp)
		clasp.global_position = at(id)


func _restore() -> void:
	## Puts everyone where this save says they are.
	var won: bool = QuestBook.is_done("B_GC")
	last_speaker.visible = won
	if won:
		venn.position = at("GC_ARENA") + Vector3(6.4, 0, 1.0)
		venn.rotation.y = Geo.yaw_to(venn.position, last_speaker.position)
	elif QuestBook.is_done("B_MC"):
		venn.position = Vector3(at("SCARF_BARS").x - 3.0, at("SCARF_BARS").y, at("SCARF_BARS").z - 1.4)
		venn.rotation.y = Geo.yaw_to(venn.position, region.enu(4.6, -19, 26))
	if won and not region.restored and (region.bowl.ray == null or region.bowl.ray.state == Boss.State.DORMANT):
		region.set_restored(true)


func _process(_delta: float) -> void:
	if world.region_now != "C" or not world.player.is_settled():
		return
	if _venn_scene() in ["C1_ARRIVE", "C2_SCARF", "C3_SAIL"] and world.boss == null and world.player.global_position.distance_to(venn.global_position) < 8.0:
		_talk_venn()
	if QuestBook.is_open("Q_C2"):
		if organs_match() and not QuestBook.puzzle("organ_solved", false) and not _playing:
			_play_pattern()
		if horn.is_right() and horn.noise() < 0.02:
			Dialogue.request("C2_HORN")
		if Dialogue.heard("C2_HORN"):
			QuestBook.complete("Q_C2")
	if QuestBook.is_open("Q_C3") and Dialogue.heard("C3_VOICE"):
		QuestBook.complete("Q_C3")


func _on_scene(id: String) -> void:
	match id:
		"C2_SCARF": scarf.play()
		"C3_SAIL": Events.toast.emit(Data.text("sailskin_help"))


func goal(id: String) -> Variant:
	var me: Vector3 = world.player.global_position
	if world.region_now != "C" and not id.begins_with("S_") and world.player.skiff == null and Geo.flat_distance(me, Vector3.ZERO) < 150.0:
		return world.skiff.global_position
	match id:
		"Q_C1": return venn.global_position if not Dialogue.heard("C1_ARRIVE") else at("HORN_RING")
		"B_MC": return at("MC_ARENA")
		"Q_C2":
			if QuestBook.puzzle("organ_solved", false):
				return at("HORN")
			return at("SCARF_BARS") if me.y > region.site("STAIR_LOW").y + 6.0 else region.site("STAIR_LOW")
		"B_GC": return at("GC_ARENA")
		"Q_C3": return last_speaker.global_position
	return side.goal(id)


func goal_line(id: String) -> String:
	match id:
		"Q_C1": return Data.text("c1_goal_1" if Dialogue.heard("C1_ARRIVE") else "c1_goal_0")
		"Q_C2":
			if QuestBook.puzzle("organ_solved", false):
				return Data.text("c2_goal_2")
			return Data.text("c2_goal_1" if world.player.global_position.y > region.site("STAIR_LOW").y + 6.0 else "c2_goal_0")
		"Q_C3": return Data.text("c3_goal_0")
	return side.goal_line(id)
