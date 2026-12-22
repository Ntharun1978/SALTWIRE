class_name MotherPilot
extends RefCounted
## Plays Glassmother through the real buttons and never touches the camera. `lag` is the reaction time in seconds.

var bot: TestBot
var h: Glassmother
var lag: float = 0.0
var _way: Vector3 = Vector3.ZERO
var _was: String = ""


func _init(b: TestBot, boss: Glassmother, reaction: float = 0.0) -> void:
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
	if h.is_exposed():
		Input.action_release("thread")
		_attack(p)
		return
	Input.action_release("strike")
	if h._move != _was:
		_was = h._move
		_way = Vector3.ZERO
	match h._move:
		"fan": _hide(p)
		"gobs": _leave(p, h._spots.size())
		"slam": _leave(p, 1)
		"rest": _link(p)
		_: _go(p, _cover(p), 0.8)


func _cover(p: Player) -> Vector3:
	## The far side of the nearest standing baffle.
	var best: Vector3 = Vector3.INF
	for i: int in 4:
		if not h.ground._up[i]:
			continue
		var b: Vector3 = h.ground.baffles[i].global_position
		var spot: Vector3 = b + Geo.flat(b - h.global_position).normalized() * 1.5
		if best == Vector3.INF or Geo.flat_distance(spot, p.global_position) < Geo.flat_distance(best, p.global_position):
			best = spot
	return best


func _go(p: Player, goal: Vector3, near: float) -> bool:
	## Walks round a baffle that stands in the way.
	if Geo.flat_distance(goal, p.global_position) < near:
		bot.halt()
		return true
	for i: int in 4:
		var b: AnimatableBody3D = h.ground.baffles[i]
		if b.position.y < -2.5:
			continue
		var side: Vector3 = b.global_basis.z * (float(h.tune["baffle_w"]) * 0.5 + 0.8)
		var a: Vector2 = Vector2(p.global_position.x, p.global_position.z)
		var g: Vector2 = Vector2(goal.x, goal.z)
		var u: Vector3 = b.global_position - side
		var v: Vector3 = b.global_position + side
		if Geometry2D.segment_intersects_segment(a, g, Vector2(u.x, u.z), Vector2(v.x, v.z)) != null:
			var u_way: float = Geo.flat_distance(u, p.global_position) + Geo.flat_distance(u, goal)
			var v_way: float = Geo.flat_distance(v, p.global_position) + Geo.flat_distance(v, goal)
			var corner: Vector3 = b.global_position + side * (1.35 if v_way < u_way else -1.35)
			bot.steer(corner - p.global_position)
			return false
	bot.steer(goal - p.global_position)
	return false


func _hide(p: Player) -> void:
	if h.state == Boss.State.TELL and h.time < lag:
		bot.halt()
		return
	_go(p, _cover(p), 0.5)


func _leave(p: Player, count: int) -> void:
	## Out of the circles, by the shortest open way.
	if h.state != Boss.State.TELL and h._move == "slam":
		bot.halt()
		return
	if h.state == Boss.State.TELL and h.time < h.tell_length() * (float(h.tune["aim_lock"]) if h._move == "slam" else 0.1) + 0.03 + lag:
		bot.halt()
		return
	if _way == Vector3.ZERO:
		for far: float in [2.6, 3.4, 4.4, 6.0]:
			for i: int in 16:
				var to: Vector3 = p.global_position + Geo.yaw_dir(TAU * i / 16.0) * far
				if _way == Vector3.ZERO and _is_free(to, count):
					_way = to
	if _way != Vector3.ZERO:
		_go(p, _way, 0.4)


func _is_free(at: Vector3, count: int) -> bool:
	for i: int in count:
		if Geo.flat_distance(at, h._spots[i].global_position) < float(h.tune["gob_r"]) + 0.6:
			return false
	for b: AnimatableBody3D in h.ground.baffles:
		if Geo.flat_distance(at, b.global_position) < 2.4:
			return false
	return Geo.flat_distance(at, h.arena_centre) < 13.5


func _link(p: Player) -> void:
	var best: int = -1
	for i: int in 4:
		if h.ground.is_hot(i) and (best < 0 or Geo.flat_distance(h.ground.panels[i].global_position, p.global_position) < Geo.flat_distance(h.ground.panels[best].global_position, p.global_position)):
			best = i
	if best < 0 or h.time < lag:
		bot.halt()
		return
	var ring: ThreadRing = h.ground.panels[best]
	if not _go(p, ring.global_position, 2.6):
		Input.action_release("thread")
		return
	if p.thread.link_from(ring.ring_id) == null:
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
		_go(p, h.clasp_point(), 0.5)
	else:
		bot.halt()
		Input.action_press("strike")
