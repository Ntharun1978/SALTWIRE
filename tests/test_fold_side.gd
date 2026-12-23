extends Node
## Nim's flags, the hat, the finds, the wind, the camps and the shortcut on The Fold.

var bot: TestBot = TestBot.new()
var route: FoldRoute


func _ready() -> void:
	add_child(bot)
	bot.regions = ["H", "C"]
	bot.up_to = 5
	route = FoldRoute.new(bot)


func _start(done: Array, at: Vector3, yaw_deg: float = 0.0) -> void:
	await bot.start("fold_side", done, at, deg_to_rad(yaw_deg))
	SaveStore.state["scenes_heard"].append_array(["C1_ARRIVE", "C2_SCARF", "C3_SAIL", "RADIO_1"])


func test_nim_and_the_boat() -> String:
	await _start(["Q_00"], route.pt("NIM") + Vector3(-1.4, 0, 1.2))
	var why: String = await route.use("step_talk")
	await route.settle()
	if why == "": why = await bot.walk_path([route.pt("MAST_1") + Vector3(-0.6, 0, 1.4)], 0.9)
	if why == "": why = await route.use("step_raise")
	await route.settle()
	for i: int in [1, 2]:
		if why == "": why = await bot.walk_path([route.pt("MAST_%d" % (i + 1)) + Vector3(-1.2, 0, 1.0)], 0.9)
		for turn: int in 4:
			if why != "" or App.world.story.chapters["C"].side.arm_stop(i) == 0:
				break
			why = await route.use("step_point")
			await bot.seconds(0.3)
	if why == "" and not await route.wait_for(func() -> bool: return QuestBook.puzzle("nim_boat", false), 25.0):
		why = "the boat never came home"
	if why == "": why = await bot.walk_path([route.pt("MAST_2"), route.pt("MAST_1") + Vector3(0, 0, 2.0), route.pt("NIM") + Vector3(1.2, 0, 0.8)], 1.2)
	if why == "": why = await route.use("step_talk")
	await route.settle()
	var ok: bool = QuestBook.is_done("S_C1") and QuestBook.has_grant("volunteer_nim")
	bot.stop()
	return why if why != "" or ok else "S_C1 did not complete"


func test_the_hat_from_the_cliff_path() -> String:
	await _start(["Q_00", "Q_C1", "B_MC"], route.pt("HAT_OWNER") + Vector3(-1.4, 0, 1.0))
	var why: String = await route.use("step_talk")
	await route.settle()
	if why == "": why = await bot.walk_path([route.f(20, -30), route.f(22, -43), route.f(38, -66), route.f(52, -87)], 1.4)
	if why == "": why = await bot.walk_path([route.pt("HAT_WINCH") + Vector3(-1.4, 0, -0.8)], 0.8)
	for i: int in FoldSide.PULLS:
		if why == "": why = await route.use("step_pull_in")
		await bot.seconds(0.6)
	await bot.seconds(2.0)
	if why == "": why = await bot.walk_path([Terrain.site("HAT_IN", "fold")], 1.4)
	if why == "": why = await route.use("step_take")
	await route.settle()
	if why == "": why = await bot.walk_path([route.f(53, -88), route.f(38, -66), route.f(22, -43), route.f(20, -30), route.pt("HAT_OWNER") + Vector3(-1.4, 0, 1.0)], 1.3)
	if why == "": why = await route.use("step_talk")
	await route.settle()
	var ok: bool = QuestBook.is_done("S_C2") and QuestBook.has_grant("straw_hat")
	bot.stop()
	return why if why != "" or ok else "S_C2 did not complete"


func _glide(goal: Vector3, limit: float, near: float = 2.0) -> bool:
	## Holds Jump and steers. True once Iri stands near the goal.
	Input.action_press("step")
	for i: int in int(limit * 60.0):
		bot.steer(goal - bot.p.global_position)
		await bot.frames(1)
		if Geo.flat_distance(bot.p.global_position, goal) < near and bot.p.global_position.y < goal.y + 6.0:
			Input.action_release("step")
		if bot.p.is_on_floor() and i > 40:
			break
	bot.release()
	await bot.frames(10)
	return Geo.flat_distance(bot.p.global_position, goal) < near + 3.0 and absf(bot.p.global_position.y - goal.y) < 1.5


func test_glide_from_the_balcony_and_catch_the_hat() -> String:
	await _start(["Q_00", "Q_C1", "B_MC", "Q_C2", "B_GC"], route.pt("BALCONY"), -70)
	SaveStore.state["scenes_heard"].append("SC2_START")
	await bot.seconds(1.0)
	var why: String = ""
	bot.steer(route.pt("GC_ARENA") - bot.p.global_position)
	await bot.seconds(0.7)
	await bot.tap("step")
	if not await _glide(route.pt("GC_ARENA") + Geo.to_world(-6, -8), 12.0):
		why = "the glide ended at %s" % Geo.from_world(bot.p.global_position - Data.origin("fold"))
	bot.p.place(route.pt("BALCONY") + Vector3.UP * 0.1, deg_to_rad(90))
	await bot.seconds(0.5)
	var kite: Vector3 = App.world.story.chapters["C"].side.kite.global_position
	bot.steer(kite - bot.p.global_position)
	await bot.seconds(0.6)
	await bot.tap("step")
	Input.action_press("step")
	for i: int in 300:
		bot.steer(kite - bot.p.global_position)
		await bot.frames(1)
		if QuestBook.puzzle("hat_got", false):
			break
	bot.release()
	if why == "" and not QuestBook.puzzle("hat_got", false):
		why = "the hat was missed at %s" % (bot.p.global_position - kite)
	bot.stop()
	return why


func test_three_finds() -> String:
	await _start(["Q_00", "Q_C1", "B_MC", "Q_C2", "B_GC"], route.pt("DISC_KNOTTED_BATON") + Vector3(0, 0.6, 4.0))
	var why: String = await bot.walk_path([route.pt("DISC_KNOTTED_BATON") + Vector3(0, 0, 1.4)], 0.8)
	if why == "": why = await route.use("step_look")
	bot.p.place(route.f(-50, 191) + Vector3.UP * 4.0, 0.0)
	await bot.seconds(1.0)
	if why == "": why = await bot.walk_path([route.pt("DISC_WHISTLING_SPAR") + Vector3(0, 0, 1.4)], 0.8)
	if why == "": why = await route.use("step_listen")
	# The arch needs the wind lift and a glide.
	var lift: Vector3 = Terrain.site("LIFT_ARCH", "fold")
	bot.p.place(lift + Vector3(-6, 3, -4), deg_to_rad(180))
	await bot.seconds(1.0)
	if why == "": why = await bot.walk_path([lift], 1.0)
	var top: Vector3 = route.pt("DISC_CLIFF_ARCH")
	await bot.tap("step")
	await bot.frames(8)
	Input.action_press("step")
	for i: int in 900:
		if bot.p.global_position.y > top.y + 2.0:
			break
		bot.steer(lift - bot.p.global_position, 0.4)
		await bot.frames(1)
	if why == "" and bot.p.global_position.y < top.y + 1.0:
		why = "the wind only reached %.1f m" % bot.p.global_position.y
	if why == "" and not await _glide(top, 8.0, 1.5):
		why = "missed the arch: %s" % (bot.p.global_position - top)
	if why == "": why = await bot.walk_path([top + Vector3(0, 0, -1.5)], 0.9)
	if why == "": why = await route.use("step_look")
	var found: int = ["DISC_CLIFF_ARCH", "DISC_KNOTTED_BATON", "DISC_WHISTLING_SPAR"].filter(QuestBook.has_discovery).size()
	bot.stop()
	return why if why != "" or found == 3 else "found %d of 3" % found


func test_gusts_warn_two_seconds_and_never_kill() -> String:
	await _start(["Q_00"], route.pt("BRIDGE_N"))
	var f: RegionFold = route.region()
	var g: GustLane = f.bridge_gust
	bot.p.place(f.bridge_point(0.5, -1.4) + Vector3.UP * 0.1, 0.0)
	var why: String = ""
	# Behind the parapet nothing moves her.
	await bot.frames(20)
	var from: Vector3 = bot.p.global_position
	var warned: float = 0.0
	while g.gusts < 1:
		if g.phase == GustLane.Phase.WARN:
			warned += 1.0 / 60.0
		await bot.frames(1)
	while g.phase == GustLane.Phase.BLOW:
		await bot.frames(1)
	if warned < 1.95:
		why = "the gust warned for only %.2f s" % warned
	elif bot.p.global_position.distance_to(from) > 0.2:
		why = "the parapet did not hold the wind: %.2f m" % bot.p.global_position.distance_to(from)
	# On the open side the wind wins, and the fall is harmless.
	bot.p.place(f.bridge_point(0.5, 1.2) + Vector3.UP * 0.1, 0.0)
	var health: float = bot.p.health
	var low: float = 99.0
	for i: int in 60 * 16:
		await bot.frames(1)
		low = minf(low, bot.p.global_position.y)
	if why == "" and low > f.bridge_point(0.5, 0).y - 3.0:
		why = "the gust did not push her off the open side"
	if why == "" and (bot.p.health < health or bot.p.state != Player.State.GROUND):
		why = "the fall hurt (health %.0f, state %d)" % [bot.p.health, bot.p.state]
	bot.stop()
	return why


func test_footbridge_can_be_crossed_in_both_lanes() -> String:
	## The parapet lane holds in any gust. The open lane works for anyone who ducks in when the socks rise.
	await _start(["Q_00"], route.pt("BRIDGE_N"))
	var f: RegionFold = route.region()
	var why: String = ""
	for open_lane: bool in [false, true]:
		bot.p.place(route.pt("BRIDGE_N") + Vector3.UP * 0.1, 0.0)
		await bot.walk_to(f.bridge_point(0.0, 0.0), 0.8)
		var along: float = 0.0
		for i: int in 60 * 40:
			along = Geo.flat_distance(bot.p.global_position, f.bridge_ends()[0]) / Geo.flat_distance(f.bridge_ends()[0], f.bridge_ends()[1])
			if along > 0.98:
				break
			var windy: bool = f.bridge_gust.phase != GustLane.Phase.CALM
			var hide: bool = windy and f.behind_parapet(f.bridge_point(along, -1.5))
			var side: float = 1.0 if open_lane and not windy else -1.5
			if open_lane and hide:
				bot.steer(f.bridge_point(along, -1.5) - bot.p.global_position) if not f.behind_parapet(bot.p.global_position) else bot.halt()
			else:
				bot.steer(f.bridge_point(minf(along + 0.06, 1.0), side) - bot.p.global_position)
			await bot.frames(1)
		bot.halt()
		if why == "" and (along < 0.98 or bot.p.global_position.y < 13.0):
			why = "stopped at %.2f, %.1f m up (open lane: %s)" % [along, bot.p.global_position.y, open_lane]
	bot.stop()
	return why


func test_shortcut_bridge_stays() -> String:
	await _start(["Q_00"], route.pt("SHORT_TOP") + Vector3(1.4, 0, 1.0))
	await bot.tap("thread")
	await bot.seconds(1.2)
	var why: String = await route.use("step_clasp")
	var low: Vector3 = route.pt("SHORT_LOW") + Geo.flat(route.pt("SHORT_LOW") - route.pt("SHORT_TOP")).normalized() * 3.0
	if why == "": why = await bot.walk_path([route.pt("SHORT_TOP"), route.pt("SHORT_LOW"), low, route.pt("SHORT_LOW"), route.pt("SHORT_TOP")], 0.9)
	var ok: bool = QuestBook.has_bridge("BR_C_SHORTCUT")
	bot.stop()
	return why if why != "" or ok else "the bridge was not kept"


func test_posts_and_travel() -> String:
	await _start(["Q_00"], route.pt("POST_C0") + Vector3(1.4, 0, 1.4))
	var why: String = ""
	for id: String in ["POST_C0", "POST_C1"]:
		QuestBook.add_post(id)
		var at: Vector3 = Travel.landing_spot(id)
		if App.world.dry_spot(at) == null:
			why = "%s lands on nothing" % id
	bot.stop()
	return why


func test_repeater_copies_once_and_its_tie_can_be_cut() -> String:
	await _start(["Q_00"], route.pt("MAST_2"))
	await bot.walk_to(route.f(-106, 136), 1.0)
	await bot.frames(30)
	var r: Repeater = null
	for c: Variant in App.world.fights.creatures:
		if is_instance_valid(c) and c is Repeater:
			r = c
	if r == null:
		bot.stop()
		return "no Repeater in the camp"
	await bot.walk_to(r.global_position, 7.0)
	if not await route.wait_for(func() -> bool: return r.state == Creature.State.APPROACH, 5.0):
		bot.stop()
		return "the Repeater did not notice Iri (state %d)" % r.state
	var told: float = 0.0
	var acts: int = 0
	var was: int = r.state
	await bot.tap("strike")
	for i: int in 60 * 5:
		await bot.frames(1)
		if r.state == Creature.State.TELL:
			told += 1.0 / 60.0
		if r.state == Creature.State.ACT and was != Creature.State.ACT:
			acts += 1
		was = r.state
		if acts == 1:
			break
	var why: String = ""
	if acts != 1 or told < 1.55:
		why = "it repeated %d times after %.2f s" % [acts, told]
	r.take_hit(1.0, bot.p.global_position)
	await bot.frames(2)
	if why == "" and r.state != Creature.State.EXPOSED:
		why = "cutting the tie left it in state %d" % r.state
	bot.stop()
	return why


func _lose_in_half_two(b: Boss, start: String, arena: String) -> String:
	## Down in the second half, then Retry: full health, first half, and nothing left over on the stage.
	SaveStore.state["scenes_heard"].append_array(["MC_START", "GC_START", "MC_HALF", "GC_HALF"])
	await bot.walk_to(route.pt(arena), 8.0)
	if App.world.boss != b:
		return "%s did not start from %s" % [b.boss_id, start]
	b.health = b.max_health * 0.4
	b.half = 2
	b.go(Boss.State.HALF_BREAK)
	await bot.seconds(5.0)
	bot.p.combat.health = 1.0
	bot.p.combat.hurt("heavy")
	for i: int in 600:
		if App.has_screen("defeat"):
			break
		await bot.frames(1)
	if not App.has_screen("defeat"):
		return "no defeat screen (Iri is in state %d)" % bot.p.state
	App.stack.back()._retry()
	await bot.seconds(0.5)
	if App.world.boss != b or b.half != 1 or b.health < b.max_health:
		return "%s kept its old state: half %d, health %.0f" % [b.boss_id, b.half, b.health]
	return ""


func test_losing_resets_both_bosses() -> String:
	await _start(["Q_00", "Q_C1"], route.pt("MC_PAD"), -70)
	var why: String = await _lose_in_half_two(route.region().stage.ram, "MC_PAD", "MC_ARENA")
	if why == "" and route.region().stage.first.free:
		why = "the first screen stayed loose"
	bot.stop()
	if why != "":
		return why
	await _start(["Q_00", "Q_C1", "B_MC", "Q_C2"], route.pt("GC_PAD"), -130)
	why = await _lose_in_half_two(route.region().bowl.ray, "GC_PAD", "GC_ARENA")
	bot.stop()
	return why
