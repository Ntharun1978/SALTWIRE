extends Node
## "Where next" on the chart, the tap on the compass and the corner map, at every size and through the real buttons.

const SIZES_TEXT: Array[float] = [0.85, 1.0, 1.5]

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _start(done: Array = ["Q_00", "Q_A1", "B_MA"], at: String = "SPAWN") -> void:
	bot.regions = ["H", "A"]
	bot.up_to = 5
	_size(Data.file("hud")["test_screens_dp"][2])
	await bot.start("map_bar", done, Data.point("quay", at))


func _settle(n: int = 6) -> void:
	for i: int in n:
		await get_tree().process_frame


func _wait_way(goal: Vector3) -> void:
	## The search runs on its own thread in real time, however fast the frames go by.
	for i: int in 1500:
		var nav: Navigator = App.world.nav
		if nav.has_way() and Geo.flat_distance(nav.route.goal, goal) < 3.0 and not nav._stale:
			break
		OS.delay_msec(4)
		await get_tree().process_frame
	await _settle(20)


func _letter(screen: Control, id: String) -> Button:
	for b: Node in screen.find_children("*", "Button", true, false):
		if b.get_meta("letter", "") == id and not b.is_queued_for_deletion():
			return b
	return null


func _size(s: Array) -> void:
	get_window().content_scale_factor = 1.0
	get_window().size = Vector2i(int(s[0]), int(s[1]))


func test_choosing_a_letter_leads_there_and_is_saved() -> String:
	await _start()
	QuestBook.track("Q_A2")
	App.world.set_pin(Vector3(40, 0, 40))
	var screen: Control = App.push_screen("chart")
	await _settle()
	var b: Button = _letter(screen, "S_A1")
	if b == null:
		return "the side letter is not on the bar"
	b.pressed.emit()
	var jaya: Vector3 = Data.point("rainroot", "JAYA")
	await _wait_way(jaya)
	var why: String = ""
	if QuestBook.tracked() != "S_A1" or App.world.pin != null or Geo.flat_distance(App.world.tracked_point(), jaya) > 3.0:
		why = "tracked %s, pin %s, goal %s" % [QuestBook.tracked(), App.world.pin, App.world.tracked_point()]
	elif not App.world.nav.has_way() or Geo.flat_distance(App.world.nav.route.goal, jaya) > 3.0:
		why = "no way was drawn to it"
	elif not Rect2(Vector2.ZERO, screen._map.size).has_point(screen._map.to_screen(jaya)):
		why = "the chart does not show the goal: at %s of %s, view %s" % [screen._map.to_screen(jaya), screen._map.size, screen._map.view()]
	SaveStore.commit("autosave")
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(8)
	if why == "" and (QuestBook.tracked() != "S_A1" or Geo.flat_distance(App.world.tracked_point(), jaya) > 3.0):
		why = "after loading %s is followed" % QuestBook.tracked()
	bot.stop()
	return why


func test_the_main_story_comes_first() -> String:
	await _start()
	var ids: Array[String] = NavBar.open_letters()
	var first_side: int = ids.find_custom(func(id: String) -> bool: return id.begins_with("S_"))
	var late_main: bool = ids.slice(first_side).any(func(id: String) -> bool: return not id.begins_with("S_"))
	var all: bool = ids.size() == QuestBook.open_quests().size()
	bot.stop()
	return "" if all and first_side > 0 and not late_main else "order %s" % [ids]


func test_keys_reach_every_letter_and_stay_there() -> String:
	await _start()
	App.router.mode = "keyboard"
	var screen: Control = App.push_screen("chart")
	await _settle()
	screen.focus_letter()
	var seen: Array[String] = []
	for i: int in 40:
		var at: Control = get_viewport().gui_get_focus_owner()
		if at == null:
			break
		if at.has_meta("letter"):
			seen.append(at.get_meta("letter"))
		var next: Control = at.find_valid_focus_neighbor(SIDE_BOTTOM)
		if next == null or next == at:
			break
		next.grab_focus()
	var why: String = ""
	for id: String in NavBar.open_letters():
		if not id in seen:
			why = "%s can not be reached with the down key (saw %s)" % [id, seen]
	_letter(screen, "Q_B1").grab_focus()
	var press: InputEventAction = InputEventAction.new()
	press.action = "ui_accept"
	press.pressed = true
	Input.parse_input_event(press)
	await _settle()
	press = press.duplicate()
	press.pressed = false
	Input.parse_input_event(press)
	await _settle(12)
	var on: Control = get_viewport().gui_get_focus_owner()
	if why == "" and (QuestBook.tracked() != "Q_B1" or on == null or on.get_meta("letter", "") != "Q_B1"):
		why = "after accept %s is followed and the focus is on %s" % [QuestBook.tracked(), on]
	# Folding hands the focus to the button that opens it again.
	screen._fold(true)
	await _settle()
	if why == "" and get_viewport().gui_get_focus_owner() != screen._unfold:
		why = "folding loses the focus"
	screen._fold(false)
	App.router.mode = "touch"
	App.pop_screen()
	bot.stop()
	return why


func test_the_bar_fits_open_and_folded() -> String:
	await _start(["Q_00", "Q_A1", "B_MA", "Q_B1", "B_MB", "Q_C1", "B_MC", "Q_D1", "B_MD"])
	var layout: Node = load("res://tests/test_ui_layout.gd").new()
	add_child(layout)
	for s: Array in Data.file("hud")["test_screens_dp"]:
		_size(s)
		for t: float in SIZES_TEXT:
			Settings.set_value("text_size", t)
			for folded: bool in [false, true]:
				var screen: Control = App.push_screen("chart")
				await _settle(4)
				screen._fold(folded)
				await _settle(4)
				var where: String = "%dx%d text %.2f %s" % [s[0], s[1], t, "folded" if folded else "open"]
				layout._check(screen, where)
				var share: float = screen._map.size.x / screen.frame().size.x
				if share < (0.85 if folded else 0.45):
					layout._faults.append("%s: the chart keeps only %.2f of the width" % [where, share])
				App.pop_screen()
	var faults: Array[String] = layout._faults.duplicate()
	bot.stop()
	_size(Data.file("hud")["test_screens_dp"][2])
	TestKit.fresh(get_tree(), "map_bar")
	load("res://scripts/ui/screens/chart_screen.gd").set("_folded", false)
	return "" if faults.is_empty() else "%d faults\n  %s" % [faults.size(), "\n  ".join(faults.slice(0, 10))]


func test_the_corner_map_touches_nothing() -> String:
	await _start(["Q_00"])
	App.router.mode = "touch"
	var status: Control = App.hud.status
	var bad: PackedStringArray = []
	for s: Array in Data.file("hud")["test_screens_dp"]:
		_size(s)
		for left: bool in [false, true]:
			Settings.set_value("left_handed", left)
			for scale: float in [1.0, 1.4]:
				Settings.set_value("button_scale", scale)
				await _settle(8)
				var where: String = "%dx%d%s x%.1f" % [s[0], s[1], " left-handed" if left else "", scale]
				var c: CornerMap = status.corner
				var r: float = c.size.x / 2.0
				var mid: Vector2 = c.position + c.size / 2.0
				if r < 28.0:
					bad.append("%s: only %.0f wide" % [where, r * 2.0])
				if not App.safe_rect().encloses(c.get_rect()):
					bad.append(where + ": leaves the safe area")
				for id: String in App.hud.touch.logic.layout:
					var b: Dictionary = App.hud.touch.logic.layout[id]
					if mid.distance_to(b["centre"]) < r + b["diameter"] / 2.0 + 4.0:
						bad.append("%s: covers %s" % [where, id])
				for other: Rect2 in [status._chart.get_rect(), status._pause.get_rect(), HudCompass.tap_zone(status.size), Rect2(App.safe_rect().position, Vector2(HudVitals.bar_width() + 8.0, 48))]:
					if mid.distance_to(mid.clamp(other.position, other.end)) < r + 2.0:
						bad.append("%s: covers %s" % [where, other])
	bot.stop()
	_size(Data.file("hud")["test_screens_dp"][2])
	TestKit.fresh(get_tree(), "map_bar")
	return " | ".join(bad.slice(0, 8))


func test_the_corner_map_hides_when_it_should() -> String:
	await _start(["Q_00", "Q_A1"])
	var c: CornerMap = App.hud.status.corner
	await _settle(30)
	App.hud.moments.clear()
	await _settle(60)
	var bad: String = "" if c.visible else "it is hidden on a quiet walk"
	Settings.set_value("corner_map", false)
	await _settle(4)
	if bad == "" and c.visible:
		bad = "the setting does not hide it"
	Settings.set_value("corner_map", true)
	App.world.boss = App.world.regions["A"].hem
	await _settle(4)
	if bad == "" and c.visible:
		bad = "it stays in a guardian's fight"
	App.world.boss = null
	bot.stop()
	return bad


func test_a_tap_on_the_compass_shows_the_way() -> String:
	await _start(["Q_00"])
	QuestBook.track("Q_A1")
	App.router.mode = "touch"
	await _wait_way(App.world.tracked_point())
	var status: Control = App.hud.status
	var trail: WayTrail = App.world.nav.trail
	var bad: String = "" if not trail.is_shown() else "the trail shows without being asked"
	var zone: Rect2 = status._way.get_rect()
	if zone.size.y < 48.0 or zone.size.x < 48.0 or not status.holds(zone.get_center()):
		bad = "the compass is hard to hit: %s" % zone
	# The finger that taps the compass must not turn the camera as well.
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = zone.get_center()
	touch.pressed = true
	App.hud.touch._input(touch)
	if not App.hud.touch.logic.fingers.is_empty():
		bad = "the camera takes the tap"
	status._way.pressed.emit()
	await _settle(30)
	if bad == "" and not trail.is_shown():
		bad = "no trail after the tap"
	await bot.seconds(float(App.world.nav.tune["trail_s"]) + 1.0)
	if bad == "" and trail.is_shown():
		bad = "the trail never fades"
	# The same from the keyboard, and still for those who asked for less motion.
	Settings.set_value("reduced_motion", true)
	var key: InputEventAction = InputEventAction.new()
	key.action = "way"
	key.pressed = true
	Input.parse_input_event(key)
	await _settle(30)
	if bad == "" and not trail.is_shown():
		bad = "the key shows nothing"
	if bad == "" and trail.material_override.get_shader_parameter("flow") != 0.0:
		bad = "the trail flows with reduced motion"
	Input.action_release("way")
	bot.stop()
	return bad


func test_the_compass_turns_with_the_way() -> String:
	## From the terrace the sea lies between Iri and Rainroot, so the compass leads to the canal first.
	await _start(["Q_00"])
	SaveStore.state["bridges"].append("BR_H_CANAL")
	QuestBook.track("Q_A1")
	await _wait_way(App.world.tracked_point())
	var nav: Navigator = App.world.nav
	var straight: float = Geo.flat_distance(App.world.tracked_point(), bot.p.global_position)
	var bad: String = ""
	if not nav.is_bend() or Geo.flat_distance(nav.aim(), bot.p.global_position) > 80.0:
		bad = "it points at %s" % nav.aim()
	elif nav.left_m() < straight:
		bad = "the way still to go (%.0f m) is shorter than the straight line (%.0f m)" % [nav.left_m(), straight]
	bot.stop()
	return bad
