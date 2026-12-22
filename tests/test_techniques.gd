extends Node
## Heatstep, Sailskin and Shade, on a plain floor high over the Quay.

var bot: TestBot = TestBot.new()
var at: Vector3 = Vector3(0, 60, 0)


func _ready() -> void:
	add_child(bot)


func _begin(grants: Array) -> Solids:
	await bot.start("tech", ["Q_00"], Data.point("quay", "SPAWN"))
	for id: String in grants:
		SaveStore.state["claimed"].append(id)
		SaveStore.state["quests_done"].append(id)
	var s: Solids = Solids.new()
	App.world.add_child(s)
	s.block(at - Vector3.UP * 0.5, Vector3(30, 1, 30), Color.GRAY)
	await bot.frames(2)
	bot.p.place(at + Vector3.UP * 0.05, 0.0)
	await bot.frames(20)
	return s


func test_heatstep_lifts_four_metres_only_over_a_vent() -> String:
	for grant: bool in [true, false]:
		await _begin(["B_GB"] if grant else [])
		var u: Updraft = Updraft.make("heat")
		App.world.add_child(u)
		u.global_position = at
		await bot.tap("step")
		await bot.frames(14)
		await bot.tap("step")
		var top: float = 0.0
		for i: int in 120:
			await bot.frames(1)
			top = maxf(top, bot.p.global_position.y - at.y)
		bot.stop()
		if grant and (top < 4.0 or top > 5.6):
			return "lifted %.2f m" % top
		if not grant and top > 1.5:
			return "lifted without the technique"
	return ""


func test_glide_lasts_six_seconds_at_six_metres_a_second() -> String:
	for toggle: bool in [false, true]:
		await _begin(["B_GC"])
		Settings.set_value("glide_toggle", toggle)
		bot.p.place(at + Vector3(0, 30, -16), 0.0)
		await bot.frames(12)
		await bot.tap("step", 3)
		if not toggle:
			Input.action_press("step")
		await bot.frames(60)
		var from: Vector3 = bot.p.global_position
		await bot.frames(60)
		var went: float = Geo.flat_distance(from, bot.p.global_position)
		var sank: float = from.y - bot.p.global_position.y
		var time: float = 2.0
		while bot.p.state == Player.State.GLIDE and time < 9.0:
			await bot.frames(1)
			time += 1.0 / 60.0
		Input.action_release("step")
		bot.stop()
		if absf(went - 6.0) > 0.3 or absf(sank - 1.1) > 0.2 or absf(time - 6.0) > 0.4:
			return "toggle %s: %.2f m/s, sank %.2f, for %.2f s" % [toggle, went, sank, time]
	return ""


func test_wind_carries_and_refills() -> String:
	await _begin(["B_GC"])
	var u: Updraft = Updraft.make("wind", 40.0, 40.0)
	App.world.add_child(u)
	u.global_position = at
	bot.p.place(at + Vector3(0, 6, 0), 0.0)
	await bot.frames(6)
	Input.action_press("step")
	await bot.seconds(2.0)
	var up: float = bot.p.global_position.y - at.y
	var full: bool = bot.p.air.glide_left > 5.9
	Input.action_release("step")
	bot.stop()
	return "" if up > 9.0 and full else "rose to %.1f, %s" % [up, full]


func test_shade_lasts_ten_seconds() -> String:
	for grant: bool in [false, true]:
		await _begin(["B_GD"] if grant else [])
		var a: ThreadRing = ThreadRing.make("T_BEAM", "shade", ["T_MIRROR"])
		var b: ThreadRing = ThreadRing.make("T_MIRROR", "shade", ["T_BEAM"])
		for r: ThreadRing in [a, b]:
			r.needs_shade = true
			App.world.add_child(r)
		a.global_position = at + Vector3(0, 0, -1.5)
		b.global_position = at + Vector3(0, 0, -13)
		await bot.frames(4)
		await bot.tap("thread")
		await bot.seconds(0.5)
		var inside: bool = ShadeCorridor.covers(get_tree(), at + Vector3(0, 0, -7))
		var outside: bool = ShadeCorridor.covers(get_tree(), at + Vector3(5, 0, -7))
		await bot.seconds(9.0)
		var still: bool = ShadeCorridor.covers(get_tree(), at + Vector3(0, 0, -7))
		await bot.seconds(1.0)
		var gone: bool = not ShadeCorridor.covers(get_tree(), at + Vector3(0, 0, -7))
		bot.stop()
		if inside != grant or outside or still != grant or not gone:
			return "grant %s: inside %s outside %s at 9.5 s %s gone %s" % [grant, inside, outside, still, gone]
	return ""
