class_name BellramPilot
extends RefCounted
## Plays the Bellram through the real buttons and never touches the camera. `lag` is the reaction time in seconds.

var bot: TestBot
var b: Bellram
var lag: float = 0.0
var ties: int = 0


func _init(t: TestBot, boss: Bellram, reaction: float = 0.0) -> void:
	bot = t
	b = boss
	lag = reaction


func play(limit: float) -> float:
	var t: float = 0.0
	while t < limit and b.state != Boss.State.RELEASED and bot.p.state != Player.State.DOWN:
		await bot.frames(1)
		t += 1.0 / 60.0
		_think()
	bot.release()
	return b.fight_time


func _think() -> void:
	var p: Player = bot.p
	Input.action_release("dodge")
	Input.action_release("step")
	if b.is_exposed():
		Input.action_release("thread")
		_attack(p)
		return
	Input.action_release("strike")
	if b.state == Boss.State.TELL and b._move == "blare":
		_away(p, b.global_position, 6.0)
	elif b.state == Boss.State.TELL and b._move in ["charge", "hook"]:
		_bait(p)
	elif b._move in ["charge", "hook", "bounce"]:
		_leave_lane(p)
	elif b.half == 2 and b.stage.first.free and not b.stage.first.tied and b.opening_count % 2 == 1:
		_tie(p)
	else:
		_go(p, _wait_spot(), 0.8)


func _go(p: Player, at: Vector3, near: float) -> bool:
	var gap: Vector3 = Geo.flat(at - p.global_position)
	if gap.length() < near:
		bot.halt()
		return true
	bot.steer(gap)
	return false


func _away(p: Player, from: Vector3, keep: float) -> void:
	var off: Vector3 = Geo.flat(p.global_position - from)
	if off.length() > keep:
		bot.halt()
	elif Geo.flat(p.global_position - b.arena_centre).length() > 10.0:
		bot.steer(off.rotated(Vector3.UP, 1.3))
	else:
		bot.steer(off)


func _screen() -> WoolScreen:
	## The first screen once it is tied, otherwise the one in the wind.
	return b.stage.first if b.stage.first.ready_to_muffle() and (b.half == 2 or b.opening_count % 2 == 0) else b.stage.second


func _wait_spot() -> Vector3:
	return _screen().global_position + _screen().face() * 3.6


func _bait(p: Player) -> void:
	var length: float = b.tell_for("charge")
	var from: Vector3 = b._turn_at if b._move == "hook" else b.global_position
	if b.time < length * float(b.tune["aim_lock"]) + 0.03 + lag * 0.3:
		var line: Vector3 = Geo.flat(_screen().global_position - from)
		_go(p, from + line.normalized() * maxf(line.length() - 3.4, 1.0), 0.4)
	else:
		_leave_lane(p)


func _leave_lane(p: Player) -> void:
	var from: Vector3 = b._turn_at if b._move == "hook" and b.state == Boss.State.TELL else b.global_position
	var off: Vector3 = Geo.flat(p.global_position - from)
	var side: Vector3 = b._dir.rotated(Vector3.UP, PI / 2.0)
	var across: float = off.dot(side)
	if absf(across) > 2.6:
		bot.halt()
		return
	var way: Vector3 = side * (1.0 if across >= 0.0 else -1.0)
	if Geo.flat(p.global_position + way * 3.0 - b.arena_centre).length() > 11.5:
		way = -way
	bot.steer(way)
	if absf(across) < 1.6 and p.combat.dodge_charge >= 1.0 and (b.state == Boss.State.ACT or b.time > b.tell_for("charge") - 0.2):
		Input.action_press("dodge")


func _tie(p: Player) -> void:
	if not _go(p, b.stage.loose_ring.global_position, 2.0):
		Input.action_release("thread")
		return
	if Input.is_action_pressed("thread"):
		Input.action_release("thread")
		ties += 1
	else:
		Input.action_press("thread")


func _attack(p: Player) -> void:
	var gap: Vector3 = Geo.flat(b.clasp_point() - p.global_position)
	if b.time < lag:
		bot.halt()
	elif gap.length() - b.hit_radius() > 1.7:
		Input.action_release("strike")
		bot.steer(gap)
	else:
		bot.halt()
		Input.action_press("strike")
