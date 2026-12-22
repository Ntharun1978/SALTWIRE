class_name ThreadTool
extends Node3D
## Iri's spool. Highlights a legal pair, previews alternatives, then makes a bridge, a rope or a signal link.

enum Mode {EMPTY, HIGHLIGHT, PREVIEW, FORMING, LINKED, RETRACTING}

var player: Player
var mode: Mode = Mode.EMPTY
var origin: ThreadRing = null
var target: ThreadRing = null
var bridge: ThreadBridge = null
var link: SignalLink = null
var _held: float = -1.0
var _choices: Array[ThreadRing] = []
var _pick: int = 0
var _swing: float = 0.0
var _drop: float = 0.0
var _dots: LinkStrip
var _far: bool = false
var _unlearned: bool = false
var shade: ShadeCorridor = null
var _feel: Dictionary = Data.file("feel_r1")["thread"]


func _ready() -> void:
	_dots = LinkStrip.new(0.16, true)
	add_child(_dots)
	_dots.visible = false


func reach() -> float:
	return float(Data.tune("thread", "range_rootline_m" if QuestBook.has_grant("tech_rootline") else "range_m"))


func pairs_from(ring: ThreadRing) -> Array[ThreadRing]:
	## Legal partners in range: by view angle, then distance, then stable ID.
	var out: Array[ThreadRing] = []
	_far = false
	_unlearned = false
	for r: ThreadRing in get_tree().get_nodes_in_group("rings"):
		if not r.ring_id in ring.partners or not r.usable():
			continue
		var limit: float = reach() if ring.needs_rootline else float(Data.tune("thread", "range_m"))
		if ring.global_position.distance_to(r.global_position) > limit + 0.01 or (ring.needs_rootline and not QuestBook.has_grant("tech_rootline")):
			_far = true
			continue
		if ring.needs_shade and not QuestBook.has_grant("tech_shade"):
			_unlearned = true
			continue
		if _already_joined(ring, r):
			continue
		out.append(r)
	var eye: Vector3 = player.camera.cam.global_position
	var ahead: Vector3 = -player.camera.cam.global_basis.z
	out.sort_custom(func(a: ThreadRing, b: ThreadRing) -> bool:
		var aa: float = snappedf(rad_to_deg(ahead.angle_to(a.anchor() - eye)), 2.0)
		var ab: float = snappedf(rad_to_deg(ahead.angle_to(b.anchor() - eye)), 2.0)
		if aa != ab:
			return aa < ab
		var da: float = snappedf(ring.global_position.distance_to(a.global_position), 0.1)
		var db: float = snappedf(ring.global_position.distance_to(b.global_position), 0.1)
		return da < db if da != db else a.ring_id < b.ring_id)
	return out


func _already_joined(a: ThreadRing, b: ThreadRing) -> bool:
	if a.bridge_id != "" and QuestBook.has_bridge(a.bridge_id):
		return true
	return bridge != null and is_instance_valid(bridge) and [bridge.from_id, bridge.to_id].has(a.ring_id) and [bridge.from_id, bridge.to_id].has(b.ring_id)


func _nearest_origin() -> ThreadRing:
	var best: ThreadRing = null
	var best_d: float = float(Data.tune("thread", "origin_m"))
	for r: ThreadRing in get_tree().get_nodes_in_group("rings"):
		if r.partners.is_empty() or not r.usable() or (r.kind == "signal" and not r.is_source):
			continue
		var d: float = Geo.flat_distance(r.global_position, player.global_position)
		if d <= best_d and absf(r.global_position.y - player.global_position.y) < 5.0:
			best = r
			best_d = d
	return best


func _physics_process(delta: float) -> void:
	if Dialogue.is_blocking():
		cancel()
		return
	if player.state in [Player.State.SKIFF, Player.State.TALK, Player.State.DOWN, Player.State.CLIMB, Player.State.SWIM, Player.State.MANTLE]:
		cancel()
		return
	if player.state == Player.State.THREAD and player.state_time > 0.3:
		player.set_state(Player.State.GROUND)
	if _held < 0.0:
		origin = _nearest_origin()
		if origin != null:
			_choices = pairs_from(origin)
		target = _choices[_pick % _choices.size()] if origin != null and not _choices.is_empty() else null
		mode = Mode.HIGHLIGHT if target != null else Mode.EMPTY
	if origin != null and target != null:
		origin.lit = 1.0
		target.lit = 1.0
	_read_button(delta)
	_dots.visible = target != null and origin != null
	if _dots.visible:
		_dots.lay(LinkStrip.arc(origin.anchor(), target.anchor(), 0.03, 16), false)


func _read_button(delta: float) -> void:
	var cycle_mode: bool = Settings.get_value("tap_to_cycle")
	if _held < 0.0:
		if Input.is_action_just_pressed("thread"):
			if player.state == Player.State.STRIKE:
				player.set_state(Player.State.GROUND)
			_held = 0.0
			_swing = 0.0
			_drop = 0.0
			if target == null:
				_empty()
		return
	_held += delta
	if target == null or not is_instance_valid(target) or not target.usable():
		_held = -1.0
		return
	var long: bool = _held >= float(Data.tune("thread", "hold_preview_s"))
	if long:
		mode = Mode.PREVIEW
		if Input.is_action_just_pressed("dodge") or _drop > float(_feel["cancel_drag_deg"]):
			_held = -1.0
			Audio.play("ui_back")
			return
	if Input.is_action_just_released("thread") or not Input.is_action_pressed("thread"):
		_held = -1.0
		if cycle_mode and not long:
			_pick += 1
			Audio.play("ui_tap")
		else:
			commit()


func is_previewing() -> bool:
	return _held >= 0.0 and mode == Mode.PREVIEW


func steer(look: Vector2) -> void:
	## While previewing, dragging sideways picks another ring and dragging far down cancels.
	_swing += look.x
	_drop = maxf(_drop + look.y, 0.0)
	if absf(_swing) > float(_feel["cycle_drag_deg"]) and _choices.size() > 1:
		_pick = posmod(_pick + int(signf(_swing)), _choices.size())
		_swing = 0.0
		target = _choices[_pick]


func _empty() -> void:
	## No valid target. Nothing is used up and the button stays free.
	_held = -1.0
	Audio.play("thread_fail", player.global_position)
	if origin != null and _unlearned:
		Events.toast.emit(Data.text("thread_shade"))
		return
	Events.toast.emit(Data.text("thread_far" if _far and origin != null else "thread_none"))


func commit() -> void:
	if origin == null or target == null:
		return
	match origin.kind:
		"bridge": _make_bridge()
		"signal": _make_signal()
		"shade": _make_shade()
		"rope": Events.thread_linked.emit(origin.ring_id, target.ring_id, "rope")
	_pick = 0


func _cast_pose() -> void:
	player.visual.cue("cast")
	Audio.play("thread_cast", player.global_position)
	if player.state in [Player.State.GROUND, Player.State.STRIKE] and player.is_on_floor():
		player.set_state(Player.State.THREAD)


func _make_bridge() -> void:
	if bridge != null and is_instance_valid(bridge) and not bridge.permanent:
		if bridge.is_occupied(player):
			Events.toast.emit(Data.text("thread_occupied"))
			Audio.play("thread_fail", player.global_position)
			return
		bridge.retract()
	_cast_pose()
	bridge = ThreadBridge.new()
	player.world.add_child(bridge)
	bridge.setup(origin, target)
	Audio.play("thread_lock", target.global_position)
	Events.thread_linked.emit(origin.ring_id, target.ring_id, "bridge")


func _make_shade() -> void:
	## A dark corridor between a striped beam and a black mirror. A new one replaces the old one.
	if shade != null and is_instance_valid(shade):
		shade.queue_free()
	_cast_pose()
	shade = ShadeCorridor.new()
	player.world.add_child(shade)
	shade.setup(origin, target)
	Audio.play("thread_lock", target.global_position)
	Events.thread_linked.emit(origin.ring_id, target.ring_id, "shade")


func _make_signal() -> void:
	if link != null and is_instance_valid(link):
		if link.is_carrying():
			return
		link.queue_free()
	_cast_pose()
	link = SignalLink.new()
	player.world.add_child(link)
	link.setup(origin, target)
	Audio.play("thread_lock", target.global_position)
	Events.thread_linked.emit(origin.ring_id, target.ring_id, "signal")


func link_from(ring_id: String) -> SignalLink:
	## The live link that a pulse from this source would take, or null.
	if link != null and is_instance_valid(link) and not link.is_queued_for_deletion() and link.source.ring_id == ring_id:
		return link
	return null


func drop_link() -> void:
	if link != null and is_instance_valid(link):
		link.queue_free()
	link = null


func keep_bridge() -> void:
	## Fastens the current bridge as a permanent road. It no longer uses the one temporary slot.
	if bridge != null and is_instance_valid(bridge) and bridge.bridge_id != "":
		bridge.make_permanent()
		var id: String = bridge.bridge_id
		bridge = null
		QuestBook.add_bridge(id)


func retract_empty() -> void:
	if bridge != null and is_instance_valid(bridge) and not bridge.permanent and not bridge.is_occupied(player):
		bridge.retract()
		bridge = null


func cancel() -> void:
	_held = -1.0
	target = null
	origin = null
	mode = Mode.EMPTY
	if _dots != null:
		_dots.visible = false


func label() -> String:
	if player.skiff != null:
		return ""
	return Data.text("act_thread")
