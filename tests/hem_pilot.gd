class_name HemPilot
extends RefCounted
## Plays Hem through the real buttons and never touches the camera. `lag` is the reaction time in seconds.

var bot: TestBot
var h: Hem
var lag: float = 0.0


func _init(b: TestBot, boss: Hem, reaction: float = 0.0) -> void:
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
	Input.action_release("step")
	if h.is_exposed():
		_attack(p)
		return
	Input.action_release("strike")
	var to: Vector3 = Geo.flat(h.global_position - p.global_position)
	if h.state == Boss.State.TELL and h._move == "wing":
		var left: float = h.tell_for("wing") - h.time
		bot.halt()
		if left < 0.12 and p.is_on_floor():
			Input.action_press("step")
		return
	if h.state == Boss.State.TELL:
		_bait(p)
		return
	if h._sparking >= 0.0:
		var gap: Vector3 = Geo.flat(h.needle_ring.global_position - p.global_position)
		if gap.length() > 2.6:
			bot.steer(gap)
		else:
			bot.halt()
			if p.thread.link_from("HEM_NEEDLE") == null and h._sparking > 0.4 + lag:
				if Input.is_action_pressed("thread"):
					Input.action_release("thread")
				else:
					Input.action_press("thread")
			else:
				Input.action_release("thread")
		return
	Input.action_release("thread")
	# Stay near the middle and wait.
	var home: Vector3 = Geo.flat(h.arena_centre - p.global_position)
	if home.length() > 4.0:
		bot.steer(home)
	elif to.length() < 3.0:
		bot.steer(-to)
	else:
		bot.halt()


func _bait(p: Player) -> void:
	var length: float = h.tell_for("stitch")
	if h.time < length * float(h.tune["stitch_lock"]) + 0.02 + lag * 0.3:
		var goal: Vector3 = Geo.flat(h.seam_at - p.global_position) if h.half == 1 else Vector3.ZERO
		if goal.length() > 0.9:
			bot.steer(goal)
		else:
			bot.halt()
	else:
		bot.steer(h._dir.rotated(Vector3.UP, PI / 2.0))
		if h.time > length - 0.14:
			Input.action_press("dodge")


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
