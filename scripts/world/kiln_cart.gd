class_name KilnCart
extends Node3D
## The cooling cart. A vent pulse throws one of two rail switches, then Iri rides.
## The left rail opens the bowl rooms. The right one climbs to the kiln view and loops back.

const LEFT: Array[Vector3] = [Vector3(46, 26, 9), Vector3(42, 28.6, 9), Vector3(36.4, 29.8, 9.2), Vector3(29, 38, 11.5), Vector3(18, 46, 15.5), Vector3(11, 49.6, 16)]
const RIGHT: Array[Vector3] = [Vector3(46, 26, 9), Vector3(52, 21.5, 9), Vector3(60, 21.6, 9.1), Vector3(72, 25, 11.4), Vector3(84, 29, 14.6), Vector3(93, 30, 15.1)]

var region: RegionKiln
var riding: bool = false
var rings: Dictionary = {}
var _curves: Dictionary = {}


func _ready() -> void:
	for id: String in ["left", "right"]:
		var c: Curve3D = Curve3D.new()
		var pts: Array[Vector3] = LEFT if id == "left" else RIGHT
		for i: int in pts.size():
			var tangent: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0
			c.add_point(region.enu(pts[i].x, pts[i].y, pts[i].z), -Geo.to_world(tangent.x, tangent.y, tangent.z), Geo.to_world(tangent.x, tangent.y, tangent.z))
		_curves[id] = c
	for r: Array in [["CART_VENT", ["SWITCH_L", "SWITCH_R"]], ["SWITCH_L", ["CART_VENT"]], ["SWITCH_R", ["CART_VENT"]]]:
		var ring: ThreadRing = ThreadRing.make(r[0], "signal", r[1], "wheel")
		ring.is_source = r[0] == "CART_VENT"
		region.add_child(ring)
		ring.global_position = region.pt(r[0])
		rings[r[0]] = ring
	for side: String in ["left", "right"]:
		var p: PulseSource = PulseSource.make(rings["CART_VENT"], rings["SWITCH_L" if side == "left" else "SWITCH_R"], can_switch)
		p.returned.connect(_switch.bind(side))
		region.add_child(p)
	var ride: Interactable = Interactable.make("step_ride", 3.0, _ride, func() -> bool: return QuestBook.is_done("B_MB") and rail() != "" and not riding)
	ride.priority = 1
	add_child(ride)
	var k: MeshKit = MeshKit.new(12)
	KilnParts.cart(k)
	add_child(k.node())
	stand()


func rail() -> String:
	return QuestBook.puzzle("cart_rail", "")


func is_up() -> bool:
	return QuestBook.puzzle("cart_up", false)


func can_switch() -> bool:
	return QuestBook.is_done("B_MB") and not riding and not is_up()


func _switch(side: String) -> void:
	QuestBook.set_puzzle("cart_rail", side)
	Audio.play("rail_switch", rings["SWITCH_L" if side == "left" else "SWITCH_R"].global_position)
	Events.toast.emit(Data.text("rail_" + side))


func stand() -> void:
	## Parks the cart where the save says it is.
	_put(_curves["left"], 1.0 if is_up() else 0.0, 1.0)


func _put(c: Curve3D, t: float, way: float) -> void:
	var full: float = c.get_baked_length()
	global_position = c.sample_baked(t * full, true)
	var ahead: Vector3 = c.sample_baked(minf(t * full + 0.6, full), true) - c.sample_baked(maxf(t * full - 0.6, 0.0), true)
	if ahead.length() > 0.1:
		global_basis = Basis.looking_at(ahead * way)


func _ride() -> void:
	riding = true
	var player: Player = App.world.player
	Audio.play("cart_roll", global_position)
	var side: String = "left" if is_up() else rail()
	if side == "right":
		await _roll(side, 0.0, 1.0, 5.0)
		player.camera.shot = {"from": region.enu(95, 27, 18), "look": region.site("STACK") + Vector3.UP * 14.0}
		Dialogue.request("B2_VIEW")
		await _wait(3.6)
		player.camera.shot = {}
		await _roll(side, 1.0, 0.0, 4.0)
		QuestBook.set_puzzle("cart_rail", "")
	else:
		var up: bool = not is_up()
		region.open_gate("cart")
		QuestBook.set_puzzle("cart_left", true)
		QuestBook.set_puzzle("cart_up", up)
		await _roll(side, 0.0 if up else 1.0, 1.0 if up else 0.0, 6.0)
		if up:
			Dialogue.request("B2_CART")
	riding = false


func _wait(seconds: float) -> void:
	App.world.player.set_state(Player.State.TALK)
	await get_tree().create_timer(seconds, false, true).timeout


func _roll(side: String, from: float, to: float, seconds: float) -> void:
	var player: Player = App.world.player
	var c: Curve3D = _curves[side]
	player.set_state(Player.State.TALK)
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(v: float) -> void:
		_put(c, v, signf(to - from) if side == "right" else 1.0)
		player.global_position = global_transform * Vector3(0, 0.74, -0.9)
		player.yaw = global_rotation.y
		player.visual.rotation.y = player.yaw, from, to, seconds).set_trans(Tween.TRANS_SINE)
	await t.finished
	player.global_position = global_transform * Vector3(1.9, 0.5, 0)
	player.set_state(Player.State.AIR)
