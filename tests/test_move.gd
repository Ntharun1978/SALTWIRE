extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _speed_at(tilt: float, settle: float) -> float:
	## The open terrace in front of the post office, running south.
	bot.p.place(Data.point("quay", "SPAWN") + Vector3(0, 0.05, 2), 0.0)
	await bot.frames(10)
	Input.action_press("move_right", tilt)
	await bot.seconds(settle)
	var a: Vector3 = bot.p.global_position
	await bot.frames(30)
	var v: float = Geo.flat_distance(a, bot.p.global_position) / 0.5
	bot.release()
	return v


func test_walk_run_sprint_speeds() -> String:
	await bot.start("move", ["Q_00"])
	Settings.set_value("auto_centre", false)
	for want: Array in [[0.4, "walk", 0.5], [0.8, "run", 0.5], [1.0, "sprint", 0.9]]:
		var v: float = await _speed_at(want[0], want[2])
		var goal: float = Data.tune("move", want[1])
		if absf(v - goal) / goal > 0.03:
			return "%s is %.2f, not %.2f" % [want[1], v, goal]
	bot.stop()
	return ""


func test_jump_apex_and_grace() -> String:
	await bot.start("move", ["Q_00"], Data.point("quay", "SPAWN"))
	var y0: float = bot.p.global_position.y
	var top: float = y0
	Input.action_press("step")
	for i: int in 60:
		await bot.frames(1)
		top = maxf(top, bot.p.global_position.y)
	bot.release()
	if absf(top - y0 - float(Data.tune("move", "jump_apex"))) > 0.05:
		return "apex is %.3f" % (top - y0)
	# Late jump: step off a ledge, then press inside and outside the grace time.
	for late: Array in [[0.08, true], [0.24, false]]:
		bot.p.place(bot.p.global_position + Vector3.UP * 6.0, 0.0)
		bot.p.mover._coyote = float(Data.tune("move", "coyote_s"))
		bot.p.set_state(Player.State.AIR)
		await bot.seconds(late[0])
		await bot.tap("step", 1)
		var rose: bool = bot.p.velocity.y > 2.0
		if rose != late[1]:
			return "jump %.2f s after the ledge: %s" % [late[0], rose]
		await bot.seconds(1.2)
	bot.stop()
	return ""


func test_slope_limit() -> String:
	await bot.start("move", ["Q_00"])
	var ramp: Solids = Solids.new()
	App.world.add_child(ramp)
	var o: Vector3 = Vector3(0, 60, 0)
	ramp.block(o - Vector3.UP * 0.5, Vector3(60, 1, 20), Color.GRAY, 0.0, false)
	var result: Dictionary = {}
	for deg: float in [40.0, 45.0]:
		var side: float = -1.0 if deg < 42.0 else 1.0
		var foot: Vector3 = o + Vector3(side * 8, 0, 0)
		ramp.plank(foot, foot + Vector3(side * cos(deg_to_rad(deg)), sin(deg_to_rad(deg)), 0) * 9.0, 6.0, Color.GRAY)
		await bot.frames(3)
		bot.p.place(o + Vector3(side * 5, 0.1, 0), 0.0)
		await bot.frames(10)
		for i: int in 150:
			bot.steer(Vector3(side, 0, 0))
			await bot.frames(1)
		result[deg] = bot.p.global_position.y - o.y
		bot.release()
	bot.stop()
	if result[40.0] < 3.0:
		return "40 degrees was not walkable (%.2f)" % result[40.0]
	return "" if result[45.0] < 1.0 else "45 degrees was walkable (%.2f)" % result[45.0]


func test_mantle_limit() -> String:
	await bot.start("move", ["Q_00"])
	var pad: Solids = Solids.new()
	App.world.add_child(pad)
	var o: Vector3 = Vector3(0, 60, 0)
	pad.block(o - Vector3.UP * 0.5, Vector3(60, 1, 20), Color.GRAY, 0.0, false)
	var heights: Dictionary = {}
	for h: float in [1.55, 3.2]:
		var side: float = -1.0 if h < 2.0 else 1.0
		pad.block(o + Vector3(side * 12, h / 2.0, 0), Vector3(8, h, 8), Color.GRAY)
		await bot.frames(3)
		bot.p.place(o + Vector3(side * 6, 0.1, 0), 0.0)
		await bot.frames(10)
		for i: int in 150:
			bot.steer(Vector3(side, 0, 0))
			if i == 60:
				Input.action_press("step")
			if i == 63:
				Input.action_release("step")
			await bot.frames(1)
		heights[h] = bot.p.global_position.y - o.y
		bot.release()
	bot.stop()
	if absf(heights[1.55] - 1.55) > 0.1:
		return "a 1.55 m rim was not climbed (%.2f)" % heights[1.55]
	return "" if heights[3.2] < 0.2 else "a 3.2 m wall was climbed"


func test_swim_and_get_out() -> String:
	await bot.start("move", ["Q_00"], Data.point("quay", "CANAL_RING_E"))
	if not await bot.walk_to(Data.origin("quay") + Geo.to_world(-19, 4, 0), 1.5):
		return "never reached the water"
	await bot.frames(60)
	if bot.p.state != Player.State.SWIM:
		return "not swimming (state %d at %s)" % [bot.p.state, bot.p.global_position]
	Input.action_press("move_down")
	await bot.seconds(0.8)
	var a: Vector3 = bot.p.global_position
	await bot.frames(30)
	var v: float = Geo.flat_distance(a, bot.p.global_position) / 0.5
	bot.release()
	if absf(v - 3.0) > 0.12:
		return "swims at %.2f" % v
	if not await bot.walk_to(Data.origin("quay") + Geo.to_world(-15.9, 4, 0), 0.8):
		return "could not swim to the ladder"
	if not await bot.climb_up():
		return "could not climb out"
	var ok: bool = bot.p.global_position.y > 1.9
	bot.stop()
	return "" if ok else "ended at %.1f m" % bot.p.global_position.y
