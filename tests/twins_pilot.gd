class_name TwinsPilot
extends RefCounted
## Plays the Cinder Twins through the real buttons and never touches the camera. `lag` is the reaction time in seconds.

var bot: TestBot
var h: CinderTwins
var lag: float = 0.0
var _way: Vector3 = Vector3.ZERO


func _init(b: TestBot, boss: CinderTwins, reaction: float = 0.0) -> void:
	bot = b
	h = boss
	lag = reaction


func play(limit: float) -> float:
	var t: float = 0.0
	while t < limit and h.state != Boss.State.RELEASED and bot.p.state != Player.State.DOWN:
		await bot.frames(1)
		t += 1.0 / 60.0
		_think()
	bot.release()
	return h.fight_time


func _think() -> void:
	var p: Player = bot.p
	Input.action_release("dodge")
	if h._move != "thump" or not p.is_on_floor():
		Input.action_release("step")
	if h.is_exposed():
		Input.action_release("thread")
		_attack(p)
		return
	Input.action_release("strike")
	match h._move:
		"spring": _leave_rings(p)
		"cross": _leave_lanes(p)
		"thump": _jump_wave(p)
		"vent": _link(p)
		_:
			Input.action_release("thread")
			_drift(p)


func _drift(p: Player) -> void:
	var home: Vector3 = Geo.flat(h.arena_centre - p.global_position)
	if home.length() > 3.0:
		bot.steer(home)
	else:
		bot.halt()


func _leave_rings(p: Player) -> void:
	## Wait until the rings stop moving, then walk out of both.
	if h.state == Boss.State.TELL and h.time < h.tell_length() * float(h.tune["aim_lock"]) + 0.03 + lag:
		_way = Vector3.ZERO
		bot.halt()
		return
	if _way == Vector3.ZERO:
		var a: Vector3 = Geo.flat(h._marks[0].global_position)
		var b: Vector3 = Geo.flat(h._marks[1].global_position)
		_way = (b - a).normalized().rotated(Vector3.UP, PI / 2.0)
		if _way.dot(Geo.flat(h.arena_centre - p.global_position)) < 0.0:
			_way = -_way
		if h.state == Boss.State.TELL:
			bot.steer(_way)
			Input.action_press("dodge")
	var near: float = minf(Geo.flat_distance(p.global_position, h._marks[0].global_position), Geo.flat_distance(p.global_position, h._marks[1].global_position))
	if near < float(h.tune["land_r"]) + 0.6:
		bot.steer(_way)
	else:
		bot.halt()


func _leave_lanes(p: Player) -> void:
	if h.state == Boss.State.TELL and h.time < h.tell_length() * float(h.tune["aim_lock"]) + 0.03 + lag:
		_way = Vector3.ZERO
		bot.halt()
		return
	if _way == Vector3.ZERO:
		# Between the two directions, away from both lines.
		_way = (h._dir(0) + h._dir(1))
		_way = (_way if _way.length() > 0.5 else h._dir(0).rotated(Vector3.UP, PI / 2.0)).normalized()
		if h.state == Boss.State.TELL:
			bot.steer(_way)
			Input.action_press("dodge")
	bot.steer(_way)


func _jump_wave(p: Player) -> void:
	bot.halt()
	if h.state != Boss.State.ACT:
		return
	var gap: float = Geo.flat_distance(p.global_position, h._to[0]) - float(h.tune["wave_speed"]) * h.time
	if gap > 0.0 and gap < 1.9:
		Input.action_press("step")


func _link(p: Player) -> void:
	var ring: ThreadRing = h._vents[0]
	if Geo.flat_distance(h._vents[1].global_position, p.global_position) < Geo.flat_distance(ring.global_position, p.global_position):
		ring = h._vents[1]
	var gap: Vector3 = Geo.flat(ring.global_position - p.global_position)
	if gap.length() > 2.6:
		bot.steer(gap)
		return
	bot.halt()
	if p.thread.link_from(ring.ring_id) == null and h._venting > 0.3 + lag:
		if Input.is_action_pressed("thread"):
			Input.action_release("thread")
		else:
			Input.action_press("thread")
	else:
		Input.action_release("thread")


func _attack(p: Player) -> void:
	var gap: Vector3 = Geo.flat(h.clasp_point() - p.global_position)
	if h.time < lag:
		bot.halt()
	elif gap.length() - h.hit_radius() > 1.9:
		Input.action_release("strike")
		bot.steer(gap)
	else:
		bot.halt()
		Input.action_press("strike")
