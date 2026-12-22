class_name EelPilot
extends RefCounted
## Plays the Locksmith Eel through the real buttons and never touches the camera.

var bot: TestBot
var e: LocksmithEel
var lag: float = 0.0
var _taps: int = 0


func _init(b: TestBot, boss: LocksmithEel, reaction: float = 0.0) -> void:
	bot = b
	e = boss
	lag = reaction


func play(limit: float) -> float:
	var t: float = 0.0
	while t < limit and e.state != Boss.State.RELEASED and bot.p.state != Player.State.DOWN:
		await bot.frames(1)
		t += 1.0 / 60.0
		_think()
	bot.release()
	return e.fight_time


func _go(to: Vector3, near: float) -> bool:
	var gap: Vector3 = Geo.flat(to - bot.p.global_position)
	if gap.length() > near:
		bot.steer(gap)
		return false
	bot.halt()
	return true


func _home() -> Vector3:
	return e.region.platform(e.course.platform_at(bot.p.global_position))


func _think() -> void:
	var p: Player = bot.p
	Input.action_release("dodge")
	Input.action_release("step")
	if e.is_exposed():
		Input.action_release("thread")
		if e.time < lag:
			bot.halt()
		elif _go(e.clasp_point(), e.hit_radius() + 1.7):
			Input.action_press("strike")
		return
	Input.action_release("strike")
	if e.is_sparking():
		_answer(p)
		return
	Input.action_release("thread")
	match e._move:
		"breach":
			if e.state == Boss.State.TELL and e.time < e.tell_for("breach") * float(e.tune["breach_lock"]) + lag:
				# Draw the lane to the far edge, then leave it sideways.
				var away: Vector3 = Geo.flat(_home() - e._from).normalized()
				_go(_home() + away * 3.8, 0.5)
			else:
				bot.steer(e._dir.rotated(Vector3.UP, PI / 2.0 if e._dir.rotated(Vector3.UP, PI / 2.0).dot(_home() - p.global_position) > 0.0 else -PI / 2.0))
				if e.state == Boss.State.TELL and e.time > e.tell_for("breach") - 0.12:
					Input.action_press("dodge")
		"tail", "chord":
			var dangers: Array = [e._tail_spot] if e._move == "tail" else e.chord.spots
			var r: float = float(e.tune["tail_r" if e._move == "tail" else "chord_r"]) + 0.8
			if e._move == "chord" or e.time > 0.6 * e.slow(e.tune["tail_tell_s"]):
				_leave(dangers, r)
			else:
				bot.halt()
		_: _go(_home(), 1.0)


func _leave(dangers: Array, r: float) -> void:
	## Runs to the closest dry spot that no circle covers.
	var p: Vector3 = bot.p.global_position
	var best: Vector3 = p
	var cost: float = INF
	for i: int in 33:
		var at: Vector3 = p if i == 32 else _home() + Geo.to_world(cos(i * 0.785), sin(i * 0.785)) * (1.1 + 1.1 * int(i / 8.0))
		if dangers.all(func(d: Vector3) -> bool: return Geo.flat_distance(d, at) > r) and Geo.flat_distance(at, p) < cost:
			cost = Geo.flat_distance(at, p)
			best = at
	_go(best, 0.3)


func _answer(p: Player) -> void:
	## Knock, wait with the Thread away, then link from the key to the palm.
	var props: EelProps = e.props
	var post: Vector3 = props.knocks[e.course.platform_at(p.global_position)].global_position
	if props.lamp.shown != ShutterLamp.Sign.PALM:
		Input.action_release("thread")
		if props.lamp.waiting:
			_go(props.key_ring.global_position, 2.4)
		elif _go(post, 1.3):
			_taps += 1
			if _taps % 6 == 0:
				Input.action_press("step")
		return
	if _go(props.key_ring.global_position, 2.4) and p.thread.link_from("EEL_KEY") == null:
		if Input.is_action_pressed("thread"):
			Input.action_release("thread")
		else:
			Input.action_press("thread")
	else:
		Input.action_release("thread")
