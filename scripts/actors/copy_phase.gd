class_name CopyPhase
extends RegistrarPhase
## Phase 2. The mask has become three mirrors and each sends out a paper Iri. Only the true one leaves prints and stirs her flag.
## Rootline to her balcony, rise on the vent over the paper wave, glide to the platform, cool the hot panel, strike the drum.

var hp: Array[float] = [90.0, 90.0]
var part_hp: float = 90.0
var side: int = 0
var landed: int = -1
var _sides: Array[CopySide] = []
var _doubles: Array[PaperDouble] = []
var _wrong: Array[int] = []
var _rest: float = 0.0
var _drop: float = 0.0
var _guide: FloorMark
var _missed: bool = false


func build() -> void:
	part_hp = float(b.spec["phases"][1]["part_health"])
	hp = [part_hp, part_hp]
	for i: int in 2:
		var s: CopySide = CopySide.make(i + 1, self)
		add_child(s)
		_sides.append(s)
	for i: int in 3:
		var d: PaperDouble = PaperDouble.new()
		add_child(d)
		d.visible = false
		_doubles.append(d)
	_guide = FloorMark.make("ring", Vector2.ONE * 5.0)
	_guide.param("width", 0.07)
	add_child(_guide)
	Events.pulse_returned.connect(_on_pulse)


func renew() -> void:
	## A fresh fight. A retry keeps the drums that are already broken.
	hp = [part_hp, part_hp]


func start() -> void:
	b.model.face.show_mask(false)
	b.model.mirrors.show_glass(true)
	b.hall.boat_pace = 1.6
	b.hall.raise_boats(4.5)
	for i: int in 3:
		b.model.limp[i] = true
	for i: int in 2:
		_sides[i].broken = 0.0 if hp[i] > 0.0 else 1.0
	side = 0 if hp[0] > 0.0 else 1
	_wrong.clear()
	go("turn")


func stop() -> void:
	super()
	landed = -1
	for s: CopySide in _sides:
		s.goal = 0.0
		s.vent_on = false
	for d: PaperDouble in _doubles:
		d.visible = false
	b.model.mirrors.show_glass(false)
	if b.hall.boats != null and b.hall.is_inside_tree():
		b.hall.raise_boats(0.0)


func on_beat(next: String) -> void:
	if _guide != null:
		_guide.visible = false
	if next in ["", "turn", "caught"]:
		for s: CopySide in _sides:
			s.vent_on = false
	if next in ["cross", "storm"]:
		_rest = 0.0


func here() -> CopySide:
	return _sides[side]


func truth() -> int:
	## Which balcony is the real one. It moves with every new attempt, so prints and flag stay worth reading.
	return (int(tune["true_ledge"][side]) + maxi(b.tries - 1, 0)) % 3


func may_launch(which: int) -> bool:
	return which == side + 1 and beat == "cross"


func panel_live(which: int) -> bool:
	return which == side + 1 and beat == "panel"


func tick(delta: float) -> void:
	super(delta)
	for s: CopySide in _sides:
		s.pose(delta)
	b.model.mirrors.pose(delta, landed)
	for i: int in 3:
		here().set_flag(i, 1.0 if i == truth() and beat != "turn" else 0.0)
	if beat in ["storm", "panel", "open"]:
		_catch_fall()


func think(delta: float) -> void:
	match beat:
		"turn": _turn()
		"walk":
			for d: PaperDouble in _doubles:
				d.walk(clampf(t / float(tune["walk_s"]), 0.0, 1.0), delta)
			if t > float(tune["walk_s"]) + 0.3:
				go("cross")
		"cross": _cross(delta)
		"storm": _storm(delta)
		"panel": _panel()
		"slip":
			if t > 1.0:
				go("panel")
		"caught":
			if b.world.player.state != Player.State.TALK and t > 0.2:
				go("storm" if _missed else "panel")
		"break": _break(delta)


func _turn() -> void:
	## The mirrors swing round, the balconies come down on their chains.
	here().goal = 1.0
	if t > float(tune["swing_s"]) and here().down >= 1.0:
		_send_doubles()


func _send_doubles() -> void:
	Audio.play("mirror_step", b.global_position)
	for i: int in 3:
		_doubles[i].fold(0.0)
		_doubles[i].send(here().launch.position, here().ledge_at(i), i == truth())
	b.say("BF_COPIES" if side == 0 else "BF_COPIES_TWO")
	go("walk")


# The crossing

func _cross(delta: float) -> void:
	var p: Player = b.world.player
	_drop += delta
	if _drop > float(tune["drop_every_s"]) and p.global_position.y - hall.global_position.y < 1.0:
		_drop = 0.0
		b.send_drop()
	if hinting("mirror"):
		_guide.show_at(hall.to_global(here().ledge_at(truth())))
		_guide.param("radius", 0.74 + 0.18 * absf(sin(t * 3.0)))
		here().ledges[truth()].lit = 1.0
	for i: int in 3:
		if _stands_on(here().ledge_at(i), float(tune["ledge_r"])):
			if i == truth():
				landed = i
				Audio.play("mirror_true", p.global_position)
				p.thread.retract_empty()
				_hide_doubles()
				here().vent.position = here().ledge_at(i)
				b.say("BF_FLOOD_LINE")
				go("storm")
			else:
				_false_ledge(i)
			return


func _false_ledge(i: int) -> void:
	## The balcony was only a picture. It folds and she comes down on the net. That costs nothing but the walk.
	fail("mirror")
	b.say("BF_FALSE")
	Audio.play("mirror_false", b.world.player.global_position)
	_doubles[i].fold(1.0)
	Burst.at(b.world, b.world.player.global_position + Vector3.UP, "paper")
	var bridge: ThreadBridge = b.world.player.thread.bridge
	if bridge != null and is_instance_valid(bridge):
		bridge.retract()
		b.world.player.thread.bridge = null
	here().bounce()
	var from: Vector3 = b.world.player.global_position
	var net: Vector3 = hall.to_global(Vector3(-9.6 * here().inward(), 0.4, -3.0))
	var back: Vector3 = hall.to_global(here().launch.position + Vector3(-2.2 * -here().inward(), 0.1, 0.8))
	_carry([from, from.lerp(net, 0.5) + Vector3.UP * 1.0, net, net.lerp(back, 0.5) + Vector3.UP * 4.0, back], 1.7)
	_send_doubles()


func _hide_doubles() -> void:
	for d: PaperDouble in _doubles:
		d.visible = false


func _stands_on(at: Vector3, r: float) -> bool:
	var p: Player = b.world.player
	var where: Vector3 = hall.to_local(p.global_position)
	return p.is_on_floor() and p.state != Player.State.TALK and Geo.flat_distance(where, at) < r + 0.2 and absf(where.y - at.y) < 0.7


func _carry(points: Array, seconds: float) -> void:
	var way: Array[Vector3] = []
	way.assign(points)
	Audio.play("net_spring", way[0])
	b.world.player.ride(way, seconds)


# The wave and the glide

func _storm(delta: float) -> void:
	var w: PaperWave = b.wave
	_rest -= delta
	if not w.is_busy() and _rest <= 0.0:
		_rest = float(tune["wave_rest_s"])
		b.send_wave("wave_tall")
	elif w.is_busy():
		_rest = float(tune["wave_rest_s"])
	var lead: float = float(tune["vent_early_s"])
	var near: float = float(b.spec["phases"][1]["tell_s"]) * b.longer()
	here().vent_on = (w.step == PaperWave.Step.TELL and w.time > near - lead) or w.step == PaperWave.Step.RUN or (not w.is_busy() and _rest > 1.0)
	if Geo.flat_distance(hall.to_local(b.world.player.global_position), here().deck_at()) < float(tune["deck_r"]) + 0.6:
		w.touched = true  # The platform breaks the wave. Whoever is over it has made it.
	if hinting("glide"):
		_guide.show_at(hall.to_global(here().deck_at()))
		_guide.param("radius", 0.8 + 0.15 * absf(sin(t * 3.0)))
	if _stands_on(here().deck_at(), float(tune["deck_r"])):
		landed = -1
		w.stop()
		here().vent_on = false
		b.say("BF_FOUND")
		go("panel")


func _catch_fall() -> void:
	## Below the balconies hangs a spring net. It throws her back to where she fell from.
	var p: Player = b.world.player
	if p.state == Player.State.TALK or hall.to_local(p.global_position).y > 1.1 or not p.is_on_floor():
		return
	_missed = beat == "storm"
	if _missed:
		fail("glide")
	here().bounce()
	var to: Vector3 = hall.to_global((here().ledge_at(truth()) if _missed else here().deck_at()) + Vector3.UP * 0.15)
	b.wave.stop()
	_carry([p.global_position, p.global_position.lerp(to, 0.6) + Vector3.UP * 3.6, to], float(tune["net_s"]))
	if b.state == Boss.State.EXPOSED:
		b.shut_clasp()
	go("caught")


# The drum

func _panel() -> void:
	signal_pair(here().panel, here().wheel, "panel", t)
	if fmod(t, 5.0) > 4.0 and not b.drops[0].is_busy():
		b.send_drop(here().deck_at().y)


func _on_pulse(id: String) -> void:
	if beat == "panel" and b.phase == 2 and id == here().wheel.ring_id and b.state == Boss.State.PATTERN:
		_strip.visible = false
		here().spin = 14.0
		go("open")
		b.open_clasp(float(tune["drum_open_s"]))


func hit(damage: float) -> void:
	hp[side] = maxf(hp[side] - damage, 0.0)
	b.create_tween().tween_method(here().flash, 0.7, 0.0, 0.16)
	if hp[side] <= 0.001:
		hp[side] = 0.0
		b.model.jolt(1.0)
		Audio.play("drum_break", clasp())
		Burst.at(b.world, clasp(), "heavy")
		Burst.at(b.world, clasp() + Vector3.UP * 0.6, "paper")
		Events.shake.emit(0.45)
		go("break")
		b.shut_clasp()


func closed() -> void:
	if beat == "open":
		fail("panel")
		go("slip")


func _break(_delta: float) -> void:
	here().broken = smoothstep(0.0, 0.5, t)
	b.model.mirrors.crack(side, clampf(t, 0.0, 1.0))
	if t < float(tune["drum_break_s"]) * 0.5:
		return
	var p: Player = b.world.player
	if hall.to_local(p.global_position).y > 1.5 and p.state != Player.State.TALK:
		var at: Vector3 = p.global_position
		var low: Vector3 = hall.to_global(Vector3(-3.0 * here().inward(), 0.1, 5.0))
		here().bounce()
		_carry([at, at.lerp(low, 0.4) + Vector3.UP * 1.4, low], 1.1)
	if t < float(tune["drum_break_s"]):
		return
	here().goal = 0.0
	if hp[0] <= 0.0 and hp[1] <= 0.0:
		if here().down <= 0.0:
			b.finish_phase()
	elif here().down <= 0.4:
		side = 0 if hp[0] > 0.0 else 1
		go("turn")


# What the boss asks

func clasp() -> Vector3:
	return hall.to_global(here().drum_at()) + Vector3.UP * 1.4


func clasp_radius() -> float:
	return 1.5


func frame() -> Vector3:
	var p: Vector3 = hall.to_local(b.world.player.global_position)
	match beat:
		"turn", "walk":
			return hall.to_global(here().ledge_at(1).lerp(SortingHall.local("MACHINE"), 0.35) + Vector3.UP * 4.5)
		"cross":
			if Geo.flat_distance(p, here().launch.position) < 7.0 or p.y > 0.6:
				return hall.to_global(here().ledge_at(1) + Vector3.UP * 2.0)
			return hall.to_global(here().launch.position + Vector3.UP * 3.0)
		"storm", "caught": return hall.to_global(here().deck_at() + Vector3.UP * 1.0)
		"panel", "slip", "open", "break": return hall.to_global(here().drum_at() + Vector3.UP * 2.0)
	return super()


func total() -> float:
	return part_hp * 2.0


func left() -> float:
	return hp[0] + hp[1]


func marks() -> Array:
	return [0.5]
