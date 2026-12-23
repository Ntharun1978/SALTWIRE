extends Node3D
## Set-ups for tests/ui_shots.gd: every screen and every state of the play interface.

var mode: String = "touch"


func _ready() -> void:
	App.root_scene = self
	SaveStore.close()
	SaveStore.dir = "user://ui_shots"
	Settings.path = "user://ui_shots.cfg"
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)
	if DirAccess.dir_exists_absolute(SaveStore.dir):
		for f: String in DirAccess.get_files_at(SaveStore.dir):
			DirAccess.remove_absolute(SaveStore.dir + "/" + f)
	Settings.load_file()
	Settings.set_value("setup_done", true)


func _menu(id: String, args: Dictionary = {}) -> Control:
	App.router.mode = mode
	App.leave_world()
	App.pop_all()
	App.push_screen("title")
	return App.push_screen(id, args) if id != "title" else App.stack.back()


func _saves() -> void:
	SaveStore.new_game(1)
	for id: String in ["Q_00", "Q_A1", "B_MA"]:
		QuestBook.complete(id)
	SaveStore.state["playtime_s"] = 4980.0
	SaveStore.state["region"] = "A"
	SaveStore.commit("Q_A1")
	SaveStore.close()
	SaveStore.new_game(3, "story")
	SaveStore.state["playtime_s"] = 640.0
	SaveStore.commit("autosave")
	SaveStore.close()


func title_new() -> void:
	_menu("title")


func title() -> void:
	_saves()
	_menu("title")


func setup() -> void:
	_menu("setup")


func voyage() -> void:
	_saves()
	_menu("voyage")


func load_game() -> void:
	_saves()
	_menu("load")


func confirm() -> void:
	_saves()
	_menu("confirm", {"text": Data.text("replace_ask", [SlotText.summary(1)]), "yes": Data.text("replace"), "action": func() -> void: pass})


func settings() -> void:
	_menu("settings")


func settings_controls() -> void:
	_menu("settings")._show("Controls")


func layout() -> void:
	_menu("layout")


func credits() -> void:
	_menu("credits")


# With a world behind

func _world(done: Array = ["Q_00", "Q_A1", "B_MA", "S_A1"], area: String = "rainroot", id: String = "POST_A0", yaw_deg: float = 60) -> void:
	if App.world == null or not App.world.has_meta("ui"):
		App.leave_world()
		App.pop_all()
		SaveStore.new_game(1)
		SaveStore.state["bridges"].append("BR_H_CANAL")
		App.router.mode = mode
		App.enter_world()
		App.world.set_meta("ui", true)
	App.pop_all()
	App.router.mode = mode
	App.world.boss = null
	Events.boss_changed.emit(null)
	App.world.player.combat.health = 100.0
	App.world.player.combat.dodge_charge = 2.0
	for q: String in done:
		if not QuestBook.is_done(q):
			QuestBook.complete(q)
	QuestBook.set_puzzle("has_flask", true)
	for p: String in ["POST_H0", "POST_A0"]:
		QuestBook.add_post(p)
	QuestBook.add_discovery("DISC_FERRY_PUNCH")
	SaveStore.state["scene_queue"].clear()
	SaveStore.state["scenes_heard"].append_array(["Q00_SCALE", "Q00_VOICE", "Q00_CANAL", "A1_ARRIVE", "SA1_START"])
	Dialogue.current = ""
	SaveStore.state["playtime_s"] = 4980.0
	for i: int in 5:
		await get_tree().physics_frame
	App.world.player.place(Data.point(area, id) + Vector3.UP * 0.1, deg_to_rad(yaw_deg))
	for i: int in 30:
		await get_tree().physics_frame
	App.hud.moments.clear()
	App.hud.notes.clear()


func hud() -> void:
	await _world()


func hud_quay() -> void:
	await _world(["Q_00"], "quay", "SPAWN", 0)


func hud_low() -> void:
	await _world()
	App.world.player.combat.health = 18.0
	App.world.player.combat.dodge_charge = 0.6
	for i: int in 40:
		await get_tree().physics_frame


func hud_boss() -> void:
	await _world(["Q_00", "Q_A1"], "rainroot", "MA_PAD", 60)
	var h: Boss = App.world.regions["A"].hem
	App.world.boss = h
	Events.boss_changed.emit(h)
	h.set_physics_process(false)
	h.health = h.max_health * 0.62
	h.state = Boss.State.EXPOSED
	h.open_s = 5.0
	h.time = 1.6
	for i: int in 50:
		await get_tree().physics_frame
	App.hud.moments.clear()


func boss_card() -> void:
	await _world(["Q_00", "Q_A1"], "rainroot", "MA_PAD", 60)
	App.world.boss = null
	App.world.regions["A"].hem.health = App.world.regions["A"].hem.max_health
	for i: int in 5:
		await get_tree().process_frame
	App.world.boss = App.world.regions["A"].hem
	Events.boss_changed.emit(App.world.boss)
	for i: int in 40:
		await get_tree().process_frame


func talk() -> void:
	await _world()
	Dialogue.current = "A1_ARRIVE"
	Dialogue.line_index = 0
	Events.line_shown.emit("Lio", "It’s what the sign says. It said Thursday a minute ago.")
	for i: int in 40:
		await get_tree().process_frame


func choice() -> void:
	await talk()
	Dialogue.current = "SA1_END"
	Dialogue.waiting_for_choice = true
	Events.choice_requested.emit("C_JAYA_MARK", ["A painted stripe", "A carved flower"])


func notes() -> void:
	await _world()
	Events.toast.emit(Data.text("fog_turn"))
	Events.caption.emit("[Clasp open]")
	Dialogue.current = "GA_HALF"
	Events.line_shown.emit("Clerk", "Recipient did not answer. Recipient will be asked again.")


func banner_quest() -> void:
	await _world()
	Events.quest_completed.emit("Q_A1")
	for i: int in 10:
		await get_tree().process_frame


func banner_post() -> void:
	await _world()
	Events.post_stamped.emit("POST_A0")
	for i: int in 10:
		await get_tree().process_frame


func banner_place() -> void:
	await _world()
	App.hud.moments.place("A")
	for i: int in 40:
		await get_tree().process_frame


func sail() -> void:
	await _world(["Q_00"], "quay", "SPAWN", 0)
	App.world.player.enter_skiff(App.world.skiff)
	for i: int in 30:
		await get_tree().physics_frame


func pause() -> void:
	await _world()
	App.push_screen("pause")


func resume() -> void:
	await _world()
	App.push_screen("resume")


func recap() -> void:
	await _world()
	App.push_screen("recap")


func defeat() -> void:
	await _world()
	App.push_screen("defeat")


func ending() -> void:
	await _world()
	App.push_screen("ending")


func decision() -> void:
	await _world()
	App.push_screen("decision")


func log() -> void:
	await _world()
	Dialogue.log_lines.clear()
	for id: String in ["Q00_SCALE", "Q00_VOICE", "A1_ARRIVE"]:
		for line: Array in Data.scene(id)["lines"]:
			Dialogue.log_lines.append({"who": line[0], "text": line[1], "scene": id})
	App.push_screen("log")


func bench() -> void:
	await _world()
	SaveStore.state["seals_earned"] = ["a", "b", "c", "d", "e"]
	SaveStore.state["upgrades"] = {"flask": "deep_flask"}
	App.push_screen("bench")


func _chart(t: String) -> void:
	await _world()
	App.push_screen("chart").show_tab(t)


func chart() -> void:
	await _chart("map")


func letters() -> void:
	await _chart("letters")


func gear() -> void:
	await _chart("gear")


func people() -> void:
	await _chart("people")


func cover() -> void:
	await _world()
	App.travel_cover(true)
	for i: int in 40:
		await get_tree().process_frame


func chart_far() -> void:
	await _chart("map")
	for i: int in 4:
		await get_tree().process_frame
	App.stack.back()._map.zoom(0.45)


func hud_fight() -> void:
	await hud_boss()
	Dialogue.current = "GA_HALF"
	Events.line_shown.emit("Clerk", "Recipient did not answer. Recipient will be asked again.")
	Events.caption.emit("[Clasp open]")
	for i: int in 12:
		await get_tree().process_frame
	Dialogue.current = ""


# The way

func _wait_way() -> void:
	for i: int in 150:
		await get_tree().process_frame
		if i > 3 and App.world.nav.has_way() and not App.world.nav._stale and App.world.nav._asked.get("quest", "") != "":
			return


func chart_way() -> void:
	## Another island's letter, chosen in the town square.
	await _world(["Q_00", "Q_A1", "B_MA"], "quay", "SPAWN", 0)
	var c: Control = App.push_screen("chart")
	await _wait_way()
	QuestBook.track("Q_B1")
	c._follow("Q_B1")
	await _wait_way()


func chart_way_near() -> void:
	## The whole way lies on one island.
	await _world(["Q_00", "Q_A1", "B_MA"], "rainroot", "MA_PAD", 60)
	App.world.boss = null
	var c: Control = App.push_screen("chart")
	QuestBook.track("Q_A2")
	c._follow("Q_A2")
	await _wait_way()


func chart_folded() -> void:
	await chart_way()
	App.stack.back()._fold(true)


func hud_way() -> void:
	## The trail of light on the ground.
	await _world(["Q_00"], "quay", "SPAWN", 0)
	QuestBook.track("Q_A1")
	await _wait_way()
	var p: Player = App.world.player
	p.camera.yaw = Geo.yaw_to(p.global_position, App.world.nav.aim()) + 0.4
	App.world.nav.show_way()
	for i: int in 45:
		await get_tree().physics_frame
	App.hud.moments.clear()


func hud_way_isle() -> void:
	await _world(["Q_00", "Q_A1"], "rainroot", "POST_A0", 0)
	QuestBook.track("B_MA")
	await _wait_way()
	var p: Player = App.world.player
	p.camera.yaw = Geo.yaw_to(p.global_position, App.world.nav.aim()) + 0.4
	App.world.nav.show_way()
	for i: int in 45:
		await get_tree().physics_frame
	App.hud.moments.clear()


func hud_way_sea() -> void:
	await _world(["Q_00"], "quay", "SPAWN", 0)
	QuestBook.track("Q_A1")
	App.world.skiff.moor(Vector3(-150, 0, -40), 1.0)
	App.world.skiff.board()
	for i: int in 30:
		await get_tree().physics_frame
	await _wait_way()
	App.world.skiff.rotation.y = Geo.yaw_to(App.world.skiff.global_position, App.world.nav.aim()) + 0.25
	await get_tree().physics_frame
	App.world.player.camera.snap_behind()
	App.world.nav.show_way()
	for i: int in 45:
		await get_tree().physics_frame
	App.hud.moments.clear()
