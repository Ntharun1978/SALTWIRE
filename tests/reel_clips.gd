extends Node
## The scenes for tests/reel.gd. Fights are played by the same pilots that test them.

var bot: TestBot = TestBot.new()
## A pilot that nobody holds on to is freed at its first wait.
var pilot: RefCounted


func _ready() -> void:
	bot.regions = []
	bot.up_to = 5
	add_child(bot)
	_draw(false)


func _draw(on: bool) -> void:
	## Frames that are cut away anyway need no world in them. Without a graphics card this saves most of the hour.
	get_tree().root.disable_3d = not on
	get_tree().root.msaa_3d = Viewport.MSAA_DISABLED


func _keep(seconds: float) -> void:
	## The next seconds are worth seeing.
	_draw(true)
	await bot.seconds(0.2)
	var first: int = Engine.get_process_frames()
	await bot.seconds(seconds)
	print("CUT %d %d" % [first, Engine.get_process_frames()])
	_draw(false)


func _wait_for(done: Callable, limit: float) -> void:
	for i: int in int(limit * 60.0):
		if done.call():
			return
		await get_tree().physics_frame


func _fly(from_a: Array, from_b: Array, at_a: Array, at_b: Array, seconds: float) -> void:
	## A slow camera move with the interface away. Points are [east, north, up].
	App.hud.visible = false
	var first: int = 0
	var n: int = int((seconds + 1.0) * 60.0)
	for i: int in n:
		var t: float = smoothstep(0.0, 1.0, float(i) / n)
		var from: Vector3 = Geo.to_world(from_a[0], from_a[1], from_a[2]).lerp(Geo.to_world(from_b[0], from_b[1], from_b[2]), t)
		var at: Vector3 = Geo.to_world(at_a[0], at_a[1], at_a[2]).lerp(Geo.to_world(at_b[0], at_b[1], at_b[2]), t)
		App.world.player.camera.shot = {"from": from, "look": at}
		if i == 48:
			_draw(true)
		if i == 60:
			first = Engine.get_process_frames()
		await get_tree().physics_frame
	print("CUT %d %d" % [first, Engine.get_process_frames()])


func title() -> void:
	TestKit.fresh(get_tree(), "reel")
	App.push_screen("title")
	await bot.seconds(0.6)
	await _keep(4.0)


func town() -> void:
	await bot.start("reel", ["Q_00"], Data.point("quay", "MARKET"))
	await _fly([-18, -44, 13], [22, -34, 8], [4, 0, 8], [2, 4, 7], 6.0)


func run() -> void:
	await bot.start("reel", ["Q_00"], Geo.to_world(-37, -6, 2.0), 0.0)
	await bot.seconds(1.0)
	_walk([Geo.to_world(-37, 10, 2), Geo.to_world(-46.5, 12, 2), Geo.to_world(-55, 12, 1)])
	await _keep(4.5)


func _walk(points: Array) -> void:
	await bot.walk_path(points, 0.9)


func moves() -> void:
	## Walk, jog, run, sprint and a jump up the cliff road of The Fold, seen from the side.
	await bot.start("reel", ["Q_00", "Q_C1"], Data.point("fold", "FORK"), 0.0)
	bot.p.place(_fold(-158, 102), 0.0)
	App.hud.visible = false
	_beside()
	await bot.seconds(0.6)
	_paces()
	await _keep(11.0)


func _fold(east: float, north: float) -> Vector3:
	return App.world.regions["C"].on_ground(east, north) if App.world != null else Data.origin("fold") + Geo.to_world(east, north, 3.0)


func _paces() -> void:
	## Each stretch is a little faster than the last.
	var goal: Vector3 = _fold(-142, 72)
	for stretch: Array in [[0.3, 2.4], [0.6, 2.0], [1.0, 1.6]]:
		for i: int in int(stretch[1] * 60.0):
			bot.steer(goal - bot.p.global_position, stretch[0])
			await bot.frames(1)
	bot.tap("step", 12)
	for q: Vector3 in [goal, _fold(-132, 50), _fold(-124, 24)]:
		await bot.walk_to(q, 1.5)


func _beside() -> void:
	## A camera that goes along at her side and a little ahead.
	var side: Vector3 = Vector3.ZERO
	while is_inside_tree() and bot.p != null:
		var ahead: Vector3 = Geo.flat(bot.p.velocity)
		if ahead.length() < 0.3:
			ahead = _fold(-142, 72) - bot.p.global_position
		var want: Vector3 = (Geo.flat(ahead).normalized() * 0.55 + Geo.flat(ahead).normalized().rotated(Vector3.UP, -PI / 2.0)).normalized()
		side = want if side == Vector3.ZERO else side.slerp(want, 0.03)
		var at: Vector3 = bot.p.global_position + Vector3.UP * 1.0
		bot.p.camera.shot = {"from": at + side * 3.6 + Vector3.UP * 0.5, "look": at}
		await get_tree().process_frame


func way() -> void:
	## The chart says where next, and the trail leads there.
	await bot.start("reel", ["Q_00", "Q_A1"], Data.point("rainroot", "POST_A0"), 0.0)
	QuestBook.track("B_MA")
	var nav: Navigator = App.world.nav
	await _wait_for(nav.has_way, 6.0)
	bot.p.camera.yaw = Geo.yaw_to(bot.p.global_position, nav.aim())
	App.push_screen("chart")
	await bot.seconds(0.8)
	await _keep(3.0)
	App.pop_screen()
	await bot.seconds(0.3)
	nav.show_way()
	_follow()
	await _keep(5.0)


func _follow() -> void:
	await bot.seconds(0.8)
	var nav: Navigator = App.world.nav
	for i: int in 60 * 6:
		bot.steer(nav.aim() - bot.p.global_position, 1.0)
		await bot.frames(1)


func sail() -> void:
	await bot.start("reel", ["Q_00"], Geo.to_world(-55.8, 12, 1.0), PI / 2.0)
	App.world.recall_skiff_to_dock("H")
	App.world.skiff.board()
	await bot.seconds(0.5)
	var route: RouteBot = RouteBot.new(bot)
	_steer(route)
	await bot.seconds(6.0)
	await _keep(5.0)


func _steer(route: RouteBot) -> void:
	await route.steer_boat(Vector3(-90, 0, -12), 14.0, true)
	await route.steer_boat(Vector3(-330, 0, -150), 14.0, true)


func rainroot() -> void:
	await bot.start("reel", ["Q_00"], Data.point("rainroot", "POST_A0") + Vector3(-3, 0, 1), deg_to_rad(60))
	SaveStore.state["scenes_heard"].append_array(["A1_ARRIVE", "A1_NAME"])
	await _fly([-420, 262, 10], [-452, 300, 14], [-480, 322, 8], [-560, 372, 12], 5.0)


func _fight(player: RefCounted, boss: Boss, lead: float, seconds: float) -> void:
	pilot = player
	pilot.play(200.0)
	await bot.seconds(lead)
	await _wait_for(func() -> bool: return boss.is_exposed(), 30.0)
	print("OPEN %d" % Engine.get_process_frames())
	await _keep(seconds)


func hem() -> void:
	await bot.start("reel", ["Q_00", "Q_A1"], Data.point("rainroot", "MA_PAD"), deg_to_rad(60))
	_walk([Data.point("rainroot", "MA_ARENA")])
	await _wait_for(func() -> bool: return App.world.boss != null, 10.0)
	var h: Hem = App.world.regions["A"].hem
	await _fight(HemPilot.new(bot, h), h, 1.0, 7.0)


func mother() -> void:
	await bot.start("reel", ["Q_00", "Q_B1", "B_MB", "Q_B2"], Data.point("kiln", "GB_PAD"), deg_to_rad(-90))
	await bot.walk_to(Data.point("kiln", "GB_ARENA"), 12.0)
	var h: Glassmother = App.world.regions["B"].mother
	pilot = MotherPilot.new(bot, h, 0.0)
	pilot.play(200.0)
	await _keep(3.0)
	await bot.seconds(6.0)
	await _keep(8.0)


func ray() -> void:
	await bot.start("reel", ["Q_00", "Q_C1", "B_MC", "Q_C2"], Data.point("fold", "GC_PAD"), deg_to_rad(-130))
	SaveStore.state["scenes_heard"].append_array(["C1_ARRIVE", "C2_SCARF"])
	await bot.walk_to(Data.point("fold", "GC_ARENA"), 8.0)
	pilot = RayPilot.new(bot, App.world.regions["C"].bowl.ray, 0.0)
	pilot.play(200.0)
	await _keep(3.0)
	await bot.seconds(5.0)
	await _keep(7.0)


func light() -> void:
	await bot.start("reel", ["Q_00", "Q_D1", "B_MD", "Q_D2"], Data.point("deep", "GD_PAD"))
	await bot.walk_to(Data.point("deep", "GD_ARENA"), 9.5)
	pilot = LightPilot.new(bot, App.world.regions["D"].light)
	pilot.play(200.0)
	await _keep(3.0)
	await bot.seconds(5.0)
	await _keep(7.0)


func bellwake() -> void:
	await bot.start("reel", HallKit.FULL.slice(0, -1))
	QuestBook.set_puzzle("bell_reply", true)
	App.leave_world()
	await get_tree().process_frame
	App.enter_world()
	await bot.seconds(2.0)
	bot.p.place(Data.point("bellwake", "DOCK") + Vector3.UP * 0.2, 0.0)
	await bot.seconds(3.0)
	await _fly([10, 800, 7], [4, 850, 5], [0, 950, 16], [0, 950, 26], 6.0)


func registrar() -> void:
	await bot.start("reel", HallKit.FULL)
	SaveStore.state["scenes_heard"].append("BF_START")
	var hall: SortingHall = HallKit.hall(App.world)
	await bot.frames(4)
	hall.enter()
	pilot = RegistrarPilot.new(bot, hall)
	pilot.play(300.0)
	await _keep(4.0)
	await bot.seconds(9.0)
	await _keep(8.0)
