class_name ClerkPilot
extends RefCounted
## Plays the Root Clerk through the real buttons and never moves the camera.

var bot: TestBot
var c: RootClerk
var lag: float = 0.0
var _hold: float = 0.0
var _spin: float = 0.0


func _init(b: TestBot, boss: RootClerk, reaction: float = 0.0) -> void:
	bot = b
	c = boss
	lag = reaction


func play(limit: float) -> float:
	var t: float = 0.0
	while t < limit and c.state != Boss.State.RELEASED and bot.p.state != Player.State.DOWN:
		await bot.frames(1)
		t += 1.0 / 60.0
		_think()
	bot.release()
	return c.fight_time


func _think() -> void:
	var p: Player = bot.p
	Input.action_release("dodge")
	Input.action_release("step")
	if c.is_exposed():
		_attack(p)
		return
	Input.action_release("strike")
	if c.charged >= 0:
		_link(p)
		return
	Input.action_release("thread")
	_hold = 0.0
	if c._move == "wave" and c.state == Boss.State.ACT:
		bot.halt()
		var gap: float = Geo.flat_distance(p.global_position, c.global_position) - c.time * float(c.tune["ring_speed"])
		if gap < 1.9 and gap > 0.0:
			Input.action_press("step")
		return
	if c._move in ["stamp", "stamp_jet", "double"]:
		_leave_circle(p)
		return
	var goal: Vector3 = Geo.flat(_near_jet(p) - p.global_position)
	if goal.length() > 0.6:
		bot.steer(goal)
	else:
		bot.halt()


func _near_jet(p: Player) -> Vector3:
	var best: Vector3 = c.jet_point(0)
	for i: int in 3:
		if c.jet_point(i).distance_to(p.global_position) < best.distance_to(p.global_position):
			best = c.jet_point(i)
	return best


func _leave_circle(p: Player) -> void:
	var length: float = c.tell_for("stamp")
	var t: float = c.time
	var second: bool = c._move == "double" and c.state == Boss.State.ACT and c._spots.size() > 1
	if second:
		t -= float(c.tune["stamp_act_s"])
	if (c.state == Boss.State.TELL or second) and t < length * float(c.tune["stamp_lock"]) + 0.03 + lag * 0.3:
		bot.halt()
		return
	var away: Vector3 = Geo.flat(p.global_position - c._spots.back())
	var side: Vector3 = Geo.flat(p.global_position - c.arena_centre).rotated(Vector3.UP, PI / 2.0)
	if away.length() < 4.0:
		bot.steer(away if away.length() > 0.8 else side)
		if t > length * 0.8 and p.combat.dodge_charge >= 1.0 and away.length() < 2.4:
			Input.action_press("dodge")
	else:
		bot.halt()


func _link(p: Player) -> void:
	var source: ThreadRing = c.sources[c.symbol]
	var gap: Vector3 = Geo.flat(source.global_position - p.global_position)
	if gap.length() > 3.0:
		bot.steer(gap)
		return
	bot.halt()
	if c._charge < 0.3 + lag or p.thread.link_from(source.ring_id) != null:
		Input.action_release("thread")
		_hold = 0.0
		return
	# Hold to preview, drag until the matching drain is chosen, then let go.
	Input.action_press("thread")
	_hold += 1.0 / 60.0
	if _hold > 0.4:
		if p.thread.target == c.drains[c.symbol]:
			Input.action_release("thread")
			_hold = 0.0
		else:
			Look.add(Vector2(4, 0))


func _attack(p: Player) -> void:
	var gap: Vector3 = Geo.flat(c.clasp_point() - p.global_position)
	if gap.length() - c.hit_radius() > 1.9:
		Input.action_release("strike")
		bot.steer(gap)
	else:
		bot.halt()
		Input.action_press("strike")
