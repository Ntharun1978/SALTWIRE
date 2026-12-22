class_name RegistrarPilot
extends RefCounted
## Plays the last fight through the real buttons. It never turns the camera and reacts only to what the hall shows.

var bot: TestBot
var hall: SortingHall
var r: Registrar
## Switched on by tests that want one mistake: "tray", "ledge", "glide", "early", "barred".
var mistake: String = ""
var log_on: bool = false
var beats: PackedStringArray = []
var _hold: float = 0.0
var _last: String = ""
var _air: float = 0.0
var _rest: float = 0.0


func _init(b: TestBot, in_hall: SortingHall) -> void:
	bot = b
	hall = in_hall
	r = in_hall.registrar


func play(limit: float, until: Callable = Callable()) -> float:
	## Until the fight is won, lost, or `until` says so.
	var t: float = 0.0
	while t < limit and r.state != Boss.State.RELEASED and bot.p.state != Player.State.DOWN and not (until.is_valid() and until.call()):
		await bot.frames(1)
		t += 1.0 / 60.0
		_note()
		_think()
	bot.release()
	return r.fight_time


func _note() -> void:
	var now: String = "%d/%s/%s" % [r.phase, Boss.State.keys()[r.state], r.current().beat]
	if now != _last:
		_last = now
		beats.append("%.1f %s %.0f" % [r.fight_time, now, bot.p.health])
		if log_on:
			print("  ", beats[-1], " at ", hall.to_local(bot.p.global_position).snappedf(0.1))


func _think() -> void:
	_rest -= 1.0 / 60.0
	Input.action_release("dodge")
	if r.state == Boss.State.INTRO:
		return
	if not (r.phase == 2 and _air > 0.0) and not _wave_near():
		Input.action_release("step")
	if r.is_exposed():
		_attack()
		return
	Input.action_release("strike")
	if r.state != Boss.State.PATTERN:
		return
	match r.phase:
		1: _sort(r.phases[0])
		2: _copy(r.phases[1])
		3: _answer(r.phases[2])


func _go(at: Vector3, near: float = 0.7) -> bool:
	var to: Vector3 = Geo.flat(at - bot.p.global_position)
	if to.length() > near:
		bot.steer(to)
		return false
	bot.halt()
	return true


func _attack() -> void:
	Input.action_release("thread")
	var gap: Vector3 = Geo.flat(r.clasp_point() - bot.p.global_position)
	if gap.length() - r.hit_radius() > 1.6:
		Input.action_release("strike")
		bot.steer(gap)
	else:
		bot.halt()
		Input.action_press("strike")


func _wave_near() -> bool:
	var w: PaperWave = r.wave
	if w.step != PaperWave.Step.RUN or w.tall:
		return false
	var gap: float = Geo.flat_distance(bot.p.global_position, r.global_position) - w.radius
	return gap > -1.0 and gap < 0.7 + w._speed * 0.12


func _clear_waves() -> bool:
	if not _wave_near():
		return false
	Input.action_press("step")
	return true


func _clear_drops() -> bool:
	for d: MailDrop in r.drops:
		if d.is_busy() and not d._landed and d.time > d._tell * 0.6:
			var away: Vector3 = Geo.flat(bot.p.global_position - d._at)
			if away.length() < 2.6:
				bot.steer(away if away.length() > 0.3 else Geo.flat(r.global_position - bot.p.global_position))
				return true
	return false


func _thread(source: ThreadRing, target: ThreadRing) -> void:
	## Walks into reach, holds to preview, drags sideways until the wanted ring is chosen, lets go.
	if Geo.flat_distance(bot.p.global_position, source.global_position) > 2.6:
		Input.action_release("thread")
		_hold = 0.0
		bot.steer(source.global_position - bot.p.global_position)
		return
	bot.halt()
	if (bot.p.thread.origin != source and _hold <= 0.0) or _rest > 0.0:
		return
	Input.action_press("thread")
	_hold += 1.0 / 60.0
	if _hold > 0.4:
		if bot.p.thread.target == target:
			Input.action_release("thread")
			_hold = 0.0
			_rest = 0.6
		else:
			Look.add(Vector2(4, 0))


func _sort(s: SortPhase) -> void:
	_clear_waves()
	match s.beat:
		"press":
			var want: int = s.active if mistake != "tray" else (s.active + 1) % 3
			var spot: Vector3 = hall.to_global(SortPhase.tray(want))
			var length: float = s._tell * r.longer()
			if not s._locked or s.t < length * 0.52:
				_go(spot, 0.8)
			else:
				_leave(s.aim, s.t / length)
		"echo":
			if s.t < float(s.tune["echo_tell_s"]) * 0.52:
				bot.halt()
			else:
				_leave(s.aim, s.t / float(s.tune["echo_tell_s"]))
		"lead":
			if not _clear_drops():
				if bot.p.thread.link_from(s._leads[s.active].ring_id) == null:
					_thread(s._leads[s.active], s._slots[s.active])
				else:
					bot.halt()
		"raise", "swap", "next", "wave":
			Input.action_release("thread")
			_hold = 0.0
			bot.halt()
		_:
			if not _clear_drops():
				bot.halt()


func _leave(from: Vector3, fill: float) -> void:
	var away: Vector3 = Geo.flat(bot.p.global_position - from)
	if away.length() > 4.2:
		bot.halt()
		return
	bot.steer(away if away.length() > 1.0 else Geo.flat(from - r.global_position))
	if fill > 0.82 and away.length() < 3.2 and bot.p.combat.dodge_charge >= 1.0:
		Input.action_press("dodge")


func _copy(c: CopyPhase) -> void:
	var side: CopySide = c.here()
	match c.beat:
		"cross":
			_hold = minf(_hold, 0.5)
			var want: int = c.truth() if mistake != "ledge" else 1
			var bridge: ThreadBridge = bot.p.thread.bridge
			if hall.to_local(bot.p.global_position).y < 0.05 and _clear_drops():
				return
			var on: bool = bridge != null and is_instance_valid(bridge) and bridge.formed
			if on and bridge.to_id == side.ledges[want].ring_id:
				Input.action_release("thread")
				var a: Vector3 = bridge.points[0]
				if hall.to_local(bot.p.global_position).y < 0.05 and Geo.flat_distance(bot.p.global_position, a) > 1.0 and not bridge.holds(bot.p.global_position):
					_go(a, 0.5)
				else:
					_go(hall.to_global(side.ledge_at(want)), 0.5)
			elif not _clear_drops():
				_thread(side.launch, side.ledges[want])
		"storm": _ride(c)
		"panel":
			_air = 0.0
			Input.action_release("step")
			if not _clear_drops() and bot.p.thread.link_from(side.panel.ring_id) == null:
				_thread(side.panel, side.wheel)
		_:
			_air = 0.0
			Input.action_release("thread")
			_hold = 0.0
			bot.halt()


func _ride(c: CopyPhase) -> void:
	## Jump when the vent opens, press again for the lift, then hold to glide.
	var side: CopySide = c.here()
	var deck: Vector3 = hall.to_global(side.deck_at())
	if _air <= 0.0:
		_go(hall.to_global(side.ledge_at(c.truth())), 0.5)
		if side.vent_on and r.wave.is_busy() and r.wave.radius < 9.0 and bot.p.is_on_floor() and bot.p.state == Player.State.GROUND:
			_air = 0.001
			Input.action_press("step")
		return
	_air += 1.0 / 60.0
	if _air < 0.1:
		return
	if _air < 0.2:
		Input.action_release("step")
		return
	if mistake == "glide" and _air > 1.3:
		Input.action_release("step")
		bot.halt()
	else:
		Input.action_press("step")
		if _air > 0.45 and (r.wave.radius > 14.0 or hall.to_local(bot.p.global_position).y > r.wave.top() + 0.4):
			var to: Vector3 = Geo.flat(deck - bot.p.global_position)
			if to.length() > 1.2:
				bot.steer(to)
			else:
				bot.halt()
				Input.action_release("step")
	if _air > 0.6 and bot.p.is_on_floor():
		_air = 0.0
		Input.action_release("step")
		bot.halt()


func _answer(a: AnswerPhase) -> void:
	_air = 0.0
	if _clear_waves():
		return
	if a.beat in ["next", "eye", "silence", "flood"]:
		Input.action_release("thread")
		_hold = 0.0
		bot.halt()
		return
	var i: int = mini(a.call_at, 2)
	var tool: ThreadTool = bot.p.thread
	match a.beat:
		"call":
			_hold = minf(_hold, 0.5)
			if tool.shade != null and is_instance_valid(tool.shade) and tool.shade.from_ring == a._beams[i] and tool.shade.left > 2.0:
				Input.action_release("thread")
				var start: Vector3 = a._beams[i].global_position
				if not tool.shade.holds(bot.p.global_position) and Geo.flat_distance(bot.p.global_position, start) > 0.9:
					_go(start, 0.4)
				else:
					_go(a.home(), 0.7)
			else:
				_thread(a._beams[i], a._shades[i])
		"ask":
			if mistake == "early":
				_thread(a._lines[i], a._harbour)
			else:
				_go(a.home(), 0.7)
				_hold = 0.0
		"open":
			if tool.link_from(a._lines[i].ring_id) == null:
				_thread(a._lines[i], a._harbour)
		"barred":
			if mistake == "barred":
				_thread(a._lines[i], a._harbour)
			elif a.t > 0.5 and fmod(a.t, 0.4) < 0.05:
				Input.action_press("step")
		"listen":
			bot.halt()
			if a.t > 2.5 and fmod(a.t, 0.5) < 0.05:
				Input.action_press("step")
