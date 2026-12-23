extends Node
## The last fight, played through the real buttons. The camera is never touched.

var bot: TestBot = TestBot.new()
var hall: SortingHall
var hurt: float = 0.0


func _ready() -> void:
	add_child(bot)
	bot.regions = ["H"]
	bot.up_to = 5


func _open(phase: int = 1, heard: bool = true) -> RegistrarPilot:
	await bot.start("registrar", HallKit.FULL)
	if heard:
		SaveStore.state["scenes_heard"].append("BF_START")
	hall = HallKit.hall(App.world)
	if phase > 1:
		QuestBook.set_puzzle("bf_phase", phase)
	await bot.frames(4)
	hall.enter()
	hurt = 0.0
	if not Events.player_hurt.is_connected(_on_hurt):
		Events.player_hurt.connect(_on_hurt)
	return RegistrarPilot.new(bot, hall)


func _on_hurt(amount: float) -> void:
	hurt += amount


func _phase(n: int) -> RegistrarPhase:
	return hall.registrar.phases[n - 1]


func test_perfect_fight_lasts_as_long_as_planned() -> String:
	var pilot: RegistrarPilot = await _open(1, false)
	var time: float = await pilot.play(300.0)
	print("  Registrar: %.1f s, %d openings, %.0f damage taken" % [time, hall.registrar.opening_count, hurt])
	var won: bool = QuestBook.is_done("B_BF")
	var where: String = pilot.beats[-1]
	bot.stop()
	if not won:
		return "not won in %.0f s, last beat %s" % [time, where]
	return "" if time >= 150.0 and time <= 260.0 else "a perfect fight took %.1f s" % time


func test_door_asks_first_and_saves_a_checkpoint() -> String:
	await bot.start("registrar", HallKit.FULL)
	hall = HallKit.hall(App.world)
	await bot.frames(4)
	hall.request_enter()
	var asked: bool = App.top_name() == "confirm" and App.stack[-1].args["text"] == "Start the final encounter? You can leave and return."
	App.back()
	var stayed: bool = App.world.boss == null
	hall.request_enter()
	App.stack[-1]._confirm()
	await bot.frames(2)
	var began: bool = App.world.boss == hall.registrar
	var at: Array = SaveStore.read_file(SaveStore.path_for(1))["safe_transform"]["pos"]
	var outside: bool = Geo.flat_distance(Vector3(at[0], at[1], at[2]), hall.spot("OUTSIDE")) < 0.1
	bot.stop()
	return "" if asked and stayed and began and outside else "asked %s, stayed %s, began %s, outside %s" % [asked, stayed, began, outside]


func test_retry_and_leaving_keep_finished_phases() -> String:
	for phase: int in [1, 2, 3]:
		await _open(phase)
		await bot.seconds(4.0)
		var c: PlayerCombat = App.world.player.combat
		c.flasks = 0
		c.health = 1.0
		c.forgive(0.0)
		c.hurt("heavy")
		for i: int in 400:
			await bot.frames(1)
			if App.has_screen("defeat"):
				break
		if not App.has_screen("defeat"):
			bot.stop()
			return "phase %d: no defeat screen" % phase
		App.stack[-1]._retry()
		await bot.frames(3)
		var full: bool = c.flasks == 3 and c.health == QuestBook.max_health()
		if hall.registrar.phase != phase or not full or App.world.boss != hall.registrar:
			bot.stop()
			return "retry in phase %d: phase %d, supplies %s" % [phase, hall.registrar.phase, full]
		App.world.fights.leave()
		await bot.frames(10)
		var out: bool = Geo.flat_distance(App.world.player.global_position, hall.spot("OUTSIDE")) < 0.6 and App.world.boss == null
		hall.enter()
		await bot.frames(3)
		var back: int = hall.registrar.phase
		bot.stop()
		if not out or back != phase:
			return "leaving in phase %d: outside %s, came back to %d" % [phase, out, back]
	return ""


func test_finished_phases_are_on_disk_at_once() -> String:
	for phase: int in [1, 2]:
		var pilot: RegistrarPilot = await _open(phase)
		await pilot.play(90.0, func() -> bool: return hall.registrar.phase > phase)
		var saved: int = int(SaveStore.read_file(SaveStore.path_for(1))["puzzle"].get("bf_phase", 1))
		App.world.fights.leave()
		await bot.frames(3)
		hall.enter()
		var now: int = hall.registrar.phase
		bot.stop()
		if saved != phase + 1 or now != phase + 1:
			return "after phase %d the file says %d and the hall %d" % [phase, saved, now]
	return ""


func test_wrong_tray_pushes_her_back_without_harm() -> String:
	var pilot: RegistrarPilot = await _open()
	pilot.mistake = "tray"
	var at: Vector3
	await pilot.play(40.0, func() -> bool:
		if _phase(1).fails.get("tray", 0) == 0:
			at = App.world.player.global_position
		return _phase(1).fails.get("tray", 0) == 1)
	var before: float = hurt
	await bot.seconds(0.6)
	var moved: float = Geo.flat_distance(at, App.world.player.global_position)
	var none_open: bool = hall.registrar.opening_count == 0
	await pilot.play(40.0, func() -> bool: return _phase(1).fails.get("tray", 0) == 2)
	var hint: bool = _phase(1).hinting("tray")
	pilot.mistake = ""
	await pilot.play(40.0, func() -> bool: return _phase(1).beat == "press" and _phase(1).t > 0.1)
	var shown: bool = _phase(1)._guide.visible
	bot.stop()
	if before > 0.0 or moved < 2.5 or not none_open:
		return "hurt %.0f, pushed %.1f m, opened %s" % [before, moved, not none_open]
	return "" if hint and shown else "no hint after two failures (%s, %s)" % [hint, shown]


func test_false_balcony_and_missed_glide_cost_no_health() -> String:
	var pilot: RegistrarPilot = await _open(2)
	pilot.mistake = "ledge"
	await pilot.play(40.0, func() -> bool: return _phase(2).fails.get("mirror", 0) == 1)
	pilot.mistake = ""
	hurt = 0.0
	await bot.seconds(2.0)
	var floor_y: float = hall.to_local(App.world.player.global_position).y
	pilot.mistake = "glide"
	await pilot.play(40.0, func() -> bool: return _phase(2).fails.get("glide", 0) == 1)
	await bot.seconds(1.6)
	var back: float = Geo.flat_distance(hall.to_local(App.world.player.global_position), (_phase(2) as CopyPhase).here().ledge_at((_phase(2) as CopyPhase).truth()))
	var cost: float = hurt
	pilot.mistake = ""
	await pilot.play(40.0, func() -> bool: return _phase(2).beat == "panel")
	var reached: bool = _phase(2).beat == "panel"
	bot.stop()
	return "" if floor_y < 0.3 and back < 1.0 and cost == 0.0 and reached else "floor %.1f, back %.1f m, cost %.0f, reached %s" % [floor_y, back, cost, reached]


func test_early_and_barred_connections_flood_the_floor() -> String:
	var pilot: RegistrarPilot = await _open(3)
	pilot.mistake = "early"
	await pilot.play(30.0, func() -> bool: return _phase(3).fails.get("early", 0) == 1)
	var a: AnswerPhase = _phase(3)
	var wave: bool = hall.registrar.wave.is_busy() and a.call_at == 0 and App.world.player.thread.link_from("LINE_1") == null
	pilot.mistake = "barred"
	await pilot.play(60.0, func() -> bool: return a.fails.get("barred", 0) == 1)
	var held: bool = a.call_at == 1 and hall.registrar.wave.is_busy()
	pilot.mistake = ""
	await pilot.play(120.0)
	var won: bool = QuestBook.is_done("B_BF")
	bot.stop()
	return "" if wave and held and won else "early %s, barred %s, won %s" % [wave, held, won]


func test_time_alone_never_fails_the_last_phase() -> String:
	await _open(3)
	for i: int in 60 * 90:
		await bot.frames(1)
	var fine: bool = App.world.player.state != Player.State.DOWN and App.world.boss == hall.registrar and _phase(3).fails.get("early", 0) == 0
	var pilot: RegistrarPilot = RegistrarPilot.new(bot, hall)
	await pilot.play(90.0, func() -> bool: return _phase(3).beat == "listen")
	hurt = 0.0
	for i: int in 60 * 30:
		await bot.frames(1)
	var calm: bool = _phase(3).beat == "listen" and hurt == 0.0
	Input.action_press("strike")
	await bot.frames(20)
	Input.action_release("strike")
	var disarmed: bool = App.world.player.state != Player.State.STRIKE
	bot.stop()
	return "" if fine and calm and disarmed else "waited %s, listened %s, disarmed %s" % [fine, calm, disarmed]


func test_two_silent_seconds_then_one_bottle_of_oil() -> String:
	var pilot: RegistrarPilot = await _open(3)
	await pilot.play(90.0, func() -> bool: return _phase(3).beat == "silence")
	var quiet: int = 0
	while not QuestBook.is_done("B_BF") and quiet < 400:
		if not AudioServer.is_bus_mute(0):
			break
		quiet += 1
		await bot.frames(1)
	var saved: bool = "B_BF" in SaveStore.read_file(SaveStore.path_for(1))["quests_done"]
	await bot.seconds(0.5)
	var sound: bool = not AudioServer.is_bus_mute(0)
	var oil: bool = Dialogue.current == "BF_OIL"
	await bot.seconds(9.0)
	var free: bool = App.world.boss == null and hall.registrar.state == Boss.State.DORMANT and not App.world.player.combat.disarmed
	bot.stop()
	return "" if absi(quiet - 120) <= 3 and saved and sound and oil and free else "silent %d frames, saved %s, sound back %s, oil %s, free %s" % [quiet, saved, sound, oil, free]
