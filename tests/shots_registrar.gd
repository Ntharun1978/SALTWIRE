extends Node3D
## The sorting hall, the last fight, the decision and the endings.

var hall: SortingHall
var _bot: TestBot


func _ready() -> void:
	App.root_scene = self


func _open(phase: int = 1, begin: bool = true, pose_s: float = 0.0) -> void:
	if App.world == null:
		TestKit.fresh(get_tree(), "shots_registrar")
		App.router.mode = "touch"
		Region.only.assign(["H"])
		SaveStore.new_game(1)
		HallKit.grant()
		App.enter_world()
		hall = HallKit.hall(App.world)
	if begin:
		SaveStore.state["scenes_heard"].append("BF_START")
		QuestBook.set_puzzle("bf_phase", phase)
		hall.enter()
	else:
		HallKit.stand(hall, 0, -12.6, hall.registrar.global_position)
	await _wait(pose_s)


func _dark(on: bool) -> void:
	## Nothing is drawn while time passes. Only the last moment counts, and software rendering is slow.
	RenderingServer.render_loop_enabled = not on
	get_viewport().scaling_3d_scale = 0.1 if on else 1.0
	if App.world != null:
		App.world.player.camera.cam.cull_mask = 0 if on else 0xFFFFF


func _wait(seconds: float) -> void:
	_dark(true)
	for i: int in int(seconds * 60.0):
		await get_tree().physics_frame
	_dark(false)


func _until(test: Callable, limit: float = 20.0) -> void:
	_dark(true)
	for i: int in int(limit * 60.0):
		if test.call():
			break
		await get_tree().physics_frame
	_dark(false)


func bf_hall() -> void:
	await _open(1, false, 1.5)


# The fight. The pilot plays through the real buttons until the wanted moment, so every picture is one a player sees.

func _fight(phase: int, moment: Callable, more_s: float = 0.0) -> void:
	if App.world == null:
		await _open(phase, false)
	var r: Registrar = hall.registrar
	if App.world.boss != r or r.phase != phase:
		if App.world.boss == r:
			App.world.fights.leave()
		SaveStore.state["scenes_heard"].append("BF_START")
		QuestBook.set_puzzle("bf_phase", phase)
		hall.enter()
	if _bot == null:
		_bot = TestBot.new()
		add_child(_bot)
	_dark(true)
	var pilot: RegistrarPilot = RegistrarPilot.new(_bot, hall)
	await pilot.play(120.0, func() -> bool:
		return r.phase == phase and moment.call())
	if more_s > 0.0:
		var goal: float = r.fight_time + more_s
		await pilot.play(more_s + 0.1, func() -> bool: return r.fight_time >= goal)
	_dark(false)


func _part(phase: int) -> RegistrarPhase:
	return hall.registrar.phases[phase - 1]


func bf_wave() -> void:
	await _fight(1, func() -> bool: return hall.registrar.wave.step == PaperWave.Step.RUN and hall.registrar.wave.radius > 8.0)


func bf_raise() -> void:
	await _fight(1, func() -> bool: return _part(1).beat == "raise" and _part(1).t > 0.9)


func bf_press() -> void:
	await _fight(1, func() -> bool: return _part(1).beat == "press" and _part(1)._locked and _part(1).t > 1.15)


func bf_lead() -> void:
	await _fight(1, func() -> bool: return _part(1).beat == "lead" and _part(1).t > 1.3)


func bf_hinge() -> void:
	await _fight(1, func() -> bool: return _part(1).beat == "open", 0.9)


func bf_mirrors() -> void:
	await _fight(2, func() -> bool: return _part(2).beat == "walk" and _part(2).t > 2.4)


func bf_cross() -> void:
	await _fight(2, func() -> bool: return _part(2).beat == "cross" and hall.to_local(App.world.player.global_position).y > 0.9)


func bf_storm() -> void:
	await _fight(2, func() -> bool: return hall.registrar.wave.step == PaperWave.Step.RUN and hall.registrar.wave.radius > 8.5)


func bf_drum() -> void:
	await _fight(2, func() -> bool: return _part(2).beat == "open", 0.8)


func bf_scan() -> void:
	await _fight(3, func() -> bool: return _part(3).beat == "call" and App.world.player.thread.shade != null, 1.1)


func bf_palm() -> void:
	await _fight(3, func() -> bool: return _part(3).beat == "open" and _part(3).t > 0.4)


func bf_barred() -> void:
	await _fight(3, func() -> bool: return _part(3).beat == "barred" and _part(3).t > 0.4)


func bf_listen() -> void:
	await _fight(3, func() -> bool: return _part(3).beat == "listen" and _part(3).t > 2.3)


func bf_after() -> void:
	await _fight(3, func() -> bool: return _part(3).beat == "silence")
	await _wait(8.0)


# The decision and the endings. Each picture lies in the middle of one shot of the staged scene.

func _desk(sides: Array) -> DecisionDesk:
	if App.world == null:
		await _open(1, false)
	for id: String in ["B_BF"] + sides:
		if not QuestBook.is_done(id):
			QuestBook.complete(id)
	SaveStore.state["scene_queue"].clear()
	SaveStore.state["scenes_heard"].append_array(["BF_START", "Q50_DESK", "Q50_AGAIN"])
	for n: RegistrarPhase in hall.registrar.phases:
		n.show_props(false)
	return hall.get_children().filter(func(n: Node) -> bool: return n is DecisionDesk)[0]


func end_desk() -> void:
	await _desk(["S_A1"])
	HallKit.stand(hall, 0.8, 3.6, hall.spot("DESK"))
	await _wait(1.5)


func end_choice() -> void:
	var desk: DecisionDesk = await _desk(["S_A1", "S_B1"])
	desk.open()
	await _wait(0.5)


func end_confirm() -> void:
	var desk: DecisionDesk = await _desk(HallKit.SIDES)
	if App.stack.is_empty():
		desk.open()
	App.stack[-1].find_child("PickB", true, false).pressed.emit()
	await _wait(0.5)


func _scene(id: String, shot: int, part: float = 0.5, sorry: bool = true) -> void:
	await _desk(HallKit.SIDES)
	var after: AfterEnding = App.world.story.after
	if after.stage == null or after.stage.ending != id or after.stage.at > shot:
		App.pop_all()
		if after.stage != null:
			after._drop_stage()
		SaveStore.state["choices"]["C_APOLOGY"] = "I should have come home." if sorry else "I was working."
		SaveStore.state["choices"]["ENDING"] = id
		after._shown = ""
		after.play_ending()
	var s: EndingStage = after.stage
	await _until(func() -> bool: return s.at > shot or s.at == shot and s.time >= float(s.beats[shot]["s"]) * part, 90.0)
	await _wait(0.05)


func end_town() -> void:
	await _scene("A", 0)


func end_a_teo() -> void:
	await _scene("A", 1)


func end_a_iri() -> void:
	await _scene("A", 2)


func end_a_boat() -> void:
	await _scene("A", 3, 0.7)


func end_a_lamps() -> void:
	await _scene("A", 4, 0.6)


func end_dock() -> void:
	await _scene("A", 5)


func end_ticket() -> void:
	await _scene("A", 6)


func end_whistle() -> void:
	await _scene("A", 7)


func end_b_sela() -> void:
	await _scene("B", 1)


func end_b_iri() -> void:
	await _scene("B", 2)


func end_b_parcel() -> void:
	await _scene("B", 3)


func end_b_crew() -> void:
	await _scene("B", 4)


func end_c_face() -> void:
	await _scene("C", 0)


func end_c_teo() -> void:
	await _scene("C", 1)


func end_c_clock() -> void:
	await _scene("C", 2, 0.7)


func end_c_boats() -> void:
	await _scene("C", 3, 0.85)


func end_c_posts() -> void:
	await _scene("C", 4)


func end_c_build() -> void:
	await _scene("C", 5)


func end_early() -> void:
	await _scene("A", 6, 0.6, false)


func end_credits() -> void:
	await _desk([])
	App.pop_all()
	App.world.story.after._roll_credits()
	await _wait(6.0)
