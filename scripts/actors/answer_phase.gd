class_name AnswerPhase
extends RegistrarPhase
## Phase 3. The mask is a slow scanner now. Three neighbourhoods call. An open palm wants its line, a barred shutter wants peace.
## Iri waits for the answer before she does anything. Nothing here fails by time alone.

var call_at: int = 0
var houses: Array[HouseArt] = []
var finished_at: float = -1.0
var _lines: Array[ThreadRing] = []
var _beams: Array[ThreadRing] = []
var _shades: Array[ThreadRing] = []
var _harbour: ThreadRing
var _props: Node3D
var _fan: FloorMark
var _cone: MeshInstance3D
var _canopy: FloorMark
var _swing: float = 0.0
var _push: float = 0.0
var _silent: bool = false
var _oil: bool = false


func build() -> void:
	_props = Node3D.new()
	add_child(_props)
	var posts: MeshKit = MeshKit.new(120)
	for i: int in 3:
		var at: Vector3 = SortingHall.local("HOUSE_%d" % (i + 1))
		var h: HouseArt = HouseArt.new()
		_props.add_child(h)
		h.position = at + Geo.flat(at).normalized() * 1.3
		h.rotation.y = atan2(-at.x, -at.z)
		h.setup(i)
		houses.append(h)
		var line: ThreadRing = ring("LINE_%d" % (i + 1), "signal", ["HARBOUR"], "bell", _props, at + h.basis * Vector3(-1.9, 0, 0.6))
		line.is_source = true
		line.enabled = func() -> bool: return call_at == i and beat in ["ask", "open", "barred"]
		_lines.append(line)
		var shade: ThreadRing = ring("SHADE_%d" % (i + 1), "shade", [], "leaf", _props, at + h.basis * Vector3(0, 0, 0.2))
		shade.enabled = func() -> bool: return call_at == i and beat in ["call", "ask", "open", "barred"]
		_shades.append(shade)
		var beam: ThreadRing = ring("BEAM_%d" % (i + 1), "shade", ["SHADE_%d" % (i + 1)], "leaf", _props, SortingHall.local("BEAM_%d" % (i + 1)))
		beam.needs_shade = true
		beam.enabled = func() -> bool: return call_at == i and beat in ["call", "ask", "open", "barred"]
		_beams.append(beam)
		_beam_post(posts, beam.position)
		var hold: Interactable = Interactable.make("step_hold", 3.4, _hold, func() -> bool: return beat == "barred" and call_at == i and b.state == Boss.State.PATTERN)
		hold.in_combat = true
		hold.priority = 3
		_props.add_child(hold)
		hold.position = at
	_props.add_child(posts.node(null, false))
	_harbour = ring("HARBOUR", "signal", [], "bell", _props, SortingHall.local("HARBOUR"))
	_harbour.enabled = func() -> bool: return beat in ["ask", "open", "barred"]
	var listen: Interactable = Interactable.make("step_listen", 60.0, _listen, func() -> bool: return beat == "listen" and b.state == Boss.State.PATTERN)
	listen.in_combat = true
	listen.priority = 9
	listen.height = 40.0
	add_child(listen)
	var reach: float = float(tune["scan_len"])
	_fan = FloorMark.make("fan", Vector2.ONE * reach * 2.0)
	_fan.param("arc", deg_to_rad(float(tune["scan_half_deg"])))
	add_child(_fan)
	_canopy = FloorMark.make("ring", Vector2.ONE * float(tune["canopy_r"]) * 2.2)
	_canopy.param("width", 0.05)
	_canopy.param("radius", 0.9)
	add_child(_canopy)
	_cone = HallArt.beam(0.6, reach * tan(deg_to_rad(float(tune["scan_half_deg"]))), reach, Color(0.72, 0.80, 1.0), 0.2)
	_cone.material_override.set_shader_parameter("stripes", 1.0)
	add_child(_cone)
	Events.pulse_returned.connect(_on_pulse)


func _beam_post(k: MeshKit, at: Vector3) -> void:
	## A striped lamp post that throws the shade.
	for s: float in [-1.0, 1.0]:
		for i: int in 5:
			k.cyl(at + Vector3(s * 0.95, i * 0.5, 0), at + Vector3(s * 0.95, (i + 1) * 0.5, 0), 0.12, 0.12, Art.c("ink") if i % 2 == 0 else Art.c("cream"), 8)
		k.ball(at + Vector3(s * 0.95, 2.6, 0), Vector3.ONE * 0.2, Art.c("indigo"), 8, 5)
	k.beam(at + Vector3(-0.95, 2.5, 0), at + Vector3(0.95, 2.5, 0), 0.12, 0.2, Art.c("indigo"))


func show_props(on: bool) -> void:
	_props.visible = on


func start() -> void:
	call_at = 0
	finished_at = -1.0
	_silent = false
	_oil = false
	b.model.face.show_mask(false)
	b.model.face.show_eye(true)
	b.model.spin = 0.4
	b.hall.boat_pace = 0.45
	b.hall.set_tide(1.0)
	for i: int in 3:
		b.model.limp[i] = true
		houses[i].wake = 0.0
		houses[i].gone = false
		_show_rings(i, true)
		houses[i].palm = 0.0
		houses[i].bar = 0.0
		houses[i].set_meta("held", 0.0)
	Audio.play("scanner_trace", b.global_position)
	go("eye")


func _show_rings(i: int, on: bool) -> void:
	## An answered house takes its rings along, so nothing stands in front of what comes next.
	for r: ThreadRing in [_lines[i], _shades[i], _beams[i]]:
		r.visible = on
	_harbour.visible = on or i < 2


func stop() -> void:
	super()
	_fan.visible = false
	_cone.visible = false
	_canopy.visible = false


func wants(i: int) -> String:
	return b.spec["phases"][2]["calls"][i]


func home() -> Vector3:
	return hall.to_global(SortingHall.local("HOUSE_%d" % (mini(call_at, 2) + 1)))


func tick(delta: float) -> void:
	super(delta)
	for h: HouseArt in houses:
		h.pose(delta)
	if b.state == Boss.State.RELEASED:
		_afterwards()


func think(delta: float) -> void:
	_scan(delta)
	match beat:
		"eye":
			b.say("BF_EYE")
			if t > float(tune["eye_s"]):
				go("call")
		"call": _call()
		"ask": _ask()
		"open":
			signal_pair(_lines[call_at], _harbour, "line", t)
		"barred":
			if _linked():
				_flood("barred")
		"flood":
			if t > 0.8 and not b.wave.is_busy():
				go("call")
		"next":
			if t > float(tune["between_s"]):
				_next_call()
		"listen": _run_listen()
		"silence": _run_silence()


# Three calls

func on_beat(next: String) -> void:
	if next == "call" and b.phase == 3:
		var h: HouseArt = houses[call_at]
		h.wake = 1.0
		h.palm = 0.0
		h.bar = 0.0
		h.knock = 1.0
		Audio.play("knock", home())
		b.say("BF_CALL_%d" % (call_at + 1))


func _near() -> bool:
	return Geo.flat_distance(b.world.player.global_position, home()) < float(tune["arrive_r"])


func _linked() -> bool:
	return b.world.player.thread.link_from(_lines[call_at].ring_id) != null


func _call() -> void:
	if fmod(t, 4.0) < 0.03:
		houses[call_at].knock = 0.7
		Audio.play("knock", home())
	if hinting("scan"):
		show_way(_beams[call_at], _shades[call_at], true)
	if _near():
		b.say("BF_WAIT")
		go("ask")


func _ask() -> void:
	## The window is thinking. This is the moment to do nothing.
	houses[call_at].knock = maxf(houses[call_at].knock, 0.18)
	if _linked():
		_flood("early")
	elif t > float(tune["ask_s"]):
		var open: bool = wants(call_at) == "open"
		houses[call_at].palm = 1.0 if open else 0.0
		houses[call_at].bar = 0.0 if open else 1.0
		Audio.play("palm_lamp" if open else "shutter_close", home())
		b.say("BF_OPEN" if open else "BF_BARRED")
		go("open" if open else "barred")
		if hinting("barred") and not open:
			Events.toast.emit(Data.text("bf_hint_barred"))


func _flood(step: String) -> void:
	## Somebody was connected who had not answered. One slow wave, then the same call again.
	b.world.player.thread.drop_link()
	houses[call_at].wake = 0.3
	houses[call_at].palm = 0.0
	Audio.play("wrong_stamp", home())
	b.say("BF_EARLY" if step == "early" else "BF_NO_MEANS_NO")
	fail(step)
	go("flood")
	b.send_wave("wave_slow", 0.6)


func _on_pulse(id: String) -> void:
	if beat == "open" and b.phase == 3 and id == _harbour.ring_id and b.state == Boss.State.PATTERN:
		Audio.play("motif_%d" % (1 if call_at == 0 else 3), _harbour.global_position)
		_answered()


func _hold() -> void:
	houses[call_at].set_meta("held", 1.0)
	Audio.play("hold_lever", home())
	Audio.play("motif_2", home())
	_answered()


func _answered() -> void:
	_strip.visible = false
	b.say("BF_DONE_%d" % (call_at + 1))
	b.hall.set_tide(1.0 - 0.18 * (call_at + 1))
	go("next")


func _next_call() -> void:
	houses[call_at].gone = true
	_show_rings(call_at, false)
	Audio.play("hold_lever", home())
	call_at += 1
	if call_at < 3:
		go("call")
		return
	b.model.spin = 0.12
	b.hall.boat_pace = 0.2
	b.disarm(true)
	b.world.player.thread.drop_link()
	go("listen")


# The scanner

func _scan(delta: float) -> void:
	var on: bool = beat in ["call", "ask", "open", "barred", "flood", "next"] and call_at < 3
	_fan.visible = on
	_cone.visible = on
	_canopy.visible = on and beat != "next"
	if not on:
		return
	_swing += delta * TAU / float(tune["scan_s"])
	var from: Vector3 = Vector3(b.global_position.x, hall.global_position.y, b.global_position.z)
	var yaw: float = Geo.yaw_to(from, home()) + deg_to_rad(float(tune["scan_sweep_deg"])) * sin(_swing)
	_fan.show_at(from, yaw, 0.25 + 0.75 * fmod(_swing * 0.8, 1.0))
	_canopy.show_at(home() + Vector3.UP * 0.02)
	var eye: Vector3 = b.model.face.global_position
	var to: Vector3 = from + Geo.yaw_dir(yaw) * float(tune["scan_len"])
	_cone.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (eye - to).normalized())), eye.lerp(to, 0.5))
	_push = maxf(_push - delta, 0.0)
	var p: Player = b.world.player
	var off: float = absf(angle_difference(Geo.yaw_to(from, p.global_position), yaw))
	var gap: float = Geo.flat_distance(p.global_position, from)
	if _push > 0.0 or off > deg_to_rad(float(tune["scan_half_deg"])) or gap > float(tune["scan_len"]) or gap < 4.4 or p.state in [Player.State.TALK, Player.State.DOWN]:
		return
	if ShadeCorridor.covers(b.get_tree(), p.global_position) or Geo.flat_distance(p.global_position, home()) < float(tune["canopy_r"]):
		return
	# Being read pushes her out sideways. It hurts a little, and it can never be what ends the fight.
	_push = float(tune["scan_push_s"])
	Audio.play("scan_hit", p.global_position)
	if p.health > p.combat.damage_for("light") * 2.0:
		p.combat.hurt("light")
	b.shove(home(), float(b.tune["shove_m"]))
	b.say("BF_SCAN")
	fail("scan")


# Listen

func _run_listen() -> void:
	if t > float(tune["listen_wait_s"]):
		b.say("BF_LISTEN")
	b.model.nod = 0.15 * sin(t * 0.8)


func _listen() -> void:
	Dialogue.hush()
	b.mute(true)
	b.hall.boat_pace = 0.0
	b.model.spin = 0.0
	go("silence")


func _run_silence() -> void:
	if t >= float(tune["silence_s"]) and not _silent:
		_silent = true
		finished_at = 0.0
		b.win()


func _afterwards() -> void:
	## The fight is over and saved. The machine writes, the water leaves, the boats come down.
	if finished_at < 0.0:
		return
	finished_at = t - float(tune["silence_s"])
	var a: float = clampf(finished_at / float(tune["settle_s"]), 0.0, 1.0)
	if not _oil:
		_oil = true
		b.model.face.show_eye(false)
		b.model.face.show_mask(true, true)
		b.model.smile = 0.25
		b.say("BF_OIL")
		Audio.play("knock", home())
	b.hall.boat_pace = lerpf(0.0, 0.5, a)
	b.model.spin = 0.35 * a
	b.model.lift = 3.0 * smoothstep(0.35, 0.8, a)
	b.hall.set_tide(0.46 * (1.0 - a))
	b.hall.settle_boats(smoothstep(0.1, 1.0, a))
	if a >= 1.0:
		finished_at = -2.0
		show_props(false)
		b.settled()


# What the boss asks

func clasp() -> Vector3:
	return b.model.face.global_position


func look_at_yaw(to_player: float) -> float:
	if beat in ["listen", "silence", "", "eye"] or call_at > 2:
		return to_player
	var to: Vector3 = b.to_local(home())
	return atan2(to.x, to.z) + deg_to_rad(float(tune["scan_sweep_deg"])) * sin(_swing)


func frame() -> Vector3:
	if beat in ["eye", "listen", "silence", ""] or call_at > 2:
		return b.global_position + Vector3.UP * 5.5
	return home() + Vector3.UP * 2.6


func total() -> float:
	return 3.0


func left() -> float:
	return 3.0 - mini(call_at + (1 if beat == "next" else 0), 3)


func marks() -> Array:
	return [1.0 / 3.0, 2.0 / 3.0]
