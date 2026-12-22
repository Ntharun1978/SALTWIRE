extends Node
## Every row of the travel table in section 08.

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _begin(at: Vector3 = Data.point("rainroot", "POST_A0") + Vector3(-2, 0, -2)) -> void:
	await bot.start("travel", ["Q_00"], at)
	QuestBook.add_post("POST_A0")
	await bot.frames(int(60 * 5.2))


func _wait() -> void:
	for i: int in 600:
		await bot.frames(1)
		if not Travel.moving:
			return


func test_a_normal_trip() -> String:
	await _begin()
	bot.p.combat.health = 40.0
	bot.p.combat.flasks = 0
	QuestBook.track("S_A2")
	if not await Travel.go_to_post("POST_H0"):
		return "travel was refused: " + Travel.blocked_reason("POST_H0")
	await bot.frames(5)
	var near: bool = Geo.flat_distance(bot.p.global_position, Travel.pad("POST_H0")) < 3.0
	var boat: bool = App.world.skiff.global_position.distance_to(App.world.regions["H"].berth()["pos"]) < 1.0
	var full: bool = bot.p.health == 100.0 and bot.p.flasks == 3
	var safe: bool = bot.p.combat.protection > 2.0
	var tracked: bool = QuestBook.tracked() == "S_A2"
	bot.stop()
	return "" if near and boat and full and safe and tracked else "near %s boat %s full %s protected %s tracked %s" % [near, boat, full, safe, tracked]


func test_unstamped_and_busy_states() -> String:
	await _begin()
	if Travel.blocked_reason("POST_A1") != "travel_unstamped":
		return "an unstamped post was offered"
	bot.p.set_state(Player.State.SWIM)
	if Travel.blocked_reason("POST_H0") != "travel_ground":
		return "swimming did not block"
	bot.p.set_state(Player.State.AIR)
	if Travel.blocked_reason("POST_H0") != "travel_ground":
		return "falling did not block"
	App.world.skiff.board()
	if Travel.blocked_reason("POST_H0") != "travel_ground":
		return "sailing did not block"
	bot.p.place(Data.point("rainroot", "POST_A0") + Vector3(-2, 0.1, -2), 0.0)
	await bot.frames(20)
	Dialogue.request("SA1_START")
	await bot.frames(3)
	var talk: String = Travel.blocked_reason("POST_H0")
	bot.stop()
	return "" if talk == "travel_talk" else "talking gave '%s'" % talk


func test_pursuit_needs_five_safe_seconds() -> String:
	await _begin()
	var c: Creature = App.world.fights.add_creature("nipper", bot.p.global_position + Vector3(4, 0, 0))
	await bot.seconds(0.6)
	if Travel.blocked_reason("POST_H0") != "travel_pursuit":
		return "pursuit did not block (%s)" % Travel.blocked_reason("POST_H0")
	c.queue_free()
	await bot.seconds(4.5)
	if Travel.blocked_reason("POST_H0") != "travel_pursuit":
		return "travel opened before 5 s"
	await bot.seconds(0.8)
	var free: String = Travel.blocked_reason("POST_H0")
	bot.stop()
	return "" if free == "" else "still blocked: " + free


func test_boss_blocks_and_duplicate_confirms_are_ignored() -> String:
	await _begin()
	App.world.fights.begin_boss(App.world.regions["A"].hem)
	if Travel.blocked_reason("POST_H0") != "travel_boss":
		return "a boss fight did not block"
	App.world.fights.leave()
	bot.p.place(Data.point("rainroot", "POST_A0") + Vector3(-2, 0.1, -2), 0.0)
	await bot.seconds(5.4)
	Travel.go_to_post("POST_H0")
	var second: bool = await Travel.go_to_post("POST_H0")
	await _wait()
	bot.stop()
	return "" if not second else "a second confirm started a second trip"


func test_failed_load_restores_the_origin() -> String:
	await _begin()
	bot.p.combat.health = 55.0
	bot.p.combat.flasks = 1
	var from: Vector3 = bot.p.global_position
	Travel.fail_next_load = true
	var ok: bool = await Travel.go_to_post("POST_H0")
	await bot.frames(3)
	var back: bool = from.distance_to(bot.p.global_position) < 0.5 and bot.p.health == 55.0 and bot.p.flasks == 1 and QuestBook.has_post("POST_H0")
	bot.stop()
	return "" if not ok and back else "origin not restored"


func test_unsafe_arrival_falls_back() -> String:
	await _begin()
	QuestBook.add_post("POST_A1")
	var wall: Solids = Solids.new()
	App.world.add_child(wall)
	wall.block(Travel.landing_spot("POST_A1") + Vector3.UP * 1.2, Vector3(1.6, 1.4, 1.6), Color.GRAY, 0.0, false)
	await bot.frames(3)
	var ok: bool = await Travel.go_to_post("POST_A1")
	await bot.frames(3)
	var near: bool = Geo.flat_distance(bot.p.global_position, Travel.pad("POST_A0")) < 3.0
	bot.stop()
	return "" if ok and near else "did not fall back to the dock post"


func test_travel_retracts_an_empty_bridge() -> String:
	await bot.start("travel", ["Q_00"], Data.point("quay", "CANAL_RING_E") + Vector3(1.5, 0, 0), PI / 2.0)
	QuestBook.add_post("POST_A0")
	await bot.tap("thread")
	await bot.seconds(5.2)
	if bot.p.thread.bridge == null:
		return "no bridge to begin with"
	await Travel.go_to_post("POST_A0")
	await bot.frames(3)
	var gone: bool = bot.p.thread.bridge == null
	bot.stop()
	return "" if gone else "the empty bridge stayed"


func test_boat_is_never_lost() -> String:
	## Land on a beach, walk away, call the skiff from another shore, and turn back at the fog.
	await bot.start("travel", ["Q_00"], Terrain.site("BEACH"))
	await bot.seconds(1.4)
	var shore: Vector3 = bot.p.global_position
	App.world.skiff.moor(shore + Vector3(90, 0, 60), 0.0)
	await bot.frames(3)
	if bot.p.interactor.label() != Data.text("step_call"):
		return "no Call prompt on the beach (%s)" % bot.p.interactor.label()
	await bot.tap("step")
	await bot.frames(3)
	if Geo.flat_distance(App.world.skiff.global_position, shore) > 13.0:
		return "the skiff did not come"
	App.world.skiff.board()
	App.world.skiff.moor(Geo.to_world(-300, -600, 0), 0.0)
	App.world.skiff.board()
	var start: Vector3 = App.world.skiff.global_position
	for i: int in 60 * 14:
		bot.steer(Vector3(0, 0, 1))
		Input.action_press("strike")
		await bot.frames(1)
	var out: float = App.world.skiff.global_position.z - start.z
	bot.stop()
	return "" if out < 60.0 else "sailed %.0f m into the fog" % out
