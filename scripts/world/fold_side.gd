class_name FoldSide
extends Node
## Nim's quiet signal, the hat the wind owes, and three discoveries on The Fold.

## Four stops for a pointing arm: the striped lane, the rocks, downwind and back at the cliff.
const STOPS: int = 4
const PULLS: int = 3

var world: Node
var region: RegionFold
var nim: Npc
var owner_npc: Npc
var boat: Node3D
var kite: Node3D
var _flag: Node3D
var _arms: Array[Node3D] = []
var _string: LinkStrip
var _hat_on: Node3D
var _t: float = 0.0
var _sailing: bool = false


func at(id: String) -> Vector3:
	return Data.point("fold", id)


func _ready() -> void:
	_make_nim()
	_make_hat()
	for id: String in ["DISC_CLIFF_ARCH", "DISC_KNOTTED_BATON", "DISC_WHISTLING_SPAR"]:
		_discovery(id)
	_make_arch()
	for l: Array in [["LIFT_STAGE", 3.0, 16.0], ["LIFT_ARCH", 3.4, 31.0]]:
		var u: Updraft = Updraft.make("wind", l[1], l[2])
		region.add_child(u)
		u.global_position = region.site(l[0])
	Events.scene_finished.connect(_on_scene)
	_refresh()


# S-C1, a quiet signal

func _make_nim() -> void:
	nim = Npc.make("Nim", at("NIM"), Geo.yaw_to(at("NIM"), at("POST_C0")), "look")
	region.add_child(nim)
	nim.on_talk(func() -> void: Dialogue.request("SC1_END" if QuestBook.puzzle("nim_boat", false) else "SC1_START"), func() -> bool:
		return QuestBook.is_open("S_C1") and (QuestBook.puzzle("nim_boat", false) or not Dialogue.heard("SC1_START")))
	for i: int in 3:
		var foot: Vector3 = at("MAST_%d" % (i + 1))
		var mast: Node3D = FoldProps.signal_mast(i == 0)
		region.add_child(mast)
		mast.global_position = foot
		region.solids.pillar(foot, 4.0, 0.3)
		var sock: Node3D = Node3D.new()
		var k: MeshKit = MeshKit.new(3)
		FoldKit.sock(k, 1.8, Art.c("fold_rose"), Art.c("fold_cream"))
		sock.add_child(k.node(FoldKit.cloth()))
		mast.add_child(sock)
		sock.position = Vector3(0, 6.6, 0)
		sock.rotation.y = lane_yaw(i) + PI
		if i > 0:
			_make_arm(i, mast)
	_flag = FoldProps.square_flag()
	region.add_child(_flag)
	var raise: Interactable = Interactable.make("step_raise", 2.6, _raise_flag, func() -> bool: return QuestBook.is_open("S_C1") and Dialogue.heard("SC1_START") and not QuestBook.puzzle("nim_flag", false))
	raise.priority = 1
	region.add_child(raise)
	raise.global_position = at("MAST_1")
	for p: Array in [[-100, 232], [-122, 212], [-146, 198], [-160, 186], [-172, 176]]:
		var b: Node3D = FoldProps.buoy()
		region.add_child(b)
		b.global_position = region.enu(p[0], p[1], 0)
	var reef: Node3D = FoldProps.rocks()
	region.add_child(reef)
	reef.global_position = region.enu(-178, 206, 0)
	boat = FoldProps.fishing_boat()
	region.add_child(boat)


func lane_yaw(i: int) -> float:
	## The direction from a mast to the striped lane. The wind blows from there.
	return Geo.yaw_to(at("MAST_%d" % (i + 1)), region.enu(-110, 222, 0))


func _make_arm(i: int, mast: Node3D) -> void:
	var a: Node3D = FoldProps.arm()
	mast.add_child(a)
	a.position.y = 3.4
	_arms.append(a)
	var turn: Interactable = Interactable.make("step_point", 2.8, func() -> void: _point(i), func() -> bool: return QuestBook.is_open("S_C1") and QuestBook.puzzle("nim_flag", false) and arm_stop(i) != 0)
	turn.priority = 1
	mast.add_child(turn)


func arm_stop(i: int) -> int:
	return int(QuestBook.puzzle("nim_arm_%d" % (i + 1), i + 1))


func _raise_flag() -> void:
	QuestBook.set_puzzle("nim_flag", true)
	Audio.play("bridge_cross", at("MAST_1"))
	Dialogue.request("SC1_FLAG")


func _point(i: int) -> void:
	var next: int = (arm_stop(i) + 1) % STOPS
	QuestBook.set_puzzle("nim_arm_%d" % (i + 1), next)
	Audio.play("step_wood", at("MAST_%d" % (i + 1)))
	Events.toast.emit(Data.text("nim_set" if next == 0 else "nim_flaps" if next == 2 else "nim_reef"))


func signals_set() -> bool:
	return QuestBook.puzzle("nim_flag", false) and arm_stop(1) == 0 and arm_stop(2) == 0


func _sail_home() -> void:
	## The boat follows the arms along the lane. A relaunch on the way starts the trip again.
	_sailing = true
	var pts: Array[Vector3] = [region.site("BOAT_START"), region.site("BOAT_MID"), region.site("BOAT_END")]
	var me: Vector3 = world.player.global_position
	world.player.camera.shot = {"from": me + Vector3(0, 7, 0) + Geo.flat(me - pts[1]).normalized() * 7.0, "look": pts[1] + Vector3.UP * 2.0}
	Audio.play("far_reply", me)
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(u: float) -> void:
		var p: Vector3 = pts[0].bezier_interpolate(pts[0].lerp(pts[1], 0.7), pts[1].lerp(pts[2], 0.3), pts[2], u)
		boat.rotation.y = lerp_angle(boat.rotation.y, Geo.yaw_to(boat.global_position, p), 0.08)
		boat.global_position = p, 0.0, 1.0, 14.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(4.5, false, true).timeout
	if not is_inside_tree():
		return
	world.player.camera.shot = {}
	await t.finished
	if not is_inside_tree():
		return
	QuestBook.set_puzzle("nim_boat", true)
	_sailing = false


# S-C2, the wind owes me a hat

func _make_hat() -> void:
	owner_npc = Npc.make("Hat owner", at("HAT_OWNER"), Geo.yaw_to(at("HAT_OWNER"), at("SCARF_BARS")))
	region.add_child(owner_npc)
	owner_npc.on_talk(func() -> void: Dialogue.request("SC2_END" if QuestBook.puzzle("hat_got", false) else "SC2_START"), func() -> bool:
		return QuestBook.is_open("S_C2") and (QuestBook.puzzle("hat_got", false) or not Dialogue.heard("SC2_START")))
	kite = FoldProps.weather_kite()
	region.add_child(kite)
	kite.global_position = _kite_home()
	var w: Node3D = FoldProps.winch()
	region.add_child(w)
	w.global_position = at("HAT_WINCH")
	w.rotation.y = Geo.yaw_to(at("HAT_WINCH"), region.site("HAT_KITE"))
	var pull: Interactable = Interactable.make("step_pull_in", 2.6, _pull, func() -> bool: return _hat_waits() and pulls() < PULLS)
	pull.priority = 1
	w.add_child(pull)
	_string = LinkStrip.new(0.05)
	_string.material_override = Art.solid()
	region.add_child(_string)
	# The hat can also be caught on the wing.
	var take: Interactable = Interactable.make("step_take", 3.2, _take_hat, func() -> bool: return _hat_waits() and pulls() >= PULLS)
	take.priority = 2
	take.height = 4.0
	kite.add_child(take)


func _hat_waits() -> bool:
	return QuestBook.is_done("B_MC") and QuestBook.is_open("S_C2") and not QuestBook.puzzle("hat_got", false)


func pulls() -> int:
	return int(QuestBook.puzzle("hat_pulls", 0))


func _kite_home() -> Vector3:
	## Once the hat is off, the kite may fly again.
	var near: float = 0.0 if QuestBook.puzzle("hat_got", false) else float(pulls()) / PULLS
	return region.site("HAT_KITE").lerp(region.site("HAT_IN") + Vector3.UP * 0.9, near)


func _pull() -> void:
	QuestBook.set_puzzle("hat_pulls", pulls() + 1)
	Audio.play("step_wood", at("HAT_WINCH"))
	Audio.play("tell_kite", kite.global_position)


func _take_hat() -> void:
	QuestBook.set_puzzle("hat_got", true)
	Audio.play("motif_1", world.player.global_position)
	Events.toast.emit(Data.text("hat_got"))
	Dialogue.request("SC2_START")
	Dialogue.request("SC2_HAT")
	_refresh()


# Discoveries

func _discovery(id: String) -> void:
	var n: Node3D = FoldProps.discovery(id)
	region.add_child(n)
	n.global_position = at(id)
	if id != "DISC_CLIFF_ARCH":
		n.global_position.y = world.ground_height(at(id))
	n.rotation.y = 0.5
	n.add_child(Interactable.make("step_listen" if id == "DISC_WHISTLING_SPAR" else "step_look", 2.4, func() -> void:
		QuestBook.add_discovery(id)
		Audio.play("far_reply" if id == "DISC_WHISTLING_SPAR" else "motif_1", n.global_position)
		Events.toast.emit(Data.text(id)), func() -> bool: return not QuestBook.has_discovery(id)))


func _make_arch() -> void:
	var slide: Interactable = Interactable.make("step_slide", 2.4, func() -> void:
		var a: Vector3 = world.player.global_position
		var b: Vector3 = region.on_ground(70, -176, 0.2)
		world.player.ride([a, a.lerp(b, 0.35) + Vector3.UP * 1.0, a.lerp(b, 0.7) - Vector3.UP * 1.5, b] as Array[Vector3], 3.4))
	region.add_child(slide)
	slide.global_position = at("DISC_CLIFF_ARCH") + Vector3(-9.0, 0, 1.6)


func _on_scene(id: String) -> void:
	match id:
		"SC1_END": QuestBook.complete("S_C1")
		"SC2_END": QuestBook.complete("S_C2")
	_refresh()


func _refresh() -> void:
	kite.get_node("Hat").visible = not QuestBook.puzzle("hat_got", false)
	boat.global_position = region.site("BOAT_END") if QuestBook.puzzle("nim_boat", false) else region.site("BOAT_START") if not _sailing else boat.global_position
	if not _sailing:
		boat.rotation.y = 0.8


func _process(delta: float) -> void:
	_t += delta
	var raised: float = 1.0 if QuestBook.puzzle("nim_flag", false) else 0.0
	var mast: Vector3 = at("MAST_1")
	_flag.global_position = Vector3(mast.x, move_toward(_flag.global_position.y, mast.y + lerpf(2.3, 7.0, raised), delta * 2.4), mast.z)
	_flag.rotation.y = lane_yaw(0) - PI / 2.0
	for i: int in 2:
		var stop: int = arm_stop(i + 1)
		var flap: float = 0.5 * sin(_t * 9.0) if stop == 2 else 0.03 * sin(_t * 2.0)
		_arms[i].rotation.y = lerp_angle(_arms[i].rotation.y, lane_yaw(i + 1) + TAU * stop / STOPS + flap, 1.0 - exp(-7.0 * delta))
	boat.position.y = 0.05 + 0.08 * sin(_t * 1.2)
	if signals_set() and not _sailing and not QuestBook.puzzle("nim_boat", false) and world.region_now == "C":
		_sail_home()
	var home: Vector3 = _kite_home() + Vector3(sin(_t * 0.7) * 0.5, sin(_t * 1.1) * 0.4, 0) * (1.2 - float(pulls()) / PULLS)
	kite.global_position = kite.global_position.lerp(home, 1.0 - exp(-2.2 * delta))
	kite.rotation = Vector3(0.2 * sin(_t * 0.9), 0.9, 0.12 * sin(_t * 1.3))
	_string.lay(LinkStrip.arc(at("HAT_WINCH") + Vector3.UP, kite.global_position, 0.05, 10), false)
	if _hat_waits() and world.player.state == Player.State.GLIDE and world.player.global_position.distance_to(kite.global_position) < 3.4:
		_take_hat()


func goal(id: String) -> Variant:
	match id:
		"S_C1":
			if not Dialogue.heard("SC1_START") or QuestBook.puzzle("nim_boat", false) or _sailing:
				return at("NIM")
			if not QuestBook.puzzle("nim_flag", false):
				return at("MAST_1")
			return at("MAST_2") if arm_stop(1) != 0 else at("MAST_3")
		"S_C2":
			if not Dialogue.heard("SC2_START") or QuestBook.puzzle("hat_got", false):
				return at("HAT_OWNER")
			return at("HAT_WINCH")
	return null


func goal_line(id: String) -> String:
	match id:
		"S_C1":
			if not Dialogue.heard("SC1_START"):
				return ""
			if _sailing or QuestBook.puzzle("nim_boat", false):
				return Data.text("sc1_goal_3")
			return Data.text("sc1_goal_2" if QuestBook.puzzle("nim_flag", false) else "sc1_goal_1")
		"S_C2":
			if QuestBook.puzzle("hat_got", false):
				return Data.text("sc2_goal_2")
			return Data.text("sc2_goal_1") if Dialogue.heard("SC2_START") else ""
	return ""
