class_name RayPilot
extends RefCounted
## Plays the Chorus Ray through the real buttons and never touches the camera. `lag` is the reaction time in seconds.

var bot: TestBot
var r: ChorusRay
var lag: float = 0.0
var links: int = 0


func _init(t: TestBot, boss: ChorusRay, reaction: float = 0.0) -> void:
	bot = t
	r = boss
	lag = reaction


func play(limit: float) -> float:
	var t: float = 0.0
	while t < limit and r.state != Boss.State.RELEASED and bot.p.state != Player.State.DOWN:
		await bot.frames(1)
		t += 1.0 / 60.0
		_think()
	bot.release()
	return r.fight_time


func _think() -> void:
	var p: Player = bot.p
	Input.action_release("dodge")
	Input.action_release("step")
	if r.is_exposed():
		Input.action_release("thread")
		_attack(p)
		return
	Input.action_release("strike")
	if r._signal >= 0.0:
		_link(p)
		return
	Input.action_release("thread")
	if r._move == "wave":
		_pass_wave(p)
	elif r._move == "dive":
		_leave_fan(p)
	elif r._move == "kites" and _live_spot(p) != null:
		_away(p, _live_spot(p))
	else:
		_go(p, r.arena_centre + _flat(p).limit_length(6.0), 0.8)


func _flat(p: Player) -> Vector3:
	return Geo.flat(p.global_position - r.arena_centre)


func _go(p: Player, at: Vector3, near: float) -> bool:
	var gap: Vector3 = Geo.flat(at - p.global_position)
	if gap.length() < near:
		bot.halt()
		return true
	bot.steer(gap)
	return false


func _live_spot(p: Player) -> Variant:
	for i: int in 4:
		var s: Variant = r._drops.spot(i)
		if s != null and Geo.flat_distance(s, p.global_position) < float(r.tune["kite_r"]) + 0.7:
			return s
	return null


func _away(p: Player, from: Vector3) -> void:
	var off: Vector3 = Geo.flat(p.global_position - from)
	if off.length() < 0.3:
		off = Vector3.RIGHT
	bot.steer(off if _flat(p).length() < 10.0 else off - _flat(p).normalized() * 2.0)


func _leave_fan(p: Player) -> void:
	var length: float = r.tell_for("dive")
	if r.state == Boss.State.TELL and r.time < length * float(r.tune["aim_lock"]) + 0.03 + lag * 0.3:
		bot.halt()
		return
	var off: Vector3 = Geo.flat(p.global_position - r._apex)
	var side: Vector3 = r._dir.rotated(Vector3.UP, PI / 2.0)
	var across: float = off.dot(side)
	var wide: float = off.dot(r._dir) * tan(deg_to_rad(float(r.tune["fan_to_deg"]) + 2.0)) + 0.5
	if absf(across) > wide:
		bot.halt()
		return
	bot.steer(side * (1.0 if across >= 0.0 else -1.0))
	if r.time > length - 0.25 and p.combat.dodge_charge >= 1.0:
		Input.action_press("dodge")


func _pass_wave(p: Player) -> void:
	## Runs for the break in the wave. Jumps if the wave gets there first.
	var w: RayWave = r._wave
	if r.time < lag and r.state == Boss.State.TELL:
		bot.halt()
		return
	_go(p, r.arena_centre + w.gap_dir() * clampf(_flat(p).length(), 4.0, 9.0), 0.8)
	var gap: float = _flat(p).length() - w.radius
	if r.state == Boss.State.ACT and gap < 1.6 and gap > 0.0 and not w.in_gap(p.global_position) and p.is_on_floor():
		Input.action_press("step")


func _link(p: Player) -> void:
	if not _go(p, r.tail_ring.global_position, 2.2):
		Input.action_release("thread")
		return
	if r._signal < 0.4 + lag or p.thread.link_from("RAY_TAIL") != null:
		Input.action_release("thread")
	elif Input.is_action_pressed("thread"):
		Input.action_release("thread")
		links += 1
	else:
		Input.action_press("thread")


func _attack(p: Player) -> void:
	var gap: Vector3 = Geo.flat(r.clasp_point() - p.global_position)
	if r.time < lag:
		bot.halt()
	elif gap.length() - r.hit_radius() > 1.7:
		Input.action_release("strike")
		bot.steer(gap)
	else:
		bot.halt()
		Input.action_press("strike")
