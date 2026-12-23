extends Node
## Every screen at every test size and text size: nothing outside the safe area, no word cut off,
## and no button too small to hit.

const TEXT: Array[float] = [0.85, 1.0, 1.5]
const MENUS: Array[String] = ["title", "setup", "voyage", "load", "confirm", "settings", "layout", "credits"]
const IN_WORLD: Array[String] = ["pause", "resume", "recap", "defeat", "ending", "decision", "log", "bench", "chart"]

var _faults: Array[String] = []


func _size_window(s: Array) -> void:
	get_window().content_scale_factor = 1.0
	get_window().size = Vector2i(int(s[0]), int(s[1]))


func _each(ids: Array[String]) -> void:
	for s: Array in Data.file("hud")["test_screens_dp"]:
		_size_window(s)
		for t: float in TEXT:
			Settings.set_value("text_size", t)
			for id: String in ids:
				var screen: Control = App.push_screen(id, {"text": Data.text("replace_ask", ["Rainroot"]), "yes": Data.text("replace"), "action": func() -> void: pass} if id == "confirm" else {})
				var tabs: Array = ["map", "letters", "gear", "people"] if id == "chart" else ["Display", "Controls", "Assists", "Sound"] if id == "settings" else [""]
				for tab: String in tabs:
					if id == "chart":
						screen.show_tab(tab)
					elif id == "settings":
						screen._show(tab)
					for i: int in 4:
						await get_tree().process_frame
					_check(screen, "%s %s at %dx%d text %.2f" % [id, tab, s[0], s[1], t])
				App.pop_screen()


func _check(root: Control, where: String) -> void:
	var safe: Rect2 = App.safe_rect().grow(1.5)
	for c: Node in root.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c.size.x <= 0.0:
			continue
		var r: Rect2 = c.get_global_rect()
		var list: ScrollContainer = _list_of(c)
		if c is Label and c.text != "" and c.max_lines_visible < 0:
			if c.autowrap_mode == TextServer.AUTOWRAP_OFF and c.get_theme_font("font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x > c.size.x + 1.5:
				_faults.append("%s: '%s' is cut off" % [where, c.text.left(24)])
			if c.get_minimum_size().y > c.size.y + 1.5:
				_faults.append("%s: '%s' loses lines" % [where, c.text.left(24)])
		if not (c is Label or c is BaseButton):
			continue
		if list != null:
			# A list scrolls up and down, so only its sides count.
			var l: Rect2 = list.get_global_rect().grow(1.5)
			if r.position.x < l.position.x or r.end.x > l.end.x:
				_faults.append("%s: %s sticks out of its list" % [where, _title(c)])
		elif not safe.encloses(r):
			_faults.append("%s: %s leaves the safe area" % [where, _title(c)])
		if c is BaseButton and (r.size.x < 47.5 or r.size.y < 47.5):
			_faults.append("%s: %s is only %s" % [where, _title(c), r.size])


func _list_of(c: Node) -> ScrollContainer:
	var p: Node = c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return p
		p = p.get_parent()
	return null


func _title(c: Control) -> String:
	return "'%s'" % c.text.left(24) if c.text != "" else str(c.name)


func _done() -> String:
	_size_window(Data.file("hud")["test_screens_dp"][2])
	TestKit.fresh(get_tree(), "ui_layout")
	var first: Array[String] = _faults.slice(0, 12)
	var n: int = _faults.size()
	_faults.clear()
	return "" if n == 0 else "%d faults\n  %s" % [n, "\n  ".join(first)]


func test_menus_fit() -> String:
	TestKit.fresh(get_tree(), "ui_layout")
	SaveStore.new_game(1)
	TestKit.finish(["Q_00", "Q_A1"])
	SaveStore.commit("autosave")
	SaveStore.close()
	await _each(MENUS)
	return _done()


func test_screens_in_the_world_fit() -> String:
	await _enter()
	await _each(IN_WORLD)
	return _done()


func test_talk_and_banners_fit() -> String:
	await _enter()
	for s: Array in Data.file("hud")["test_screens_dp"]:
		_size_window(s)
		for t: float in TEXT:
			Settings.set_value("text_size", t)
			var where: String = "at %dx%d text %.2f" % [s[0], s[1], t]
			await get_tree().process_frame
			App.hud.moments.clear()
			App.hud.moments._show(App.hud.moments._boss_card(App.world.regions["A"].hem.display_name()))
			await get_tree().process_frame
			_check(App.hud.moments, "boss card " + where)
			App.hud.moments.clear()
			App.hud.moments._show(App.hud.moments._quest_card("Q_A1"))
			await get_tree().process_frame
			_check(App.hud.moments, "letter card " + where)
			App.hud.moments.clear()
			App.hud.notes.add(Data.text("map_help"), 5.0)
			await get_tree().process_frame
			_check(App.hud.notes, "note " + where)
			App.hud.notes.clear()
	return _done()


func test_words_in_a_fight_stay_clear_of_the_buttons() -> String:
	await _enter()
	var bad: Array[String] = []
	App.world.boss = App.world.regions["A"].hem
	App.router.mode = "touch"
	for left: bool in [false, true]:
		Settings.set_value("left_handed", left)
		for s: Array in Data.file("hud")["test_screens_dp"]:
			_size_window(s)
			Settings.set_value("text_size", 1.0)
			for i: int in 3:
				await get_tree().process_frame
			App.hud.notes.clear()
			App.hud.notes._put("Recipient did not answer. Recipient will be asked again.", 3.0, "bark", "Clerk")
			App.hud.notes._put("Clasp open", 3.0, "caption")
			await get_tree().process_frame
			await get_tree().process_frame
			if App.hud.notes.slot == Vector2.ZERO:
				continue
			for n: Dictionary in App.hud.notes._notes:
				var box: Rect2 = n["box"].get_global_rect()
				for id: String in ["move", "swap", "dodge"]:
					var c: Dictionary = App.hud.touch.logic.layout[id]
					if App.hud.touch.logic.hidden.get(id, false):
						continue
					if box.intersects(Rect2(c["centre"] - Vector2.ONE * c["diameter"] / 2.0, Vector2.ONE * c["diameter"])):
						bad.append("%s covers %s at %dx%d left %s" % [n["text"], id, s[0], s[1], left])
	Settings.set_value("left_handed", false)
	App.world.boss = null
	return ", ".join(bad)


func _enter() -> void:
	TestKit.fresh(get_tree(), "ui_layout")
	# The world before this one is freed at the end of the frame.
	await get_tree().process_frame
	SaveStore.new_game(1)
	App.enter_world()
	await TestKit.frames(get_tree(), 3)
	TestKit.finish(["Q_00", "Q_A1", "B_MA", "S_A1"])
	QuestBook.set_puzzle("has_flask", true)
	SaveStore.state["scene_queue"].clear()
	Dialogue.reset()


func test_speech_leaves_faces_free() -> String:
	## The camera puts faces above the strip, so the strip keeps to the lowest third at normal text size.
	await _enter()
	var worst: float = 0.0
	for s: Array in Data.file("hud")["test_screens_dp"]:
		_size_window(s)
		for t: float in TEXT:
			Settings.set_value("text_size", t)
			Dialogue.current = "A1_ARRIVE"
			Events.line_shown.emit("Lio", "It’s what the sign says. It said Thursday a minute ago.")
			for i: int in 4:
				await get_tree().process_frame
			var where: String = "speech at %dx%d text %.2f" % [s[0], s[1], t]
			_check(App.hud.talk, where)
			if t <= 1.0:
				worst = maxf(worst, 1.0 - App.hud.talk.top_edge() / float(s[1]))
			Events.choice_requested.emit("C_JAYA_MARK", ["A painted stripe", "A carved flower"])
			for i: int in 4:
				await get_tree().process_frame
			_check(App.hud.talk, "choice, " + where)
			Dialogue.waiting_for_choice = true
			App.hud.talk._build()
			if not App.hud.talk._choices.visible or App.hud.talk._choices.get_child_count() != 2:
				_faults.append("%s: a rebuild lost the question" % where)
			await get_tree().process_frame
			if t <= 1.0:
				worst = maxf(worst, 1.0 - App.hud.talk.top_edge() / float(s[1]))
			if App.hud.touch.visible or App.hud.status.visible:
				_faults.append("%s: play controls show during speech" % where)
			Dialogue.reset()
	if worst > 0.36:
		_faults.append("the strip takes %d%% of the height" % roundi(worst * 100.0))
	return _done()


func test_only_the_newest_place_is_named() -> String:
	var bot: TestBot = TestBot.new()
	add_child(bot)
	await bot.start("places", ["Q_00"], Data.point("quay", "SPAWN"))
	var m: Control = App.hud.moments
	m.clear()
	m.place("H")
	m.place("A")
	await get_tree().process_frame
	await get_tree().process_frame
	var words: PackedStringArray = []
	for l: Node in m.find_children("*", "Label", true, false):
		words.append(l.text)
	bot.stop()
	bot.queue_free()
	return "" if words.has(Data.text("region_A")) and not words.has(Data.text("region_H")) else "the banner says %s" % ", ".join(words)
