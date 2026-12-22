class_name SortPhase
extends RegistrarPhase
## Phase 1. Three presses, three trays. Stand at the tray with the emblem that is held up, get out from under the press,
## thread its loose lead to the receiver with the same emblem, then strike the hinge. A finished hinge stays finished.

const EMBLEMS: Array[String] = RegistrarModel.EMBLEMS

var hp: Array[float] = [60.0, 60.0, 60.0]
var part_hp: float = 60.0
var order: Array = []
var round_at: int = 0
## Which press is held up, which tray it will jam in, and what it is aimed at now.
var active: int = -1
var aim: Vector3
var _plan: Array = []
var _step: int = 0
var _on_tray: int = -1
var _locked: bool = false
var _struck: bool = false
## The press has chosen its spot and stops following. A click says so: now is the time to leave.
var _set: bool = false
var _leads: Array[ThreadRing] = []
var _slots: Array[ThreadRing] = []
var _marks: Array[FloorMark] = []
var _guide: FloorMark
var _block: CollisionShape3D
var _props: Node3D
var _tell: float = 1.6


func build() -> void:
	part_hp = float(b.spec["phases"][0]["part_health"])
	_tell = float(b.spec["phases"][0]["tell_s"])
	_props = Node3D.new()
	add_child(_props)
	var k: MeshKit = MeshKit.new(51)
	for i: int in 3:
		var tag: String = EMBLEMS[i].to_upper()
		k.push(Transform3D(Basis(Vector3.UP, tray_turn(i)), tray(i)))
		HallArt.tray(k, EMBLEMS[i], Vector3(-3.5, 0, 0.2) if i == 1 else Vector3(0, 0, -3.1))
		k.pop()
		var slot: ThreadRing = ring("SLOT_" + tag, "signal", [], EMBLEMS[i], _props, SortingHall.local("SLOT_" + tag))
		slot.enabled = func() -> bool: return beat == "lead" and active == i
		_slots.append(slot)
		var lead: ThreadRing = ring("LEAD_" + tag, "signal", ["SLOT_" + tag], EMBLEMS[i], _props, tray(i) + Vector3(0, 1.2, 0))
		lead.is_source = true
		lead.enabled = func() -> bool: return beat == "lead" and active == i
		_leads.append(lead)
	_props.add_child(k.node(null, false))
	for i: int in 2:
		var m: FloorMark = FloorMark.make("circle", Vector2.ONE * float(tune["press_r"]) * 2.0)
		add_child(m)
		_marks.append(m)
	_guide = FloorMark.make("ring", Vector2.ONE * 7.4)
	_guide.param("width", 0.05)
	add_child(_guide)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1 << 10
	body.collision_mask = 0
	add_child(body)
	_block = SortingHall._cylinder(body, Vector3.ZERO, 1.3, 3.0)
	_block.disabled = true
	Events.pulse_returned.connect(_on_pulse)


static func tray(i: int) -> Vector3:
	return SortingHall.local("TRAY_" + EMBLEMS[i].to_upper())


static func tray_turn(i: int) -> float:
	## The sign stands on the machine's side of the tray and looks at whoever comes from the door.
	return [0.75, 0.0, -0.75][i]


func start() -> void:
	hp = [part_hp, part_hp, part_hp]
	round_at = 0
	order = tune["order"][(b.tries - 1) % tune["order"].size()]
	b.hall.boat_pace = 1.0
	b.model.smile = 1.0
	b.model.spin = 1.0
	_plan_round(tune["programme"][0])


func stop() -> void:
	super()
	active = -1


func show_props(on: bool) -> void:
	_props.visible = on


func _plan_round(plan: Array) -> void:
	_plan = plan
	_step = -1
	go("next")


func on_beat(next: String) -> void:
	for i: int in _leads.size():
		_leads[i].visible = next in ["lead", "slip"] and i == active
	for m: FloorMark in _marks:
		m.visible = false
	if _guide != null:
		_guide.visible = false
	if _block != null and not next in ["lead", "open", "slip"]:
		_block.set_deferred("disabled", true)


func wanted() -> int:
	return EMBLEMS.find(order[round_at])


# The programme

func think(delta: float) -> void:
	match beat:
		"next": _next_beat()
		"raise": _raise()
		"wave":
			if b.wave.radius > 13.0 or not b.wave.is_busy():
				go("next")
		"drop":
			if t > 0.9 and _struck:
				_struck = false
				b.send_drop()
			if t > 2.4:
				go("next")
		"swap": _swap()
		"press": _press(delta)
		"echo": _echo(delta)
		"lead": _lead()
		"slip":
			if t > 1.2:
				go("lead")
		"break":
			if t > float(tune["break_s"]):
				_after_break()
		"crack": _crack()


func _next_beat() -> void:
	if t < float(tune["settle_s"]):
		return
	_step += 1
	if _step >= _plan.size():
		go("lead")
		return
	var id: String = _plan[_step]
	_struck = id == "drop"
	match id:
		"raise":
			active = wanted()
			# On the last name a finished press pretends first.
			if _plan.has("swap"):
				active = EMBLEMS.find(order[0])
			Audio.play("tell_press", b.global_position)
			b.call_name()
		"wave": b.send_wave("wave_low", 0.55 if round_at % 2 == 0 else -0.55)
		"drop": b.send_drop()
		"press":
			_locked = false
			_on_tray = -1
			t = -1.0
	go(id)
	if id == "press":
		_locked = false


func _raise() -> void:
	_hold_up(active)
	if t > float(tune["raise_s"]) * b.longer():
		go("next")


func _hold_up(i: int) -> void:
	b.model.limp[i] = false
	b.model.heads[i] = RegistrarModel.shown(i)
	b.model.tilts[i] = 1.0
	b.model.rates[i] = 5.0


func _swap() -> void:
	## The pretender drops, the real press comes up.
	if active != wanted():
		b.model.limp[active] = true
		active = wanted()
		b.say("BF_SWAP")
		Audio.play("tell_press", b.global_position)
	_hold_up(active)
	if t > float(tune["raise_s"]) * b.longer():
		go("next")


func tray_under(at: Vector3) -> int:
	for i: int in 3:
		if Geo.flat_distance(hall.to_global(tray(i)), at) < float(tune["tray_r"]):
			return i
	return -1


func _press(_delta: float) -> void:
	var p: Player = b.world.player
	var here: int = tray_under(p.global_position)
	if hinting("tray"):
		_guide.show_at(hall.to_global(tray(wanted())))
		_guide.param("radius", 0.72 + 0.2 * absf(sin(t * 3.0)))
	if not _locked and _struck == false:
		_hold_up(active)
		if here < 0 and t < float(tune["wait_s"]):
			return
		_locked = true
		_set = false
		t = 0.0
		Audio.play("tell_stamp", b.global_position)
		b.call_name(0.5)
	var length: float = _tell * b.longer()
	if t < length:
		if t < length * float(tune["lock"]):
			_on_tray = here
			aim = hall.to_global(tray(here)) if here >= 0 else _reachable(p.global_position)
		elif not _set:
			_set = true
			Audio.play("tray_click", aim)
		_loom(active, t / length, aim)
		_marks[0].show_at(aim, 0.0, t / length)
		return
	_land(active, aim)
	if _on_tray == wanted():
		_jam()
	else:
		_miss()


func _reachable(at: Vector3) -> Vector3:
	var from: Vector3 = b.global_position
	var to: Vector3 = Geo.flat(at - from).limit_length(float(tune["press_reach"]))
	return Vector3(from.x + to.x, hall.global_position.y, from.z + to.z)


func _loom(i: int, fill: float, at: Vector3) -> void:
	## Swings over the spot, hangs, rears back a little, falls.
	var over: Vector3 = b.to_local(at)
	b.model.tilts[i] = clampf(1.0 - fill * 2.4, 0.0, 1.0)
	b.model.rates[i] = 6.0
	b.model.heads[i] = over + Vector3.UP * (6.4 + 1.3 * smoothstep(0.55, 0.9, fill))
	b.model.flash(i, 0.5 if fill > 0.72 and fmod(fill * 30.0, 2.0) < 1.0 else 0.0)
	if fill > 0.955:
		b.model.rates[i] = 40.0
		b.model.heads[i] = over + Vector3.UP * RegistrarModel.PRESS_H


func _land(i: int, at: Vector3) -> void:
	_marks[0].visible = false
	_marks[1].visible = false
	b.model.flash(i, 0.0)
	b.model.rates[i] = 60.0
	b.model.tilts[i] = 0.0
	b.model.heads[i] = b.to_local(at) + Vector3.UP * RegistrarModel.PRESS_H
	b.model.jolt(0.7)
	Audio.play("stamp_press", at)
	Events.shake.emit(0.5)
	var p: Player = b.world.player
	if Geo.flat_distance(p.global_position, at) < float(tune["press_r"]) and p.global_position.y - at.y < 2.0:
		p.combat.hurt(tune["wrong_damage"])


func _jam() -> void:
	## The press bites into the right tray and cannot pull free.
	active = wanted()
	if _plan.has("echo") and _step < _plan.size() - 1:
		_struck = false
		go("next")
	else:
		go("lead")
	_block.position = tray(active) + Vector3.UP * 1.5
	_leads[active].position = tray(active) + _toward_door(active)
	Audio.play("press_stuck", aim)
	var p: Player = b.world.player
	if Geo.flat_distance(p.global_position, aim) < 1.75:
		b.shove(aim, 2.2)
	else:
		_block.set_deferred("disabled", false)
	b.say("BF_STUCK")


func _toward_door(i: int) -> Vector3:
	return [Vector3(1.5, 0.0, 1.5), Vector3(0, 0, 2.1), Vector3(-1.5, 0.0, 1.5)][i]


func _miss() -> void:
	var p: Player = b.world.player
	if Geo.flat_distance(p.global_position, aim) < float(tune["wrong_push_r"]):
		b.shove(aim, float(b.tune["shove_m"]))
	Audio.play("wrong_stamp", aim)
	b.say("BF_WRONG")
	fail("tray")
	_plan_round(tune["again"])


func _echo(_delta: float) -> void:
	## While the last lead hangs loose, the first press swings once more out of spite.
	var i: int = EMBLEMS.find(order[0])
	var length: float = float(tune["echo_tell_s"]) * b.longer()
	b.model.limp[i] = false
	if t < length:
		if t < length * float(tune["lock"]):
			aim = _reachable(b.world.player.global_position)
		_loom(i, t / length, aim)
		_marks[1].show_at(aim, 0.0, t / length)
	elif not _struck:
		_struck = true
		_land(i, aim)
	elif t > length + 0.6:
		b.model.limp[i] = true
		go("lead")


func _lead() -> void:
	if t > 0.3:
		_block.set_deferred("disabled", Geo.flat_distance(b.world.player.global_position, hall.to_global(tray(active))) < 1.65 and _block.disabled)
	b.model.heads[active] = b.to_local(hall.to_global(tray(active))) + Vector3(sin(t * 31.0) * 0.04, RegistrarModel.PRESS_H, cos(t * 27.0) * 0.04)
	signal_pair(_leads[active], _slots[active], "lead", t)
	# A lead left alone draws the mail down.
	if fmod(t, 6.0) > 5.0 and not b.drops[0].is_busy():
		b.send_drop()


func _on_pulse(id: String) -> void:
	if beat == "lead" and active >= 0 and id == _slots[active].ring_id and b.phase == 1 and b.state == Boss.State.PATTERN:
		go("open")
		_strip.visible = false
		b.open_clasp(float(tune["hinge_open_s"]))


# The hinge

func hit(damage: float) -> void:
	hp[active] = maxf(hp[active] - damage, 0.0)
	b.create_tween().tween_method(_flash_press, 0.7, 0.0, 0.16)
	b.model.jolt(0.35)
	if hp[active] <= 0.001:
		hp[active] = 0.0
		go("break")
		b.model.limp[active] = true
		b.model.jolt(1.0)
		Events.shake.emit(0.35)
		b.shut_clasp()


func _flash_press(v: float) -> void:
	b.model.flash(maxi(active, 0), v)


func closed() -> void:
	## Time ran out. The lead springs loose again, the damage stays.
	if beat == "open":
		fail("lead")
		go("slip")


func _after_break() -> void:
	round_at += 1
	if round_at >= 3:
		go("crack")
		b.say("BF_CRACK")
	else:
		b.say("BF_ONE" if round_at == 1 else "BF_TWO")
		_plan_round(tune["programme"][round_at])


func _crack() -> void:
	## The smile runs a hairline, then splits.
	b.model.spin = lerpf(1.0, 3.5, clampf(t / 2.0, 0.0, 1.0))
	b.model.face.show_mask(true, t > 0.5)
	b.model.smile = lerpf(1.0, -0.4, clampf(t / 1.6, 0.0, 1.0))
	b.model.jolt(0.25 + 0.3 * t)
	if t > 2.6:
		Audio.play("mask_break", b.global_position)
		Events.shake.emit(0.6)
		b.finish_phase()


# What the boss asks

func clasp() -> Vector3:
	if active >= 0 and beat in ["open", "break"]:
		return hall.to_global(tray(active)) + Vector3.UP * 1.9
	return b.global_position + Vector3.UP * 3.0


func clasp_radius() -> float:
	return 1.75


func frame() -> Vector3:
	var centre: Vector3 = b.global_position + Vector3.UP * 6.0
	if beat in ["lead", "open", "echo", "slip"] and active >= 0:
		return centre.lerp(hall.to_global(tray(active)) + Vector3.UP * 3.0, 0.35)
	return centre


func total() -> float:
	return part_hp * 3.0


func left() -> float:
	return hp[0] + hp[1] + hp[2]


func marks() -> Array:
	return [1.0 / 3.0, 2.0 / 3.0]
