class_name LightPilot
extends RefCounted
## Plays the Inward Light through the real buttons and never touches the camera.

var bot: TestBot
var g: InwardLight
var lag: float = 0.0


func _init(b: TestBot, boss: InwardLight, reaction: float = 0.0) -> void:
	bot = b
	g = boss
	lag = reaction


func play(limit: float) -> float:
	var t: float = 0.0
	while t < limit and g.state != Boss.State.RELEASED and bot.p.state != Player.State.DOWN:
		await bot.frames(1)
		t += 1.0 / 60.0
		_think()
	bot.release()
	return g.fight_time


func _think() -> void:
	var p: Player = bot.p
	Input.action_release("dodge")
	if g.is_exposed():
		Input.action_release("thread")
		if g.time < lag:
			bot.halt()
		elif _round(g.clasp_point(), g.hit_radius() + 1.5):
			Input.action_press("strike")
		return
	Input.action_release("strike")
	if g.is_waiting_for_light():
		_answer(p)
		return
	Input.action_release("thread")
	if g._move == "claw":
		if g.time < lag:
			return
		_round(_hide(_other(g._last_screen)), 0.5)
	elif g._move == "scuttle" and g.state == Boss.State.TELL and g.time < 0.6 * g.slow(g.tune["scuttle_tell_s"]) + lag:
		bot.halt()
	elif g._move == "scuttle" and (g.state == Boss.State.TELL or g.time < 0.6):
		var side: Vector3 = g._aim.rotated(Vector3.UP, PI / 2.0)
		bot.steer(side if side.dot(Geo.flat(p.global_position - g.arena_centre)) >= -0.1 else -side)
	elif g._move == "glass" and g.time > 0.25 + lag:
		_round(_hide(_other(_near())), 0.5)
	else:
		_round(_hide(_near()), 0.35)


func _near() -> int:
	var best: int = -1
	for i: int in 4:
		if g.yard.standing[i] and (best < 0 or Geo.flat_distance(bot.p.global_position, g.yard.screen_at(i)) < Geo.flat_distance(bot.p.global_position, g.yard.screen_at(best))):
			best = i
	return best


func _other(not_this: int) -> int:
	for step: int in [1, 3, 2]:
		if g.yard.standing[(not_this + step) % 4]:
			return (not_this + step) % 4
	return not_this


func _hide(i: int) -> Vector3:
	return g.yard.at_angle(g.yard.ANGLES[i], float(g.tune["screen_out"]) + 1.5)


func _round(to: Vector3, near: float) -> bool:
	## Walks around the crab and the screens instead of into them.
	var p: Vector3 = bot.p.global_position
	var gap: Vector3 = Geo.flat(to - p)
	if gap.length() <= near:
		bot.halt()
		return true
	var here: float = g.deg_of(p)
	var out: float = Geo.flat_distance(p, g.arena_centre)
	var turn: float = wrapf(g.deg_of(to) - here, -180.0, 180.0)
	var hiding: bool = Geo.flat_distance(to, g.arena_centre) > 9.0
	var beside: float = absf(wrapf(here - g.yard.ANGLES[_near()], -180.0, 180.0))
	var aim: Vector3 = to
	if out >= 9.2 and not hiding and beside < 21.0:
		aim = g.yard.at_angle(here + (signf(turn) if turn != 0.0 else 1.0) * 18.0, 10.6)
	elif out >= 9.2 and hiding and absf(turn) > 26.0:
		aim = g.yard.at_angle(here + signf(turn) * 18.0, 11.0)
	elif out < 9.2 and hiding and beside > 21.0:
		aim = g.yard.at_angle(here, 11.0)
	elif out < 9.2 and hiding:
		aim = g.yard.at_angle(here - (signf(turn) if absf(turn) > 1.0 else 1.0) * 24.0, 6.6)
	elif absf(turn) > 22.0:
		aim = g.yard.at_angle(here + signf(turn) * 24.0, 5.6)
	bot.steer(Geo.flat(aim - p))
	return false


func _answer(p: Player) -> void:
	var dish: ThreadRing = g.yard.dishes[g._last_screen]
	var open: bool = g.yard.lamps[g._palm].shown == ShutterLamp.Sign.PALM
	var gap: Vector3 = Geo.flat(dish.global_position - p.global_position)
	if gap.length() > 2.2:
		bot.steer(gap)
	else:
		bot.halt()
	if not open or p.thread.link_from(dish.ring_id) != null or g._held < lag:
		Input.action_release("thread")
	elif Input.is_action_pressed("thread"):
		Input.action_release("thread")
	else:
		Input.action_press("thread")
