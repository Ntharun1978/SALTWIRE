extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)
	bot.regions = ["H", "C"]
	bot.up_to = 5


func _fight(lag: float, limit: float) -> Dictionary:
	await bot.start("ray", ["Q_00", "Q_C1", "B_MC", "Q_C2"], Data.point("fold", "GC_PAD"), deg_to_rad(-130))
	SaveStore.state["scenes_heard"].append_array(["C1_ARRIVE", "C2_SCARF"])
	await bot.walk_to(Data.point("fold", "GC_ARENA"), 8.0)
	var r: ChorusRay = App.world.regions["C"].bowl.ray
	if App.world.boss != r:
		bot.stop()
		return {"why": "the fight did not start"}
	var hurt: Array = [0.0]
	var note: Callable = func(a: float) -> void: hurt[0] += a
	Events.player_hurt.connect(note)
	var watch: ViewWatch = ViewWatch.new()
	add_child(watch)
	var pilot: RayPilot = RayPilot.new(bot, r, lag)
	var time: float = await pilot.play(limit)
	Events.player_hurt.disconnect(note)
	var view: String = watch.worst_in_a_fight()
	watch.queue_free()
	print("  Chorus Ray, reaction %.2f s: %.1f s, %d openings, %.0f damage taken, %d links" % [lag, time, r.opening_count, hurt[0], pilot.links])
	var out: Dictionary = {"why": view, "time": time, "hurt": hurt[0]}
	if not QuestBook.is_done("B_GC"):
		out["why"] = "not won in %.0f s, health %.0f, half %d, state %d %s" % [time, r.health, r.half, r.state, r._move]
	return out


func test_ray_perfect_fight_lasts_two_minutes() -> String:
	var r: Dictionary = await _fight(0.0, 300.0)
	if r["why"] != "":
		bot.stop()
		return r["why"]
	# Someone has to read the closing words before the world goes on.
	for i: int in 30:
		await bot.seconds(1.0)
		await bot.talk()
		if App.world.regions["C"].restored:
			break
	var restored: bool = App.world.regions["C"].restored
	bot.stop()
	if not restored:
		return "the kites did not become weather vanes"
	return "" if r["time"] >= 120.0 and r["time"] <= 210.0 else "a perfect fight took %.1f s" % r["time"]


func test_ray_can_be_won_with_slow_hands() -> String:
	var r: Dictionary = await _fight(0.35, 400.0)
	bot.stop()
	return r["why"]
