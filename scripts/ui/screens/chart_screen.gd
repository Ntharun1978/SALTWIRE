extends GameScreen
## Map, Letters, Gear and People. Closing returns to the same camera and focus.

var tab: String = "map"
var _side: VBoxContainer
var _map: Control


func build() -> void:
	dim = 0.8
	var v: VBoxContainer = Ui.column()
	var tabs: HBoxContainer = Ui.row(6)
	tabs.add_child(Ui.button(Data.text("back"), on_back, 14))
	for t: String in ["map", "letters", "gear", "people"]:
		var b: Button = Ui.button(Data.text("tab_" + t), show_tab.bind(t), 14)
		b.toggle_mode = true
		b.set_pressed_no_signal(t == tab)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	v.add_child(tabs)
	match tab:
		"map": v.add_child(_build_map())
		"letters": v.add_child(Ui.scroll(_build_letters()))
		"gear": v.add_child(Ui.scroll(_build_gear()))
		"people": v.add_child(Ui.scroll(_build_people()))
	place(Ui.panel(v), frame(8))


func show_tab(t: String) -> void:
	tab = t
	rebuild.call_deferred()


func _build_map() -> Control:
	var h: HBoxContainer = Ui.row(12)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map = preload("res://scripts/ui/map_view.gd").new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_stretch_ratio = 1.9
	_map.picked.connect(_on_pick)
	h.add_child(_map)
	_side = Ui.column()
	h.add_child(Ui.scroll(_side))
	_on_pick("", "")
	return h


func _on_pick(kind: String, id: String) -> void:
	for c: Node in _side.get_children():
		c.queue_free()
	var pres: Dictionary = Data.file("presentation_r1")
	match kind:
		"post":
			_side.add_child(Ui.label(pres["posts"][id]["name"], 19, true))
			if QuestBook.has_post(id):
				_side.add_child(Ui.label(_objective_near(id), 14))
				var why: String = Travel.blocked_reason(id)
				if why != "":
					_side.add_child(Ui.label(Data.text(why), 14))
				var b: Button = Ui.button(Data.text("travel"), _travel.bind(id))
				b.disabled = why != ""
				_side.add_child(b)
			else:
				_side.add_child(Ui.label(Data.text("travel_unstamped"), 14))
				_side.add_child(Ui.label(pres["posts"][id]["hint"], 14))
				_side.add_child(Ui.button(Data.text("place_pin"), _pin.bind(Travel.pad(id))))
		"landmark":
			_side.add_child(Ui.label(pres["landmarks"][id]["name"], 19, true))
			_side.add_child(Ui.label(pres["landmarks"][id]["rumour"], 15))
			_side.add_child(Ui.label(Data.text("later_voyage"), 14))
		"spot":
			_side.add_child(Ui.label(Data.text("empty_spot"), 15))
			_side.add_child(Ui.button(Data.text("place_pin"), _pin.bind(_map.spot)))
		_:
			_side.add_child(Ui.label(Data.text("map_help"), 15))
			if App.world != null and App.world.pin is Vector3:
				_side.add_child(Ui.button(Data.text("clear_pin"), _pin.bind(null)))


func _objective_near(_id: String) -> String:
	var q: Dictionary = Data.quest(QuestBook.tracked())
	return q.get("next_step", Data.text("free_sailing"))


func _travel(id: String) -> void:
	App.pop_screen()
	Travel.go_to_post(id)


func _pin(at: Variant) -> void:
	App.world.set_pin(at)
	_map.queue_redraw()
	_on_pick("", "")


func _build_letters() -> Control:
	var v: VBoxContainer = Ui.column()
	v.add_child(Ui.label(Data.text("letters_open"), 18, true))
	for id: String in QuestBook.open_quests():
		var q: Dictionary = Data.quest(id)
		var h: HBoxContainer = Ui.row()
		var words: VBoxContainer = Ui.column(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(Ui.label(LetterText.title(id), 16, true))
		words.add_child(Ui.label(q["next_step"], 14))
		if "volunteer" in str(q["grants"]):
			words.add_child(Ui.label(Data.text("recruits"), 13))
		h.add_child(words)
		var on: bool = QuestBook.tracked() == id
		var b: Button = Ui.button(Data.text("tracked" if on else "track"), func() -> void:
			QuestBook.track(id)
			rebuild.call_deferred(), 14)
		b.disabled = on
		h.add_child(b)
		v.add_child(h)
	v.add_child(Ui.label(Data.text("letters_done"), 18, true))
	for id: String in SaveStore.state["quests_done"]:
		v.add_child(Ui.label("✓ " + LetterText.title(id), 14))
	var spread: Array = SaveStore.state["discoveries"]
	v.add_child(Ui.label(Data.text("discoveries", [spread.size(), 3]), 18, true))
	for d: String in spread:
		v.add_child(Ui.label(Data.text(d), 14))
	if spread.size() == 3:
		v.add_child(Ui.label(Data.text("disc_spread"), 15))
	if QuestBook.puzzle("tuck_route", false):
		v.add_child(Ui.label(Data.text("route_title"), 18, true))
		v.add_child(Ui.label(Data.text("route_body"), 15))
	return v


func _build_gear() -> Control:
	var v: VBoxContainer = Ui.column()
	v.add_child(Ui.label(Data.text("gear_health", [int(QuestBook.max_health())]), 16))
	v.add_child(Ui.label(Data.text("gear_flask", [int(Data.tune("player", "flask_charges")), int(QuestBook.fitting_value("flask_heal_add", 0) + Data.tune("player", "flask_heal"))]), 16))
	v.add_child(Ui.label(Data.text("seals_free", [QuestBook.seals_free()]), 16))
	for id: String in SaveStore.state["claimed"]:
		for g: String in Data.quest(id)["grants"]:
			var key: String = "gear_" + g
			if Data.file("strings").has(key):
				v.add_child(Ui.label(Data.text(key), 15))
	for id: String in SaveStore.state["upgrades"]:
		v.add_child(Ui.label("%s: %s" % [Data.text("up_" + id), Data.text("fit_" + SaveStore.state["upgrades"][id])], 15))
	v.add_child(Ui.button(Data.text("photo"), func() -> void:
		App.pop_screen()
		App.world.enter_photo_mode()))
	return v


func _build_people() -> Control:
	var v: VBoxContainer = Ui.column()
	var people: Dictionary = Data.file("presentation_r1")["people"]
	for who: String in LetterText.met_people():
		v.add_child(Ui.label(who, 17, true))
		v.add_child(Ui.label(people[who], 14))
	return v
